local _, ns = ...

-- Which recipes an item belongs to, and which vendors sell them, nearest first.
--
-- Distances are as the crow flies, in yards, in the world coordinates C_Map.GetWorldPosFromMapPos
-- gives for a point on a map: the player's spot (C_Map.GetPlayerMapPosition on the map the player
-- stands on) and every spawn point of a vendor (a map and x, y in percent, from Wowhead). Two
-- points only have a distance on the same continent; a vendor elsewhere, or anywhere while the
-- client gives no position (inside an instance), sorts after the ones with a distance, by zone.

-- The index, built from ns.Data on first use: item ID -> recipe IDs, for reagents and for recipe
-- items separately. Lazily, so it never runs on a character that never shows a tooltip.
---@type table<number, number[]>?
local byReagent
---@type table<number, number[]>?
local byRecipeItem
-- The recipe items of ns.Data.others.
---@type table<number, number[]>
local byOtherItem = {}

---Builds the indexes. Each list of the first two is sorted by the skill the recipe is learned at, then by name,
---so the tooltip lists recipes in the order a cook meets them.
local function BuildIndex()
    local recipes = ns.Data.recipes
    ---@type table<number, number[]>
    local reagents, recipeItems = {}, {}
    ---@param index table<number, number[]>
    ---@param itemID number
    ---@param recipeID number
    local function add(index, itemID, recipeID)
        local list = index[itemID]
        if not list then
            list = {}
            index[itemID] = list
        end
        list[#list + 1] = recipeID
    end
    for recipeID, recipe in pairs(recipes) do
        for _, itemID in ipairs(recipe.reagents) do
            add(reagents, itemID, recipeID)
        end
        add(recipeItems, recipe.item, recipeID)
    end
    for recipeID, recipe in pairs(ns.Data.others) do
        add(byOtherItem, recipe.item, recipeID)
    end
    ---@param a number
    ---@param b number
    ---@return boolean
    local function bySkill(a, b)
        local ra, rb = recipes[a], recipes[b]
        if ra.learnedAt ~= rb.learnedAt then return ra.learnedAt < rb.learnedAt end
        return ra.name < rb.name
    end
    for _, index in ipairs({ reagents, recipeItems }) do
        for _, list in pairs(index) do
            table.sort(list, bySkill)
        end
    end
    byReagent, byRecipeItem = reagents, recipeItems
end

---The recipes an item is a reagent of, plus, with the recipeItems setting on, the recipe it
---teaches when it is a recipe item itself. Empty for any other item.
---@param itemID number
---@return number[]
function ns.RecipesForItem(itemID)
    if not byReagent then BuildIndex() end
    ---@cast byReagent table<number, number[]>
    ---@cast byRecipeItem table<number, number[]>
    local reagentOf = byReagent[itemID]
    local taught = ns.db.recipeItems and byRecipeItem[itemID]
    if not taught then return reagentOf or {} end
    if not reagentOf then return taught end
    local both = {}
    for _, list in ipairs({ taught, reagentOf }) do
        for _, id in ipairs(list) do
            both[#both + 1] = id
        end
    end
    return both
end

---Whether an item teaches a recipe vendors sell, whatever the recipeItems setting says.
---@param itemID number
---@return boolean
function ns.IsRecipeItem(itemID)
    if not byRecipeItem then BuildIndex() end
    ---@cast byRecipeItem table<number, number[]>
    return byRecipeItem[itemID] ~= nil
end

---The recipes a recipe item teaches, sold by vendors or not (ns.Data.others), or nil for any other
---item.
---@param itemID number
---@return number[]?
function ns.RecipesTaught(itemID)
    if not byRecipeItem then BuildIndex() end
    ---@cast byRecipeItem table<number, number[]>
    return byRecipeItem[itemID] or byOtherItem[itemID]
end

---A point on a map in world coordinates, or nil when the client cannot place it.
---@param mapID number
---@param x number 0 to 1
---@param y number 0 to 1
---@return number? continentID
---@return number? worldX
---@return number? worldY
local function WorldPosition(mapID, x, y)
    local continentID, position = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(x, y))
    if not continentID or not position then return nil, nil, nil end
    local worldX, worldY = position:GetXY()
    return continentID, worldX, worldY
end

---Where the player stands, in world coordinates; nil inside an instance or wherever the client
---gives no map position.
---@return ReagentRecipeVendorTooltipsPoint?
function ns.PlayerPoint()
    local mapID = C_Map.GetBestMapForUnit("player")
    if not mapID then return nil end
    local position = C_Map.GetPlayerMapPosition(mapID, "player")
    if not position then return nil end
    local continentID, x, y = WorldPosition(mapID, position:GetXY())
    if not continentID then return nil end
    return { continentID = continentID, x = x, y = y }
end

-- Every vendor's spawn points in world coordinates, worked out once per vendor: they never move.
---@type table<number, ReagentRecipeVendorTooltipsSpawn[]>
local spawnCache = {}

---@param npcID number
---@return ReagentRecipeVendorTooltipsSpawn[]
local function Spawns(npcID)
    local cached = spawnCache[npcID]
    if cached then return cached end
    ---@type ReagentRecipeVendorTooltipsSpawn[]
    local spawns = {}
    for _, spawn in ipairs(ns.Data.npcs[npcID].spawns) do
        local mapID = spawn[1]
        local continentID, x, y = WorldPosition(mapID, spawn[2] / 100, spawn[3] / 100)
        spawns[#spawns + 1] =
            { mapID = mapID, mapX = spawn[2], mapY = spawn[3], continentID = continentID, x = x, y = y }
    end
    spawnCache[npcID] = spawns
    return spawns
end

-- Zone names by map ID, from the client in its own language.
---@type table<number, string|false>
local zoneNames = {}

---@param mapID number
---@return string?
function ns.ZoneName(mapID)
    local name = zoneNames[mapID]
    if name == nil then
        local info = C_Map.GetMapInfo(mapID)
        name = info and info.name or false
        zoneNames[mapID] = name
    end
    return name or nil
end

---The vendor's spawn point nearest to `player`, with its distance; without a point on the
---player's continent, the first spawn point and no distance.
---@param npcID number
---@param player ReagentRecipeVendorTooltipsPoint?
---@return ReagentRecipeVendorTooltipsSpawn?
---@return number? distance in yards
local function Nearest(npcID, player)
    local spawns = Spawns(npcID)
    ---@type ReagentRecipeVendorTooltipsSpawn?, number?
    local best, bestDistance = nil, nil
    if player then
        for _, spawn in ipairs(spawns) do
            if spawn.continentID == player.continentID then
                -- A spawn point with a continent was placed, so it has x and y.
                local x = spawn.x --[[@as number]]
                local y = spawn.y --[[@as number]]
                ---@type number, number
                local dx, dy = x - player.x, y - player.y
                local distance = math.sqrt(dx * dx + dy * dy)
                if not bestDistance or distance < bestDistance then
                    best, bestDistance = spawn, distance
                end
            end
        end
    end
    return best or spawns[1], bestDistance
end

---Whether a vendor sells to the player's faction: a vendor without a side sells to both.
---@param side string?
---@param faction string?
---@return boolean
local function SellsTo(side, faction)
    return side == nil or side == faction
end

---Your own faction's vendors first; within that, nearest first, then by zone and name, so the
---order holds still between tooltips. Vendors summoned with an item have no place and go last.
---@param a ReagentRecipeVendorTooltipsVendor
---@param b ReagentRecipeVendorTooltipsVendor
---@return boolean
local function ByDistance(a, b)
    if a.otherFaction ~= b.otherFaction then return b.otherFaction end
    if (a.summonedBy == nil) ~= (b.summonedBy == nil) then return a.summonedBy == nil end
    if a.distance and b.distance then return a.distance < b.distance end
    if a.distance or b.distance then return a.distance ~= nil end
    if (a.zone or "~") ~= (b.zone or "~") then return (a.zone or "~") < (b.zone or "~") end
    return a.name < b.name
end

---The vendors of a recipe worth listing, own faction first, nearest first. Another faction's
---vendors come in by the otherFaction setting, or by altFaction when another of the player's
---characters with this profession belongs to that faction. `player` is where the player stands,
---nil when that is unknown; `expanded` whether Shift is held.
---@param recipeID number
---@param player ReagentRecipeVendorTooltipsPoint?
---@param expanded boolean
---@return ReagentRecipeVendorTooltipsVendor[]
function ns.VendorsFor(recipeID, player, expanded)
    local recipe = ns.Data.recipes[recipeID]
    local faction = UnitFactionGroup("player")
    local anyFaction = ns.Visible(ns.db.otherFaction, expanded)
    local altFactions = ns.Visible(ns.db.altFaction, expanded) and ns.AltFactions(recipe.skill) or {}
    ---@type ReagentRecipeVendorTooltipsVendor[]
    local vendors = {}
    for _, sale in ipairs(recipe.vendors) do
        local npc = ns.Data.npcs[sale.npc]
        local own = SellsTo(npc.side, faction)
        if own or anyFaction or altFactions[npc.side] then
            local spawn, distance = Nearest(sale.npc, player)
            vendors[#vendors + 1] = {
                npcID = sale.npc,
                name = npc.name,
                zone = spawn and ns.ZoneName(spawn.mapID),
                mapID = spawn and spawn.mapID,
                mapX = spawn and spawn.mapX,
                mapY = spawn and spawn.mapY,
                distance = distance,
                limited = sale.limited == true,
                otherFaction = not own,
                summonedBy = npc.summonedBy,
            }
        end
    end
    table.sort(vendors, ByDistance)
    return vendors
end
