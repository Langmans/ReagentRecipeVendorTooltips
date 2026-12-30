local _, ns = ...

-- What crafting an item costs and what selling it on the auction house leaves, in the tooltip of the
-- item and of the recipe item that teaches it:
--
--   Reagents to craft it                      50c
--     2 x Peacebloom                          20c      (with Shift)
--   Sell it on the AH                          1s
--   Profit after the 5% cut                  +45c
--
-- The recipes come from LibForeverProfessions-1.0 (WoW: Forever), then from LibProfessionDB-1.0 for
-- what that lacks. A reagent costs what its cheapest seller asks, vendor or AH (Deals.lua).

local L = ns.L

local COST_COLOR = { 1, 0.82, 0 }
local TEXT_COLOR = { 0.9, 0.9, 0.9 }
local NOTE_COLOR = { 0.6, 0.6, 0.6 }
local PROFIT_COLOR = { 0.3, 0.88, 0.3 }
local LOSS_COLOR = { 1, 0.48, 0.44 }

---The crafts by the item they make and by the recipe item that teaches them.
---@type table<number, RecipeHoundCraft[]>?
local crafts

---Builds `crafts`, once: on the first item tooltip, since the libraries hold some two thousand
---recipes and nothing needs them at login.
---@return table<number, RecipeHoundCraft[]>
local function Crafts()
    if crafts then return crafts end
    ---@type table<number, RecipeHoundCraft[]>
    local byItem = {}
    ---@type table<number, true>
    local seen = {}

    ---@param item number?
    ---@param craft RecipeHoundCraft
    local function Add(item, craft)
        if not item then return end
        local list = byItem[item] or {}
        list[#list + 1] = craft
        byItem[item] = list
    end

    local forever = ns.ForeverProfessions()
    for _, profession in ipairs(forever and forever:GetProfessions() or {}) do
        for _, recipe in ipairs(profession.recipes) do
            ---@type RecipeHoundCraft
            local craft = { creates = recipe.item, made = recipe.made or 1, reagents = recipe.reagents or {} }
            seen[recipe.spell] = true
            Add(recipe.item, craft)
            Add(recipe.recipeItem, craft)
        end
    end
    local professionDB = ns.ProfessionDB()
    if professionDB then
        ---@type fun(): number, number, RecipeHoundProfessionRecipe
        local nextRecipe = professionDB:Iterate()
        for _, recipeID, entry in nextRecipe do
            if entry.reagents and not seen[recipeID] and not ns.IsHidden(professionDB, recipeID) then
                ---@type number[]
                local reagents = {}
                for itemID in pairs(entry.reagents) do
                    reagents[#reagents + 1] = itemID
                end
                table.sort(reagents)
                -- Each count after its item, from the back so nothing is overwritten.
                for i = #reagents, 1, -1 do
                    local itemID = reagents[i]
                    reagents[2 * i - 1], reagents[2 * i] = itemID, entry.reagents[itemID]
                end
                ---@type RecipeHoundCraft
                local craft = { creates = entry.craftedItemId, made = ns.Data.made[recipeID] or 1, reagents = reagents }
                Add(entry.craftedItemId, craft)
                Add((professionDB:GetRecipeItem(recipeID)), craft)
            end
        end
    end
    crafts = byItem
    return byItem
end

---What one of a reagent costs where it is cheapest, in copper, or nil when nothing knows a price.
---@param itemID number
---@return number?
local function ReagentPrice(itemID)
    local vendor, auction = ns.VendorPrice(itemID), ns.AuctionPrice(itemID)
    if vendor and auction then return math.min(vendor, auction) end
    return vendor or auction
end

---What the reagents of a craft cost together, in copper, and how many of them have no price.
---@param craft RecipeHoundCraft
---@return number cost
---@return number missing
function ns.CraftCost(craft)
    local cost, missing = 0, 0
    local reagents = craft.reagents
    for i = 1, #reagents, 2 do
        local price = ReagentPrice(reagents[i])
        if price then
            cost = cost + price * reagents[i + 1]
        else
            missing = missing + 1
        end
    end
    return cost, missing
end

---The best way to craft an item: the fewest reagents without a price, then the cheapest per item.
---@param itemID number the item, or the recipe item that teaches the craft
---@return RecipeHoundCraft?
---@return number cost
---@return number missing
local function BestCraft(itemID)
    ---@type RecipeHoundCraft?
    local best
    local bestCost, bestMissing = 0, 0
    for _, craft in ipairs(Crafts()[itemID] or {}) do
        local cost, missing = ns.CraftCost(craft)
        local better = not best or missing < bestMissing
        if best and missing == bestMissing then better = cost / craft.made < bestCost / best.made end
        if better then
            best, bestCost, bestMissing = craft, cost, missing
        end
    end
    return best, bestCost, bestMissing
end

---@param tooltip GameTooltip
---@param text string
---@param money string
---@param color number[]
local function AddMoney(tooltip, text, money, color)
    tooltip:AddDoubleLine(text, money, color[1], color[2], color[3], 1, 1, 1)
end

---Adds a line per reagent: how many, its name and what they cost.
---@param tooltip GameTooltip
---@param craft RecipeHoundCraft
local function AddReagents(tooltip, craft)
    local reagents = craft.reagents
    for i = 1, #reagents, 2 do
        local itemID, count = reagents[i], reagents[i + 1]
        ns.RequestItem(itemID)
        local price = ReagentPrice(itemID)
        AddMoney(
            tooltip,
            ns.Format("CRAFT_REAGENT", count, ns.ItemLink(itemID) or L.CRAFT_LOADING),
            price and C_CurrencyInfo.GetCoinTextureString(price * count) or L.CRAFT_NO_PRICE,
            TEXT_COLOR
        )
    end
end

---Adds what selling the items of one craft on the AH brings in, and what is left of it.
---@param tooltip GameTooltip
---@param craft RecipeHoundCraft
---@param cost number copper
---@param price number copper, for one
local function AddSale(tooltip, craft, cost, price)
    local made = craft.made
    local text = made > 1 and ns.Format("CRAFT_SELL_COUNT", made) or L.CRAFT_SELL
    AddMoney(tooltip, text, C_CurrencyInfo.GetCoinTextureString(price * made), TEXT_COLOR)
    local profit = ns.ResaleProfit(price * made, cost)
    local color = profit < 0 and LOSS_COLOR or PROFIT_COLOR
    local money = (profit < 0 and "-" or "+") .. C_CurrencyInfo.GetCoinTextureString(math.abs(profit))
    local label = ns.Format(profit < 0 and "CRAFT_LOSS" or "CRAFT_PROFIT", ns.AH_CUT)
    tooltip:AddDoubleLine(label, money, color[1], color[2], color[3], color[1], color[2], color[3])
end

---Adds what crafting an item costs and leaves, when a recipe and a price are known. Returns
---whether Shift would show more.
---@param tooltip GameTooltip
---@param itemID number the item, or the recipe item that teaches the craft
---@return boolean more
function ns.AddCraftLines(tooltip, itemID)
    local visibility = ns.db.craftCost
    if not ns.Visible(visibility, true) then return false end
    local craft, cost, missing = BestCraft(itemID)
    if not craft or cost == 0 then return false end
    local expanded = IsShiftKeyDown() and true or false
    if not ns.Visible(visibility, expanded) then return true end
    local made = craft.made
    local text = made > 1 and ns.Format("CRAFT_COST_COUNT", made) or L.CRAFT_COST
    AddMoney(tooltip, text, C_CurrencyInfo.GetCoinTextureString(cost), COST_COLOR)
    if expanded then AddReagents(tooltip, craft) end
    if missing > 0 then
        local note = ns.Format("CRAFT_MISSING", missing)
        tooltip:AddLine(note, NOTE_COLOR[1], NOTE_COLOR[2], NOTE_COLOR[3])
    end
    local price = missing == 0 and craft.creates and ns.AuctionPrice(craft.creates)
    if price then AddSale(tooltip, craft, cost, price) end
    tooltip:Show()
    return not expanded
end
