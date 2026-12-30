local _, ns = ...

-- LibForeverProfessions-1.0, about WoW: Forever alone: what reagents cost at a vendor and where a
-- recipe comes from.

local L = ns.L

---LibForeverProfessions; nil on any other client than the one it is about.
---@return RecipeHoundForeverProfessions?
function ns.ForeverProfessions()
    if not ns.IsForever() then return nil end
    ---@type RecipeHoundForeverProfessions?
    local lib = LibStub("LibForeverProfessions-1.0", true)
    return lib
end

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

---@param lib RecipeHoundForeverProfessions
---@param source RecipeHoundForeverSource
---@return string?
local function SourcePlace(lib, source)
    local place = source.place
    if source.instance then return lib:GetInstanceName(source.instance) end
    if place and place.x and place.y then return ns.Spot(place.uiMap, place.x * 100, place.y * 100) end
    return source.kind == "vendor" and L.UNKNOWN_PLACE or nil
end

---@type RecipeHoundAdapter
local adapter = { key = "foreverprofessions", name = "LibForeverProfessions", Get = ns.ForeverProfessions }

---@param lib RecipeHoundForeverProfessions
---@param itemID number
---@return number?
function adapter.VendorPrice(lib, itemID)
    return lib:GetVendorPrice(itemID)
end

---It only has prices of reagents, which vendors sell without a stock limit.
---@param lib RecipeHoundForeverProfessions
---@param itemID number
---@return true?
function adapter.VendorSold(lib, itemID)
    return lib:GetVendorPrice(itemID) and true or nil
end

---In the library's own order.
---@param lib RecipeHoundForeverProfessions
---@param itemID number
---@return RecipeHoundFoundSource[]?
function adapter.Drops(lib, itemID)
    ---@type RecipeHoundFoundSource[]
    local found = {}
    local recipe = lib:GetRecipeTaughtBy(itemID)
    for order, source in ipairs(recipe and lib:GetRecipeSources(recipe) or {}) do
        local name = SourceName(source)
        if name then
            found[#found + 1] = { name = name, where = SourcePlace(lib, source), chance = source.chance, order = order }
        end
    end
    return #found > 0 and found or nil
end

ns.Adapters:Add(adapter)
