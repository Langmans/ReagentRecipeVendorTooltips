-- Recipe items cheaper on the auction house than at their vendor: the price check, the gold lines
-- in the AH's browse list and the tooltip line. Item 900 is Fish Stew's recipe item; FakeItemDB
-- sells it for 16s (base) or 12s (seen at a merchant); see tests/wow.lua.

describe("a recipe item's vendor price", function()
    it("comes from ItemDB's buy price first: a merchant's price knows the reputation discount", function()
        local client = NewClient({ itemDB = true, auctionator = { vendor = { [900] = 1500 } } }):login()
        assert.equal(1200, client.ns.VendorPrice(900))
    end)

    it("an older ItemDB gives its base price", function()
        local client = NewClient({ itemDB = true, oldBuyPrice = true }):login()
        assert.equal(1600, client.ns.VendorPrice(900))
    end)

    it("without ItemDB, Auctionator's vendor cache, asked with the addon's name", function()
        local client = NewClient({ auctionator = { vendor = { [900] = 1500 } } }):login()
        assert.equal(1500, client.ns.VendorPrice(900))
        assert.same({ "ReagentRecipeVendorTooltips" }, client.auctionatorCallers)
    end)

    it("is nil without either", function()
        assert.is_nil(NewClient():login().ns.VendorPrice(900))
    end)
end)

describe("a deal", function()
    it("by default costs at most the vendor price plus 5 silver", function()
        local ns = NewClient({ itemDB = true }):login().ns
        assert.equal(1700, ns.DealLimit(1200))
        assert.equal(true, ns.IsDeal(900, 1700))
        assert.equal(false, ns.IsDeal(900, 1701))
    end)

    it("is only a recipe item with a vendor price", function()
        local ns = NewClient({ itemDB = true }):login().ns
        assert.equal(false, ns.IsDeal(501, 1), "a reagent, however cheap")
        assert.equal(false, ns.IsDeal(901, 1), "a recipe item without a vendor price")
    end)

    it("the percentage and the silver are settings", function()
        local client = NewClient({ itemDB = true }):login()
        client:slash("dealpercent 80"):slash("dealsilver 0")
        assert.equal(960, client.ns.DealLimit(1200))
        assert.truthy(client:printedContains("up to 80% of the vendor price + 0 silver"))
    end)

    it("the settings stay in range, and a word that is no number shows the status", function()
        local client = NewClient():login()
        client:slash("dealpercent 999"):slash("dealsilver -3")
        assert.equal(150, client.ns.db.dealPercent)
        assert.equal(0, client.ns.db.dealSilver)
        client.printed = {}
        client:slash("dealpercent lots")
        assert.truthy(client:printedContains("Commands:"))
        client.printed = {}
        client:slash("dealsilver")
        assert.truthy(client:printedContains("Commands:"))
    end)

    it("saved values out of range are put back in it", function()
        local client = NewClient({ savedDB = { dealPercent = 999, dealSilver = 1000 } }):login()
        assert.equal(150, client.ns.db.dealPercent)
        assert.equal(100, client.ns.db.dealSilver)
    end)

    it("the status says whether deals show, and how cheap one is", function()
        local client = NewClient():login():slash("")
        assert.truthy(client:printedContains("Cheap recipes on the AH on: up to 100% of the vendor price + 5 silver."))
        client:slash("deals off"):slash("")
        assert.truthy(client:printedContains("Cheap recipes on the AH off"))
    end)
end)

describe("the auction house's browse list", function()
    it("gives a deal's line a gold tint, and no other line", function()
        local client = NewClient({ itemDB = true }):login()
        client:openAuctionHouse({ { 900, 1000 }, { 900, 5000 }, { 901, 1 }, { 501, 1 }, { 900, 0 } })
        local tint = client:ahTint(1)
        assert.truthy(tint)
        assert.same({ 1, 0.82, 0, 0.25 }, tint.color)
        assert.is_nil(client:ahTint(2), "dearer than the vendor")
        assert.is_nil(client:ahTint(3), "no vendor price")
        assert.is_nil(client:ahTint(4), "not a recipe item")
        assert.is_nil(client:ahTint(5), "bids only, no buyout")
    end)

    it("a reused line loses the tint, and gets it back without a second texture", function()
        local client = NewClient({ itemDB = true }):login()
        client:openAuctionHouse({ { 900, 1000 } })
        local tint = client:ahTint(1)
        client:updateAuctionHouse({ { 901, 1 } })
        assert.is_nil(client:ahTint(1))
        client:updateAuctionHouse({ { 900, 1000 } })
        assert.equal(tint, client:ahTint(1))
        client:updateAuctionHouse({ {} })
        assert.is_nil(client:ahTint(1), "a line without results")
    end)

    it("is hooked once, however often the AH's addon reports loading", function()
        local client = NewClient({ itemDB = true }):login()
        client:openAuctionHouse({ { 900, 1000 } })
        client:fire("ADDON_LOADED", "Blizzard_AuctionHouseUI")
        client:updateAuctionHouse({ { 901, 1 } })
        assert.is_nil(client:ahTint(1))
    end)

    it("shows nothing with /rrvt deals off", function()
        local client = NewClient({ itemDB = true }):login():slash("deals off")
        assert.truthy(client:printedContains("No gold lines"))
        client:openAuctionHouse({ { 900, 1000 } })
        assert.is_nil(client:ahTint(1))
        client:slash("deals on")
        assert.truthy(client:printedContains("get a gold line"))
    end)
end)

describe("the tooltip line", function()
    it("a recipe item cheaper on the AH (Auctionator's last scan) says so", function()
        local client = NewClient({ itemDB = true, auctionator = { auction = { [900] = 1000 } } }):login()
        assert.truthy(HasLine(client:hover(900), "Cheaper on the AH: 10s (vendor 12s)"))
    end)

    it("ItemDB's auction price comes first: the source the player picked there", function()
        local opts = { itemDB = true, itemDBPrices = { [900] = 1100 }, auctionator = { auction = { [900] = 1000 } } }
        assert.truthy(HasLine(NewClient(opts):login():hover(900), "Cheaper on the AH: 11s (vendor 12s)"))
        opts.itemDBPrices = { [900] = 9000 }
        assert.falsy(HasLine(NewClient(opts):login():hover(900), "Cheaper on the AH"), "dearer there")
        opts.itemDBPrices = {}
        assert.truthy(HasLine(NewClient(opts):login():hover(900), "Cheaper on the AH: 10s"), "no price there")
    end)

    it("not when the AH is dearer, without a scan, or with /rrvt deals off", function()
        local dear = NewClient({ itemDB = true, auctionator = { auction = { [900] = 9000 } } }):login()
        assert.falsy(HasLine(dear:hover(900), "Cheaper on the AH"))
        assert.falsy(HasLine(NewClient({ itemDB = true }):login():hover(900), "Cheaper on the AH"))
        local off = NewClient({ itemDB = true, auctionator = { auction = { [900] = 1000 } } }):login()
        off:slash("deals off")
        assert.falsy(HasLine(off:hover(900), "Cheaper on the AH"))
    end)

    it("on Classic Era too, and on clients with the old tooltip hook", function()
        local opts = { itemDB = true, auctionator = { auction = { [900] = 1000 } } }
        opts.era = true
        assert.truthy(HasLine(NewClient(opts):login():hover(900), "Cheaper on the AH"))
        opts.era, opts.oldTooltips = nil, true
        assert.truthy(HasLine(NewClient(opts):login():hover(900), "Cheaper on the AH"))
    end)
end)

describe("the options panel's deal settings", function()
    it("are filled from the settings and write to them", function()
        local client = NewClient({ savedDB = { deals = false, dealPercent = 80, dealSilver = 2 } }):login()
        local ns = client.ns
        ns.OptionsPanel.OnRefresh()
        assert.equal(false, ns.DealsBox.checked)
        assert.equal(80, ns.DealPercentSlider.value)
        assert.equal("Cheap at up to 80% of the vendor price", ns.DealPercentSlider.Text.text)
        assert.equal("plus 2 silver", ns.DealSilverSlider.Text.text)
        ns.DealsBox:SetChecked(true)
        ns.DealsBox.scripts.OnClick()
        assert.equal(true, ns.db.deals)
        ns.DealPercentSlider:SetValue(95.2)
        assert.equal(95, ns.db.dealPercent)
        ns.DealSilverSlider:SetValue(12)
        assert.equal(12, ns.db.dealSilver)
    end)
end)
