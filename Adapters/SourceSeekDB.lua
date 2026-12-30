local _, ns = ...

-- SourceSeekDB (a separate addon, WoW: Forever only) as an extra source: every vendor of an item with
-- its faction, price and stock, and what drops it, all from Wowhead's Forever database. It only adds:
-- the addon's own Cooking data and what the libraries say stay as they are. Its tables are shared, so
-- they are only read.

local SIDES = { A = "Alliance", H = "Horde" }

-- A drop seen fewer times than this is luck, not a chance; from more creatures than that it is a
-- world drop.
local SEEN_ENOUGH, WORLD_DROP = 3, 20

---@type RecipeHoundAdapter
local adapter = {
    key = "sourceseek",
    name = "SourceSeekDB",
    ---@return RecipeHoundSourceSeekDB?
    Get = function()
        return ns.IsForever() and SourceSeekDB or nil
    end,
}

---Every spawn point as { uiMapID, x, y }. A place in a dungeon has no map position and is left out.
---@param seek RecipeHoundSourceSeekDB
---@param kind string "npc" or "object"
---@param id number
---@return number[][]
local function Spawns(seek, kind, id)
    ---@type number[][]
    local spawns = {}
    for area, points in pairs(seek:GetSourceCoords(kind, id)) do
        local uiMap = seek:GetUiMapId(area)
        for _, point in ipairs(points) do
            if uiMap and point[1] >= 0 then spawns[#spawns + 1] = { uiMap, point[1], point[2] } end
        end
    end
    return spawns
end

---The NPC in ns.Data.npcs, its faction and place filled in where they are not known; made when it is
---new. Nil when nobody knows a place for it.
---@param seek RecipeHoundSourceSeekDB
---@param id number
---@param ownNpcs table<number, true> the NPCs of the addon's own data, which stay as they are
---@return RecipeHoundNPC?
local function SeekNPC(seek, id, ownNpcs)
    local npcs = ns.Data.npcs
    local npc = npcs[id]
    if npc and ownNpcs[id] then return npc end
    npc = npc or { name = seek.Npc.name(id) or ("NPC #" .. id), spawns = {} }
    npc.side = npc.side or SIDES[seek.Npc.friendlyToFaction(id)]
    if #npc.spawns == 0 then npc.spawns = Spawns(seek, "npc", id) end
    if #npc.spawns == 0 then return nil end
    npcs[id] = npc
    return npc
end

---Adds an item's vendors that are not in `vendors` yet, and marks limited stock. A vendor without a
---known price is only in the reference data of Classic, so it may not sell the item on Forever.
---@param seek RecipeHoundSourceSeekDB
---@param itemID number
---@param vendors RecipeHoundSale[]
---@param ownNpcs table<number, true>
function adapter.AddVendors(seek, itemID, vendors, ownNpcs)
    if seek:IsUnconfirmed(itemID) then return end
    for _, id in ipairs(seek:GetVendors(itemID)) do
        local price = seek:GetVendorPrice(itemID, id)
        if price and SeekNPC(seek, id, ownNpcs) then
            ---@type RecipeHoundSale?
            local sale
            for _, known in ipairs(vendors) do
                if known.npc == id then sale = known end
            end
            if not sale then
                sale = { npc = id }
                vendors[#vendors + 1] = sale
            end
            if price.stock then sale.limited = true end
        end
    end
end

---Adds SourceSeekDB's vendors of an item to `vendors`, when it is there.
---@param itemID number
---@param vendors RecipeHoundSale[]
---@param ownNpcs table<number, true>
function ns.AddSeekVendors(itemID, vendors, ownNpcs)
    ns.Adapters:Call(adapter, "AddVendors", itemID, vendors, ownNpcs)
end

-- Per item the lowest price in copper (false: none) and whether a vendor has it without a stock
-- limit, looked up once: the auction house's list asks on every update.
---@type table<number, number|false>
local prices = {}
---@type table<number, true>
local unlimited = {}

---What a vendor asks for one of an item, in copper, before any reputation discount. What costs tokens
---or other items too does not count.
---@param seek RecipeHoundSourceSeekDB
---@param itemID number
---@return number?
function adapter.VendorPrice(seek, itemID)
    if prices[itemID] == nil then
        ---@type number|false
        local lowest = false
        for _, id in ipairs(seek:GetVendors(itemID)) do
            local price = seek:GetVendorPrice(itemID, id)
            if price and price.copper > 0 and #price.currencies == 0 and #price.items == 0 then
                local each = math.ceil(price.copper / price.stack)
                if not lowest or each < lowest then lowest = each end
                if not price.stock then unlimited[itemID] = true end
            end
        end
        prices[itemID] = lowest
    end
    return prices[itemID] or nil
end

---@param seek RecipeHoundSourceSeekDB
---@param itemID number
---@return true?
function adapter.VendorSold(seek, itemID)
    return adapter.VendorPrice(seek, itemID) and unlimited[itemID]
end

---Where a source is: its first point on a map, else its zone or dungeon.
---@param seek RecipeHoundSourceSeekDB
---@param source RecipeHoundSeekSource
---@return string?
local function SeekPlace(seek, source)
    local spawn = Spawns(seek, source.kind, source.id)[1]
    if spawn then return ns.Spot(spawn[1], spawn[2], spawn[3]) end
    local area = source.zones and source.zones[1]
    return area and seek:GetZoneName(area) or nil
end

---The creatures, chests and other containers that players saw an item come from, the likeliest first.
---@param seek RecipeHoundSourceSeekDB
---@param itemID number
---@return RecipeHoundFoundSource[]?
---@return boolean? worldDrop
function adapter.Drops(seek, itemID)
    ---@type RecipeHoundFoundSource[], RecipeHoundFoundSource[]
    local solid, thin = {}, {}
    ---@type table<RecipeHoundFoundSource, RecipeHoundSeekSource>
    local rows = {}
    for _, source in ipairs(seek:GetSources(itemID)) do
        local drops = source.category == "drop" or source.category == "container"
        if drops and not source.unverified and not source.unconfirmed then
            local list = (source.count or 0) >= SEEN_ENOUGH and solid or thin
            ---@type RecipeHoundFoundSource
            local found = { name = source.name, chance = source.chance, order = #list }
            list[#list + 1] = found
            rows[found] = source
        end
    end
    local all = #solid > 0 and solid or thin
    if #all == 0 then return nil end
    table.sort(all, ns.Likelier)
    -- Only for as many as a tooltip can list: a world drop has hundreds of creatures.
    ---@type RecipeHoundFoundSource[]
    local found = {}
    for i = 1, math.min(#all, ns.MAX_HIGH) do
        found[i] = all[i]
        found[i].where = SeekPlace(seek, rows[all[i]])
    end
    return found, #all > WORLD_DROP
end

---One part of a price: "45 (icon) Name (you have 12)". Nil when nobody knows its name.
---@param name string?
---@param icon number?
---@param amount number
---@param owned number
---@return string?
local function Token(name, icon, amount, owned)
    if not name then return nil end
    return ns.Format("TOKEN", amount, icon and ("|T%d:0|t %s"):format(icon, name) or name, owned)
end

---A price in tokens as text, and whether the player has them all. Nil when a part has no name.
---@param seek RecipeHoundSourceSeekDB
---@param price RecipeHoundSeekPrice
---@return string?
---@return boolean enough
local function TokenText(seek, price)
    ---@type string[]
    local parts = {}
    local enough = true
    for _, cost in ipairs(price.currencies) do
        local info = C_CurrencyInfo.GetCurrencyInfo(cost[1])
        local part = info and Token(info.name, info.iconFileID, cost[2], info.quantity)
        if not info or not part then return nil, false end
        parts[#parts + 1] = part
        if info.quantity < cost[2] then enough = false end
    end
    for _, cost in ipairs(price.items) do
        local owned = C_Item.GetItemCount(cost[1])
        local part = Token(seek:GetItemName(cost[1]), C_Item.GetItemIconByID(cost[1]), cost[2], owned)
        if not part then return nil, false end
        parts[#parts + 1] = part
        if owned < cost[2] then enough = false end
    end
    return table.concat(parts, " + "), enough
end

---What an item costs in currencies or other items: the lowest, by its first amount, since vendors ask
---the same token for an item.
---@param seek RecipeHoundSourceSeekDB
---@param itemID number
---@return string? text
---@return boolean? enough whether the player has them all
---@return boolean? differ whether another vendor asks more
function adapter.TokenPrice(seek, itemID)
    ---@type RecipeHoundSeekPrice?, number?
    local cheapest, lowest
    local differ = false
    for _, id in ipairs(seek:GetVendors(itemID)) do
        local price = seek:GetVendorPrice(itemID, id)
        local cost = price and (price.currencies[1] or price.items[1])
        local amount = cost and cost[2]
        if amount then
            if lowest and amount ~= lowest then differ = true end
            if not lowest or amount < lowest then
                cheapest, lowest = price, amount
            end
        end
    end
    if not cheapest then return nil end
    local text, enough = TokenText(seek, cheapest)
    return text, enough, differ
end

ns.Adapters:Add(adapter)
