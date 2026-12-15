-- /rrvt and its subcommands.

describe("/rrvt", function()
    it("alone, or anything it does not know, shows the settings and the commands, a line each", function()
        local client = NewClient():login()
        client:slash("")
        local lines = client.printed
        assert.equal(
            "|cffffd200Reagent Recipe Vendor Tooltips:|r With Shift up to 10 vendors per recipe; on recipe tooltips on; "
                .. "travel time on known recipes off.",
            lines[1]
        )
        assert.equal("  Cheap recipes on the AH on: up to 100% of the vendor price + 5 silver.", lines[2])
        assert.equal("  Recipes this character knows: With Shift", lines[3])
        assert.equal("  Recipes only another character knows: Always", lines[4])
        assert.truthy(Contains(lines, "Commands:"))
        assert.truthy(Contains(lines, "  /rrvt forget <name>"))
        -- A "|" meant as text is doubled: chat reads "|t", "|a" and the like as escape sequences.
        assert.truthy(Contains(lines, "  /rrvt recipes on||off"))
        assert.truthy(
            Contains(
                lines,
                "  /rrvt known||altknown||knownby||canlearn||time||altfaction||faction||vendorsold always||shift||off"
            )
        )
        local count = #lines
        client:slash("dance")
        assert.equal(2 * count, #client.printed)
        SlashCmdList.REAGENTRECIPEVENDORTOOLTIPS(nil)
        assert.equal(3 * count, #client.printed)
    end)

    it("answers to /rrvt, /recipevendors and /recipe", function()
        NewClient():login()
        assert.same({ "/rrvt", "/recipevendors", "/recipe" }, {
            SLASH_REAGENTRECIPEVENDORTOOLTIPS1,
            SLASH_REAGENTRECIPEVENDORTOOLTIPS2,
            SLASH_REAGENTRECIPEVENDORTOOLTIPS3,
        })
    end)

    it("every visibility setting has a command taking always, shift or off", function()
        local client = NewClient():login()
        local commands = {
            known = "knownSelf",
            altknown = "knownAlt",
            knownby = "knownBy",
            canlearn = "canLearn",
            altfaction = "altFaction",
            faction = "otherFaction",
            vendorsold = "vendorSold",
        }
        for command, key in pairs(commands) do
            client:slash(command .. " OFF")
            assert.equal("off", client.ns.db[key], command)
        end
        assert.truthy(client:printedContains("Who knows it: Never."))
        client:slash("knownby sometimes")
        assert.equal("off", client.ns.db.knownBy, "an unknown word changes nothing")
        assert.truthy(client:printedContains("Commands:"))
    end)

    it("recipes on|off", function()
        local client = NewClient():login()
        client:slash("recipes off")
        assert.equal(false, client.ns.db.recipeItems)
        assert.truthy(client:printedContains("Only reagents list recipe vendors."))
        client:slash("recipes on")
        assert.equal(true, client.ns.db.recipeItems)
        assert.truthy(client:printedContains("A recipe's own tooltip lists its vendors too."))
        client:slash("recipes maybe")
        assert.equal(true, client.ns.db.recipeItems)
    end)

    it("knowntime on|off", function()
        local client = NewClient():login()
        client:slash("knowntime on")
        assert.equal(true, client.ns.db.travelKnown)
        assert.truthy(client:printedContains("Recipes you already know show their travel time too."))
        client:slash("knowntime off")
        assert.equal(false, client.ns.db.travelKnown)
        assert.truthy(client:printedContains("Only recipes you do not know yet show a travel time."))
    end)

    it("max takes a whole number in range", function()
        local client = NewClient():login()
        client:slash("max 4.6")
        assert.equal(4, client.ns.db.max)
        assert.truthy(client:printedContains("With Shift: up to 4 vendors per recipe."))
        client:slash("max 50")
        assert.equal(20, client.ns.db.max)
        client:slash("max many")
        assert.equal(20, client.ns.db.max)
    end)

    it("chars lists every character with its skills and known recipes", function()
        local client = NewClient({
            savedDB = {
                characters = {
                    ["Mira-Camelot"] = Alt("Mira", {
                        professions = { [185] = { rank = 40 }, [171] = { rank = 5 } },
                        known = { [100] = true, [101] = false },
                    }),
                },
            },
        }):login()
        client:slash("chars")
        assert.truthy(client:printedContains("Kaldor-Camelot: Cooking 120; 0 recipes known."))
        assert.truthy(client:printedContains("Mira-Camelot: 171 5, Cooking 40; 1 recipes known."))
        local bare = NewClient({ noTradeSkillAPI = true }):login()
        bare:slash("chars")
        assert.truthy(bare:printedContains("Kaldor-Camelot: 185 120; 0 recipes known."))
    end)

    it("forget drops another character, not this one", function()
        local client = NewClient({ savedDB = { characters = { ["Mira-Camelot"] = Alt("Mira") } } }):login()
        client:slash("forget nobody")
        assert.truthy(client:printedContains("No character called nobody."))
        client:slash("forget kaldor")
        assert.truthy(client:printedContains("That is the character you are on"))
        assert.truthy(Saved().characters["Kaldor-Camelot"])
        client:slash("forget Mira")
        assert.truthy(client:printedContains("Forgot Mira-Camelot."))
        assert.is_nil(Saved().characters["Mira-Camelot"])
    end)

    it("config and options open the panel", function()
        local client = NewClient():login()
        client:slash("config")
        client:slash("options")
        assert.equal(2, #client.opened)
    end)
end)
