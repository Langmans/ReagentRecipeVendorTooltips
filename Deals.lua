local ADDON_NAME, ns = ...

-- Recipe items cheaper on the auction house than at their vendor: a deal costs at most dealPercent
-- of the vendor price plus dealSilver. Such an item gets a gold tint on its line in the AH's browse
-- list (Blizzard_AuctionHouseUI, which Classic Era lacks) and a line in its tooltip.
--
-- The vendor price: LibItemDB's GetVendorBuyPrice, which prefers a price this account saw at a
-- merchant (reputation discount included) over the shipped base price a Neutral player pays;
-- else its GetVendorBasePrice; else Auctionator's vendor cache. No client table says which faction
-- a vendor belongs to, so the discount is never worked out here: dealPercent covers it.
-- The AH price: the line's own lowest price in the browse list; in a tooltip LibItemDB's GetPrice
-- (whichever price source the player picked there), else Auctionator's last scan. A browse line
-- is read through its rowData (the browse result), never through its cells, so an addon that adds
-- columns of its own (CaerdonWardrobe) changes nothing here.

local L = ns.L

-- The tint: the gold of a tooltip's section titles, see-through.
local TINT_R, TINT_G, TINT_B, TINT_ALPHA = 1, 0.82, 0, 0.25
local LINE_COLOR = { 1, 0.82, 0 }

---The tint texture of each AH browse line that ever showed a deal. The ScrollBox reuses its lines
---for other results, so a tint is made once per line and shown or hidden on every update.
---@type table<Frame, Texture>
ns.DealTints = setmetatable({}, { __mode = "k" })

---@return ReagentRecipeVendorTooltipsItemDB?
local function ItemDB()
    ---@type ReagentRecipeVendorTooltipsItemDB?
    local itemDB = LibStub("LibItemDB-1.0", true)
    return itemDB
end

---Auctionator's public API, when it is installed.
---@return ReagentRecipeVendorTooltipsAuctionatorAPI?
local function AuctionatorAPI()
    return Auctionator and Auctionator.API and Auctionator.API.v1
end

---What a vendor charges for an item, in copper, or nil when nothing knows.
---@param itemID number
---@return number?
function ns.VendorPrice(itemID)
    local itemDB = ItemDB()
    local lookup = itemDB and (itemDB.GetVendorBuyPrice or itemDB.GetVendorBasePrice)
    local price = lookup and lookup(itemDB, itemID)
    if price then return price end
    local api = AuctionatorAPI()
    return api and api.GetVendorPriceByItemID(ADDON_NAME, itemID)
end

---What an item costs on the auction house, in copper, or nil: LibItemDB's GetPrice (its own scan,
---Auctionator, Auctioneer or TSM, as the player ordered them there), else Auctionator's last scan.
---@param itemID number
---@return number?
function ns.AuctionPrice(itemID)
    local itemDB = ItemDB()
    local price = itemDB and itemDB.GetPrice and itemDB:GetPrice(itemID)
    if price then return price end
    local api = AuctionatorAPI()
    return api and api.GetAuctionPriceByItemID(ADDON_NAME, itemID)
end

---The most a deal may cost, in copper, for an item a vendor sells for `vendorPrice`.
---@param vendorPrice number
---@return number
function ns.DealLimit(vendorPrice)
    return math.floor(vendorPrice * ns.db.dealPercent / 100) + ns.db.dealSilver * 100
end

---Whether an item is a recipe item that costs no more than a deal may at `price`; with its vendor
---price when it is.
---@param itemID number
---@param price number copper
---@return boolean
---@return number? vendorPrice
function ns.IsDeal(itemID, price)
    if not ns.IsRecipeItem(itemID) then return false end
    local vendorPrice = ns.VendorPrice(itemID)
    if not vendorPrice or price > ns.DealLimit(vendorPrice) then return false end
    return true, vendorPrice
end

---Adds "Cheaper on the AH: 10s (vendor 12s)" to a recipe item's tooltip when its auction price
---makes it a deal.
---@param tooltip GameTooltip
---@param itemID number
function ns.AddDealLine(tooltip, itemID)
    local price = ns.db.deals and ns.IsRecipeItem(itemID) and ns.AuctionPrice(itemID)
    if not price then return end
    local deal, vendorPrice = ns.IsDeal(itemID, price)
    if not deal then return end
    ---@cast vendorPrice number
    -- C_CurrencyInfo's: the global GetCoinTextureString exists only with Blizzard's deprecated scripts.
    local money = C_CurrencyInfo.GetCoinTextureString
    local text = ns.Format("DEAL_LINE", money(price), money(vendorPrice))
    tooltip:AddLine(text, LINE_COLOR[1], LINE_COLOR[2], LINE_COLOR[3])
    tooltip:Show()
end

---Shows or hides one browse line's tint by what it shows now. The list's element data is only an
---index; the table builder puts the browse result in the line's rowData.
---@param line ReagentRecipeVendorTooltipsBrowseLine
local function TintLine(line)
    local rowData = line.rowData
    local itemID = rowData and rowData.itemKey and rowData.itemKey.itemID
    -- 0 when the result has no buyout, only bids: nothing to buy outright.
    local price = rowData and rowData.minPrice
    local deal = ns.db.deals and itemID and price and price > 0 and ns.IsDeal(itemID, price)
    local tint = ns.DealTints[line]
    if not deal then
        if tint then tint:Hide() end
        return
    end
    if not tint then
        tint = line:CreateTexture(nil, "BORDER")
        tint:SetAllPoints()
        tint:SetColorTexture(TINT_R, TINT_G, TINT_B, TINT_ALPHA)
        ns.DealTints[line] = tint
    end
    tint:Show()
end

---The ScrollBox updates once before the item list's Init gives it a view (when the AH is first
---shown); ForEachFrame errors without one, and there are no lines to tint yet.
---@param scrollBox ReagentRecipeVendorTooltipsScrollBox
local function TintLines(scrollBox)
    if scrollBox:GetView() then scrollBox:ForEachFrame(TintLine) end
end

local hooked = false

---Hooks the AH's browse list, once: called when Blizzard_AuctionHouseUI has loaded.
function ns.HookAuctionHouse()
    if hooked then return end
    hooked = true
    hooksecurefunc(AuctionHouseFrame.BrowseResultsFrame.ItemList.ScrollBox, "Update", TintLines)
end
