-- Getting to a vendor: MoveFast's travel time and routes, and the map pin links.
-- The fake MoveFast in tests/wow.lua: 7 yards a second plus 30 seconds. Near Vendor is 100 yards
-- away (44 s, "~1 min"), Far Vendor 2729 (420 s, "~7 min").

test("without MoveFast the recipe line has no travel time", function()
    local client = NewClient():login()
    eq(client.ns.MoveFast(), nil)
    eq(client:hover(501)[3], "Fish Stew (50)")
    eq(client.ns.TravelTime(100), nil)
end)

test("with MoveFast the recipe line ends in the time to the fastest vendor", function()
    local client = NewClient({ moveFast = true }):login()
    eq(client:hover(501)[3], "Fish Stew (50) | ~1 min")
    client.ns.Data.recipes[100].vendors = { { npc = 2 } }
    client.ns.ClearTravelCache()
    eq(client:hover(501)[3], "Fish Stew (50) | ~7 min")
    eq(client.mfStarted[1], nil, "a tooltip plans, it does not start a route")
end)

test("a recipe this character knows gets no travel time, and MoveFast is not asked", function()
    local client = NewClient({ moveFast = true })
    client.spellbook[100] = true
    client:login()
    client:slash("known always")
    eq(client:hover(501)[3], "Fish Stew (50), known")
    eq(client.mfPlans, 0)
    client:slash("knowntime on")
    eq(client:hover(501)[3], "Fish Stew (50), known | ~1 min", "unless the checkbox asks for it")
end)

test("a recipe without a vendor MoveFast can reach shows no time", function()
    local client = NewClient({ moveFast = true }):login()
    eq(client.ns.TravelTime(102), nil, "its only vendor is Horde")
    eq(client.ns.TravelTime(103), nil, "a vendor without spawn points")
    client.ns.Data.recipes[101].vendors = { { npc = 3 } }
    eq(client.ns.TravelTime(101), nil, "only on another continent: MoveFast has no route")
    client.mfFail = true
    client.ns.ClearTravelCache()
    eq(client.ns.TravelTime(100), nil, "MoveFast erroring")
end)

test("travel times are kept per recipe for a minute in the same zone", function()
    local client = NewClient({ moveFast = true }):login()
    client:hover(501)
    client:hover(501)
    eq(client.mfPlans, 1)
    client.time = client.time + 59
    client:hover(501)
    eq(client.mfPlans, 1, "still fresh")
    client.time = client.time + 2
    client:hover(501)
    eq(client.mfPlans, 2, "a minute old")
    client.map = 1424
    client:hover(501)
    eq(client.mfPlans, 3, "another zone")
    client:slash("faction always")
    client:hover(501)
    eq(client.mfPlans, 4, "a setting changed")
    client.ns.MatrixButtons.travelTime.always.scripts.OnClick()
    client:hover(501)
    eq(client.mfPlans, 5, "a click in the matrix")
end)

test("the travel time follows its matrix row", function()
    local client = NewClient({ moveFast = true }):login()
    client.ns.Data.recipes[100].vendors = { { npc = 1 } }
    client:slash("time shift")
    local lines = client:hover(501)
    eq(lines[3], "Fish Stew (50)")
    eq(lines[#lines], "Hold Shift for more")
    client.shift = true
    eq(client:hover(501)[3], "Fish Stew (50) | ~1 min")
    client:slash("time off")
    eq(client:hover(501)[3], "Fish Stew (50)")
end)

test("MoveFast is only used when every part this addon calls is there", function()
    local client = NewClient({ moveFast = true }):login()
    local ns = client.ns
    ok(ns.MoveFast())
    MoveFast.Router.nodes = nil
    eq(ns.MoveFast(), nil, "not initialised yet")
    MoveFast.Router.nodes = {}
    MoveFast.Tracker.Start = nil
    eq(ns.MoveFast(), nil, "no Tracker:Start")
    MoveFast.Tracker = nil
    eq(ns.MoveFast(), nil, "no Tracker")
    MoveFast.Tracker = { Start = function() end }
    MoveFast.Map = { Point = 5 }
    eq(ns.MoveFast(), nil, "no Map:Point")
    MoveFast.Map = nil
    eq(ns.MoveFast(), nil, "no Map")
    MoveFast.Map = { Point = function() end }
    MoveFast.Router = { nodes = {} }
    eq(ns.MoveFast(), nil, "no Router:Route")
    MoveFast.Router = nil
    eq(ns.MoveFast(), nil, "no Router")
    MoveFast = "MoveFast"
    eq(ns.MoveFast(), nil, "not a table")
end)

test("/rrvt route starts a MoveFast route to the fastest vendor of the last reagent hovered", function()
    local client = NewClient({ moveFast = true }):login()
    client:slash("route")
    ok(client:printedContains("Hover over a reagent first"))
    client:hover(501)
    client:slash("route")
    eq(client.mfScans, 1, "known flight paths read first")
    eq(#client.mfStarted, 1)
    eq(client.mfStarted[1].dest.name, "Near Vendor")
    MoveFast.Recorder = nil
    ReagentRecipeVendorTooltips_Route()
    eq(#client.mfStarted, 2, "the key binding; without a recorder too")
    eq(BINDING_NAME_REAGENTRECIPEVENDORTOOLTIPS_ROUTE, "Route to a recipe vendor of the reagent under the mouse")
end)

test("/rrvt route skips recipes this character knows, and says so when it knows them all", function()
    local client = NewClient({ moveFast = true })
    client.spellbook[100] = true
    client:login()
    client.ns.Data.recipes[101].reagents = { 501 }
    client:hover(501)
    client:slash("route")
    eq(#client.mfStarted, 1)
    eq(client.mfStarted[1].dest.name, "Near Vendor", "Fried Fish's vendor, not Fish Stew's")
    client.spellbook[101] = true
    client:fire("NEW_RECIPE_LEARNED", 101)
    client:slash("route")
    eq(#client.mfStarted, 1, "no new route")
    ok(client:printedContains("This character already knows every recipe of that item that vendors sell."))
    client.ns.Route(12345)
    ok(client:printedContains("That item has no recipe vendor to go to."))
end)

test("map pins leave out known recipes, and only the recipe line carries the addon's name", function()
    local client = NewClient()
    client.spellbook[100] = true
    client:login()
    client:hover(500)
    client:slash("pins")
    ok(not client:printedContains("Fish Stew"))
    ok(
        client:printedContains(
            "|cffffd200Reagent Recipe Vendor Tooltips:|r |cffffffff|Hitem:901|h[Fried Fish]|h|r (100)"
        )
    )
    ok(client:printedContains("  Near Vendor: "))
    for _, line in ipairs(client.printed) do
        if line:find("Near Vendor", 1, true) then startsWith(line, "  Near Vendor") end
    end
end)

test("when MoveFast has no route, or fails to start one, the map pins come instead", function()
    local client = NewClient({ moveFast = true }):login()
    client:hover(501)
    client.pos = nil
    client:slash("route")
    ok(client:printedContains("MoveFast found no route (Can't read your position here.)"))
    ok(client:printedContains("[Map Pin Location]"))
    client.pos = { 0.5, 0.4 }
    client.mfStartFails = true
    client.printed = {}
    client:slash("route")
    ok(client:printedContains("MoveFast found no route (?)"))
end)

test("/rrvt pins (and /rrvt route without MoveFast) prints the nearest vendors as map pin links", function()
    local client = NewClient():login()
    client:hover(500)
    client:slash("route")
    ok(client:printedContains("[Old Recipe]|h|r (10)"))
    ok(client:printedContains("  no vendor of your faction"))
    ok(
        client:printedContains(
            "  Near Vendor: |cffffff00|Hworldmap:1429:5000:5000|h[Map Pin Location]|h|r Elwynn Forest 50.0, 50.0, 100 yd"
        )
    )
    ok(client:printedContains("  Far Vendor: |cffffff00|Hworldmap:1424:1000:1000|h"))
    ok(client:printedContains("  Kalimdor Vendor: "))
    ok(not client:printedContains("Unmapped"), "three vendors per recipe")
    ok(client:printedContains("[Fourth Dish]|h|r (150)"))
    local withMoveFast = NewClient({ moveFast = true, mapPinText = "Map Pin" }):login()
    withMoveFast:hover(501)
    withMoveFast:slash("pins")
    eq(#withMoveFast.mfStarted, 0)
    ok(withMoveFast:printedContains("|h[Map Pin]|h"), "the client's own link text")
end)

test("map pins list at most max recipes", function()
    local client = NewClient():login()
    client:slash("max 1")
    client:hover(500)
    client.printed = {}
    client:slash("pins")
    ok(client:printedContains("[Old Recipe]|h|r (10)"))
    ok(not client:printedContains("Fish Stew"))
end)

test("a tooltip asks for the recipe items of its reagent that are not loaded, once each", function()
    local client = NewClient():login()
    client.items[901] = "Recipe: Fried Fish"
    client:hover(500)
    eq(table.concat(client.itemRequests, ","), "902,900,903", "all four recipes but the loaded one")
    client:hover(500)
    eq(#client.itemRequests, 3, "not again")
    NewClient({ oldItemAPI = true }):login():hover(500)
end)

test("a recipe's line links its recipe item: the client's own link once loaded, else one made here", function()
    local client = NewClient():login()
    local ns = client.ns
    eq(ns.RecipeLink(100), "|cffffffff|Hitem:900|h[Fish Stew]|h|r", "not loaded: white, the recipe's name")
    eq(client.itemRequests[1], 900, "and the item is asked for")
    ns.RecipeLink(100)
    eq(#client.itemRequests, 1, "once")
    client.items[900] = "Recipe: Fish Stew"
    eq(ns.RecipeLink(100), "|cff1eff00|Hitem:900::::::::60:::::|h[Recipe: Fish Stew]|h|r", "the client's own")
    eq(ns.RecipeLink(103), "|cffffffff|Hitem:903|h[Fourth Dish]|h|r", "no spell name: the data's")
    local old = NewClient({ oldItemAPI = true }):login()
    old.items[901] = "Recipe: Fried Fish"
    eq(
        old.ns.RecipeLink(101),
        "|cff1eff00|Hitem:901::::::::60:::::|h[Recipe: Fried Fish]|h|r",
        "the global GetItemInfo"
    )
    eq(old.ns.RecipeLink(100), "|cffffffff|Hitem:900|h[Fish Stew]|h|r", "nothing to ask the item with")
    eq(NewClient({ noItemAPI = true }):login().ns.RecipeLink(100), "|cffffffff|Hitem:900|h[Fish Stew]|h|r")
end)
