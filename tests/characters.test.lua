-- What each of the player's characters knows: saved, repaired and read from the client.

local function me(client)
    return Saved().characters[client.ns.meKey]
end

test("this character is saved with its class, faction and professions", function()
    local client = NewClient():login()
    eq(client.ns.meKey, "Kaldor-Camelot")
    local saved = me(client)
    eq(saved.name, "Kaldor")
    eq(saved.realm, "Camelot")
    eq(saved.class, "HUNTER")
    eq(saved.faction, "Alliance")
    eq(saved.professions[185].rank, 120)
    eq(saved.professions[185].max, 150)
end)

test("a Forever surname is part of the name and the key, so namesakes stay apart", function()
    local client = NewClient({ surname = "Ironfist" }):login()
    eq(client.ns.meKey, "Kaldor Ironfist-Camelot")
    eq(me(client).name, "Kaldor Ironfist")
    local other = NewClient({ surname = "Stormbrew", separatorConst = "_", savedDB = Saved() }):login()
    eq(other.ns.meKey, "Kaldor_Stormbrew-Camelot", "the client's own separator")
    ok(Saved().characters["Kaldor Ironfist-Camelot"], "the namesake is still there")
    eq(NewClient({ surname = "" }):login().ns.meKey, "Kaldor-Camelot", "an empty surname")
end)

test("broken saved characters are dropped or repaired", function()
    NewClient({
        savedDB = {
            characters = {
                junk = 5,
                ["NoRealm-X"] = { name = "NoRealm" },
                ["Mira-Camelot"] = { name = "Mira", realm = "Camelot", professions = "bad" },
            },
        },
    }):login()
    local characters = Saved().characters
    eq(characters.junk, nil)
    eq(characters["NoRealm-X"], nil)
    eq(type(characters["Mira-Camelot"].professions), "table")
    eq(type(characters["Mira-Camelot"].known), "table")
end)

test("professions are read again when skill lines change; a client without the API keeps them", function()
    local client = NewClient():login()
    client.professions = { { 185, 130, 150 }, { 171, 20, 75 } }
    client:fire("SKILL_LINES_CHANGED")
    eq(me(client).professions[185].rank, 130)
    eq(me(client).professions[171].rank, 20)
    local old = NewClient({ noProfessionAPI = true, savedDB = { characters = Saved().characters } }):login()
    eq(me(old).professions[185].rank, 130)
end)

test("the spellbook's known recipes are marked at login, through either API", function()
    for _, opts in ipairs({ {}, { oldSpellbookAPI = true } }) do
        local client = NewClient(opts)
        client.spellbook[101] = true
        client:login()
        eq(me(client).known[101], true)
        eq(me(client).known[100], nil, "a false proves nothing and is not stored")
    end
    local client = NewClient({ noSpellbookAPI = true })
    client.spellbook[101] = true
    client:login()
    eq(me(client).known[101], nil)
end)

test("the profession window tells learned and unlearned recipes of its profession", function()
    local client = NewClient():login()
    client.tradeSkill = { professionID = 185, learned = { [100] = true, [101] = false } }
    client:fire("TRADE_SKILL_SHOW")
    eq(me(client).known[100], true)
    eq(me(client).known[101], false)
    eq(me(client).known[102], nil, "no row, no answer")
    client.tradeSkill = { parentProfessionID = 185, learned = { [102] = true } }
    client:fire("TRADE_SKILL_LIST_UPDATE")
    eq(me(client).known[102], true, "matched through the parent profession")
end)

test("the profession window is not read for someone else's list, another profession, or before it is ready", function()
    local client = NewClient():login()
    for _, window in ipairs({
        { professionID = 185, linked = true, learned = { [100] = true } },
        { professionID = 185, npc = true, learned = { [100] = true } },
        { professionID = 185, ready = false, learned = { [100] = true } },
        { professionID = 171, learned = { [100] = true } },
    }) do
        client.tradeSkill = window
        client:fire("TRADE_SKILL_SHOW")
        eq(me(client).known[100], nil)
    end
    client.tradeSkill = nil
    client:fire("TRADE_SKILL_SHOW")
    eq(me(client).known[100], nil, "no window")
end)

test("a client without IsTradeSkillReady reads the window at once; one without the API not at all", function()
    local client = NewClient({ noTradeSkillReady = true }):login()
    client.tradeSkill = { professionID = 185, learned = { [100] = true } }
    client:fire("TRADE_SKILL_SHOW")
    eq(me(client).known[100], true)
    local bare = NewClient({ noTradeSkillAPI = true }):login()
    bare.tradeSkill = { professionID = 185, learned = { [100] = true } }
    bare:fire("TRADE_SKILL_SHOW")
    eq(me(bare).known[100], nil)
end)

test("a recipe learned now is known at once", function()
    local client = NewClient():login()
    client:fire("NEW_RECIPE_LEARNED", 103)
    ok(client.ns.KnowsSelf(103))
end)

test("other characters by name; who knows a recipe and who has the profession", function()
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
    eq(#knownBy, 1)
    eq(knownBy[1].name, "Zed")
    eq(#learners, 2, "a broken skill is skipped")
    eq(learners[1].character.realm, "Camelot", "same name: by realm")
    eq(learners[2].rank, 10)
    ok(client.ns.KnownByOther(100))
    ok(not client.ns.KnownByOther(101))
end)

test("alt factions: only other factions with the profession", function()
    local client = NewClient({
        savedDB = {
            characters = {
                ["Grunt-Camelot"] = Alt("Grunt", { faction = "Horde", professions = { [185] = { rank = 1 } } }),
                ["Mira-Camelot"] = Alt("Mira", { professions = { [185] = { rank = 1 } } }),
            },
        },
    }):login()
    local factions = client.ns.AltFactions(185)
    eq(factions.Horde, true)
    eq(factions.Alliance, nil)
    eq(next(client.ns.AltFactions(171)), nil)
end)

test("a character's name: class colour where known, realm when it is another", function()
    local ns = NewClient():login().ns
    eq(ns.CharacterName(Alt("Mira")), "Mira")
    eq(ns.CharacterName(Alt("Rex", { class = "HUNTER", realm = "Other" })), "|cffaad372Rex-Other|r")
    RAID_CLASS_COLORS = nil
    eq(ns.CharacterName(Alt("Rex", { class = "HUNTER" })), "Rex")
end)

test("finding a character by name or key, this realm first", function()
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
    eq(ns.FindCharacter("abe"), "Abe-Camelot")
    eq(ns.FindCharacter("ABE-OTHER"), "Abe-Other")
    eq(ns.FindCharacter("zed stone"), "Zed Stone-Other", "the full name")
    eq(ns.FindCharacter("zed"), "Zed Stone-Other", "the first name alone")
    eq(ns.FindCharacter("nobody"), nil)
end)
