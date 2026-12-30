local _, ns = ...

-- Where a recipe item no vendor sells comes from, in its tooltip: creatures with their drop chance,
-- chests, quests. On WoW: Forever from LibForeverProfessions-1.0, else SourceSeekDB; on Classic Era from LibItemDB-1.0:
--
--   Where it comes from
--     Edwin VanCleef                              Deadmines, 12.5%

local L = ns.L

local HEADER_COLOR = { 1, 0.82, 0 }
local SOURCE_COLOR = { 0.9, 0.9, 0.9 }
local PLACE_COLOR = { 0.6, 0.6, 0.6 }

---What a source is called, or nil for one the tooltip leaves out (a trainer).
---@param source RecipeHoundForeverSource
---@return string?
local function SourceName(source)
    if source.kind == "quest" then return source.name and ns.Format("SOURCE_QUEST", source.name) end
    if source.kind == "world" then return ns.Format("SOURCE_WORLD", source.count or 0) end
    if source.kind == "instance" then return source.loot == "shared" and L.SOURCE_SHARED or L.SOURCE_TRASH end
    if source.kind == "vendor" or source.kind == "drop" or source.kind == "object" then return source.name end
    return nil
end

---Where a source is, with its drop chance: "Deadmines, 12.5%". Nil when neither is known.
---@param where string?
---@param chance number? percent
---@return string?
local function WithChance(where, chance)
    local percent = chance and (chance < 1 and "%.2f%%" or "%.1f%%"):format(chance)
    if where and percent then return where .. ", " .. percent end
    return where or percent
end

---A point on a map as text, or nil when the client has no name for the map.
---@param uiMap number
---@param x number percent
---@param y number percent
---@return string?
local function Spot(uiMap, x, y)
    local zone = ns.ZoneName(uiMap)
    return zone and ns.Format("PLACE", zone, x, y)
end

---@param lib RecipeHoundForeverProfessions
---@param source RecipeHoundForeverSource
---@return string?
local function SourcePlace(lib, source)
    local place = source.place
    ---@type string?
    local where
    if source.instance then
        where = lib:GetInstanceName(source.instance)
    elseif place and place.x and place.y then
        where = Spot(place.uiMap, place.x * 100, place.y * 100)
    elseif source.kind == "vendor" then
        where = L.UNKNOWN_PLACE
    end
    return WithChance(where, source.chance)
end

---LibForeverProfessions' lines for a recipe item.
---@param lib RecipeHoundForeverProfessions
---@param itemID number
---@return RecipeHoundSourceLine[]
local function ForeverLines(lib, itemID)
    ---@type RecipeHoundSourceLine[]
    local lines = {}
    local recipe = lib:GetRecipeTaughtBy(itemID)
    for _, source in ipairs(recipe and lib:GetRecipeSources(recipe) or {}) do
        local name = SourceName(source)
        if name then lines[#lines + 1] = { name, SourcePlace(lib, source) } end
    end
    return lines
end

---Where a creature or chest is found: its first place, an instance or a point on a map.
---@param place RecipeHoundNpcPlace?
---@return string?
local function PlaceName(place)
    if not place then return nil end
    local point = place.points and place.points[1]
    if place.uiMapID and point then return Spot(place.uiMapID, point.x, point.y) end
    return place.instance
end

---The likelier source first.
---@param a RecipeHoundFoundSource
---@param b RecipeHoundFoundSource
---@return boolean
local function Likelier(a, b)
    local chanceA, chanceB = a.chance or 0, b.chance or 0
    if chanceA ~= chanceB then return chanceA > chanceB end
    return a.order < b.order
end

---The sources as lines, the likeliest first, under a line that says so when there are more than these.
---@param found RecipeHoundFoundSource[]
---@param worldDrop boolean
---@return RecipeHoundSourceLine[]
local function FoundLines(found, worldDrop)
    table.sort(found, Likelier)
    ---@type RecipeHoundSourceLine[]
    local lines = {}
    if worldDrop and #found > 0 then lines[1] = { L.SOURCE_WORLD_DROP } end
    for _, source in ipairs(found) do
        lines[#lines + 1] = { source.name, WithChance(source.where, source.chance) }
    end
    return lines
end

-- SourceSeekDB: a drop seen fewer times than this is luck, not a chance; from more creatures than
-- that it is a world drop.
local SEEN_ENOUGH, WORLD_DROP = 3, 20

---Where SourceSeekDB says a source is: its first point on a map, else its zone or dungeon.
---@param seek RecipeHoundSourceSeekDB
---@param source RecipeHoundSeekSource?
---@return string?
local function SeekPlace(seek, source)
    if not source then return nil end
    local spawn = ns.SeekSpawns(seek, source.kind, source.id)[1]
    if spawn then return Spot(spawn[1], spawn[2], spawn[3]) end
    local area = source.zones and source.zones[1]
    return area and seek:GetZoneName(area) or nil
end

---SourceSeekDB's lines for a recipe item: the creatures, chests and other containers that players saw
---it come from.
---@param seek RecipeHoundSourceSeekDB
---@param itemID number
---@return RecipeHoundSourceLine[]
local function SeekLines(seek, itemID)
    ---@type RecipeHoundFoundSource[], RecipeHoundFoundSource[]
    local solid, thin = {}, {}
    for _, source in ipairs(seek:GetSources(itemID)) do
        local drops = source.category == "drop" or source.category == "container"
        if drops and not source.unverified and not source.unconfirmed then
            local list = (source.count or 0) >= SEEN_ENOUGH and solid or thin
            list[#list + 1] = { name = source.name, chance = source.chance, order = #list, seek = source }
        end
    end
    local all = #solid > 0 and solid or thin
    table.sort(all, Likelier)
    -- Only for as many as a tooltip can list: a world drop has hundreds of creatures.
    ---@type RecipeHoundFoundSource[]
    local found = {}
    for i = 1, math.min(#all, ns.MAX_HIGH) do
        found[i] = all[i]
        found[i].where = SeekPlace(seek, all[i].seek)
    end
    return FoundLines(found, #all > WORLD_DROP)
end

---LibItemDB's lines for a recipe item, the likeliest first: the creatures and chests, each name
---once (chests stand in many zones), or else the bosses. It keeps only the best few of a world drop's
---many creatures, which the first line then says.
---@param itemDB RecipeHoundDropDB
---@param itemID number
---@return RecipeHoundSourceLine[]
local function ItemDBLines(itemDB, itemID)
    ---@type RecipeHoundFoundSource[]
    local found = {}
    ---@type table<string, true>
    local named = {}
    ---@param name string
    ---@param where string?
    ---@param chance number?
    local function add(name, where, chance)
        if named[name] then return end
        named[name] = true
        found[#found + 1] = { name = name, where = where, chance = chance, order = #found }
    end
    ---@type RecipeHoundItemPlace[]
    local rows = itemDB:GetItemPlaces(itemID) or {}
    for _, row in ipairs(rows) do
        if row.kind == "drop" or row.kind == "object" then add(row.name, PlaceName(row.places[1]), row.chance) end
    end
    local worldDrop, hasPlaces = false, #found > 0
    for _, source in ipairs(itemDB:GetSources(itemID)) do
        if source.instance == "World Drop" then worldDrop = true end
        if source.boss and not hasPlaces then add(source.boss, source.instance, source.rate) end
    end
    return FoundLines(found, worldDrop)
end

-- Per recipe item its lines, made the first time its tooltip shows.
---@type table<number, RecipeHoundSourceLine[]>
local cache = {}

---@param itemID number
---@return RecipeHoundSourceLine[]
local function SourceLines(itemID)
    local lines = cache[itemID]
    if lines then return lines end
    local forever, seek, itemDB = ns.ForeverProfessions(), ns.SourceSeek(), ns.DropDB()
    lines = forever and ForeverLines(forever, itemID) or {}
    if #lines == 0 and seek then lines = SeekLines(seek, itemID) end
    if #lines == 0 and itemDB then lines = ItemDBLines(itemDB, itemID) end
    cache[itemID] = lines
    return lines
end

---Adds where a recipe item without a vendor comes from, the likeliest first, up to the `max`
---setting; nothing with the recipeItems setting off.
---@param tooltip GameTooltip
---@param itemID number
function ns.AddSourceLines(tooltip, itemID)
    if not ns.db.recipeItems or ns.IsRecipeItem(itemID) or not ns.RecipesTaught(itemID) then return end
    local lines = SourceLines(itemID)
    if #lines == 0 then return end
    tooltip:AddLine(L.SOURCE_HEADER, HEADER_COLOR[1], HEADER_COLOR[2], HEADER_COLOR[3])
    for i = 1, math.min(#lines, ns.db.max) do
        ---@type string, string?
        local name, place = "  " .. lines[i][1], lines[i][2]
        if place then
            tooltip:AddDoubleLine(
                name,
                place,
                SOURCE_COLOR[1],
                SOURCE_COLOR[2],
                SOURCE_COLOR[3],
                PLACE_COLOR[1],
                PLACE_COLOR[2],
                PLACE_COLOR[3]
            )
        else
            tooltip:AddLine(name, SOURCE_COLOR[1], SOURCE_COLOR[2], SOURCE_COLOR[3])
        end
    end
    tooltip:Show()
end
