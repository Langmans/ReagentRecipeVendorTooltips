-- The saved settings and the shared helpers.

describe("the saved settings", function()
    it("a fresh install saves nothing but the character, and works on the defaults", function()
        local client = NewClient():login()
        assert.equal(10, client.ns.db.max)
        assert.equal("shift", client.ns.db.knownSelf)
        client:fire("PLAYER_LOGOUT")
        for key in pairs(Saved()) do
            assert.equal("characters", key, "only changed values are kept")
        end
    end)

    it("changed settings survive logout; values equal to the default are dropped", function()
        local client = NewClient({ savedDB = { canLearn = "off", max = 10 } }):login()
        client:fire("PLAYER_LOGOUT")
        assert.equal("off", Saved().canLearn)
        assert.is_nil(rawget(Saved(), "max"))
    end)

    it("a saved table that is no table is replaced", function()
        local client = NewClient({ savedDB = "broken" }):login()
        assert.equal("table", type(Saved()))
        assert.equal(10, client.ns.db.max)
    end)

    it("broken values fall back to their defaults; max is put back in range", function()
        local client = NewClient({
            savedDB = { recipeItems = "yes", knownBy = "sometimes", knownAlt = 3, max = 99.7, characters = "none" },
        }):login()
        local db = client.ns.db
        assert.equal(true, db.recipeItems)
        assert.equal("shift", db.knownBy)
        assert.equal("always", db.knownAlt)
        assert.equal(20, db.max)
        assert.equal("table", type(db.characters))
        assert.equal(1, NewClient({ savedDB = { max = -4 } }):login().ns.db.max)
    end)
end)

describe("the shared helpers", function()
    it("a visibility shows always, with Shift, or never", function()
        local ns = NewClient().ns
        assert.truthy(ns.Visible("always", false))
        assert.falsy(ns.Visible("shift", false))
        assert.truthy(ns.Visible("shift", true))
        assert.falsy(ns.Visible("off", true))
    end)

    it("spell names through C_Spell, GetSpellInfo or neither", function()
        assert.equal("Fish Stew", NewClient().ns.SpellName(100))
        assert.equal("Fried Fish", NewClient({ oldSpellAPI = true }).ns.SpellName(101))
        assert.is_nil(NewClient({ noSpellAPI = true }).ns.SpellName(100))
    end)

    it("chat lines carry the addon's name", function()
        local client = NewClient()
        client.ns.Print("hello")
        local prefix = "|cffffd200Reagent Recipe Vendor Tooltips:|r hello"
        assert.equal(prefix, client.printed[1]:sub(1, #prefix))
    end)
end)
