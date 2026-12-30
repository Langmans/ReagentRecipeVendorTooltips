local _, ns = ...

-- Where a recipe item no vendor sells comes from, in its tooltip: creatures with their drop chance,
-- chests, quests, as the adapters' `Drops` give them:
--
--   Where it comes from
--     Edwin VanCleef                              Deadmines, 12.5%

local L = ns.L
local COLORS = ns.COLORS

---A point on a map as text, or nil when the client has no name for the map.
---@param uiMap number
---@param x number percent
---@param y number percent
---@return string?
function ns.Spot(uiMap, x, y)
    local zone = ns.ZoneName(uiMap)
    return zone and ns.Format("PLACE", zone, x, y)
end

---Sorts the likelier source first.
---@param a RecipeHoundFoundSource
---@param b RecipeHoundFoundSource
---@return boolean
function ns.Likelier(a, b)
    local chanceA, chanceB = a.chance or 0, b.chance or 0
    if chanceA ~= chanceB then return chanceA > chanceB end
    return a.order < b.order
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

-- Per recipe item its lines, made the first time its tooltip shows.
---@type table<number, RecipeHoundSourceLine[]>
local cache = {}

---The sources as lines, under a line that says so when there are more than these.
---@param itemID number
---@return RecipeHoundSourceLine[]
local function SourceLines(itemID)
    local lines = cache[itemID]
    if lines then return lines end
    ---@type RecipeHoundFoundSource[]?, boolean?
    local found, worldDrop = ns.Adapters:First("Drops", itemID)
    lines = {}
    if worldDrop then lines[1] = { L.SOURCE_WORLD_DROP } end
    for _, source in ipairs(found or {}) do
        lines[#lines + 1] = { source.name, WithChance(source.where, source.chance) }
    end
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
    ns.AddLine(tooltip, L.SOURCE_HEADER, COLORS.header)
    for i = 1, math.min(#lines, ns.db.max) do
        ns.AddLine(tooltip, "  " .. lines[i][1], COLORS.text, lines[i][2], COLORS.muted)
    end
    tooltip:Show()
end
