-- /rrvt and its subcommands.

test("/rrvt alone, or anything it does not know, shows the settings and the commands, a line each", function()
    local client = NewClient():login()
    client:slash("")
    local lines = client.printed
    eq(
        lines[1],
        "|cffffd200Reagent Recipe Vendor Tooltips:|r With Shift up to 10 vendors per recipe; on recipe tooltips on; "
            .. "travel time on known recipes off."
    )
    eq(lines[2], "  Recipes this character knows: With Shift")
    eq(lines[3], "  Recipes only another character knows: Always")
    contains(lines, "Commands:")
    contains(lines, "  /rrvt forget <name>")
    -- A "|" meant as text is doubled: chat reads "|t", "|a" and the like as escape sequences.
    contains(lines, "  /rrvt recipes on||off")
    contains(lines, "  /rrvt known||altknown||knownby||canlearn||time||altfaction||faction always||shift||off")
    local count = #lines
    client:slash("dance")
    eq(#client.printed, 2 * count)
    SlashCmdList.REAGENTRECIPEVENDORTOOLTIPS(nil)
    eq(#client.printed, 3 * count)
end)

test("every visibility setting has a command taking always, shift or off", function()
    local client = NewClient():login()
    local commands = {
        known = "knownSelf",
        altknown = "knownAlt",
        knownby = "knownBy",
        canlearn = "canLearn",
        altfaction = "altFaction",
        faction = "otherFaction",
    }
    for command, key in pairs(commands) do
        client:slash(command .. " OFF")
        eq(client.ns.db[key], "off", command)
    end
    ok(client:printedContains("Who knows it: Never."))
    client:slash("knownby sometimes")
    eq(client.ns.db.knownBy, "off", "an unknown word changes nothing")
    ok(client:printedContains("Commands:"))
end)

test("/rrvt recipes on|off", function()
    local client = NewClient():login()
    client:slash("recipes off")
    eq(client.ns.db.recipeItems, false)
    ok(client:printedContains("Only reagents list recipe vendors."))
    client:slash("recipes on")
    eq(client.ns.db.recipeItems, true)
    ok(client:printedContains("A recipe's own tooltip lists its vendors too."))
    client:slash("recipes maybe")
    eq(client.ns.db.recipeItems, true)
end)

test("/rrvt knowntime on|off", function()
    local client = NewClient():login()
    client:slash("knowntime on")
    eq(client.ns.db.travelKnown, true)
    ok(client:printedContains("Recipes you already know show their travel time too."))
    client:slash("knowntime off")
    eq(client.ns.db.travelKnown, false)
    ok(client:printedContains("Only recipes you do not know yet show a travel time."))
end)

test("/rrvt max takes a whole number in range", function()
    local client = NewClient():login()
    client:slash("max 4.6")
    eq(client.ns.db.max, 4)
    ok(client:printedContains("With Shift: up to 4 vendors per recipe."))
    client:slash("max 50")
    eq(client.ns.db.max, 20)
    client:slash("max many")
    eq(client.ns.db.max, 20)
end)

test("/rrvt chars lists every character with its skills and known recipes", function()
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
    ok(client:printedContains("Kaldor-Camelot: Cooking 120; 0 recipes known."))
    ok(client:printedContains("Mira-Camelot: 171 5, Cooking 40; 1 recipes known."))
    local bare = NewClient({ noTradeSkillAPI = true }):login()
    bare:slash("chars")
    ok(bare:printedContains("Kaldor-Camelot: 185 120; 0 recipes known."))
end)

test("/rrvt forget drops another character, not this one", function()
    local client = NewClient({ savedDB = { characters = { ["Mira-Camelot"] = Alt("Mira") } } }):login()
    client:slash("forget nobody")
    ok(client:printedContains("No character called nobody."))
    client:slash("forget kaldor")
    ok(client:printedContains("That is the character you are on"))
    ok(Saved().characters["Kaldor-Camelot"])
    client:slash("forget Mira")
    ok(client:printedContains("Forgot Mira-Camelot."))
    eq(Saved().characters["Mira-Camelot"], nil)
end)

test("/rrvt config and /rrvt options open the panel", function()
    local client = NewClient():login()
    client:slash("config")
    client:slash("options")
    eq(#client.opened, 2)
end)
