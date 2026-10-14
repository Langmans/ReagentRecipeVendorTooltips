-- The saved settings and the shared helpers.

test("a fresh install saves nothing but the character, and works on the defaults", function()
    local client = NewClient():login()
    eq(client.ns.db.max, 10)
    eq(client.ns.db.knownSelf, "shift")
    client:fire("PLAYER_LOGOUT")
    for key in pairs(Saved()) do
        eq(key, "characters", "only changed values are kept")
    end
end)

test("changed settings survive logout; values equal to the default are dropped", function()
    local client = NewClient({ savedDB = { canLearn = "off", max = 10 } }):login()
    client:fire("PLAYER_LOGOUT")
    eq(Saved().canLearn, "off")
    eq(rawget(Saved(), "max"), nil)
end)

test("a saved table that is no table is replaced", function()
    local client = NewClient({ savedDB = "broken" }):login()
    eq(type(Saved()), "table")
    eq(client.ns.db.max, 10)
end)

test("broken values fall back to their defaults; max is put back in range", function()
    local client = NewClient({
        savedDB = { recipeItems = "yes", knownBy = "sometimes", knownAlt = 3, max = 99.7, characters = "none" },
    }):login()
    local db = client.ns.db
    eq(db.recipeItems, true)
    eq(db.knownBy, "shift")
    eq(db.knownAlt, "always")
    eq(db.max, 20)
    eq(type(db.characters), "table")
    eq(NewClient({ savedDB = { max = -4 } }):login().ns.db.max, 1)
end)

test("a visibility shows always, with Shift, or never", function()
    local ns = NewClient().ns
    ok(ns.Visible("always", false))
    ok(not ns.Visible("shift", false))
    ok(ns.Visible("shift", true))
    ok(not ns.Visible("off", true))
end)

test("spell names through C_Spell, GetSpellInfo or neither", function()
    eq(NewClient().ns.SpellName(100), "Fish Stew")
    eq(NewClient({ oldSpellAPI = true }).ns.SpellName(101), "Fried Fish")
    eq(NewClient({ noSpellAPI = true }).ns.SpellName(100), nil)
end)

test("chat lines carry the addon's name", function()
    local client = NewClient()
    client.ns.Print("hello")
    startsWith(client.printed[1], "|cffffd200Reagent Recipe Vendor Tooltips:|r hello")
end)
