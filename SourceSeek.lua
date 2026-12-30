local _, ns = ...

-- SourceSeekDB (a separate addon, WoW: Forever only) as an extra source: every vendor of an item with
-- its faction, price and stock, all from Wowhead's Forever database, and what drops it (Sources.lua).
-- It only adds: the addon's own Cooking data and what the libraries say stay as they are. Its tables
-- are shared, so they are only read.

local SIDES = { A = "Alliance", H = "Horde" }

---@return RecipeHoundSourceSeekDB?
function ns.SourceSeek()
    return ns.IsForever() and SourceSeekDB or nil
end

---Every spawn point as { uiMapID, x, y }. A place in a dungeon has no map position and is left out.
---@param seek RecipeHoundSourceSeekDB
---@param kind string "npc" or "object"
---@param id number
---@return number[][]
function ns.SeekSpawns(seek, kind, id)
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
    if #npc.spawns == 0 then npc.spawns = ns.SeekSpawns(seek, "npc", id) end
    if #npc.spawns == 0 then return nil end
    npcs[id] = npc
    return npc
end

---Adds an item's vendors that are not in `vendors` yet, and marks limited stock. A vendor without a
---known price is only in the reference data of Classic, so it may not sell the item on Forever.
---@param itemID number
---@param vendors RecipeHoundSale[]
---@param ownNpcs table<number, true>
function ns.AddSeekVendors(itemID, vendors, ownNpcs)
    local seek = ns.SourceSeek()
    if not seek or seek:IsUnconfirmed(itemID) then return end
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

-- Per item the lowest price in copper (false: none) and whether a vendor has it without a stock
-- limit, looked up once: the auction house's list asks on every update.
---@type table<number, number|false>
local prices = {}
---@type table<number, boolean>
local unlimited = {}

---What a vendor asks for one of an item, in copper, before any reputation discount, and whether one
---has it without a stock limit. What costs tokens or other items too does not count.
---@param itemID number
---@return number? price
---@return boolean unlimited
function ns.SeekPrice(itemID)
    if prices[itemID] == nil then
        local seek = ns.SourceSeek()
        ---@type number|false
        local lowest = false
        local always = false
        for _, id in ipairs(seek and seek:GetVendors(itemID) or {}) do
            local price = seek and seek:GetVendorPrice(itemID, id)
            if price and price.copper > 0 and #price.currencies == 0 and #price.items == 0 then
                local each = math.ceil(price.copper / price.stack)
                if not lowest or each < lowest then lowest = each end
                if not price.stock then always = true end
            end
        end
        prices[itemID], unlimited[itemID] = lowest, always
    end
    return prices[itemID] or nil, unlimited[itemID]
end

local TITLE_COLOR = { 1, 0.82, 0 }
local ENOUGH_COLOR = { 1, 1, 1 }
local SHORT_COLOR = { 1, 0.48, 0.44 }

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

---The first amount of a price in tokens, to compare vendors by: they ask the same token for an item.
---@param price RecipeHoundSeekPrice
---@return number?
local function TokenAmount(price)
    local cost = price.currencies[1] or price.items[1]
    return cost and cost[2]
end

---Adds what a recipe item costs when no vendor sells it for money: currencies or other items, red
---when the player has too few.
---@param tooltip GameTooltip
---@param itemID number
function ns.AddTokenPrice(tooltip, itemID)
    local seek = ns.SourceSeek()
    if not seek or not ns.db.recipeItems or not ns.IsRecipeItem(itemID) or ns.VendorPrice(itemID) then return end
    ---@type RecipeHoundSeekPrice?, number?
    local cheapest, lowest
    local differ = false
    for _, id in ipairs(seek:GetVendors(itemID)) do
        local price = seek:GetVendorPrice(itemID, id)
        local amount = price and TokenAmount(price)
        if amount then
            if lowest and amount ~= lowest then differ = true end
            if not lowest or amount < lowest then
                cheapest, lowest = price, amount
            end
        end
    end
    if not cheapest then return end
    local text, enough = TokenText(seek, cheapest)
    if not text then return end
    local color = enough and ENOUGH_COLOR or SHORT_COLOR
    tooltip:AddDoubleLine(
        differ and ns.L.TOKEN_FROM or ns.L.TOKEN_PRICE,
        text,
        TITLE_COLOR[1],
        TITLE_COLOR[2],
        TITLE_COLOR[3],
        color[1],
        color[2],
        color[3]
    )
    tooltip:Show()
end
