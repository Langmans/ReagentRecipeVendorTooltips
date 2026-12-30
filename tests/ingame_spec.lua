-- The checks that run in the game (InGame/AuctionCheck.lua, not in a release): /rrvt check at the
-- auction house, and what is noted while the player buys, visits a vendor or opens the mail. The
-- journal they write is what Mod Todo reads (docs/technical.md).

local ALL = { { 900, 1000 }, { 900, 5000 }, { 901, 1 } }

---What the check uses of the client beyond the addon itself (tests/wow.lua). client:runTimers(n)
---lets n times 0.2 seconds pass; Blizzard's own names are in Blizzard_AuctionHouseUI.
local function Prepare(client)
    local timers = {}
    _G.C_Timer = {
        After = function(delay, fn)
            timers[#timers + 1] = { at = client.time + delay, fn = fn }
        end,
    }
    function client:runTimers(times)
        for _ = 1, times do
            self.time = self.time + 0.2
            local due = timers
            timers = {}
            for _, timer in ipairs(due) do
                if timer.at <= self.time + 0.001 then
                    timer.fn()
                else
                    timers[#timers + 1] = timer
                end
            end
        end
        return self
    end
    function client:printedText()
        return table.concat(self.printed, "\n")
    end
    _G.time = os.time
    _G.debugstack = function()
        return "[Interface/AddOns/OtherScanner/Scan.lua]:1: in function"
    end
    client.screenshots = 0
    function _G.Screenshot()
        client.screenshots = client.screenshots + 1
    end
    client.merchant, client.invoices = {}, {}
    function _G.GetMerchantNumItems()
        return #client.merchant
    end
    function _G.GetMerchantItemID(index)
        return client.merchant[index][1]
    end
    _G.C_MerchantFrame = {
        GetItemInfo = function(index)
            return { price = client.merchant[index][2], hasExtendedCost = false }
        end,
    }
    function _G.GetInboxNumItems()
        return #client.invoices
    end
    function _G.GetInboxInvoiceInfo(index)
        local kind, bid, cut = unpack(client.invoices[index])
        return kind, "Recipe", "Someone", bid, bid, 0, cut
    end
    return client
end

---The open auction house's own parts that the check uses.
local function PrepareHouse()
    local house = AuctionHouseFrame
    local browse, bar = house.BrowseResultsFrame, house.SearchBar
    function house:IsShown()
        return true
    end
    function house:SelectBrowseResult()
        browse:Hide()
    end
    function house:SetDisplayMode()
        browse:Show()
    end
    _G.AuctionHouseFrameDisplayMode = { Buy = {} }
    C_AuctionHouse.SendBrowseQuery = function() end
    C_AuctionHouse.GetItemKeyInfo = function()
        return {}
    end
    _G.C_Item = C_Item or {}
    C_Item.GetItemInfoInstant = function(itemID)
        return itemID, nil, nil, nil, nil, 9
    end
    _G.Enum = Enum or {}
    Enum.ItemClass = { Recipe = 9 }
    local search = bar.StartSearch
    function bar:StartSearch()
        C_AuctionHouse.SendBrowseQuery({})
        search(self)
    end
    function bar.FilterButton:OpenMenu() end
    function bar.FilterButton:CloseMenu() end
    local cross = bar.FilterButton.ClearFiltersButton
    function cross:IsShown()
        return self.shown
    end
    function cross:Click()
        bar.FilterButton:Reset()
    end
    browse.ItemList.ScrollBox.ScrollToBegin = function() end
    browse.ItemList.ScrollBox.ScrollToEnd = function() end
    local tooltip = GameTooltip
    function tooltip:SetOwner() end
    function tooltip:SetItemByID(itemID)
        self:SetItem(itemID)
        for i, line in ipairs(self.lines) do
            _G["GameTooltipTextLeft" .. i] = {
                GetText = function()
                    return line[1]
                end,
            }
        end
    end
    function tooltip:NumLines()
        return #self.lines
    end
end

describe("the checks in the game", function()
    ---A client at an open AH where a search gave these pages of results.
    local function atAuctionHouse(...)
        local client =
            Prepare(NewClient({ itemDB = true, itemDBPrices = { [900] = 5000 } }):login():openAuctionHouse({}))
        PrepareHouse()
        client:searchAuctionHouse(...)
        return client
    end

    ---The journal's newest entry of a step.
    local function entry(client, step)
        local journal = client.ns.db.journal or {}
        for i = #journal, 1, -1 do
            if journal[i].step == step then return journal[i] end
        end
    end

    it("walk through the filters by themselves and put everything back", function()
        local client = atAuctionHouse(ALL)
        AuctionHouseFrame.CategoriesList.category = 1
        client:slash("check"):runTimers(400)
        local found = entry(client, "ah")
        assert.truthy(found, client:printedText())
        assert.equal(true, found.ok, found.info)
        assert.equal(1, AuctionHouseFrame.CategoriesList.category)
        for i = 2, 5 do
            assert.equal(false, client:auctionFilterMenu()[i].checked)
        end
        assert.same({ 900, 900, 901 }, client:auctionItems())
        assert.truthy(client.screenshots > 0, "for what only eyes can judge")
    end)

    it("note what is wrong, as when another addon puts its own list back", function()
        local client = atAuctionHouse(ALL)
        local browse = AuctionHouseFrame.BrowseResultsFrame
        hooksecurefunc(browse, "UpdateBrowseResults", function()
            browse.browseResults = C_AuctionHouse.GetBrowseResults()
        end)
        client:slash("check"):runTimers(400)
        local found = entry(client, "ah")
        assert.equal(false, found.ok)
        assert.truthy(found.info:find("Cheaper", 1, true), found.info)
    end)

    it("stop when another addon searches in between, and note nothing", function()
        local client = atAuctionHouse(ALL, { { 900, 1 } })
        client:slash("check"):runTimers(2)
        C_AuctionHouse.SendBrowseQuery({})
        client:runTimers(400)
        assert.is_nil(entry(client, "ah"))
        assert.truthy(client:printedContains("another search"))
        assert.equal(false, client:auctionFilterMenu()[2].checked)
    end)

    it("do nothing away from the browse list, while running, or with a filter on", function()
        local client = atAuctionHouse(ALL)
        client:toggleAuctionFilter("Not known yet"):slash("check")
        assert.truthy(client:printedContains("filters off"))
        client:toggleAuctionFilter("Not known yet")
        AuctionHouseFrame.BrowseResultsFrame:Hide()
        client:slash("check")
        assert.truthy(client:printedContains("Buy tab"))
        AuctionHouseFrame.BrowseResultsFrame:Show()
        client:slash("check"):slash("check")
        assert.truthy(client:printedContains("already"))
    end)

    it("give up when the pages do not come", function()
        local client = atAuctionHouse(ALL, { { 900, 1 } })
        client:slash("check"):runTimers(400)
        assert.is_nil(entry(client, "ah"))
        assert.truthy(client:printedContains("took too long"))
    end)

    it("note a purchase from a filtered list, and one the game blocks", function()
        local client = atAuctionHouse(ALL)
        client:fire("AUCTION_HOUSE_PURCHASE_COMPLETED", 1)
        assert.is_nil(entry(client, "buy"), "no filter on")
        client:toggleAuctionFilter("Not known yet"):fire("AUCTION_HOUSE_PURCHASE_COMPLETED", 1)
        assert.equal(true, entry(client, "buy").ok)
        client:fire("ADDON_ACTION_BLOCKED", "SomeOtherAddon", "PlaceBid()")
        assert.equal(true, entry(client, "buy").ok)
        client:fire("ADDON_ACTION_BLOCKED", "ReagentRecipeVendorTooltips", "PlaceBid()")
        assert.equal(false, entry(client, "buy").ok)
    end)

    it("compare the vendor price with what a vendor asks", function()
        local client = atAuctionHouse(ALL)
        client.merchant = { { 501, 7 }, { 900, client.ns.VendorPrice(900) } }
        client:fire("MERCHANT_SHOW"):runTimers(20)
        assert.equal(true, entry(client, "vendor").ok)
        client.merchant[2][2] = 1
        client:fire("MERCHANT_SHOW"):runTimers(20)
        assert.equal(false, entry(client, "vendor").ok)
    end)

    it("work out the AH's cut from a sale in the mail", function()
        local client = atAuctionHouse(ALL)
        client.invoices = { {}, { "buyer", 10000, 0 } }
        client:fire("MAIL_INBOX_UPDATE")
        assert.is_nil(entry(client, "cut"))
        client.invoices[3] = { "seller", 10010, 500 }
        client:fire("MAIL_INBOX_UPDATE"):fire("MAIL_INBOX_UPDATE")
        assert.equal(true, entry(client, "cut").ok)
        assert.equal(1, #client.ns.db.journal, "once per session")
    end)

    it("load where there is no such auction house", function()
        local client = Prepare(NewClient({ era = true }):login())
        _G.C_AuctionHouse = nil
        client:slash("check")
        assert.truthy(client:printedContains("Buy tab"))
    end)
end)
