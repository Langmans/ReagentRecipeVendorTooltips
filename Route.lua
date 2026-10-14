local _, ns = ...

-- Getting to a recipe's vendors: MoveFast's travel time for the tooltip, and a route to the
-- fastest vendor. Without MoveFast: map pin links in chat. Clicking one sets the game's own
-- waypoint, and AzerothGPS (option "Map pin links add stops", on by default) makes it a stop on its
-- route.
--
-- MoveFast (MIT) documents no API for other addons; this file uses what its own code calls, through
-- the global MoveFast:
--   - Map:Point(uiMapID, x, y) builds a point from map coordinates in percent;
--   - Router:Route(nil, dest, opts) plans from the player to the fastest-reached of dest.points and
--     returns { total = seconds, dest = { name = the chosen point's label }, ... }, or nil and why;
--   - Tracker:Start(route) follows a route (steps, arrow, map trail);
--   - Recorder:ScanKnown() reads which flight paths the character knows, before a route is planned.
-- Each is checked before use and called in pcall, so a MoveFast that changes them only switches this
-- off, and the map pin links take over.

local L, Print = ns.L, ns.Print

---How long a travel time is kept for a recipe while the player stays in the same zone. The time
---changes as the player walks, but within a zone by too little to plan again on every tooltip.
local TRAVEL_CACHE_SECONDS = 60

---Vendors per recipe in the map pin links: the nearest ones.
local PIN_VENDORS = 3

---MoveFast, when it is loaded, initialised (its router has nodes after PLAYER_LOGIN) and has every
---function this file uses.
---@return MoveFastAddon?
function ns.MoveFast()
    ---@type MoveFastAddon?
    local mf = _G["MoveFast"]
    if type(mf) ~= "table" then return nil end
    local router, map, tracker = mf.Router, mf.Map, mf.Tracker
    if type(router) ~= "table" or type(router.Route) ~= "function" or type(router.nodes) ~= "table" then return nil end
    if type(map) ~= "table" or type(map.Point) ~= "function" then return nil end
    if type(tracker) ~= "table" or type(tracker.Start) ~= "function" then return nil end
    return mf
end

---A MoveFast destination: every spawn point of every vendor the tooltip would list for these
---recipes without Shift, each labelled with the vendor's name. MoveFast picks the one it reaches
---fastest. nil when no vendor has a point MoveFast can place.
---@param mf MoveFastAddon
---@param recipeIDs number[]
---@return MoveFastDestination?
local function Destination(mf, recipeIDs)
    ---@type MoveFastPoint[]
    local points = {}
    for _, recipeID in ipairs(recipeIDs) do
        for _, vendor in ipairs(ns.VendorsFor(recipeID, nil, false)) do
            for _, spawn in ipairs(ns.Data.npcs[vendor.npcID].spawns) do
                local ok, point = pcall(mf.Map.Point, mf.Map, spawn[1], spawn[2], spawn[3])
                if ok and type(point) == "table" then
                    point.label = vendor.name
                    points[#points + 1] = point
                end
            end
        end
    end
    if #points == 0 then return nil end
    return { kind = "point", name = points[1].label, points = points, radius = 15 }
end

---Plans a MoveFast route to these recipes' vendors. Returns the route, or nil and MoveFast's reason.
---@param mf MoveFastAddon
---@param recipeIDs number[]
---@param opts table? MoveFast's route options
---@return MoveFastRoute?
---@return string? reason
local function PlanRoute(mf, recipeIDs, opts)
    local dest = Destination(mf, recipeIDs)
    if not dest then return nil, nil end
    local ok, route, reason = pcall(mf.Router.Route, mf.Router, nil, dest, opts)
    if not ok then return nil, nil end
    if not route or type(route.total) ~= "number" then return nil, type(reason) == "string" and reason or nil end
    return route, nil
end

-- Travel times by recipe: { total = seconds or false (no route), at = GetTime() }, for the zone in
-- `cachedZone`; another zone starts over.
---@type table<number, {total: number|false, at: number}>
local travelCache = {}
---@type number?
local cachedZone

---Forgets every travel time, after something that changes them (a setting, a flight path learned).
function ns.ClearTravelCache()
    travelCache = {}
end

---MoveFast's travel time to the fastest-reached vendor of a recipe, in seconds; nil without MoveFast
---or without a route. Kept for TRAVEL_CACHE_SECONDS while the player stays in the zone.
---@param recipeID number
---@return number?
function ns.TravelTime(recipeID)
    local mf = ns.MoveFast()
    if not mf then return nil end
    local zone = C_Map.GetBestMapForUnit("player")
    if zone ~= cachedZone then
        ns.ClearTravelCache()
        cachedZone = zone
    end
    local now = GetTime()
    local hit = travelCache[recipeID]
    if not hit or now - hit.at >= TRAVEL_CACHE_SECONDS then
        -- noTips: no second plan for "faster without the hearthstone" and the like.
        local route = PlanRoute(mf, { recipeID }, { noTips = true })
        hit = { total = route and route.total or false, at = now }
        travelCache[recipeID] = hit
    end
    return hit.total or nil
end

---A chat link to a spot on a map, as the game's own map pins write it: "worldmap:<uiMapID>:<x>:<y>",
---x and y in hundredths of a percent.
---@param mapID number
---@param x number in percent
---@param y number in percent
---@return string
function ns.MapPinLink(mapID, x, y)
    local text = MAP_PIN_HYPERLINK or L.MAP_PIN
    return string.format(
        "|cffffff00|Hworldmap:%d:%d:%d|h[%s]|h|r",
        mapID,
        math.floor(x * 100 + 0.5),
        math.floor(y * 100 + 0.5),
        text
    )
end

-- Recipe items already asked for, so each is asked for once.
---@type table<number, true>
local requested = {}

---The client's link to an item, when it has the item loaded.
---@param itemID number
---@return string?
local function ItemLink(itemID)
    -- C_Item's on newer clients, the global on older ones: the name, then the link.
    ---@type (fun(item: number): string?, string?)?
    local getInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
    if not getInfo then return nil end
    local _, link = getInfo(itemID)
    return link
end

---Asks the client for the recipe items of these recipes that it has not loaded yet, once each. The
---tooltip calls this for the recipes it shows, so by the time /rrvt pins prints their links the
---client has them and the links carry the item's own name and quality colour.
---@param recipeIDs number[]
function ns.LoadRecipeItems(recipeIDs)
    local api = C_Item
    if not (api and api.RequestLoadItemDataByID) then return end
    for _, recipeID in ipairs(recipeIDs) do
        local itemID = ns.Data.recipes[recipeID].item
        if not requested[itemID] and not ItemLink(itemID) then
            requested[itemID] = true
            api.RequestLoadItemDataByID(itemID)
        end
    end
end

---A chat link to a recipe's recipe item ("[Recipe: Bristle Whisker Catfish]"), to hover over or
---Shift-click on. The client's own link when it has the item loaded, with its name and quality
---colour; otherwise one made here from the item ID and the recipe's name, in white, and the item is
---asked for, so the next link is the client's own. Either opens the right item.
---@param recipeID number
---@return string
function ns.RecipeLink(recipeID)
    local recipe = ns.Data.recipes[recipeID]
    local link = ItemLink(recipe.item)
    if link then return link end
    ns.LoadRecipeItems({ recipeID })
    local name = ns.SpellName(recipeID) or recipe.name
    return string.format("|cffffffff|Hitem:%d|h[%s]|h|r", recipe.item, name)
end

---Prints, per recipe, its nearest vendors with a map pin link each. Only the recipe's line carries
---the addon's name; the vendors under it go plain, so a link fits on its line.
---@param recipeIDs number[]
local function PrintPins(recipeIDs)
    local player = ns.PlayerPoint()
    for i = 1, math.min(#recipeIDs, ns.db.max) do
        local recipeID = recipeIDs[i]
        local recipe = ns.Data.recipes[recipeID]
        Print(ns.Format("RECIPE", ns.RecipeLink(recipeID), recipe.learnedAt))
        local shown = 0
        for _, vendor in ipairs(ns.VendorsFor(recipeID, player, false)) do
            if vendor.mapID and vendor.mapX and vendor.mapY and shown < PIN_VENDORS then
                shown = shown + 1
                print(
                    ns.Format(
                        "PIN_LINE",
                        vendor.name,
                        ns.MapPinLink(vendor.mapID, vendor.mapX, vendor.mapY),
                        ns.Place(vendor)
                    )
                )
            end
        end
        if shown == 0 then print("  " .. L.NO_VENDOR) end
    end
end

---Gets the player to a recipe vendor of an item (the last one a tooltip showed a block for, when no
---item is given): a MoveFast route to the fastest one, or with `pinsOnly`, or without MoveFast, map
---pin links in chat. Only recipes this character does not know yet count: a vendor of a known
---recipe has nothing to sell it. The visibility settings play no part; they are about the tooltip.
---@param itemID number?
---@param pinsOnly boolean?
function ns.Route(itemID, pinsOnly)
    itemID = itemID or ns.lastItemID
    if not itemID then
        Print(L.ROUTE_NO_ITEM)
        return
    end
    local all = ns.RecipesForItem(itemID)
    ---@type number[]
    local recipeIDs = {}
    for _, recipeID in ipairs(all) do
        if not ns.KnowsSelf(recipeID) then recipeIDs[#recipeIDs + 1] = recipeID end
    end
    if #recipeIDs == 0 then
        Print(#all == 0 and L.ROUTE_NO_RECIPE or L.ROUTE_ALL_KNOWN)
        return
    end
    local mf = not pinsOnly and ns.MoveFast()
    if mf then
        if mf.Recorder and type(mf.Recorder.ScanKnown) == "function" then pcall(mf.Recorder.ScanKnown, mf.Recorder) end
        local route, reason = PlanRoute(mf, recipeIDs)
        if route and pcall(mf.Tracker.Start, mf.Tracker, route) then return end
        Print(ns.Format("ROUTE_FAILED", reason or "?"))
    end
    PrintPins(recipeIDs)
end
