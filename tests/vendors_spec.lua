-- Which recipes an item belongs to, and the vendors of a recipe with their distance.
-- The player stands in Elwynn Forest at 500, 400 (world yards); see tests/wow.lua for the maps.

---The names of a vendor list, joined.
local function names(vendors)
    local out = {}
    for _, vendor in ipairs(vendors) do
        out[#out + 1] = vendor.name
    end
    return table.concat(out, ",")
end

describe("an item's recipes", function()
    it("a reagent's recipes, by the skill they are learned at", function()
        local ns = NewClient():login().ns
        local recipes = ns.RecipesForItem(500)
        assert.equal("102,100,101,103", table.concat(recipes, ","))
        assert.equal(0, #ns.RecipesForItem(12345), "an item that is no reagent")
    end)

    it("recipes learned at the same skill go by name", function()
        local ns = NewClient():login().ns
        ns.Data.recipes[101].learnedAt = 50
        ns.Data.recipes[101].name = "Apple Fish"
        assert.equal("102,101,100,103", table.concat(ns.RecipesForItem(500), ","))
    end)

    it("a recipe item lists the recipe it teaches, unless switched off", function()
        local client = NewClient():login()
        assert.equal("100", table.concat(client.ns.RecipesForItem(900), ","))
        client:slash("recipes off")
        assert.equal(0, #client.ns.RecipesForItem(900))
    end)

    it("an item that is both a recipe item and a reagent lists the taught recipe first", function()
        local ns = NewClient():login().ns
        ns.Data.recipes[101].item = 501
        assert.equal("101,100", table.concat(ns.RecipesForItem(501), ","))
    end)
end)

describe("a recipe's vendors", function()
    it("vendors of your faction, nearest first, then by zone without a distance", function()
        local ns = NewClient():login().ns
        local vendors = ns.VendorsFor(100, ns.PlayerPoint(), false)
        assert.equal("Near Vendor,Far Vendor,Kalimdor Vendor,Unmapped", names(vendors))
        assert.equal(100, math.floor(vendors[1].distance + 0.5))
        assert.equal(2729, math.floor(vendors[2].distance + 0.5), "the nearer of its two spawn points")
        assert.equal("Hillsbrad Foothills", vendors[2].zone)
        assert.is_nil(vendors[3].distance, "another continent")
        assert.equal(true, vendors[3].limited)
        assert.is_nil(vendors[4].zone, "a map the client cannot place")
    end)

    it("a Horde character gets the Horde vendor and not the Alliance one", function()
        local ns = NewClient({ faction = "Horde" }):login().ns
        assert.equal(
            "Horde Vendor,Far Vendor,Kalimdor Vendor,Unmapped",
            names(ns.VendorsFor(100, ns.PlayerPoint(), false))
        )
    end)

    it("the other faction's vendors come after your own, when switched on", function()
        local client = NewClient():login()
        local ns = client.ns
        client:slash("faction always")
        local vendors = ns.VendorsFor(100, ns.PlayerPoint(), false)
        assert.equal("Near Vendor,Far Vendor,Kalimdor Vendor,Unmapped,Horde Vendor", names(vendors))
        assert.equal(true, vendors[5].otherFaction)
        client:slash("faction shift")
        assert.equal(4, #ns.VendorsFor(100, ns.PlayerPoint(), false))
        assert.equal(5, #ns.VendorsFor(100, ns.PlayerPoint(), true))
    end)

    it("an alt's faction brings its vendors in, with Shift by default", function()
        local client = NewClient({
            savedDB = {
                characters = {
                    ["Grunt-Camelot"] = Alt("Grunt", { faction = "Horde", professions = { [185] = { rank = 40 } } }),
                },
            },
        }):login()
        local ns = client.ns
        assert.equal(4, #ns.VendorsFor(100, ns.PlayerPoint(), false))
        assert.equal(
            "Near Vendor,Far Vendor,Kalimdor Vendor,Unmapped,Horde Vendor",
            names(ns.VendorsFor(100, ns.PlayerPoint(), true))
        )
    end)

    it("an alt without the profession brings no vendors in", function()
        local client = NewClient({
            savedDB = { characters = { ["Grunt-Camelot"] = Alt("Grunt", { faction = "Horde" }) } },
        }):login()
        assert.equal(4, #client.ns.VendorsFor(100, client.ns.PlayerPoint(), true))
    end)

    it("without a position (in an instance) every vendor sorts by zone", function()
        local client = NewClient():login()
        client.pos = nil
        local ns = client.ns
        assert.is_nil(ns.PlayerPoint())
        assert.equal(
            "Near Vendor,Far Vendor,Kalimdor Vendor,Unmapped",
            names(ns.VendorsFor(100, ns.PlayerPoint(), false))
        )
        client.pos = { 0.5, 0.5 }
        client.map = nil
        assert.is_nil(ns.PlayerPoint(), "no map")
        client.map = 9999
        assert.is_nil(ns.PlayerPoint(), "a map the client cannot place")
    end)

    it("a vendor summoned with an item goes last, saying whether the bags hold the item", function()
        local client = NewClient():login()
        local ns = client.ns
        table.insert(ns.Data.recipes[100].vendors, 1, { npc = 8 })
        local vendors = ns.VendorsFor(100, ns.PlayerPoint(), false)
        assert.equal("Summoned Bot", vendors[#vendors].name)
        assert.equal(990, vendors[#vendors].summonedBy)
        client.shift = true
        local lines = client:hover(501)
        assert.truthy(HasLine(lines, "  Summoned Bot | summoned with an item"))
        client.bags[990] = 1
        assert.truthy(HasLine(client:hover(501), "  Summoned Bot | summoned: you have one"))
        local bare = NewClient({ noItemAPI = true }):login()
        table.insert(bare.ns.Data.recipes[100].vendors, { npc = 8 })
        bare.shift = true
        assert.truthy(HasLine(bare:hover(501), "  Summoned Bot | summoned with an item"), "a client without C_Item")
    end)

    it("a summoned vendor is no route target and gets no map pin", function()
        local client = NewClient({ moveFast = true }):login()
        client.ns.Data.recipes[100].vendors = { { npc = 8 } }
        assert.is_nil(client.ns.TravelTime(100))
        client:hover(501)
        client:slash("pins")
        assert.falsy(client:printedContains("Summoned Bot"))
        assert.truthy(client:printedContains("  no vendor of your faction"))
    end)

    it("a vendor without spawn points has no zone", function()
        local ns = NewClient():login().ns
        local vendors = ns.VendorsFor(103, ns.PlayerPoint(), false)
        assert.equal("Nowhere", vendors[1].name)
        assert.is_nil(vendors[1].zone)
    end)

    it("spawn points and zone names are worked out once", function()
        local ns = NewClient():login().ns
        local worldCalls, infoCalls = 0, 0
        local world, info = C_Map.GetWorldPosFromMapPos, C_Map.GetMapInfo
        C_Map.GetWorldPosFromMapPos = function(...)
            worldCalls = worldCalls + 1
            return world(...)
        end
        C_Map.GetMapInfo = function(...)
            infoCalls = infoCalls + 1
            return info(...)
        end
        ns.VendorsFor(100, nil, false)
        local firstWorld, firstInfo = worldCalls, infoCalls
        ns.VendorsFor(100, nil, false)
        assert.equal(firstWorld, worldCalls)
        assert.equal(firstInfo, infoCalls)
    end)
end)
