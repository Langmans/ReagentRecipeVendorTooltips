-- LibForeverProfessions-1.0 as an extra source next to LibProfessionDB-1.0: vendors for recipes that
-- have none yet, recipes only it knows, and where a recipe item without a vendor comes from. The
-- fake is FakeForeverProfessions in tests/wow.lua.

describe("LibForeverProfessions", function()
    local function login(opts)
        opts = opts or {}
        opts.foreverDB = true
        return NewClient(opts):login()
    end

    it("on its own: adds the recipes with a vendor it has a place for", function()
        local ns = login().ns
        assert.same({
            name = "Trainer Tonic",
            skill = 171,
            learnedAt = 5,
            item = 951,
            creates = 961,
            reagents = { 500, 510 },
            vendors = { { npc = 50 } },
        }, ns.Data.recipes[201])
        assert.same({ name = "Forever Brewer", spawns = { { 1429, 50, 25 } } }, ns.Data.npcs[50])
        assert.is_nil(ns.Data.npcs[51], "no place to send the player to")
    end)

    it("keeps the rest that has an item for the filters", function()
        local others = login().ns.Data.others
        assert.same({ skill = 171, learnedAt = 20, item = 953 }, others[203])
        assert.same({ skill = 171, learnedAt = 25, item = 954, sold = true }, others[204])
        assert.same({ skill = 185, learnedAt = 1, item = 952, sold = true }, others[199], "own Cooking data wins")
        assert.is_nil(others[205], "no recipe item")
        assert.is_nil(others[201], "a vendor we can point to sells it")
    end)

    it("next to ProfessionDB: fills what that has no vendor for, and leaves the rest alone", function()
        local ns = login({ professionDB = true, itemDB = true }).ns
        assert.same({ { npc = 30 } }, ns.Data.recipes[200].vendors, "ProfessionDB's vendors")
        assert.same({ { npc = 50 } }, ns.Data.recipes[201].vendors)
        assert.is_nil(ns.Data.others[201])
        assert.is_true(ns.Data.others[199].sold)
    end)

    it("says what a vendor asks for a reagent when nothing else does", function()
        local ns = login().ns
        assert.equal(7, ns.VendorPrice(520))
        assert.is_true(ns.VendorSold(520))
        assert.is_false(ns.VendorSold(500))
        assert.equal(5, login({ auctionator = { vendor = { [520] = 5 } } }).ns.VendorPrice(520), "Auctionator's first")
        assert.is_nil(NewClient():login().ns.VendorPrice(520))
    end)

    it("takes a vendor's faction and places from ItemDB when that knows it", function()
        local client = NewClient({ foreverDB = true, itemDB = true })
        LibStub.libs["LibItemDB-1.0"].GetNpcPlaces = function(_, npcID)
            if npcID == 50 then return { name = "Forever Brewer", side = "H", places = {} } end
        end
        local npc = client:login().ns.Data.npcs[50]
        assert.same({ name = "Forever Brewer", side = "Horde", spawns = { { 1429, 50, 25 } } }, npc)
    end)

    it("leaves out what ProfessionDB says never existed", function()
        local client = NewClient({ foreverDB = true, professionDB = true })
        LibStub.libs["LibProfessionDB-1.0"].IsHiddenRecipe = function(_, spellID)
            return spellID == 203 or spellID == 201
        end
        local ns = client:login().ns
        assert.is_nil(ns.Data.others[203])
        assert.is_nil(ns.Data.recipes[201])
    end)

    it("is not used on Classic Era: its vendors are WoW: Forever's", function()
        assert.is_nil(login({ era = true }).ns.Data.recipes[201])
    end)

    describe("the tooltip of a recipe item no vendor sells", function()
        it("says where it comes from, the likeliest first", function()
            assert.same({
                "Item 953",
                "Where it comes from",
                "  Edwin | Deadmines, 12.5%",
                "  Bandit | Elwynn Forest 10.0, 20.0, 0.80%",
                "  Old Chest",
                "  Quest: A Bitter Brew",
                "  40 different creatures",
                "  Shared by the bosses | Deadmines",
                "  Dropped by other enemies | Deadmines",
            }, login():hover(953))
        end)

        it("lists no more than the vendor limit", function()
            local client = login()
            client.ns.db.max = 2
            local lines = client:hover(953)
            assert.equal(4, #lines)
            assert.equal("  Bandit | Elwynn Forest 10.0, 20.0, 0.80%", lines[4])
        end)

        it("names a vendor without a place", function()
            assert.same({ "Item 954", "Where it comes from", "  Lost Brewer | location unknown" }, login():hover(954))
        end)

        it("adds nothing when nobody knows, for other items, or with recipe tooltips off", function()
            local client = login()
            assert.same({ "Item 956" }, client:hover(956))
            assert.same({ "Item 777" }, client:hover(777))
            assert.falsy(HasLine(client:hover(951), "Where it comes from"), "it has vendors")
            client.ns.db.recipeItems = false
            assert.same({ "Item 953" }, client:hover(953))
        end)

        it("asks the library once per item", function()
            local client = login()
            local lib = LibStub.libs["LibForeverProfessions-1.0"]
            client:hover(953)
            local asked = lib.asked
            client:hover(953)
            assert.equal(asked, lib.asked)
        end)
    end)
end)
