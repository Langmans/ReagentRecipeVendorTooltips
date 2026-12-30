local _, ns = ...

-- LibItemDB-1.0, the addon "ItemDB": prices on both clients, and on Classic Era what drops an item.

---LibItemDB, when it is installed.
---@return RecipeHoundItemDB?
function ns.ItemDB()
    ---@type RecipeHoundItemDB?
    local itemDB = LibStub("LibItemDB-1.0", true)
    return itemDB
end

---Where a creature or chest is found: its first place, an instance or a point on a map.
---@param place RecipeHoundNpcPlace?
---@return string?
local function PlaceName(place)
    if not place then return nil end
    local point = place.points and place.points[1]
    if place.uiMapID and point then return ns.Spot(place.uiMapID, point.x, point.y) end
    return place.instance
end

---@type RecipeHoundAdapter
local adapter = { key = "itemdb", name = "ItemDB", Get = ns.ItemDB }

---GetVendorBuyPrice prefers a price this account saw at a merchant (reputation discount included)
---over the shipped base price a Neutral player pays.
---@param itemDB RecipeHoundItemDB
---@param itemID number
---@return number?
function adapter.VendorPrice(itemDB, itemID)
    local lookup = itemDB.GetVendorBuyPrice or itemDB.GetVendorBasePrice
    return lookup and (lookup(itemDB, itemID))
end

---From its own scan, Auctionator, Auctioneer or TSM, as the player ordered them there.
---@param itemDB RecipeHoundItemDB
---@param itemID number
---@return number?
function adapter.AuctionPrice(itemDB, itemID)
    return itemDB.GetPrice and (itemDB:GetPrice(itemID))
end

---Its base prices cover only what a vendor sells without a stock limit.
---@param itemDB RecipeHoundItemDB
---@param itemID number
---@return true?
function adapter.VendorSold(itemDB, itemID)
    return itemDB.GetVendorBasePrice and itemDB:GetVendorBasePrice(itemID) and true or nil
end

---The likeliest first: the creatures and chests, each name once (chests stand in many zones), or else
---the bosses. It keeps only the best few of a world drop's many creatures. Nil on WoW: Forever, where
---it only knows Classic's drops.
---@param itemDB RecipeHoundItemDB
---@param itemID number
---@return RecipeHoundFoundSource[]?
---@return boolean? worldDrop
function adapter.Drops(itemDB, itemID)
    if ns.IsForever() or not itemDB.GetItemPlaces or not itemDB.GetSources or not itemDB:IsReady() then return nil end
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
    if #found == 0 then return nil end
    table.sort(found, ns.Likelier)
    return found, worldDrop
end

ns.Adapters:Add(adapter)
