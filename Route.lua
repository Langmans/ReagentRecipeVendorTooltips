local _, ns = ...

-- Getting to a recipe's vendors, through LibGoThere-1.0 (Libs\, from the .pkgmeta): the travel
-- time to the fastest vendor for the tooltip, from whichever route addon the player has that
-- knows travel times (Shortest Path Forever, Polestar, MoveFast), and /recipe route: with a route or
-- arrow addon (those, PathLab, TomTom, ...), to the vendor reached first; without one, map
-- pin links in chat, a few vendors per recipe. Clicking a link sets the game's own waypoint, and
-- AzerothGPS (option "Map pin links add stops", on by default) makes it a stop on its route.

local L, Print = ns.L, ns.Print
local GoThere = LibStub("LibGoThere-1.0") --[[@as LibGoThere]]

local OWNER = "RecipeHound"

---How long a travel time is kept for a recipe while the player stays in the same zone. The time
---changes as the player walks, but within a zone by too little to plan again on every tooltip.
local TRAVEL_CACHE_SECONDS = 60

---Vendors per recipe in the map pin links: the nearest ones.
local PIN_VENDORS = 3

-- The providers that need no addon, the game's waypoint and a single link: the map pin links say
-- more. /recipe route goes through any other, and through the waypoint for who chose that one.
local WAYPOINT, PIN_LINK = "waypoint", "pinlink"

GoThere:Prefer(OWNER, function()
    return ns.db.route --[[@as string]]
end)

---The choice of route addon for the options panel (LibGoThere's Option, with its texts).
---@return LibGoThereOption
function ns.RouteOption()
    return GoThere:Option(OWNER, function(id)
        ns.db.route = id
        ns.ClearTravelCache()
    end)
end

---The route addons that cannot be chosen now, by id.
---@return table<string, true>
function ns.MissingRoutes()
    return (select(3, GoThere:Choices())) --[[@as table<string, true>]]
end

---Whether a provider with travel times is there to ask (LibGoThere).
---@return boolean
function ns.HasTravelTimes()
    return GoThere:HasTravelTimes()
end

---The spots to go to for these recipes: every spawn point of every vendor the tooltip would list
---for them without Shift, as LibGoThere takes them ({ uiMapID, x, y, label }, 0 to 1), labelled
---with the vendor's name. Empty when no vendor has a place.
---@param recipeIDs number[]
---@return LibGoTherePoint[]
local function Points(recipeIDs)
    ---@type LibGoTherePoint[]
    local points = {}
    for _, recipeID in ipairs(recipeIDs) do
        for _, vendor in ipairs(ns.VendorsFor(recipeID, nil, false)) do
            for _, spawn in ipairs(ns.Data.npcs[vendor.npcID].spawns) do
                points[#points + 1] = { spawn[1], spawn[2] / 100, spawn[3] / 100, vendor.name }
            end
        end
    end
    return points
end

-- Travel times by recipe: { total = seconds or false (no route), at = GetTime() }, for the zone in
-- `cachedZone`; another zone starts over.
---@type table<number, {total: number|false, at: number}>
local travelCache = {}
---@type number?
local cachedZone

---Forgets every travel time, here and in the route addons, after something that changes them (a
---setting, a flight path learned).
function ns.ClearTravelCache()
    travelCache = {}
    GoThere:ForgetTravelTimes()
end

---The travel time to the fastest-reached vendor of a recipe, in seconds; nil without a route addon
---that has travel times, or without a route. Kept for TRAVEL_CACHE_SECONDS while the player stays
---in the zone.
---@param recipeID number
---@return number?
function ns.TravelTime(recipeID)
    if not GoThere:HasTravelTimes() then return nil end
    local zone = C_Map.GetBestMapForUnit("player")
    if zone ~= cachedZone then
        ns.ClearTravelCache()
        cachedZone = zone
    end
    local now = GetTime()
    local hit = travelCache[recipeID]
    if not hit or now - hit.at >= TRAVEL_CACHE_SECONDS then
        local points = Points({ recipeID })
        local seconds = #points > 0 and GoThere:TravelTimeNearest(points, OWNER) or nil
        hit = { total = seconds or false, at = now }
        travelCache[recipeID] = hit
    end
    return hit.total or nil
end

---A chat link to a spot on a map, as the game's own map pins write it: "worldmap:<uiMapID>:<x>:<y>",
---x and y in hundredths of a percent. The client's own link text, else this addon's translation
---(LibGoThere's PinLink falls back to English).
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

-- Items already asked for, so each is asked for once.
---@type table<number, true>
local requested = {}

---The client's link to an item, when it has the item loaded.
---@param itemID number
---@return string?
function ns.ItemLink(itemID)
    -- C_Item's on newer clients, the global on older ones: the name, then the link.
    ---@type (fun(item: number): string?, string?)?
    local getInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
    if not getInfo then return nil end
    local _, link = getInfo(itemID)
    return link
end

---Asks the client for an item it has not loaded yet, once.
---@param itemID number
function ns.RequestItem(itemID)
    local api = C_Item
    if not (api and api.RequestLoadItemDataByID) then return end
    if requested[itemID] or ns.ItemLink(itemID) then return end
    requested[itemID] = true
    api.RequestLoadItemDataByID(itemID)
end

---Asks the client for the recipe items of these recipes that it has not loaded yet, once each. The
---tooltip calls this for the recipes it shows, so by the time /recipe pins prints their links the
---client has them and the links carry the item's own name and quality colour.
---@param recipeIDs number[]
function ns.LoadRecipeItems(recipeIDs)
    for _, recipeID in ipairs(recipeIDs) do
        ns.RequestItem(ns.Data.recipes[recipeID].item)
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
    local link = ns.ItemLink(recipe.item)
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

---The provider LibGoThere would send the player through now; nil when the map pin links say more.
---@return string?
local function Navigator()
    for _, provider in ipairs(GoThere:Providers(OWNER)) do
        local id = provider.id
        if provider.chosen then
            if id == PIN_LINK or id == WAYPOINT and ns.db.route ~= WAYPOINT then return nil end
            return id
        end
    end
end

---Gets the player to a recipe vendor of an item (the last one a tooltip showed a block for, when no
---item is given): through a route or arrow addon to the one reached first, or with `pinsOnly`, or
---without such an addon, map pin links in chat. Only recipes this character does not know yet
---count: a vendor of a known recipe has nothing to sell it. The visibility settings play no part;
---they are about the tooltip.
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
    local points = Points(recipeIDs)
    local navigator = not pinsOnly and #points > 0 and Navigator()
    if navigator then
        ns.Log("route", ("%d places, by %s"):format(#points, navigator))
        GoThere:NavigateNearest(OWNER, points)
        return
    end
    ns.Log("route", ("map pins for %d recipes"):format(#recipeIDs))
    PrintPins(recipeIDs)
end
