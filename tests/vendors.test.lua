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

test("a reagent's recipes, by the skill they are learned at", function()
    local ns = NewClient():login().ns
    local recipes = ns.RecipesForItem(500)
    eq(table.concat(recipes, ","), "102,100,101,103")
    eq(#ns.RecipesForItem(12345), 0, "an item that is no reagent")
end)

test("recipes learned at the same skill go by name", function()
    local ns = NewClient():login().ns
    ns.Data.recipes[101].learnedAt = 50
    ns.Data.recipes[101].name = "Apple Fish"
    eq(table.concat(ns.RecipesForItem(500), ","), "102,101,100,103")
end)

test("a recipe item lists the recipe it teaches, unless switched off", function()
    local client = NewClient():login()
    eq(table.concat(client.ns.RecipesForItem(900), ","), "100")
    client:slash("recipes off")
    eq(#client.ns.RecipesForItem(900), 0)
end)

test("an item that is both a recipe item and a reagent lists the taught recipe first", function()
    local ns = NewClient():login().ns
    ns.Data.recipes[101].item = 501
    eq(table.concat(ns.RecipesForItem(501), ","), "101,100")
end)

test("vendors of your faction, nearest first, then by zone without a distance", function()
    local ns = NewClient():login().ns
    local vendors = ns.VendorsFor(100, ns.PlayerPoint(), false)
    eq(names(vendors), "Near Vendor,Far Vendor,Kalimdor Vendor,Unmapped")
    eq(math.floor(vendors[1].distance + 0.5), 100)
    eq(math.floor(vendors[2].distance + 0.5), 2729, "the nearer of its two spawn points")
    eq(vendors[2].zone, "Hillsbrad Foothills")
    eq(vendors[3].distance, nil, "another continent")
    eq(vendors[3].limited, true)
    eq(vendors[4].zone, nil, "a map the client cannot place")
end)

test("a Horde character gets the Horde vendor and not the Alliance one", function()
    local ns = NewClient({ faction = "Horde" }):login().ns
    eq(names(ns.VendorsFor(100, ns.PlayerPoint(), false)), "Horde Vendor,Far Vendor,Kalimdor Vendor,Unmapped")
end)

test("the other faction's vendors come after your own, when switched on", function()
    local client = NewClient():login()
    local ns = client.ns
    client:slash("faction always")
    local vendors = ns.VendorsFor(100, ns.PlayerPoint(), false)
    eq(names(vendors), "Near Vendor,Far Vendor,Kalimdor Vendor,Unmapped,Horde Vendor")
    eq(vendors[5].otherFaction, true)
    client:slash("faction shift")
    eq(#ns.VendorsFor(100, ns.PlayerPoint(), false), 4)
    eq(#ns.VendorsFor(100, ns.PlayerPoint(), true), 5)
end)

test("an alt's faction brings its vendors in, with Shift by default", function()
    local client = NewClient({
        savedDB = {
            characters = {
                ["Grunt-Camelot"] = Alt("Grunt", { faction = "Horde", professions = { [185] = { rank = 40 } } }),
            },
        },
    }):login()
    local ns = client.ns
    eq(#ns.VendorsFor(100, ns.PlayerPoint(), false), 4)
    eq(
        names(ns.VendorsFor(100, ns.PlayerPoint(), true)),
        "Near Vendor,Far Vendor,Kalimdor Vendor,Unmapped,Horde Vendor"
    )
end)

test("an alt without the profession brings no vendors in", function()
    local client = NewClient({
        savedDB = { characters = { ["Grunt-Camelot"] = Alt("Grunt", { faction = "Horde" }) } },
    }):login()
    eq(#client.ns.VendorsFor(100, client.ns.PlayerPoint(), true), 4)
end)

test("without a position (in an instance) every vendor sorts by zone", function()
    local client = NewClient():login()
    client.pos = nil
    local ns = client.ns
    eq(ns.PlayerPoint(), nil)
    eq(names(ns.VendorsFor(100, ns.PlayerPoint(), false)), "Near Vendor,Far Vendor,Kalimdor Vendor,Unmapped")
    client.pos = { 0.5, 0.5 }
    client.map = nil
    eq(ns.PlayerPoint(), nil, "no map")
    client.map = 9999
    eq(ns.PlayerPoint(), nil, "a map the client cannot place")
end)

test("a vendor summoned with an item goes last, saying whether the bags hold the item", function()
    local client = NewClient():login()
    local ns = client.ns
    table.insert(ns.Data.recipes[100].vendors, 1, { npc = 8 })
    local vendors = ns.VendorsFor(100, ns.PlayerPoint(), false)
    eq(vendors[#vendors].name, "Summoned Bot")
    eq(vendors[#vendors].summonedBy, 990)
    client.shift = true
    local lines = client:hover(501)
    ok(HasLine(lines, "  Summoned Bot | summoned with an item"))
    client.bags[990] = 1
    ok(HasLine(client:hover(501), "  Summoned Bot | summoned: you have one"))
    local bare = NewClient({ noItemAPI = true }):login()
    table.insert(bare.ns.Data.recipes[100].vendors, { npc = 8 })
    bare.shift = true
    ok(HasLine(bare:hover(501), "  Summoned Bot | summoned with an item"), "a client without C_Item")
end)

test("a summoned vendor is no route target and gets no map pin", function()
    local client = NewClient({ moveFast = true }):login()
    client.ns.Data.recipes[100].vendors = { { npc = 8 } }
    eq(client.ns.TravelTime(100), nil)
    client:hover(501)
    client:slash("pins")
    ok(not client:printedContains("Summoned Bot"))
    ok(client:printedContains("  no vendor of your faction"))
end)

test("a vendor without spawn points has no zone", function()
    local ns = NewClient():login().ns
    local vendors = ns.VendorsFor(103, ns.PlayerPoint(), false)
    eq(vendors[1].name, "Nowhere")
    eq(vendors[1].zone, nil)
end)

test("spawn points and zone names are worked out once", function()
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
    eq(worldCalls, firstWorld)
    eq(infoCalls, firstInfo)
end)
