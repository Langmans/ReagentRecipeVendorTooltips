-- Getting to a vendor, through LibGoThere-1.0 (Libs\): the travel time and routes from the route
-- addon the player has (MoveFast here), and the map pin links. The fake MoveFast in tests/wow.lua:
-- 7 yards a second plus 30 seconds. Near Vendor is 100 yards away (44 s, "~1 min"), Far Vendor
-- 2729 (420 s, "~7 min").

describe("travel times", function()
    it("without a route addon the recipe line has no travel time", function()
        local client = NewClient():login()
        assert.equal(false, client.ns.HasTravelTimes())
        assert.equal("Fish Stew (50)", client:hover(501)[3])
        assert.is_nil(client.ns.TravelTime(100))
    end)

    it("with MoveFast the recipe line ends in the time to the fastest vendor", function()
        local client = NewClient({ moveFast = true }):login()
        assert.equal("Fish Stew (50) | ~1 min", client:hover(501)[3])
        client.ns.Data.recipes[100].vendors = { { npc = 2 } }
        client.ns.ClearTravelCache()
        assert.equal("Fish Stew (50) | ~7 min", client:hover(501)[3])
        assert.is_nil(client.mfStarted[1], "a tooltip plans, it does not start a route")
    end)

    it("a recipe this character knows gets no travel time, and MoveFast is not asked", function()
        local client = NewClient({ moveFast = true })
        client.spellbook[100] = true
        client:login()
        client:slash("known always")
        assert.equal("Fish Stew (50), known", client:hover(501)[3])
        assert.equal(0, client.mfPlans)
        client:slash("knowntime on")
        assert.equal("Fish Stew (50), known | ~1 min", client:hover(501)[3], "unless the checkbox asks for it")
    end)

    it("a recipe without a vendor MoveFast can reach shows no time", function()
        local client = NewClient({ moveFast = true }):login()
        assert.is_nil(client.ns.TravelTime(102), "its only vendor is Horde")
        assert.is_nil(client.ns.TravelTime(103), "a vendor without spawn points")
        client.ns.Data.recipes[101].vendors = { { npc = 3 } }
        assert.is_nil(client.ns.TravelTime(101), "only on another continent: MoveFast has no route")
        client.mfFail = true
        client.ns.ClearTravelCache()
        assert.is_nil(client.ns.TravelTime(100), "MoveFast erroring")
        assert.truthy(client.errors[1]:find("MoveFast broke", 1, true), "the error goes to the error handler")
        client.mfFail = false
        client.pos = nil
        client.ns.ClearTravelCache()
        assert.is_nil(client.ns.TravelTime(100), "no position: no time")
    end)

    it("are kept per recipe for a minute in the same zone", function()
        local client = NewClient({ moveFast = true }):login()
        client:hover(501)
        client:hover(501)
        assert.equal(1, client.mfPlans)
        client.time = client.time + 59
        client:hover(501)
        assert.equal(1, client.mfPlans, "still fresh")
        client.time = client.time + 2
        client:hover(501)
        assert.equal(2, client.mfPlans, "a minute old")
        client.map = 1424
        client:hover(501)
        assert.equal(3, client.mfPlans, "another zone")
        client:slash("faction always")
        client:hover(501)
        assert.equal(4, client.mfPlans, "a setting changed")
        client.ns.MatrixButtons.travelTime.always.scripts.OnClick()
        client:hover(501)
        assert.equal(5, client.mfPlans, "a click in the matrix")
    end)

    it("follow their matrix row", function()
        local client = NewClient({ moveFast = true }):login()
        client.ns.Data.recipes[100].vendors = { { npc = 1 } }
        client:slash("time shift")
        local lines = client:hover(501)
        assert.equal("Fish Stew (50)", lines[3])
        assert.equal("Hold Shift for more", lines[#lines])
        client.shift = true
        assert.equal("Fish Stew (50) | ~1 min", client:hover(501)[3])
        client:slash("time off")
        assert.equal("Fish Stew (50)", client:hover(501)[3])
    end)

    it("need a route addon ready to plan", function()
        local client = NewClient({ moveFast = true }):login()
        assert.equal(true, client.ns.HasTravelTimes())
        MoveFast.Router.nodes = nil
        assert.equal(false, client.ns.HasTravelTimes(), "MoveFast not initialised yet")
        assert.equal("Fish Stew (50)", client:hover(501)[3])
    end)
end)

describe("/rrvt route", function()
    it("starts a MoveFast route to the fastest vendor of the last reagent hovered", function()
        local client = NewClient({ moveFast = true }):login()
        client:slash("route")
        assert.truthy(client:printedContains("Hover over a reagent first"))
        client:hover(501)
        client:slash("route")
        assert.equal(1, client.mfScans, "known flight paths read first")
        assert.equal(1, #client.mfStarted)
        assert.equal("Near Vendor", client.mfStarted[1].dest.name)
        MoveFast.Recorder = nil
        ReagentRecipeVendorTooltips_Route()
        assert.equal(2, #client.mfStarted, "the key binding; without a recorder too")
        assert.equal(
            "Route to a recipe vendor of the reagent under the mouse",
            BINDING_NAME_REAGENTRECIPEVENDORTOOLTIPS_ROUTE
        )
    end)

    it("skips recipes this character knows, and says so when it knows them all", function()
        local client = NewClient({ moveFast = true })
        client.spellbook[100] = true
        client:login()
        client.ns.Data.recipes[101].reagents = { 501 }
        client:hover(501)
        client:slash("route")
        assert.equal(1, #client.mfStarted)
        assert.equal("Near Vendor", client.mfStarted[1].dest.name, "Fried Fish's vendor, not Fish Stew's")
        client.spellbook[101] = true
        client:fire("NEW_RECIPE_LEARNED", 101)
        client:slash("route")
        assert.equal(1, #client.mfStarted, "no new route")
        assert.truthy(
            client:printedContains("This character already knows every recipe of that item that vendors sell.")
        )
        client.ns.Route(12345)
        assert.truthy(client:printedContains("That item has no recipe vendor to go to."))
    end)

    it("when MoveFast has no route, or fails to start one, LibGoThere's next way takes over", function()
        local client = NewClient({ moveFast = true }):login()
        client:hover(501)
        client.pos = nil
        client:slash("route")
        assert.equal(0, #client.mfStarted)
        -- No TomTom and no waypoint API in the simulated client, as on Classic Era: the spot as text.
        assert.truthy(client:printedContains("ReagentRecipeVendorTooltips: Near Vendor, "))
        assert.falsy(client:printedContains("|Hworldmap:1429:"), "no link the client cannot open")
        client.pos = { 0.5, 0.4 }
        client.mfStartFails = true
        client.printed = {}
        client:slash("route")
        assert.truthy(client:printedContains("ReagentRecipeVendorTooltips: Near Vendor"), "MoveFast erroring")
        assert.truthy(client.errors[1]:find("tracker broke", 1, true))
    end)

    it("goes through any route addon LibGoThere knows, such as PathLab", function()
        finally(function()
            _G.PathlabAPI = nil
        end)
        local goals = {}
        local client = NewClient():login()
        _G.PathlabAPI = {
            version = 3,
            SetGoal = function(map, _, _, title)
                goals[#goals + 1] = { map, title }
                return true, #goals
            end,
        }
        client:hover(501)
        client:slash("route")
        assert.same({ { 1429, "Near Vendor" } }, goals)
        assert.falsy(client:printedContains("|Hworldmap:"), "no map pin links next to a route")
    end)

    it("goes by the player's choice, the game's own map pin and links in chat included", function()
        local client = NewClient({ moveFast = true }):login()
        local taken = {}
        local function Take(id)
            LibStub("LibGoThere-1.0"):RegisterProvider({
                id = id,
                order = 60,
                Usable = function()
                    return true
                end,
                Navigate = function()
                    taken[#taken + 1] = id
                    return true
                end,
            })
        end
        Take("tomtom")
        Take("waypoint")
        client:hover(501)
        client.ns.db.route = "tomtom"
        client:slash("route")
        client.ns.db.route = "waypoint"
        client:slash("route")
        assert.same({ "tomtom", "waypoint" }, taken)
        assert.equal(0, #client.mfStarted)
        client.printed = {}
        client.ns.db.route = "pinlink"
        client:slash("route")
        assert.equal(0, #client.mfStarted)
        assert.truthy(client:printedContains("|Hworldmap:1429:"), "the map pin links, a few vendors per recipe")
    end)
end)

describe("map pins", function()
    it("leave out known recipes, and only the recipe line carries the addon's name", function()
        local client = NewClient()
        client.spellbook[100] = true
        client:login()
        client:hover(500)
        client:slash("pins")
        assert.falsy(client:printedContains("Fish Stew"))
        assert.truthy(
            client:printedContains(
                "|cffffd200Reagent Recipe Vendor Tooltips:|r |cffffffff|Hitem:901|h[Fried Fish]|h|r (100)"
            )
        )
        assert.truthy(client:printedContains("  Near Vendor: "))
        for _, line in ipairs(client.printed) do
            if line:find("Near Vendor", 1, true) then assert.equal("  Near Vendor", line:sub(1, 13)) end
        end
    end)

    it("(and /rrvt route without MoveFast) print the nearest vendors as map pin links", function()
        local client = NewClient():login()
        client:hover(500)
        client:slash("route")
        assert.truthy(client:printedContains("[Old Recipe]|h|r (10)"))
        assert.truthy(client:printedContains("  no vendor of your faction"))
        assert.truthy(
            client:printedContains(
                "  Near Vendor: |cffffff00|Hworldmap:1429:5000:5000|h[Map Pin Location]|h|r Elwynn Forest 50.0, 50.0, 100 yd"
            )
        )
        assert.truthy(client:printedContains("  Far Vendor: |cffffff00|Hworldmap:1424:1000:1000|h"))
        assert.truthy(client:printedContains("  Kalimdor Vendor: "))
        assert.falsy(client:printedContains("Unmapped"), "three vendors per recipe")
        assert.truthy(client:printedContains("[Fourth Dish]|h|r (150)"))
        local withMoveFast = NewClient({ moveFast = true, mapPinText = "Map Pin" }):login()
        withMoveFast:hover(501)
        withMoveFast:slash("pins")
        assert.equal(0, #withMoveFast.mfStarted)
        assert.truthy(withMoveFast:printedContains("|h[Map Pin]|h"), "the client's own link text")
    end)

    it("list at most max recipes", function()
        local client = NewClient():login()
        client:slash("max 1")
        client:hover(500)
        client.printed = {}
        client:slash("pins")
        assert.truthy(client:printedContains("[Old Recipe]|h|r (10)"))
        assert.falsy(client:printedContains("Fish Stew"))
    end)
end)

describe("recipe item links", function()
    it("a tooltip asks for the recipe items of its reagent that are not loaded, once each", function()
        local client = NewClient():login()
        client.items[901] = "Recipe: Fried Fish"
        client:hover(500)
        assert.equal("902,900,903", table.concat(client.itemRequests, ","), "all four recipes but the loaded one")
        client:hover(500)
        assert.equal(3, #client.itemRequests, "not again")
        NewClient({ oldItemAPI = true }):login():hover(500)
    end)

    it("the client's own link once loaded, else one made here", function()
        local client = NewClient():login()
        local ns = client.ns
        assert.equal(
            "|cffffffff|Hitem:900|h[Fish Stew]|h|r",
            ns.RecipeLink(100),
            "not loaded: white, the recipe's name"
        )
        assert.equal(900, client.itemRequests[1], "and the item is asked for")
        ns.RecipeLink(100)
        assert.equal(1, #client.itemRequests, "once")
        client.items[900] = "Recipe: Fish Stew"
        assert.equal(
            "|cff1eff00|Hitem:900::::::::60:::::|h[Recipe: Fish Stew]|h|r",
            ns.RecipeLink(100),
            "the client's own"
        )
        assert.equal("|cffffffff|Hitem:903|h[Fourth Dish]|h|r", ns.RecipeLink(103), "no spell name: the data's")
        local old = NewClient({ oldItemAPI = true }):login()
        old.items[901] = "Recipe: Fried Fish"
        assert.equal(
            "|cff1eff00|Hitem:901::::::::60:::::|h[Recipe: Fried Fish]|h|r",
            old.ns.RecipeLink(101),
            "the global GetItemInfo"
        )
        assert.equal("|cffffffff|Hitem:900|h[Fish Stew]|h|r", old.ns.RecipeLink(100), "nothing to ask the item with")
        assert.equal(
            "|cffffffff|Hitem:900|h[Fish Stew]|h|r",
            NewClient({ noItemAPI = true }):login().ns.RecipeLink(100)
        )
    end)
end)
