-- What crafting an item costs and what selling it on the AH leaves (Craft.lua), in the tooltip of
-- the item and of the recipe that teaches it. The recipes are the fakes' in tests/wow.lua:
-- ProfessionDB's Fiery Tonic (recipe item 950, makes 960) takes 2 x 500 and 1 x 510;
-- LibForeverProfessions' Trainer Tonic (951, makes 5 x 961) takes 1 x 510 and 3 x 500.

describe("the craft cost in the tooltip", function()
    ---A logged in character with ProfessionDB and prices for the reagents, in copper: 500 on the AH
    ---10c, 510 at a vendor 30c and on the AH 90c.
    local function login(auction, opts)
        opts = opts or {}
        if opts.professionDB == nil then opts.professionDB = true end
        opts.auctionator = { auction = { [500] = 10, [510] = 90 }, vendor = { [510] = 30 } }
        for itemID, price in pairs(auction or {}) do
            opts.auctionator.auction[itemID] = price or nil
        end
        return NewClient(opts):login()
    end

    it("adds up the reagents, each where it is cheapest, on the item and on its recipe", function()
        local client = login()
        assert.truthy(Contains(client:hover(960), "Reagents to craft it | 50c"))
        assert.truthy(Contains(client:hover(950), "Reagents to craft it | 50c"))
        assert.falsy(HasLine(client:hover(960), "Sell"), "no AH price: soulbound, or never seen there")
    end)

    it("says what selling it leaves after the AH's cut, or loses", function()
        local lines = login({ [960] = 100 }):hover(960)
        assert.truthy(Contains(lines, "Sell it on the AH | 1s"))
        assert.truthy(Contains(lines, "Profit after the 5% cut | +45c"))
        lines = login({ [960] = 40 }):hover(960)
        assert.truthy(Contains(lines, "Loss after the 5% cut | -12c"))
    end)

    it("lists the reagents with Shift, and says that Shift does", function()
        local client = login()
        local lines = client:hover(960)
        assert.falsy(HasLine(lines, "2 x "))
        assert.truthy(Contains(lines, "Hold Shift for more"))
        client.shift = true
        lines = client:hover(960)
        assert.truthy(HasLine(lines, "2 x "))
        assert.truthy(HasLine(lines, "| 20c"))
        assert.truthy(HasLine(lines, "1 x "))
        assert.falsy(Contains(lines, "Hold Shift for more"))
    end)

    it("grows when Shift is pressed with the tooltip up", function()
        local client = login()
        client:hover(960)
        client:setShift(true)
        assert.truthy(HasLine(GameTooltip:texts(), "2 x "))
    end)

    it("says when a reagent has no price, and then nothing about a profit", function()
        local client = login({ [500] = false, [960] = 100 })
        local lines = client:hover(960)
        assert.truthy(Contains(lines, "Reagents to craft it | 30c"))
        assert.truthy(Contains(lines, "  without a price for 1 of them"))
        assert.falsy(HasLine(lines, "Sell"))
        client.shift = true
        assert.truthy(HasLine(client:hover(960), "| no price"))
    end)

    it("shows nothing without any price, or on an item nobody crafts", function()
        local client = NewClient({ professionDB = true }):login()
        assert.falsy(HasLine(client:hover(960), "Reagents"))
        assert.falsy(HasLine(login():hover(500), "Reagents"))
        assert.falsy(HasLine(NewClient({}):login():hover(960), "Reagents"), "no library")
    end)

    it("counts every item of a craft that makes several", function()
        local lines = login({ [961] = 20 }, { professionDB = false, foreverDB = true }):hover(961)
        assert.truthy(Contains(lines, "Reagents to craft 5 | 60c"))
        assert.truthy(Contains(lines, "Sell 5 on the AH | 1s"))
        assert.truthy(Contains(lines, "Profit after the 5% cut | +35c"))
    end)

    it("prefers LibForeverProfessions' recipe, and the cheapest one of several per item", function()
        local lines = login({}, { foreverDB = true }):hover(961)
        assert.truthy(Contains(lines, "Reagents to craft 5 | 60c"), "not ProfessionDB's 1 x 500")
        local client = login({ [500] = 10 }, { foreverDB = true })
        LibStub.libs["LibForeverProfessions-1.0"]:GetProfessions()[1].recipes[7] =
            { spell = 299, name = "Bulk Tonic", skill = 1, item = 961, reagents = { 500, 4 } }
        assert.truthy(Contains(client:hover(961), "Reagents to craft 5 | 60c"), "12c each beats 40c")
    end)

    it("prefers a recipe with every price known over one that only looks cheap", function()
        local client = login({}, { foreverDB = true })
        table.insert(
            LibStub.libs["LibForeverProfessions-1.0"]:GetProfessions()[1].recipes,
            1,
            { spell = 299, name = "Odd Tonic", skill = 1, item = 961, made = 10, reagents = { 500, 1, 777, 1 } }
        )
        assert.truthy(Contains(client:hover(961), "Reagents to craft 5 | 60c"))
    end)

    it("leaves out recipes that were never in the game", function()
        local client = login()
        LibStub.libs["LibProfessionDB-1.0"].IsHiddenRecipe = function()
            return true
        end
        assert.falsy(HasLine(client:hover(960), "Reagents"))
    end)

    it("always, with Shift or never, by /recipe craft", function()
        local client = login():slash("craft shift")
        local lines = client:hover(960)
        assert.falsy(HasLine(lines, "Reagents"))
        assert.truthy(Contains(lines, "Hold Shift for more"))
        client.shift = true
        assert.truthy(HasLine(client:hover(960), "Reagents"))
        client:slash("craft off")
        assert.falsy(HasLine(client:hover(960), "Reagents"))
        client.shift = false
        assert.falsy(Contains(client:hover(960), "Hold Shift for more"))
    end)

    it("names a reagent the client has not loaded once it has", function()
        local client = login({}, { oldTooltips = true })
        client.shift = true
        assert.truthy(HasLine(client:hover(960), "2 x "))
    end)

    it("knows on Classic Era how many a craft makes", function()
        local ns = NewClient({ era = true, professionDB = true }):login().ns
        assert.equal(200, ns.Data.made[3920])
        assert.is_nil(ns.Data.made[2963])
    end)
end)
