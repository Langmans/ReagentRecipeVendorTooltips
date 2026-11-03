-- The generated data in Data\, loaded as the game loads it.

describe("the generated data", function()
    it("Raw Bristle Whisker Catfish leads to its recipe and the vendors that sell it", function()
        local ns = NewClient({ realData = true }):login().ns
        local recipes = ns.RecipesForItem(6308)
        assert.equal(7755, recipes[1])
        local recipe = ns.Data.recipes[7755]
        assert.equal(185, recipe.skill)
        assert.equal(100, recipe.learnedAt)
        assert.equal(6330, recipe.item)
        local names = {}
        for _, vendor in ipairs(ns.VendorsFor(7755, nil, false)) do
            names[#names + 1] = vendor.name
        end
        assert.truthy(Contains(names, "Lindea Rabonne"))
    end)

    it("every vendor of every recipe is in the NPC table, with a name and spawn points", function()
        local ns = NewClient({ realData = true }).ns
        local count = 0
        for id, recipe in pairs(ns.Data.recipes) do
            count = count + 1
            assert.truthy(#recipe.reagents > 0, id .. " has reagents")
            for _, sale in ipairs(recipe.vendors) do
                local npc = ns.Data.npcs[sale.npc]
                assert.truthy(npc, id .. " sells through a known NPC " .. sale.npc)
                assert.truthy(type(npc.name) == "string" and type(npc.spawns) == "table")
            end
        end
        assert.truthy(count > 50, "the cooking recipes are there")
    end)
end)
