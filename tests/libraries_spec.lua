-- The professions the addon has no data of its own for, from LibProfessionDB-1.0 (recipes,
-- reagents, recipe items, the NPCs that sell them) and LibItemDB-1.0 (where those NPCs stand).
-- The fakes are FakeProfessionDB and FakeItemDB in tests/wow.lua.

describe("recipes from the libraries", function()
    it("adds the recipes vendors sell, with their reagents, recipe item and what they make", function()
        local ns = NewClient({ professionDB = true, itemDB = true }):login().ns
        local recipe = ns.Data.recipes[200]
        assert.equal("Fiery Tonic", recipe.name)
        assert.equal(171, recipe.skill)
        assert.equal(15, recipe.learnedAt)
        assert.equal(950, recipe.item)
        assert.equal(960, recipe.creates)
        assert.same({ 500, 510 }, recipe.reagents)
        assert.same({ { npc = 30 } }, recipe.vendors)
    end)

    it("places the vendors where LibItemDB says they stand, by their faction", function()
        local ns = NewClient({ professionDB = true, itemDB = true }):login().ns
        local npc = ns.Data.npcs[30]
        assert.equal("Brewer Ash", npc.name)
        assert.equal("Horde", npc.side)
        assert.same({ { 1429, 40, 60 }, { 1429, 41, 61 } }, npc.spawns, "the dungeon place has no map position")
        assert.is_nil(ns.Data.npcs[31], "a vendor LibItemDB has no place for: not in this client, or nowhere to go")
    end)

    it("leaves out a recipe whose vendors all have no place", function()
        local ns = NewClient({ professionDB = true, itemDB = true, onlyHiddenSellers = true }):login().ns
        assert.is_nil(ns.Data.recipes[200])
    end)

    it("leaves out recipes no vendor sells, recipes without an item, and professions it has data for", function()
        local ns = NewClient({ professionDB = true, itemDB = true }):login().ns
        assert.is_nil(ns.Data.recipes[201], "trainer only")
        assert.is_nil(ns.Data.recipes[202], "no recipe item")
        assert.is_nil(ns.Data.recipes[199], "the addon's own Cooking data wins")
        assert.equal("Fish Stew", ns.Data.recipes[100].name)
    end)

    it("keeps the other recipes with an item apart, for the auction house's filters", function()
        local client = NewClient({ professionDB = true, itemDB = true }):login()
        local ns = client.ns
        assert.same({ skill = 171, learnedAt = 1, item = 951 }, ns.Data.others[201])
        assert.same({ skill = 185, learnedAt = 1, item = 952, sold = true }, ns.Data.others[199])
        assert.is_nil(ns.Data.others[200], "a vendor we can point to sells it")
        assert.is_nil(ns.Data.others[202], "no recipe item")
        assert.same({ "Item 951" }, client:hover(951), "nothing in its tooltip")
        assert.is_false(ns.IsRecipeItem(951))
    end)

    it("leaves out books that raise a skill's maximum and recipes that never existed", function()
        local client = NewClient({ professionDB = true, itemDB = true })
        local lib = LibStub.libs["LibProfessionDB-1.0"]
        local getItem = lib.GetRecipeItem
        lib.GetRecipeItem = function(self, spellID)
            return getItem(self, spellID), spellID == 201
        end
        lib.IsHiddenRecipe = function(_, spellID)
            return spellID == 199
        end
        assert.same({}, client:login().ns.Data.others)
    end)

    it("knows which of them the character has learned from the spellbook", function()
        local client = NewClient({ professionDB = true, itemDB = true })
        C_SpellBook.IsSpellKnown = function(spellID)
            return spellID == 201
        end
        assert.is_true(client:login().ns.KnowsSelf(201))
    end)

    it("shows them in the reagent's tooltip", function()
        local client = NewClient({ professionDB = true, itemDB = true, faction = "Horde" }):login()
        client.shift = true
        local lines = client:hover(500)
        assert.truthy(HasLine(lines, "Fiery Tonic (15)"))
        assert.truthy(HasLine(lines, "  Brewer Ash | Elwynn Forest 40.0, 60.0"), "Brewer Ash is Horde")
    end)

    it("without LibItemDB the vendors are named, with no place", function()
        local ns = NewClient({ professionDB = true }):login().ns
        assert.same({ name = "Brewer Ash", spawns = {} }, ns.Data.npcs[30])
    end)

    it("without LibProfessionDB, only the addon's own data", function()
        local ns = NewClient({ itemDB = true }):login().ns
        assert.is_nil(ns.Data.recipes[200])
        assert.is_nil(ns.Data.npcs[30])
    end)
end)
