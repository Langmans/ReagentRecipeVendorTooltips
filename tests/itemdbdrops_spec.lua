-- Where a recipe item without a vendor comes from on Classic Era: LibItemDB-1.0's creatures, chests
-- and bosses. The fakes are FakeProfessionDB (recipe 201 with item 951 has no vendor) and FakeItemDB
-- in tests/wow.lua.

describe("ItemDB's drops on Classic Era", function()
    ---@param places table[]? what GetItemPlaces answers for item 951
    ---@param sources table[]? what GetSources answers for it
    local function login(places, sources, opts)
        opts = opts or {}
        opts.era = not opts.forever
        opts.professionDB, opts.itemDB = true, true
        local client = NewClient(opts)
        local lib = LibStub.libs["LibItemDB-1.0"]
        client.asked = 0
        function lib:GetItemPlaces(itemID)
            client.asked = client.asked + 1
            return itemID == 951 and places or nil
        end
        function lib:GetSources(itemID)
            return itemID == 951 and sources or {}
        end
        return client:login()
    end

    local function spot(kind, name, chance, place)
        return { kind = kind, name = name, chance = chance, places = { place } }
    end

    local ELWYNN = { uiMapID = 1429, count = 2, points = { { x = 10, y = 20 }, { x = 30, y = 40 } } }

    it("lists creatures and chests, the likeliest first, with place and chance", function()
        local client = login({
            spot("drop", "Edwin", 12.5, { instance = "Deadmines", count = 1 }),
            spot("drop", "Bandit", 0.14, ELWYNN),
            spot("object", "Old Chest", 3, ELWYNN),
            spot("drop", "Wanderer", 0.06),
        })
        assert.same({
            "Item 951",
            "Where it comes from",
            "  Edwin | Deadmines, 12.5%",
            "  Old Chest | Elwynn Forest 10.0, 20.0, 3.0%",
            "  Bandit | Elwynn Forest 10.0, 20.0, 0.14%",
            "  Wanderer | 0.06%",
        }, client:hover(951))
    end)

    it("names each chest once, and leaves out vendors", function()
        local client = login({
            spot("object", "Solid Chest", 0.5, { instance = "Uldaman" }),
            spot("object", "Solid Chest", 0.5, ELWYNN),
            spot("vendor", "Brewer", nil, ELWYNN),
        })
        assert.same({ "Item 951", "Where it comes from", "  Solid Chest | Uldaman, 0.50%" }, client:hover(951))
    end)

    it("says so when many creatures drop it: the list is only its best chances", function()
        local client = login({ spot("drop", "Bandit", 0.14, ELWYNN) }, { { instance = "World Drop", source = "drop" } })
        assert.same({
            "Item 951",
            "Where it comes from",
            "  World drop, the best chances:",
            "  Bandit | Elwynn Forest 10.0, 20.0, 0.14%",
        }, client:hover(951))
    end)

    it("falls back to the bosses, with a chance when one is known", function()
        local client = login(nil, {
            { boss = "Baron", instance = "Stratholme" },
            { boss = "Knot's Cache", instance = "Dire Maul - North", rate = 13.14 },
            { instance = "Argent Dawn", source = "reputation" },
        })
        assert.same({
            "Item 951",
            "Where it comes from",
            "  Knot's Cache | Dire Maul - North, 13.1%",
            "  Baron | Stratholme",
        }, client:hover(951))
    end)

    it("adds nothing when ItemDB does not know, or is too old to say", function()
        assert.same({ "Item 951" }, login():hover(951))
        local client = NewClient({ era = true, professionDB = true, itemDB = true }):login()
        assert.same({ "Item 951" }, client:hover(951))
    end)

    it("asks ItemDB once per item", function()
        local client = login({ spot("drop", "Edwin", 12.5) })
        client:hover(951)
        client:hover(951)
        assert.equal(1, client.asked)
    end)

    it("is not used on WoW: Forever: these are Classic's drops", function()
        local client = login({ spot("drop", "Edwin", 12.5) }, nil, { forever = true })
        assert.same({ "Item 951" }, client:hover(951))
    end)
end)
