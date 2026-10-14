-- /rrvt and its subcommands.

test("/rrvt alone, or anything it does not know, shows the settings and the commands", function()
    local client = NewClient():login()
    client:slash("")
    ok(client:printedContains("Recipes this character knows: With Shift; Recipes only another character knows: Always"))
    ok(client:printedContains("With Shift up to 10 vendors per recipe; on recipe tooltips on."))
    ok(client:printedContains("/rrvt forget <name>"))
    local count = #client.printed
    client:slash("dance")
    eq(#client.printed, count + 1)
    SlashCmdList.REAGENTRECIPEVENDORTOOLTIPS(nil)
    eq(#client.printed, count + 2)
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
