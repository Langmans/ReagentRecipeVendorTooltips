-- The generated data in Data\, loaded as the game loads it.

test("Raw Bristle Whisker Catfish leads to its recipe and the vendors that sell it", function()
    local ns = NewClient({ realData = true }):login().ns
    local recipes = ns.RecipesForItem(6308)
    eq(recipes[1], 7755)
    local recipe = ns.Data.recipes[7755]
    eq(recipe.skill, 185)
    eq(recipe.learnedAt, 100)
    eq(recipe.item, 6330)
    local names = {}
    for _, vendor in ipairs(ns.VendorsFor(7755, nil, false)) do
        names[#names + 1] = vendor.name
    end
    contains(names, "Lindea Rabonne")
end)

test("every vendor of every recipe is in the NPC table, with a name and spawn points", function()
    local ns = NewClient({ realData = true }).ns
    local count = 0
    for id, recipe in pairs(ns.Data.recipes) do
        count = count + 1
        ok(#recipe.reagents > 0, id .. " has reagents")
        for _, sale in ipairs(recipe.vendors) do
            local npc = ns.Data.npcs[sale.npc]
            ok(npc, id .. " sells through a known NPC " .. sale.npc)
            ok(type(npc.name) == "string" and type(npc.spawns) == "table")
        end
    end
    ok(count > 50, "the cooking recipes are there")
end)
