-- What each of the player's characters knows: saved, repaired and read from the client.

local function me(client)
    return Saved().characters[client.ns.meKey]
end

describe("this character", function()
    it("is saved with its class, faction and professions", function()
        local client = NewClient():login()
        assert.equal("Kaldor-Camelot", client.ns.meKey)
        local saved = me(client)
        assert.equal("Kaldor", saved.name)
        assert.equal("Camelot", saved.realm)
        assert.equal("HUNTER", saved.class)
        assert.equal("Alliance", saved.faction)
        assert.equal(120, saved.professions[185].rank)
        assert.equal(150, saved.professions[185].max)
    end)

    it("a Forever surname is part of the name and the key, so namesakes stay apart", function()
        local client = NewClient({ surname = "Ironfist" }):login()
        assert.equal("Kaldor Ironfist-Camelot", client.ns.meKey)
        assert.equal("Kaldor Ironfist", me(client).name)
        local other = NewClient({ surname = "Stormbrew", separatorConst = "_", savedDB = Saved() }):login()
        assert.equal("Kaldor_Stormbrew-Camelot", other.ns.meKey, "the client's own separator")
        assert.truthy(Saved().characters["Kaldor Ironfist-Camelot"], "the namesake is still there")
        assert.equal("Kaldor-Camelot", NewClient({ surname = "" }):login().ns.meKey, "an empty surname")
    end)

    it("broken saved characters are dropped or repaired", function()
        NewClient({
            savedDB = {
                characters = {
                    junk = 5,
                    ["NoRealm-X"] = { name = "NoRealm" },
                    ["Blank-"] = { name = "Blank", realm = "" },
                    ["Mira-Camelot"] = { name = "Mira", realm = "Camelot", professions = "bad" },
                },
            },
        }):login()
        local characters = Saved().characters
        assert.is_nil(characters.junk)
        assert.is_nil(characters["NoRealm-X"])
        assert.is_nil(characters["Blank-"], "a client with realms drops one saved without")
        assert.equal("table", type(characters["Mira-Camelot"].professions))
        assert.equal("table", type(characters["Mira-Camelot"].known))
    end)

    it("on a client without realms (WoW: Forever) is keyed by its name, its old entries merged", function()
        local client = NewClient({
            savedDB = {
                characters = {
                    ["Kaldor-"] = { name = "Kaldor", realm = "", known = { [9001] = true } },
                    ["Kaldor-CAMWOW 7"] = Alt("Kaldor", { realm = "CAMWOW 7", known = { [9002] = true } }),
                    ["Mira-"] = Alt("Mira", { realm = "", professions = { [171] = { rank = 60 } } }),
                    ["Mira-CAMWOW 7"] = Alt("Mira", { realm = "CAMWOW 7", professions = { [171] = { rank = 30 } } }),
                },
            },
        })
        client.realm = ""
        client:login()
        local characters = Saved().characters
        assert.equal("Kaldor", client.ns.meKey)
        assert.same({ "Kaldor", "Mira" }, Keys(characters))
        assert.is_true(characters.Kaldor.known[9001] and characters.Kaldor.known[9002], "known by either entry")
        assert.equal(120, characters.Kaldor.professions[185].rank)
        assert.equal(60, characters.Mira.professions[171].rank, "the higher skill")
        assert.equal("", characters.Mira.realm)
        assert.equal("Mira", client.ns.CharacterName(characters.Mira), "no realm behind the name")
    end)

    it("professions are read again when skill lines change; a client without the API keeps them", function()
        local client = NewClient():login()
        client.professions = { { 185, 130, 150 }, { 171, 20, 75 } }
        client:fire("SKILL_LINES_CHANGED")
        assert.equal(130, me(client).professions[185].rank)
        assert.equal(20, me(client).professions[171].rank)
        local old = NewClient({ noProfessionAPI = true, savedDB = { characters = Saved().characters } }):login()
        assert.equal(130, me(old).professions[185].rank)
    end)
end)

describe("known recipes", function()
    it("the spellbook's known recipes are marked at login, through either API", function()
        for _, opts in ipairs({ {}, { oldSpellbookAPI = true } }) do
            local client = NewClient(opts)
            client.spellbook[101] = true
            client:login()
            assert.equal(true, me(client).known[101])
            assert.is_nil(me(client).known[100], "a false proves nothing and is not stored")
        end
        local client = NewClient({ noSpellbookAPI = true })
        client.spellbook[101] = true
        client:login()
        assert.is_nil(me(client).known[101])
    end)

    it("the profession window tells learned and unlearned recipes of its profession", function()
        local client = NewClient():login()
        client.tradeSkill = { professionID = 185, learned = { [100] = true, [101] = false } }
        client:fire("TRADE_SKILL_SHOW")
        assert.equal(true, me(client).known[100])
        assert.equal(false, me(client).known[101])
        assert.is_nil(me(client).known[102], "no row, no answer")
        client.tradeSkill = { parentProfessionID = 185, learned = { [102] = true } }
        client:fire("TRADE_SKILL_LIST_UPDATE")
        assert.equal(true, me(client).known[102], "matched through the parent profession")
    end)

    it(
        "the profession window is not read for someone else's list, another profession, or before it is ready",
        function()
            local client = NewClient():login()
            for _, window in ipairs({
                { professionID = 185, linked = true, learned = { [100] = true } },
                { professionID = 185, npc = true, learned = { [100] = true } },
                { professionID = 185, ready = false, learned = { [100] = true } },
                { professionID = 171, learned = { [100] = true } },
            }) do
                client.tradeSkill = window
                client:fire("TRADE_SKILL_SHOW")
                assert.is_nil(me(client).known[100])
            end
            client.tradeSkill = nil
            client:fire("TRADE_SKILL_SHOW")
            assert.is_nil(me(client).known[100], "no window")
        end
    )

    it("a client without IsTradeSkillReady reads the window at once; one without the API not at all", function()
        local client = NewClient({ noTradeSkillReady = true }):login()
        client.tradeSkill = { professionID = 185, learned = { [100] = true } }
        client:fire("TRADE_SKILL_SHOW")
        assert.equal(true, me(client).known[100])
        local bare = NewClient({ noTradeSkillAPI = true }):login()
        bare.tradeSkill = { professionID = 185, learned = { [100] = true } }
        bare:fire("TRADE_SKILL_SHOW")
        assert.is_nil(me(bare).known[100])
    end)

    it("a recipe learned now is known at once", function()
        local client = NewClient():login()
        client:fire("NEW_RECIPE_LEARNED", 103)
        assert.truthy(client.ns.KnowsSelf(103))
    end)
end)

describe("the other characters", function()
    it("by name; who knows a recipe and who has the profession", function()
        local client = NewClient({
            savedDB = {
                characters = {
                    ["Zed-Camelot"] = Alt("Zed", { known = { [100] = true } }),
                    ["Abe-Other"] = Alt("Abe", { realm = "Other", professions = { [185] = { rank = 10 } } }),
                    ["Abe-Camelot"] = Alt("Abe", { professions = { [185] = { rank = 70 } } }),
                    ["Odd-Camelot"] = Alt("Odd", { professions = { [185] = { rank = "high" } } }),
                },
            },
        }):login()
        local knownBy, learners = client.ns.OtherCharacters(100)
        assert.equal(1, #knownBy)
        assert.equal("Zed", knownBy[1].name)
        assert.equal(2, #learners, "a broken skill is skipped")
        assert.equal("Camelot", learners[1].character.realm, "same name: by realm")
        assert.equal(10, learners[2].rank)
        assert.truthy(client.ns.KnownByOther(100))
        assert.falsy(client.ns.KnownByOther(101))
    end)

    it("alt factions: only other factions with the profession", function()
        local client = NewClient({
            savedDB = {
                characters = {
                    ["Grunt-Camelot"] = Alt("Grunt", { faction = "Horde", professions = { [185] = { rank = 1 } } }),
                    ["Mira-Camelot"] = Alt("Mira", { professions = { [185] = { rank = 1 } } }),
                },
            },
        }):login()
        local factions = client.ns.AltFactions(185)
        assert.equal(true, factions.Horde)
        assert.is_nil(factions.Alliance)
        assert.is_nil(next(client.ns.AltFactions(171)))
    end)

    it("a character's name: class colour where known, realm when it is another", function()
        local ns = NewClient():login().ns
        assert.equal("Mira", ns.CharacterName(Alt("Mira")))
        assert.equal("|cffaad372Rex-Other|r", ns.CharacterName(Alt("Rex", { class = "HUNTER", realm = "Other" })))
        -- Through _G: a spec file has its own environment, the addon reads the real globals.
        _G.RAID_CLASS_COLORS = nil
        assert.equal("Rex", ns.CharacterName(Alt("Rex", { class = "HUNTER" })))
    end)

    it("finding a character by name or key, this realm first", function()
        local client = NewClient({
            savedDB = {
                characters = {
                    ["Abe-Other"] = Alt("Abe", { realm = "Other" }),
                    ["Abe-Camelot"] = Alt("Abe"),
                    ["Zed Stone-Other"] = Alt("Zed Stone", { realm = "Other" }),
                },
            },
        }):login()
        local ns = client.ns
        assert.equal("Abe-Camelot", ns.FindCharacter("abe"))
        assert.equal("Abe-Other", ns.FindCharacter("ABE-OTHER"))
        assert.equal("Zed Stone-Other", ns.FindCharacter("zed stone"), "the full name")
        assert.equal("Zed Stone-Other", ns.FindCharacter("zed"), "the first name alone")
        assert.is_nil(ns.FindCharacter("nobody"))
    end)
end)
