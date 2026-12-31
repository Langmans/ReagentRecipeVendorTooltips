-- A simulated WoW client: just the API this addon touches, with every value a
-- test may want to vary exposed on the client object. NewClient() resets all
-- globals and loads the addon files in .toc order into a fresh namespace, so
-- tests never share state.

-- The maps the simulated client knows: uiMapID -> continent, world origin and name. A map is
-- 1000 by 1000 yards, so x 0.5 on a map at origin 0 is 500 yards into the world.
local MAPS = {
    [1429] = { continent = 0, x = 0, y = 0, name = "Elwynn Forest" },
    [1424] = { continent = 0, x = 0, y = 3000, name = "Hillsbrad Foothills" },
    [1456] = { continent = 1, x = 0, y = 0, name = "Thunder Bluff" },
}

-- Recipe names per locale; recipe 103 has none, so the data's own name shows.
local SPELLS = {
    enUS = { [100] = "Fish Stew", [101] = "Fried Fish", [102] = "Old Recipe" },
    deDE = { [100] = "Fischeintopf", [101] = "Gebratener Fisch", [102] = "Altes Rezept" },
}

-- The data the tests run on, in place of the generated files (opts.realData keeps those):
-- 500 is a reagent of four recipes, 501 of one; 900 to 903 are their recipe items.
local function Fixture()
    return {
        recipes = {
            [100] = {
                name = "Fish Stew",
                skill = 185,
                learnedAt = 50,
                item = 900,
                reagents = { 500, 501 },
                vendors = { { npc = 1 }, { npc = 2 }, { npc = 3, limited = true }, { npc = 4 }, { npc = 7 } },
            },
            [101] = {
                name = "Fried Fish",
                skill = 185,
                learnedAt = 100,
                item = 901,
                reagents = { 500 },
                vendors = { { npc = 1 } },
            },
            [102] = {
                name = "Old Recipe",
                skill = 185,
                learnedAt = 10,
                item = 902,
                reagents = { 500 },
                vendors = { { npc = 5 } },
            },
            [103] = {
                name = "Fourth Dish",
                skill = 185,
                learnedAt = 150,
                item = 903,
                reagents = { 500 },
                vendors = { { npc = 6 } },
            },
        },
        npcs = {
            [1] = { name = "Near Vendor", side = "Alliance", spawns = { { 1429, 50, 50 } } },
            [2] = { name = "Far Vendor", spawns = { { 1424, 50, 50 }, { 1424, 10, 10 } } },
            [3] = { name = "Kalimdor Vendor", spawns = { { 1456, 50, 50 } } },
            [4] = { name = "Horde Vendor", side = "Horde", spawns = { { 1429, 60, 50 } } },
            [5] = { name = "Horde Only", side = "Horde", spawns = { { 1456, 20, 20 } } },
            [6] = { name = "Nowhere", spawns = {} },
            [7] = { name = "Unmapped", spawns = { { 9999, 1, 1 } } },
            -- Summoned with item 990 (Forever's Reagent Bot); in no recipe until a test adds it.
            [8] = { name = "Summoned Bot", spawns = {}, summonedBy = 990 },
        },
    }
end

-- LibProfessionDB-1.0 with four recipes. Alchemy 200 uses reagent 500 and is sold by NPCs 30 and
-- 31; Alchemy 201 is taught only by a trainer, 202 is sold but has no recipe item; Cooking 199
-- would add to the addon's own Cooking data, which wins. `onlyHidden`: 200 sold by NPC 31 alone,
-- which LibItemDB has no place for.
function FakeProfessionDB(onlyHidden)
    local recipes = {
        [171] = {
            [200] = { reagents = { [500] = 2, [510] = 1 }, requiredSkill = 15, craftedItemId = 960 },
            [201] = { reagents = { [500] = 1 }, requiredSkill = 1, craftedItemId = 961 },
            [202] = { reagents = { [500] = 1 }, requiredSkill = 40, craftedItemId = 962 },
        },
        [185] = { [199] = { reagents = { [500] = 1 }, requiredSkill = 1, craftedItemId = 963 } },
    }
    local names = { [200] = "Fiery Tonic", [201] = "Trainer Tonic", [202] = "Itemless Tonic", [199] = "Lib Stew" }
    local items = { [200] = 950, [201] = 951, [199] = 952 }
    local sources = {
        [200] = { vendor = { { id = 30, name = "Brewer Ash" }, { id = 31, name = "Hidden Brewer" }, total = 2 } },
        [201] = { trainer = { { id = 40, name = "Trainer" }, total = 1 } },
        [202] = { vendor = { { id = 30, name = "Brewer Ash" }, total = 1 } },
        [199] = { vendor = { { id = 30, name = "Brewer Ash" }, total = 1 } },
    }
    if onlyHidden then sources[200] = { vendor = { { id = 31, name = "Hidden Brewer" }, total = 1 } } end
    local lib = {}
    function lib:IsReady()
        return true
    end
    function lib:Iterate()
        local list = {}
        for profId, slot in pairs(recipes) do
            for recipeId, entry in pairs(slot) do
                list[#list + 1] = { profId, recipeId, entry }
            end
        end
        local i = 0
        return function()
            i = i + 1
            if list[i] then return list[i][1], list[i][2], list[i][3] end
        end
    end
    function lib:GetName(_, recipeId)
        return names[recipeId]
    end
    function lib:GetRecipeItem(spellID)
        return items[spellID], false
    end
    function lib:GetRecipeSources(spellID)
        return sources[spellID]
    end
    return lib
end

-- LibItemDB-1.0 knowing where NPC 30 stands: two spawns in Elwynn Forest and a dungeon place, which
-- has no map position. NPC 31 it does not know. A vendor sells item 501 (Fish Stew's reagent)
-- without a stock limit, and recipe item 900 (Fish Stew) for 16s; GetVendorBuyPrice, absent with
-- `oldBuyPrice`, knows 900 for 12s, as seen at a merchant with a reputation discount. GetPrice, its
-- auction price from whichever source the player picked, answers from `auctionPrices`
-- ({ itemID = copper }); without that table it is absent, as before MINOR 26.
function FakeItemDB(oldBuyPrice, auctionPrices)
    local lib = {}
    function lib:IsReady()
        return true
    end
    if auctionPrices then
        function lib:GetPrice(itemID)
            return auctionPrices[itemID], auctionPrices[itemID] and { source = "auctionator" }
        end
    end
    local basePrices = { [501] = 25, [900] = 1600 }
    function lib:GetVendorBasePrice(itemID)
        return basePrices[itemID]
    end
    if not oldBuyPrice then
        function lib:GetVendorBuyPrice(itemID)
            if itemID == 900 then return 1200, { source = "merchant" } end
            return basePrices[itemID], { source = "vendor-static" }
        end
    end
    function lib:GetNpcPlaces(npcID)
        if npcID ~= 30 then return nil end
        return {
            kind = "npc",
            id = 30,
            name = "Brewer Ash",
            side = "H",
            places = {
                { uiMapID = 1429, count = 2, points = { { x = 40, y = 60 }, { x = 41, y = 61 } } },
                { instance = "Deadmines", count = 1 },
            },
        }
    end
    return lib
end

---The real LibForeverProfessions-1.0, from Libs/, loaded once and only when a test asks for it. Its
---files see nothing but what is in `env`: it is someone else's code, taken over automatically.
---@return table
local realForever
function RealForeverProfessions()
    if realForever then return realForever end
    local lib = {}
    local stub = setmetatable({
        NewLibrary = function()
            return lib
        end,
    }, {
        __call = function()
            return lib
        end,
    })
    local env = { LibStub = stub, math = math, string = string, table = table }
    for _, name in ipairs({ "assert", "ipairs", "pairs", "next", "select", "tonumber", "tostring", "type", "unpack" }) do
        env[name] = _G[name]
    end
    env.GetLocale = function()
        return "enUS"
    end
    env._G = env
    for _, file in ipairs(TOC_FILES) do
        if file:find("^Libs/LibForeverProfessions/") then setfenv(assert(loadfile(file)), env)() end
    end
    realForever = lib
    return lib
end

-- LibForeverProfessions-1.0, its functions answering as the real library's do. Alchemy 201 (item
-- 951) is sold by NPC 50 in Elwynn Forest and by NPC 51, which has no place; 203 (item 953) comes from everything
-- but a vendor; 204 (item 954) is sold by 51 alone; 205 has no recipe item; 206 (item 956) comes
-- from nowhere known; 200 is ProfessionDB's too; Cooking 199 (item 952) is sold by 50.
function FakeForeverProfessions()
    local deadmines = { key = "deadmines", map = 36, name = "Deadmines" }
    local npcs = { [50] = { "Forever Brewer", 1429, 0.5, 0.25 }, [51] = { "Lost Brewer" } }
    local function vendor(id)
        return { kind = "vendor", npc = id, name = npcs[id][1] }
    end
    local alchemy = {
        id = 171,
        name = "Alchemy",
        recipes = {
            { spell = 200, name = "Fiery Tonic", skill = 15, recipeItem = 950, reagents = { 500, 2 } },
            {
                spell = 201,
                name = "Trainer Tonic",
                skill = 5,
                item = 961,
                made = 5,
                recipeItem = 951,
                reagents = { 510, 1, 500, 3 },
            },
            { spell = 203, name = "Dropped Tonic", skill = 20, recipeItem = 953, reagents = { 500, 1 } },
            { spell = 204, name = "Lost Tonic", skill = 25, recipeItem = 954, reagents = { 500, 1 } },
            { spell = 205, name = "Taught Tonic", skill = 1, trainer = 10, reagents = { 500, 1 } },
            { spell = 206, name = "Riddle Tonic", skill = 30, recipeItem = 956, reagents = { 500, 1 } },
        },
    }
    local cooking = {
        id = 185,
        name = "Cooking",
        recipes = { { spell = 199, name = "Lib Stew", skill = 1, recipeItem = 952, reagents = { 500, 1 } } },
    }
    local sources = {
        [199] = { vendor(50) },
        [200] = { vendor(50) },
        [201] = { { kind = "trainer", cost = 10, trainers = {} }, vendor(50), vendor(51) },
        [203] = {
            { kind = "drop", npc = 60, name = "Edwin", instance = deadmines, chance = 12.5 },
            { kind = "drop", npc = 61, name = "Bandit", place = { uiMap = 1429, x = 0.1, y = 0.2 }, chance = 0.8 },
            { kind = "object", object = 62, name = "Old Chest" },
            { kind = "quest", quest = 63, name = "A Bitter Brew" },
            { kind = "world", count = 40 },
            { kind = "instance", instance = deadmines, loot = "shared" },
            { kind = "instance", instance = deadmines, loot = "trash" },
        },
        [204] = { { kind = "trainer", cost = 10, trainers = {} }, vendor(51) },
        [205] = { { kind = "trainer", cost = 10, trainers = {} } },
        [206] = {},
    }
    local lib = { asked = 0 }
    function lib:GetProfessions()
        return { alchemy, cooking }
    end
    function lib:GetRecipeTaughtBy(itemID)
        for _, profession in ipairs(self:GetProfessions()) do
            for _, recipe in ipairs(profession.recipes) do
                if recipe.recipeItem == itemID then return recipe, profession end
            end
        end
    end
    function lib:GetRecipeSources(recipe)
        self.asked = self.asked + 1
        return sources[recipe.spell]
    end
    function lib:GetNPC(id)
        if npcs[id] then return unpack(npcs[id]) end
    end
    -- A vendor sells 520 for 7c.
    function lib:GetVendorPrice(itemID)
        return itemID == 520 and 7 or nil
    end
    function lib:GetInstanceName(instance)
        return instance.name
    end
    function lib:IterateReagents(recipe)
        local i = -1
        return function()
            i = i + 2
            return recipe.reagents[i], recipe.reagents[i + 1]
        end
    end
    return lib
end

-- The professions' names in the client's language (enUS here), by skill line.
PROFESSION_NAMES = { [185] = "Cooking", [171] = "Alchemy", [129] = "First Aid" }

---@param opts table?
function NewClient(opts)
    opts = opts or {}
    -- opts.locale: the client's language. Recipe names exist for enUS and deDE; any other locale
    -- reads the English ones.
    local locale = opts.locale or "enUS"
    local spells = SPELLS[locale] or SPELLS.enUS
    function GetLocale()
        return locale
    end
    function GetBuildInfo()
        return "", "1", "", opts.era and 11509 or 16001
    end
    local client = {
        frames = {},
        printed = {},
        -- Where the player stands: a map and a position on it (0-1), or no position (nil pos:
        -- inside an instance).
        map = 1429,
        pos = { 0.5, 0.4 },
        shift = false,
        name = opts.name or "Kaldor",
        realm = "Camelot",
        class = opts.class or "HUNTER",
        faction = opts.faction or "Alliance",
        -- This character's professions: { skillLine, rank, max } per GetProfessions slot.
        professions = opts.professions or { { 185, 120, 150 } },
        -- Recipe spell IDs the spellbook knows.
        spellbook = {},
        -- The profession window: what it shows (nil when closed) and `learned` per recipe.
        tradeSkill = nil,
        inCombat = false,
    }

    function print(text)
        client.printed[#client.printed + 1] = text
    end
    DEFAULT_CHAT_FRAME = {
        AddMessage = function(_, text)
            client.printed[#client.printed + 1] = text
        end,
    }
    -- Errors a library catches and hands on (LibGoThere calls its providers in pcall).
    client.errors = {}
    function geterrorhandler()
        return function(err)
            client.errors[#client.errors + 1] = tostring(err)
        end
    end
    -- client.surname: Forever's second name, returned by UnitName as its second value; nil on
    -- a character without one. opts.separatorConst puts the client's separator constant in
    -- place, which the addon then uses instead of a plain space.
    client.surname = opts.surname
    function UnitName(unit)
        assert(unit == "player")
        return client.name, client.surname
    end
    Constants = opts.separatorConst
            and { CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = opts.separatorConst } }
        or nil
    function GetRealmName()
        return client.realm
    end
    function UnitClass()
        return client.class, client.class
    end
    function UnitFactionGroup()
        return client.faction, client.faction
    end
    function IsShiftKeyDown()
        return client.shift
    end
    RAID_CLASS_COLORS = { HUNTER = { colorStr = "ffaad372" }, MAGE = {} }

    -- Spell names: C_Spell on newer clients, GetSpellInfo with opts.oldSpellAPI, neither with
    -- opts.noSpellAPI.
    C_Spell, GetSpellInfo = nil, nil
    if opts.oldSpellAPI then
        function GetSpellInfo(id)
            return spells[id]
        end
    elseif not opts.noSpellAPI then
        C_Spell = {
            GetSpellName = function(id)
                return spells[id]
            end,
        }
    end

    -- The maps. CreateVector2D's vectors answer GetXY, as Vector2DMixin does.
    local function vector(x, y)
        return {
            x = x,
            y = y,
            GetXY = function(self)
                return self.x, self.y
            end,
        }
    end
    CreateVector2D = vector
    C_Map = {
        GetBestMapForUnit = function(unit)
            assert(unit == "player")
            return client.map
        end,
        GetPlayerMapPosition = function(mapID, unit)
            assert(unit == "player" and mapID == client.map)
            return client.pos and vector(client.pos[1], client.pos[2])
        end,
        GetWorldPosFromMapPos = function(mapID, position)
            local map = MAPS[mapID]
            if not map then return nil end
            return map.continent, vector(map.x + position.x * 1000, map.y + position.y * 1000)
        end,
        GetMapInfo = function(mapID)
            local map = MAPS[mapID]
            return map and { mapID = mapID, name = map.name }
        end,
    }

    -- The professions and recipes. GetProfessions returns a slot per profession, with gaps
    -- (nil) like the client's; opts.noProfessionAPI leaves both globals out, and so does Classic
    -- Era (opts.era), which has the skill lines instead (below).
    if opts.noProfessionAPI or opts.era then
        GetProfessions, GetProfessionInfo = nil, nil
    else
        function GetProfessions()
            local slots = {}
            for i, profession in ipairs(client.professions) do
                slots[i == 1 and 5 or i] = i
            end
            return slots[1], slots[2], slots[3], slots[4], slots[5], slots[6], slots[7]
        end
        function GetProfessionInfo(index)
            local p = client.professions[index]
            return "Cooking", 133971, p[2], p[3], 0, 0, p[1]
        end
    end
    C_SpellBook, IsSpellKnown = nil, nil
    local function isKnown(id)
        return client.spellbook[id] == true
    end
    if opts.oldSpellbookAPI then
        IsSpellKnown = isKnown
    elseif not opts.noSpellbookAPI then
        C_SpellBook = { IsSpellKnown = isKnown }
    end
    -- Classic Era (opts.era): the skill lines (GetNumSkillLines, GetSkillLineInfo) hold the
    -- professions, by their names in the client's language; client.skillLines lists them as
    -- { name, rank, max } or { name, header = true }, by default a "Professions" header and
    -- client.professions under it. C_TradeSkillUI only names a skill line, and the profession window
    -- is the old one: client.tradeSkill = { line = name, rows = { { header = name } or
    -- { recipe = spellID } } }, nil while closed.
    GetNumSkillLines, GetSkillLineInfo, GetTradeSkillLine = nil, nil, nil
    GetNumTradeSkills, GetTradeSkillInfo, GetTradeSkillRecipeLink = nil, nil, nil
    if opts.era then
        local function skillLines()
            if client.skillLines then return client.skillLines end
            local lines = { { "Professions", header = true } }
            for _, p in ipairs(client.professions) do
                lines[#lines + 1] = { PROFESSION_NAMES[p[1]], p[2], p[3] }
            end
            return lines
        end
        function GetNumSkillLines()
            return #skillLines()
        end
        function GetSkillLineInfo(index)
            local line = skillLines()[index]
            if line.header then return line[1], true, true, 0, 0, 0, 0 end
            return line[1], false, false, line[2], 0, 0, line[3]
        end
        C_TradeSkillUI = {
            -- client.namesPending: the client cannot name a profession yet, as early in a login.
            GetTradeSkillDisplayName = function(skillLine)
                if client.namesPending then return "" end
                return PROFESSION_NAMES[skillLine] or ""
            end,
        }
        -- Closed, the client names no profession: "UNKNOWN".
        function GetTradeSkillLine()
            if not client.tradeSkill then return "UNKNOWN", 0, 0 end
            return client.tradeSkill.line, 0, 0
        end
        function GetNumTradeSkills()
            return client.tradeSkill and #client.tradeSkill.rows or 0
        end
        function GetTradeSkillInfo(index)
            local row = client.tradeSkill.rows[index]
            if row.header then return row.header, "header" end
            return "Recipe " .. row.recipe, "optimal"
        end
        function GetTradeSkillRecipeLink(index)
            local row = client.tradeSkill.rows[index]
            if not row.recipe then return nil end
            return "|cffffd000|Henchant:" .. row.recipe .. "|h[Recipe " .. row.recipe .. "]|h|r"
        end
    -- client.tradeSkill: { professionID, parentProfessionID, ready, linked, npc, learned = {id = bool} }.
    elseif opts.noTradeSkillAPI then
        C_TradeSkillUI = nil
    else
        C_TradeSkillUI = {
            GetBaseProfessionInfo = function()
                local t = client.tradeSkill
                return t and { professionID = t.professionID, parentProfessionID = t.parentProfessionID }
            end,
            GetRecipeInfo = function(id)
                local learned = client.tradeSkill and client.tradeSkill.learned[id]
                if learned == nil then return nil end
                return { recipeID = id, learned = learned }
            end,
            IsTradeSkillReady = function()
                return client.tradeSkill ~= nil and client.tradeSkill.ready ~= false
            end,
            IsTradeSkillLinked = function()
                return client.tradeSkill ~= nil and client.tradeSkill.linked == true
            end,
            IsNPCCrafting = function()
                return client.tradeSkill ~= nil and client.tradeSkill.npc == true
            end,
            GetProfessionInfoBySkillLineID = function(skill)
                if skill == 185 then return { professionName = "Cooking" } end
                return { professionName = "" }
            end,
        }
        if opts.noTradeSkillReady then C_TradeSkillUI.IsTradeSkillReady = nil end
    end

    -- Layout calls only matter to the real UI; they do nothing here. A region keeps what tests
    -- read back: text, shown state, points and checked state.
    local function noop() end
    local Region = {}
    local OPTIONAL = { Text = true, text = true, Low = true, High = true, SetObeyStepOnDrag = true, RefreshData = true }
    Region.__index = function(_, key)
        if OPTIONAL[key] then return Region[key] end
        return Region[key] or noop
    end
    function Region:SetText(text)
        self.text = text
    end
    function Region:GetText()
        return self.text
    end
    function Region:Show()
        self.shown = true
    end
    function Region:Hide()
        self.shown = false
    end
    function Region:IsShown()
        return self.shown
    end
    function Region:SetPoint(...)
        self.points[#self.points + 1] = { ... }
    end
    function Region:SetWidth(width)
        self.width = width
    end
    function Region:SetHeight(height)
        self.height = height
    end
    function Region:SetScrollChild(child)
        self.scrollChild = child
    end
    local function newRegion(fields)
        fields = fields or { shown = true }
        fields.points = {}
        return setmetatable(fields, Region)
    end
    function Region:CreateFontString()
        return newRegion()
    end
    function Region:CreateTexture(_, layer)
        return newRegion({ shown = true, layer = layer })
    end
    function Region:SetColorTexture(r, g, b, a)
        self.color = { r, g, b, a }
    end

    -- hooksecurefunc on a table: the hook runs after the original, with the same arguments.
    function hooksecurefunc(target, method, hook)
        local original = target[method]
        target[method] = function(...)
            local result = original(...)
            hook(...)
            return result
        end
    end
    -- Money as text: "1g 2s 3c", leaving out a zero part. Only through C_CurrencyInfo: the global
    -- GetCoinTextureString exists only while Blizzard's deprecated scripts are loaded.
    GetCoinTextureString = nil
    C_CurrencyInfo = {
        GetCoinTextureString = function(copper)
            local parts = {}
            local gold, silver, rest = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
            if gold > 0 then parts[#parts + 1] = gold .. "g" end
            if silver > 0 then parts[#parts + 1] = silver .. "s" end
            if rest > 0 or #parts == 0 then parts[#parts + 1] = rest .. "c" end
            return table.concat(parts, " ")
        end,
    }
    -- An event the client does not know is an error, as in the game: WoW: Forever has no
    -- TRADE_SKILL_UPDATE (Classic Era's old profession window). C_EventUtils.IsEventValid says.
    local unknownEvents = opts.era and {} or { TRADE_SKILL_UPDATE = true }
    function Region:RegisterEvent(event)
        if unknownEvents[event] then error('Attempt to register unknown event "' .. event .. '"') end
        self.events[event] = true
    end
    C_EventUtils = {
        IsEventValid = function(event)
            return not unknownEvents[event]
        end,
    }
    function Region:UnregisterEvent(event)
        self.events[event] = nil
    end
    function Region:SetScript(script, handler)
        self.scripts[script] = handler
    end
    function Region:HookScript(script, handler)
        local hooks = self.hooks[script] or {}
        self.hooks[script] = hooks
        hooks[#hooks + 1] = handler
    end
    function Region:HighlightText(from, to)
        self.highlight = { from, to }
    end

    function CreateFrame(kind, name, parent)
        local frame = newRegion({ kind = kind, parent = parent, events = {}, scripts = {}, hooks = {}, shown = true })
        client.frames[#client.frames + 1] = frame
        if name then _G[name] = frame end
        -- Like UICheckButtonTemplate: a checked state and its label as the Text parentKey, or as
        -- `text` on older clients (opts.oldCheckButton).
        if kind == "CheckButton" then
            local label = newRegion()
            if opts.oldCheckButton then
                frame.text = label
            else
                frame.Text = label
            end
            function frame:SetChecked(checked)
                self.checked = checked and true or false
            end
            -- Some clients answer 1/nil rather than true/false.
            function frame:GetChecked()
                return self.checked and 1 or nil
            end
        end
        -- Like WowStyle1DropdownTemplate: SetupMenu keeps what fills the menu, and each time it is
        -- filled (GenerateMenu) its radio buttons are in frame.radios by what they choose.
        if kind == "DropdownButton" then
            function frame:GenerateMenu()
                self.radios = {}
                local radios = self.radios
                self.generator(self, {
                    CreateRadio = function(_, text, IsSelected, SetSelected, data)
                        local radio = { text = text, enabled = true }
                        function radio:SetEnabled(enabled)
                            self.enabled = enabled
                        end
                        function radio.selected()
                            return IsSelected(data)
                        end
                        function radio.click()
                            SetSelected(data)
                        end
                        radios[data] = radio
                        return radio
                    end,
                })
            end
            function frame:SetupMenu(generator)
                self.generator = generator
                self:GenerateMenu()
            end
        end
        -- Like OptionsSliderTemplate: its labels as parentKeys, or with opts.oldSlider only as
        -- global names ($parentText, ...) and without SetObeyStepOnDrag. SetValue reports a
        -- change through OnValueChanged, as the client does.
        if kind == "Slider" then
            local text, low, high = newRegion(), newRegion(), newRegion()
            if opts.oldSlider then
                _G[name .. "Text"], _G[name .. "Low"], _G[name .. "High"] = text, low, high
            else
                frame.Text, frame.Low, frame.High = text, low, high
                function frame:SetObeyStepOnDrag(obey)
                    self.obeyStep = obey
                end
            end
            function frame:SetValue(value)
                if value == self.value then return end
                self.value = value
                if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, value) end
            end
        end
        return frame
    end
    UIParent = newRegion()

    -- The tooltips. A tooltip keeps its lines as { left, right, r, g, b }; hover() shows an item
    -- in one the way the client does: cleared (OnTooltipCleared), then the item's own lines, then
    -- the post-calls (TooltipDataProcessor) or OnTooltipSetItem (opts.oldTooltips).
    -- RefreshData (absent with opts.noRefresh) rebuilds what it shows.
    local postCalls = {}
    local function runHooks(tooltip, script, ...)
        for _, hook in ipairs(tooltip.hooks[script] or {}) do
            hook(tooltip, ...)
        end
    end
    local function newTooltip()
        local tooltip = newRegion({ kind = "GameTooltip", events = {}, scripts = {}, hooks = {}, shown = false })
        tooltip.lines = {}
        function tooltip:AddLine(text, r, g, b)
            self.lines[#self.lines + 1] = { text, nil, r, g, b }
        end
        function tooltip:AddDoubleLine(left, right, r, g, b)
            self.lines[#self.lines + 1] = { left, right, r, g, b }
        end
        function tooltip:GetItem()
            if not self.itemID then return nil, nil end
            return "Item " .. self.itemID, "|cffffffff|Hitem:" .. self.itemID .. "::::::::60:::::|h[Item]|h|r"
        end
        function tooltip:ClearLines()
            self.lines = {}
            runHooks(self, "OnTooltipCleared")
        end
        function tooltip:SetItem(itemID)
            self:ClearLines()
            self.itemID = itemID
            self.shown = true
            self:AddLine("Item " .. tostring(itemID))
            if opts.oldTooltips then
                runHooks(self, "OnTooltipSetItem")
            else
                for _, fn in ipairs(postCalls) do
                    fn(self, itemID and { id = itemID, type = 0 } or nil)
                end
            end
        end
        if not opts.noRefresh then
            function tooltip:RefreshData()
                self:SetItem(self.itemID)
            end
        end
        ---The tooltip's lines as text, left and right joined by " | ".
        function tooltip:texts()
            local out = {}
            for _, line in ipairs(self.lines) do
                out[#out + 1] = line[2] and (line[1] .. " | " .. line[2]) or line[1]
            end
            return out
        end
        return tooltip
    end
    GameTooltip, ItemRefTooltip = newTooltip(), newTooltip()
    Enum = { TooltipDataType = { Item = 0, Spell = 1 } }
    if opts.oldTooltips then
        TooltipDataProcessor = nil
    else
        TooltipDataProcessor = {
            AddTooltipPostCall = function(kind, fn)
                assert(kind == Enum.TooltipDataType.Item, "only item tooltips are hooked")
                postCalls[#postCalls + 1] = fn
            end,
        }
    end

    -- The .toc's "## Key: value" lines (read by tests/helper.lua), plus opts.metadata on top:
    -- through C_AddOns, or the global where C_AddOns does not have it (opts.noAddOnsAPI).
    local function getMetadata(name, key)
        if name ~= "RecipeHound" then return nil end
        if opts.metadata and opts.metadata[key] ~= nil then return opts.metadata[key] or nil end
        return TOC_METADATA[key]
    end
    -- Which addons are there and loaded: MoveFast with opts.moveFast.
    local function present(name)
        return name == "MoveFast" and opts.moveFast == true
    end
    if opts.noAddOnsAPI then
        C_AddOns, GetAddOnMetadata = { DoesAddOnExist = present, IsAddOnLoaded = present }, getMetadata
    else
        C_AddOns, GetAddOnMetadata =
            { GetAddOnMetadata = getMetadata, DoesAddOnExist = present, IsAddOnLoaded = present }, nil
    end

    function InCombatLockdown()
        return client.inCombat == true
    end
    client.time = 100
    function GetTime()
        return client.time
    end
    -- client.bags: item ID -> count. client.items: the items the client has loaded, item ID ->
    -- name (their links come out green, as an uncommon item's); client.itemRequests: the item IDs
    -- asked for; client.icons: item ID -> icon file ID, which the client knows without loading
    -- the item. C_Item absent with opts.noItemAPI; with opts.oldItemAPI only the global
    -- GetItemInfo.
    client.bags, client.items, client.itemRequests, client.icons = {}, {}, {}, {}
    local function getItemInfo(itemID)
        local name = client.items[itemID]
        if not name then return nil end
        return name, "|cff1eff00|Hitem:" .. itemID .. "::::::::60:::::|h[" .. name .. "]|h|r"
    end
    C_Item, GetItemInfo = nil, nil
    if opts.oldItemAPI then
        GetItemInfo = getItemInfo
    elseif not opts.noItemAPI then
        C_Item = {
            GetItemCount = function(itemID)
                return client.bags[itemID] or 0
            end,
            GetItemInfo = getItemInfo,
            GetItemIconByID = function(itemID)
                return client.icons[itemID]
            end,
            RequestLoadItemDataByID = function(itemID)
                client.itemRequests[#client.itemRequests + 1] = itemID
            end,
        }
    end
    -- opts.currencies: what the client says of a currency, by its ID; nothing without it.
    C_CurrencyInfo.GetCurrencyInfo = function(id)
        return opts.currencies and opts.currencies[id]
    end
    MAP_PIN_HYPERLINK = opts.mapPinText

    -- MoveFast (opts.moveFast): the parts the addon uses. Its router plans to the dest point
    -- nearest the player on the same continent, at 7 yards a second plus 30 seconds; nil and a
    -- reason without a position or a point on this continent; it errors with client.mfFail.
    -- client.mfPlans counts plans, client.mfScans flight path scans, client.mfStarted the routes
    -- started (Tracker:Start errors with client.mfStartFails).
    MoveFast = nil
    if opts.moveFast then
        client.mfPlans, client.mfScans, client.mfStarted = 0, 0, {}
        local mf = { Router = { nodes = {} }, Map = {}, Tracker = {}, Recorder = {} }
        function mf.Map:Point(mapID, x, y)
            local map = MAPS[mapID]
            if not map then return nil end
            return { map = mapID, cont = map.continent, wx = map.x + x * 10, wy = map.y + y * 10 }
        end
        function mf.Router:Route(start, dest, routeOpts)
            assert(start == nil, "from the player")
            client.mfPlans = client.mfPlans + 1
            if client.mfFail then error("MoveFast broke") end
            if not client.pos then return nil, "Can't read your position here." end
            local here = MAPS[client.map]
            local px, py = here.x + client.pos[1] * 1000, here.y + client.pos[2] * 1000
            local best, bestDistance
            for _, point in ipairs(dest.points) do
                if point.cont == here.continent then
                    local d = math.sqrt((point.wx - px) ^ 2 + (point.wy - py) ^ 2)
                    if not bestDistance or d < bestDistance then
                        best, bestDistance = point, d
                    end
                end
            end
            if not best then return nil, "No route found." end
            return { total = bestDistance / 7 + 30, dest = { name = best.label }, steps = {}, opts = routeOpts }
        end
        function mf.Tracker:Start(route)
            if client.mfStartFails then error("tracker broke") end
            client.mfStarted[#client.mfStarted + 1] = route
        end
        function mf.Recorder:ScanKnown()
            client.mfScans = client.mfScans + 1
        end
        MoveFast = mf
    end
    -- The settings window: client.categories holds what was registered, client.opened the IDs
    -- of the categories opened.
    client.categories, client.opened = {}, {}
    Settings = {
        RegisterCanvasLayoutCategory = function(frame, name)
            local category = { frame = frame, name = name }
            function category:GetID()
                return self.name
            end
            return category
        end,
        RegisterAddOnCategory = function(category)
            client.categories[#client.categories + 1] = category
        end,
        OpenToCategory = function(id)
            client.opened[#client.opened + 1] = id
        end,
    }

    SlashCmdList = {}
    RecipeHoundDB = opts.savedDB

    -- The files the client loads, from Classic Era's .toc with opts.era, else WoW: Forever's:
    -- client.loaded.
    local ns = {}
    client.loaded = opts.era and ERA_TOC_FILES or TOC_FILES
    for _, file in ipairs(client.loaded) do
        -- opts.foreverDB says which one of these a client has, below.
        if not file:find("^Libs/LibForeverProfessions/") then
            local chunk = assert(loadfile(file))
            chunk("RecipeHound", ns)
        end
    end
    if not opts.realData then
        local fixture = Fixture()
        ns.Data.recipes, ns.Data.npcs = fixture.recipes, fixture.npcs
    end
    client.ns = ns

    -- The libraries the other professions come from, faked through LibStub: opts.professionDB,
    -- opts.itemDB and opts.foreverDB. LibStub outlives a client, so every client sets or clears all.
    LibStub.libs["LibForeverProfessions-1.0"] = opts.foreverDB == "real" and RealForeverProfessions()
        or opts.foreverDB and FakeForeverProfessions()
        or nil
    LibStub.libs["LibProfessionDB-1.0"] = opts.professionDB and FakeProfessionDB(opts.onlyHiddenSellers) or nil
    LibStub.libs["LibItemDB-1.0"] = opts.itemDB and FakeItemDB(opts.oldBuyPrice, opts.itemDBPrices) or nil

    -- SourceSeekDB (opts.sourceSeek), a global table.
    SourceSeekDB = opts.sourceSeek

    -- Auctionator (opts.auctionator = { auction = {itemID = copper}, vendor = {itemID = copper} }):
    -- its API's last-scan and vendor prices. client.auctionatorCallers: the caller IDs it was given.
    Auctionator = nil
    client.auctionatorCallers = {}
    if opts.auctionator then
        local prices = opts.auctionator
        local function caller(id)
            client.auctionatorCallers[#client.auctionatorCallers + 1] = id
        end
        Auctionator = {
            API = {
                v1 = {
                    GetAuctionPriceByItemID = function(id, itemID)
                        caller(id)
                        return prices.auction and prices.auction[itemID]
                    end,
                    GetVendorPriceByItemID = function(id, itemID)
                        caller(id)
                        return prices.vendor and prices.vendor[itemID]
                    end,
                },
            },
        }
    end

    -- The auction house's browse list (Blizzard_AuctionHouseUI, loaded on demand; absent on
    -- Classic Era). client:openAuctionHouse(rows) loads it with lines showing { itemID, minPrice }
    -- each; client:updateAuctionHouse(rows) shows other results in the same lines, as the
    -- ScrollBox reuses them. As in the client, the list's data provider holds indexes: a line's
    -- element data is its index, and the table builder puts the browse result in line.rowData
    -- (false here for a line without one, since a region answers a missing key with a function).
    AuctionHouseFrame = nil
    client.ahLines = {}
    function client:updateAuctionHouse(rows)
        for i, row in ipairs(rows) do
            local line = self.ahLines[i] or newRegion()
            self.ahLines[i] = line
            line.rowData = row[1] and { itemKey = { itemID = row[1] }, minPrice = row[2] } or false
        end
        for i = #rows + 1, #self.ahLines do
            self.ahLines[i].rowData = false
        end
        AuctionHouseFrame.BrowseResultsFrame.ItemList.ScrollBox:Update()
        return self
    end
    -- The results of a search, as Blizzard's AuctionHouseBrowseResultsFrameMixin keeps them: the
    -- client delivers them in pages, a first page replaces the list and a next one is appended to
    -- it, and the list is drawn before a hook on UpdateBrowseResults runs.
    client.ahPages, client.ahLoaded, client.ahRequests = {}, {}, 0
    function wipe(tbl)
        for key in pairs(tbl) do
            tbl[key] = nil
        end
        return tbl
    end
    AUCTION_CATEGORY_RECIPES = "Recipes"
    AuctionCategories = { { name = "Weapons" }, { name = "Recipes" } }
    client.menus = {}
    Menu = {
        ModifyMenu = function(tag, callback)
            client.menus[tag] = callback
        end,
    }
    C_AuctionHouse = {
        GetBrowseResults = function()
            local copy = {}
            for i, result in ipairs(client.ahLoaded) do
                copy[i] = result
            end
            return copy
        end,
        HasFullBrowseResults = function()
            return #client.ahPages == 0
        end,
        IsThrottledMessageSystemReady = function()
            return not client.ahBusy
        end,
        RequestMoreBrowseResults = function()
            client.ahRequests = client.ahRequests + 1
        end,
    }
    local function auctionResults(rows)
        local results = {}
        for i, row in ipairs(rows) do
            results[i] = { itemKey = { itemID = row[1] }, minPrice = row[2] }
        end
        return results
    end
    local function NewBrowseFrame(scrollBox)
        local browse = newRegion({ shown = true, hooks = {}, browseResults = {}, searchStarted = false })
        browse.ItemList = { ScrollBox = scrollBox, drawn = {} }
        function browse.ItemList:RefreshScrollFrame()
            self.drawn = {}
            for i, result in ipairs(browse.browseResults) do
                self.drawn[i] = result.itemKey.itemID
            end
        end
        -- The client draws it on the next frame; here a test calls RefreshScrollFrame for that.
        function browse.ItemList:DirtyScrollFrame()
            self.dirty = true
        end
        function browse.ItemList:SetRefreshCallback(callback)
            self.refreshCallback = callback
        end
        function browse:IsVisible()
            return self.shown
        end
        function browse:UpdateBrowseResults(added)
            self.searchStarted = true
            if added then
                for _, result in ipairs(added) do
                    self.browseResults[#self.browseResults + 1] = result
                end
            else
                self.browseResults = C_AuctionHouse.GetBrowseResults()
            end
            self.ItemList:SetRefreshCallback(C_AuctionHouse.RequestMoreBrowseResults)
            self.ItemList:RefreshScrollFrame()
        end
        return browse
    end
    -- The search bar hides the filter button's red cross when Blizzard's own filters are default.
    local function NewSearchBar()
        local bar = newRegion({ shown = true, hooks = {} })
        bar.FilterButton = newRegion({ shown = true, ClearFiltersButton = newRegion({ shown = false }) })
        function bar:UpdateClearFiltersButton()
            self.FilterButton.ClearFiltersButton:Hide()
        end
        -- Which category each search asked for; the same results arrive again.
        client.ahSearches = {}
        function bar:StartSearch()
            client.ahSearches[#client.ahSearches + 1] = AuctionHouseFrame.CategoriesList.category
            AuctionHouseFrame.BrowseResultsFrame:UpdateBrowseResults()
        end
        function bar.FilterButton:Reset()
            self.ClearFiltersButton:Hide()
        end
        return bar
    end
    -- The ScrollBox has no view until the item list's Init, and it updates once before that, when
    -- the AH is first shown: ForEachFrame then errors, as it calls GetView():ForEachFrame.
    function client:openAuctionHouse(rows)
        local scrollBox = {}
        local view
        function scrollBox:Update() end
        function scrollBox:GetView()
            return view
        end
        function scrollBox:ForEachFrame(fn)
            return self:GetView():ForEachFrame(fn)
        end
        AuctionHouseFrame = {
            BrowseResultsFrame = NewBrowseFrame(scrollBox),
            SearchBar = NewSearchBar(),
            isDisplayingFavorites = false,
        }
        -- The categories on the left: a search sends the selected one to the server.
        AuctionHouseFrame.CategoriesList = {
            GetSelectedCategory = function(list)
                return list.category, list.subCategory
            end,
            SetSelectedCategory = function(list, category, subCategory)
                list.category, list.subCategory = category, subCategory
            end,
        }
        self:fire("ADDON_LOADED", "Blizzard_AuctionHouseUI")
        scrollBox:Update()
        view = {
            ForEachFrame = function(_, fn)
                for index, line in ipairs(client.ahLines) do
                    fn(line, index)
                end
            end,
        }
        return self:updateAuctionHouse(rows)
    end
    ---Searches the AH: each argument is a page of { itemID, minPrice } rows. The first arrives at
    ---once, the others one by one with client:nextAuctionPage(), when the list asked for more.
    function client:searchAuctionHouse(...)
        self.ahPages, self.ahLoaded, self.ahRequests = { ... }, {}, 0
        local first = auctionResults(table.remove(self.ahPages, 1))
        for _, result in ipairs(first) do
            self.ahLoaded[#self.ahLoaded + 1] = result
        end
        AuctionHouseFrame.BrowseResultsFrame:UpdateBrowseResults()
        return self
    end
    function client:nextAuctionPage()
        local added = auctionResults(table.remove(self.ahPages, 1))
        for _, result in ipairs(added) do
            self.ahLoaded[#self.ahLoaded + 1] = result
        end
        AuctionHouseFrame.BrowseResultsFrame:UpdateBrowseResults(added)
        return self
    end
    ---The item IDs the browse list shows, in order: what its last refresh drew.
    function client:auctionItems()
        return AuctionHouseFrame.BrowseResultsFrame.ItemList.drawn
    end
    ---Opens the AH's filter menu: what the addon added, as { text, title = true } or, for a
    ---checkbox, { text, checked, click }.
    function client:auctionFilterMenu()
        local entries = {}
        local root = {}
        function root:CreateTitle(text)
            entries[#entries + 1] = { text = text, title = true }
        end
        function root:CreateCheckbox(text, isSelected, setSelected, data)
            entries[#entries + 1] = {
                text = text,
                checked = isSelected(data),
                click = function()
                    setSelected(data)
                end,
            }
        end
        self.menus.MENU_AUCTION_HOUSE_SEARCH_FILTER(AuctionHouseFrame.SearchBar.FilterButton, root)
        return entries
    end
    ---Clicks the checkbox with this text in the AH's filter menu.
    function client:toggleAuctionFilter(text)
        for _, entry in ipairs(self:auctionFilterMenu()) do
            if entry.text == text and entry.click then
                entry.click()
                return self
            end
        end
        error("no filter " .. text)
    end
    ---The gold tint on AH line i, or nil when it has none or it is hidden.
    function client:ahTint(i)
        local tint = self.ns.DealTints and self.ns.DealTints[self.ahLines[i]]
        return tint and tint.shown and tint or nil
    end

    ---Delivers an event to every frame registered for it.
    function client:fire(event, ...)
        for _, frame in ipairs(self.frames) do
            if frame.events[event] and frame.scripts.OnEvent then frame.scripts.OnEvent(frame, event, ...) end
        end
        return self
    end

    ---What the client does at login: ADDON_LOADED for each addon, then PLAYER_LOGIN.
    function client:login()
        self:fire("ADDON_LOADED", "SomeOtherAddon")
        self:fire("ADDON_LOADED", "RecipeHound")
        return self:fire("PLAYER_LOGIN")
    end

    ---Shows an item in GameTooltip (or `tooltip`) and returns that tooltip's lines as text.
    function client:hover(itemID, tooltip)
        tooltip = tooltip or GameTooltip
        tooltip:SetItem(itemID)
        return tooltip:texts()
    end

    ---Presses (true) or lets go of (false) the left Shift key.
    function client:setShift(down)
        self.shift = down
        return self:fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    end

    function client:slash(message)
        SlashCmdList.RECIPEHOUND(message)
        return self
    end

    function client:printedContains(text)
        for _, line in ipairs(self.printed) do
            if line:find(text, 1, true) then return true end
        end
        return false
    end

    return client
end

function Saved()
    return RecipeHoundDB
end

---Whether a list holds `value`.
function Contains(list, value)
    for _, item in ipairs(list) do
        if item == value then return true end
    end
    return false
end

---Whether a list of tooltip lines has one containing `text`.
---A table's keys, sorted.
function Keys(map)
    local keys = {}
    for key in pairs(map) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    return keys
end

function HasLine(lines, text)
    for _, line in ipairs(lines) do
        if line:find(text, 1, true) then return true end
    end
    return false
end

---A saved character, as another login would have left it.
function Alt(name, fields)
    local character =
        { name = name, realm = "Camelot", class = "MAGE", faction = "Alliance", professions = {}, known = {} }
    for key, value in pairs(fields or {}) do
        character[key] = value
    end
    return character
end
