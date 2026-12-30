-- Classic Era: its own .toc and data, its professions from the skill lines (no GetProfessions), and
-- the recipes it knows from its old profession window (no C_TradeSkillUI.GetRecipeInfo).

local function me(client)
    return Saved().characters[client.ns.meKey]
end

describe("Classic Era", function()
    it("loads its own .toc, with Classic Era's data", function()
        local client = NewClient({ era = true })
        assert.truthy(Contains(client.loaded, "Data/Era/Cooking.lua"))
        assert.falsy(Contains(client.loaded, "Data/Forever/Cooking.lua"))
        assert.truthy(Contains(NewClient().loaded, "Data/Forever/Cooking.lua"), "WoW: Forever loads its own")
    end)

    it("listens to its window's TRADE_SKILL_UPDATE, which WoW: Forever does not know", function()
        local function listens(client, event)
            for _, frame in ipairs(client.frames) do
                if frame.events[event] then return true end
            end
            return false
        end
        assert.is_true(listens(NewClient({ era = true }):login(), "TRADE_SKILL_UPDATE"))
        local forever = NewClient():login()
        assert.is_false(listens(forever, "TRADE_SKILL_UPDATE"))
        assert.is_true(listens(forever, "TRADE_SKILL_LIST_UPDATE"))
    end)

    it("reads the professions from the skill lines, by their names", function()
        local client = NewClient({ era = true }):login()
        assert.equal(120, me(client).professions[185].rank)
        assert.equal(150, me(client).professions[185].max)
        assert.is_nil(me(client).professions[171], "a profession the character does not have")
        client.professions = { { 185, 130, 150 }, { 171, 20, 75 } }
        client:fire("SKILL_LINES_CHANGED")
        assert.equal(130, me(client).professions[185].rank)
        assert.is_nil(me(client).professions[171], "Alchemy: no profession of the data")
    end)

    it("asks again for the professions' names when the client could not give them at login", function()
        local client = NewClient({ era = true })
        client.namesPending = true
        client:login()
        assert.is_nil(me(client).professions[185])
        client.namesPending = nil
        client:fire("SKILL_LINES_CHANGED")
        assert.equal(120, me(client).professions[185].rank)
    end)

    it("reads the skill lines when the client has a GetProfessions that answers nothing", function()
        local client = NewClient({ era = true })
        _G.GetProfessions = function() end
        _G.GetProfessionInfo = function() end
        client:login()
        _G.GetProfessions, _G.GetProfessionInfo = nil, nil
        assert.equal(120, me(client).professions[185].rank)
    end)

    it("leaves out skill lines that are no profession of its data, and the headers", function()
        local client = NewClient({ era = true })
        client.skillLines = {
            { "Professions", header = true },
            { "Cooking", 120, 150 },
            { "Swords", 75, 75 },
            { "Language: Common", 300, 300 },
        }
        client:login()
        local professions = me(client).professions
        assert.equal(120, professions[185].rank)
        local count = 0
        for _ in pairs(professions) do
            count = count + 1
        end
        assert.equal(1, count)
    end)

    it("knows the recipes its profession window lists", function()
        local client = NewClient({ era = true }):login()
        client.tradeSkill = { line = "Cooking", rows = { { header = "Fish" }, { recipe = 100 }, { recipe = 101 } } }
        client:fire("TRADE_SKILL_SHOW")
        assert.equal(true, me(client).known[100])
        assert.equal(true, me(client).known[101])
        assert.is_nil(me(client).known[102], "not in the window: not known as far as anything says")
        client.tradeSkill.rows[#client.tradeSkill.rows + 1] = { recipe = 102 }
        client:fire("TRADE_SKILL_UPDATE")
        assert.equal(true, me(client).known[102], "the window's update")
    end)

    it("reads no window of a profession it has no data for, and no window at all", function()
        local client = NewClient({ era = true }):login()
        client.tradeSkill = { line = "First Aid", rows = { { recipe = 100 } } }
        client:fire("TRADE_SKILL_SHOW")
        assert.is_nil(me(client).known[100])
        client.tradeSkill = nil
        client:fire("TRADE_SKILL_UPDATE")
        assert.is_nil(me(client).known[100])
    end)

    it("names the professions in /recipe chars", function()
        local client = NewClient({ era = true }):login()
        client:slash("chars")
        assert.truthy(client:printedContains("Kaldor-Camelot: Cooking 120; 0 recipes known."))
    end)

    it("shows the block in the tooltip", function()
        local lines = NewClient({ era = true }):login():hover(501)
        assert.equal("Fish Stew (50)", lines[3])
    end)
end)
