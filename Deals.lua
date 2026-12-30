local ADDON_NAME, ns = ...

-- Recipe items cheaper on the auction house than at their vendor: a deal costs at most dealPercent
-- of the vendor price plus dealSilver. Such an item gets a gold tint on its line in the AH's browse
-- list (Blizzard_AuctionHouseUI, which Classic Era lacks). Every recipe item with both prices gets
-- them compared in its tooltip.
--
-- The vendor price: LibItemDB's GetVendorBuyPrice, which prefers a price this account saw at a
-- merchant (reputation discount included) over the shipped base price a Neutral player pays;
-- else its GetVendorBasePrice; else Auctionator's vendor cache; else, for a reagent on WoW: Forever,
-- LibForeverProfessions; else SourceSeekDB. No client table says which faction
-- a vendor belongs to, so the discount is never worked out here: dealPercent covers it.
-- The AH price: the line's own lowest price in the browse list; in a tooltip LibItemDB's GetPrice
-- (whichever price source the player picked there), else Auctionator's last scan. A browse line
-- is read through its rowData (the browse result), never through its cells, so an addon that adds
-- columns of its own (CaerdonWardrobe) changes nothing here.

local L = ns.L

-- The tint: the gold of a tooltip's section titles, see-through.
local TINT_R, TINT_G, TINT_B, TINT_ALPHA = 1, 0.82, 0, 0.25

-- The tooltip's comparison: text colors, and the bars' as the r:g:b of their texture markup.
local CHEAPER_COLOR, CHEAPER_RGB = { 1, 0.82, 0 }, "255:209:0"
local DEARER_COLOR, DEARER_RGB = { 1, 0.48, 0.44 }, "230:90:80"
local PROFIT_COLOR = { 0.3, 0.88, 0.3 }
local NOTE_COLOR = { 0.78, 0.78, 0.81 }
local VENDOR_RGB, REST_RGB = "140:150:180", "50:54:70"
local BAR_WIDTH = 80
local STRETCH = "|TInterface\\Buttons\\WHITE8X8:8:%d:0:0:8:8:0:8:0:8:%s|t"
-- What a faction's auction house keeps of a sale, in percent; no API tells it.
ns.AH_CUT = 5

---The tint texture of each AH browse line that ever showed a deal. The ScrollBox reuses its lines
---for other results, so a tint is made once per line and shown or hidden on every update.
---@type table<Frame, Texture>
ns.DealTints = setmetatable({}, { __mode = "k" })

---@return RecipeHoundItemDB?
local function ItemDB()
    ---@type RecipeHoundItemDB?
    local itemDB = LibStub("LibItemDB-1.0", true)
    return itemDB
end

---Auctionator's public API, when it is installed.
---@return RecipeHoundAuctionatorAPI?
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
    price = api and api.GetVendorPriceByItemID(ADDON_NAME, itemID)
    if price then return price end
    local forever = ns.ForeverProfessions()
    price = forever and forever:GetVendorPrice(itemID)
    if price then return price end
    return (ns.SeekPrice(itemID))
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

---Whether an item is a recipe item that costs no more than a deal may at `price`.
---@param itemID number
---@param price number copper
---@return boolean
function ns.IsDeal(itemID, price)
    local vendorPrice = ns.IsRecipeItem(itemID) and ns.VendorPrice(itemID)
    return vendorPrice and price <= ns.DealLimit(vendorPrice) or false
end

---A stretch of a bar as inline texture markup: a white texture in the color `rgb` ("255:209:0").
---@param width number
---@param rgb string
---@return string
local function Stretch(width, rgb)
    return STRETCH:format(width, rgb)
end

---Adds one price to the tooltip: a bar as long as its share of the dearest price, what it is, the
---money.
---@param tooltip GameTooltip
---@param label string
---@param price number copper
---@param highest number copper
---@param rgb string
local function AddPrice(tooltip, label, price, highest, rgb)
    -- The game draws an inline texture of width 0 at its line's height: no stretch without a width.
    local width = math.max(1, math.floor(BAR_WIDTH * price / highest + 0.5))
    local bar = Stretch(width, rgb)
    if width < BAR_WIDTH then bar = bar .. Stretch(BAR_WIDTH - width, REST_RGB) end
    tooltip:AddDoubleLine(bar .. " " .. label, C_CurrencyInfo.GetCoinTextureString(price), 1, 1, 1, 1, 1, 1)
end

---What is left of buying something, or its reagents, for `vendorPrice` and selling it on the AH for
---`price`, in copper; negative for a loss. Without the deposit: it comes back with a sale, and the game works it out only for an item
---in the bags.
---@param price number copper
---@param vendorPrice number copper
---@return number
function ns.ResaleProfit(price, vendorPrice)
    return math.floor(price * (100 - ns.AH_CUT) / 100) - vendorPrice
end

---@param tooltip GameTooltip
---@param price number copper
---@param vendorPrice number copper
local function AddResale(tooltip, price, vendorPrice)
    local profit = ns.ResaleProfit(price, vendorPrice)
    local color = profit > 0 and PROFIT_COLOR or DEARER_COLOR
    local money = (profit < 0 and "-" or "+") .. C_CurrencyInfo.GetCoinTextureString(math.abs(profit))
    tooltip:AddDoubleLine(L.COMPARE_RESELL, money, color[1], color[2], color[3], color[1], color[2], color[3])
    tooltip:AddLine(ns.Format("COMPARE_CUT", ns.AH_CUT), NOTE_COLOR[1], NOTE_COLOR[2], NOTE_COLOR[3])
end

---Compares a recipe item's auction price with what its vendor charges, in its tooltip: the
---difference, a bar per price and, when the AH is dearer, what reselling there leaves.
---@param tooltip GameTooltip
---@param itemID number
function ns.AddPriceComparison(tooltip, itemID)
    local price = ns.db.deals and ns.IsRecipeItem(itemID) and ns.AuctionPrice(itemID)
    local vendorPrice = price and ns.VendorPrice(itemID)
    if not price or not vendorPrice then return end
    local percent = math.floor((price / vendorPrice - 1) * 100 + 0.5)
    local title, color, rgb = L.COMPARE_SAME, CHEAPER_COLOR, CHEAPER_RGB
    if percent < 0 then
        title = ns.Format("COMPARE_CHEAPER", -percent)
    elseif percent > 0 then
        title, color, rgb = ns.Format("COMPARE_DEARER", percent), DEARER_COLOR, DEARER_RGB
    end
    local highest = math.max(price, vendorPrice)
    tooltip:AddLine(title, color[1], color[2], color[3])
    AddPrice(tooltip, L.COMPARE_AH, price, highest, rgb)
    AddPrice(tooltip, L.COMPARE_VENDOR, vendorPrice, highest, VENDOR_RGB)
    if percent > 0 then AddResale(tooltip, price, vendorPrice) end
    tooltip:Show()
end

---Shows or hides one browse line's tint by what it shows now. The list's element data is only an
---index; the table builder puts the browse result in the line's rowData.
---@param line RecipeHoundBrowseLine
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
---@param scrollBox RecipeHoundScrollBox
local function TintLines(scrollBox)
    if scrollBox:GetView() then scrollBox:ForEachFrame(TintLine) end
end

local hooked = false

---Hooks the AH's browse list, once: called when Blizzard_AuctionHouseUI has loaded.
function ns.HookAuctionHouse()
    if hooked then return end
    hooked = true
    hooksecurefunc(AuctionHouseFrame.BrowseResultsFrame.ItemList.ScrollBox, "Update", TintLines)
    ns.HookAuctionFilters()
end
