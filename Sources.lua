local _, ns = ...

-- Where a recipe item no vendor sells comes from, in its tooltip: creatures with their drop chance,
-- chests, quests. From LibForeverProfessions-1.0, so only on WoW: Forever with that addon:
--
--   Where it comes from
--     Edwin VanCleef                              Deadmines, 12.5%

local L = ns.L

local HEADER_COLOR = { 1, 0.82, 0 }
local SOURCE_COLOR = { 0.9, 0.9, 0.9 }
local PLACE_COLOR = { 0.6, 0.6, 0.6 }

---What a source is called, or nil for one the tooltip leaves out (a trainer).
---@param source ReagentRecipeVendorTooltipsForeverSource
---@return string?
local function SourceName(source)
    if source.kind == "quest" then return source.name and ns.Format("SOURCE_QUEST", source.name) end
    if source.kind == "world" then return ns.Format("SOURCE_WORLD", source.count or 0) end
    if source.kind == "instance" then return source.loot == "shared" and L.SOURCE_SHARED or L.SOURCE_TRASH end
    if source.kind == "vendor" or source.kind == "drop" or source.kind == "object" then return source.name end
    return nil
end

---Where a source is, with its drop chance: "Deadmines, 12.5%". Nil when neither is known.
---@param lib ReagentRecipeVendorTooltipsForeverProfessions
---@param source ReagentRecipeVendorTooltipsForeverSource
---@return string?
local function SourcePlace(lib, source)
    local place = source.place
    ---@type string?
    local where
    if source.instance then
        where = lib:GetInstanceName(source.instance)
    elseif place and place.x and place.y then
        local zone = ns.ZoneName(place.uiMap)
        where = zone and ns.Format("PLACE", zone, place.x * 100, place.y * 100)
    elseif source.kind == "vendor" then
        where = L.UNKNOWN_PLACE
    end
    local chance = source.chance and ("%.1f%%"):format(source.chance)
    if where and chance then return where .. ", " .. chance end
    return where or chance
end

-- Per recipe item the lines { name, place or nil }, made the first time its tooltip shows.
---@type table<number, {[1]: string, [2]: string?}[]>
local cache = {}

---@param lib ReagentRecipeVendorTooltipsForeverProfessions
---@param itemID number
---@return {[1]: string, [2]: string?}[]
local function SourceLines(lib, itemID)
    local lines = cache[itemID]
    if lines then return lines end
    lines = {}
    local recipe = lib:GetRecipeTaughtBy(itemID)
    for _, source in ipairs(recipe and lib:GetRecipeSources(recipe) or {}) do
        local name = SourceName(source)
        if name then lines[#lines + 1] = { name, SourcePlace(lib, source) } end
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
    local lib = ns.ForeverProfessions()
    local lines = lib and SourceLines(lib, itemID)
    if not lines or #lines == 0 then return end
    tooltip:AddLine(L.SOURCE_HEADER, HEADER_COLOR[1], HEADER_COLOR[2], HEADER_COLOR[3])
    for i = 1, math.min(#lines, ns.db.max) do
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
