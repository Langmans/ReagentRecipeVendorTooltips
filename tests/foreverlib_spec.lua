-- The real LibForeverProfessions-1.0, as .pkgmeta pins it (the other specs use a stand-in). A new
-- release of it only gets in when this passes (.github/workflows/library.yml): the functions the addon
-- calls still answer in the same form, and nothing it knows breaks a tooltip.

local KINDS = {
    trainer = true,
    auto = true,
    vendor = true,
    quest = true,
    drop = true,
    object = true,
    world = true,
    instance = true,
}

describe("the real LibForeverProfessions", function()
    local lib = RealForeverProfessions()

    ---Calls `check` with every recipe and its profession.
    local function forEveryRecipe(check)
        for _, profession in ipairs(lib:GetProfessions()) do
            for _, recipe in ipairs(profession.recipes) do
                check(recipe, profession)
            end
        end
    end

    it("is the version .pkgmeta pins", function()
        local pinned = require("tests.sh").read(".pkgmeta"):match("LibForeverProfessions%.git%s+tag: v(%S+)")
        assert.equal(pinned, lib.version)
    end)

    it("has every profession with its recipes, in the form the addon reads", function()
        local ids, count = {}, 0
        forEveryRecipe(function(recipe, profession)
            ids[profession.id] = true
            count = count + 1
            local who = "recipe " .. tostring(recipe.spell)
            assert.equal("number", type(recipe.spell), who)
            assert.equal("string", type(recipe.name), who)
            assert.equal("number", type(recipe.skill), who)
            for _, field in ipairs({ "item", "recipeItem", "made" }) do
                assert.truthy(recipe[field] == nil or type(recipe[field]) == "number", who .. " " .. field)
            end
            assert.is_true(#recipe.reagents > 0 and #recipe.reagents % 2 == 0, who .. " reagents")
            local i = 0
            for itemID, amount in lib:IterateReagents(recipe) do
                assert.equal(recipe.reagents[i + 1], itemID, who)
                assert.equal(recipe.reagents[i + 2], amount, who)
                i = i + 2
            end
            assert.equal(#recipe.reagents, i, who)
        end)
        for _, id in ipairs({ 129, 164, 165, 171, 185, 186, 197, 202, 333 }) do
            assert.is_true(ids[id], "profession " .. id)
        end
        assert.is_true(count > 2000, count .. " recipes")
    end)

    it("says where recipes come from, in kinds the addon knows, and where vendors stand", function()
        local placed = 0
        forEveryRecipe(function(recipe)
            for _, source in ipairs(lib:GetRecipeSources(recipe)) do
                assert.is_true(KINDS[source.kind], tostring(source.kind))
                if source.kind == "vendor" then
                    local _, uiMap, x, y = lib:GetNPC(source.npc)
                    if uiMap then
                        placed = placed + 1
                        assert.is_true(x >= 0 and x <= 1 and y >= 0 and y <= 1, "npc " .. source.npc)
                    end
                end
            end
        end)
        assert.is_true(placed > 500, placed .. " sales at a vendor with a place")
    end)

    it("gives the addon its recipes, and every recipe item a tooltip without an error", function()
        local client = NewClient({
            foreverDB = "real",
            auctionator = {
                auction = setmetatable({}, {
                    __index = function(_, itemID)
                        return itemID
                    end,
                }),
            },
        }):login()
        client.shift = true
        local recipes = 0
        for _ in pairs(client.ns.Data.recipes) do
            recipes = recipes + 1
        end
        assert.is_true(recipes > 400, recipes .. " recipes with a vendor")
        local costs, sources = 0, 0
        forEveryRecipe(function(recipe)
            if not recipe.recipeItem then return end
            local lines = client:hover(recipe.recipeItem)
            if HasLine(lines, "Reagents to craft") then costs = costs + 1 end
            if HasLine(lines, "Where it comes from") then sources = sources + 1 end
        end)
        assert.is_true(costs > 1000, costs .. " recipe items with a craft cost")
        assert.is_true(sources > 200, sources .. " recipe items with a source")
    end)
end)
