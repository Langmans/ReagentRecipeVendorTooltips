local _, ns = ...

-- What each of the player's characters knows, saved account-wide in ns.db.characters keyed
-- "Name-Realm" (the name alone on WoW: Forever, see CharacterKey), so a tooltip on one character can say which of the others knows a recipe or could
-- learn it, and which faction's vendors they could buy from.
--
-- Per character: name, realm, class file, faction, professions (skill line -> rank and maximum,
-- from GetProfessions, or on Classic Era from the skill lines) and known (recipe spell ID -> true
-- or false). What a character knows is learned three ways, because no single one is complete:
--   - C_SpellBook.IsSpellKnown at login: a true is reliable, a false proves nothing (a crafting
--     recipe need not count as a known spell), so only trues are stored;
--   - the profession window: on WoW: Forever C_TradeSkillUI.GetRecipeInfo gives `learned` for
--     every recipe of the profession it shows, true or false, once the window's data is ready;
--     Classic Era's window lists only the known ones, so it gives trues alone;
--   - NEW_RECIPE_LEARNED, the moment a recipe is learned.
-- A recipe nothing has answered for is not known as far as the addon can tell.

---This character's full name. Forever gives characters a surname: UnitName("player") then
---returns it as its second value (where other clients return no realm for the player), and the
---client joins the two with CHARACTERNAME_SURNAME_SEPARATOR, as NameUtil.GetUnitFullName does.
---Two characters can share a first name, so the surname belongs in the key.
---@return string
function ns.PlayerName()
    local name, surname = UnitName("player")
    if not surname or surname == "" then return name end
    ---@type {CHARACTERNAME_SURNAME_SEPARATOR: string}?
    local consts = Constants and Constants.CharacterNameSeparatorConsts
    local separator = consts and consts.CHARACTERNAME_SURNAME_SEPARATOR or " "
    return name .. separator .. surname
end

---The key of the character the player is on: "Name-Realm", or the name alone on a client without
---realms. WoW: Forever groups players by ruleset (PvE, PvP, RP) instead of realm and gives addons an
---empty realm name; a full name is unique in the whole region there.
---@return string
function ns.CharacterKey()
    local realm = GetRealmName()
    if realm == "" then return ns.PlayerName() end
    return ns.PlayerName() .. "-" .. realm
end

---Folds a saved entry into another one of the same character: known by either, the higher skill.
---@param into ReagentRecipeVendorTooltipsCharacter
---@param from ReagentRecipeVendorTooltipsCharacter
local function Merge(into, from)
    for recipeID, known in pairs(from.known) do
        if known then into.known[recipeID] = true end
    end
    for skill, profession in pairs(from.professions) do
        local kept = into.professions[skill]
        if not kept or kept.rank < profession.rank then into.professions[skill] = profession end
    end
end

---Creates or repairs this character's entry, drops broken entries, and gives every entry its
---professions and known tables. Called on ADDON_LOADED, after LoadSettings. On a client without
---realms every entry is keyed by its name, so entries saved under a realm merge into one.
function ns.LoadCharacter()
    local characters = ns.Characters()
    local realmless = GetRealmName() == ""
    ---@type string[]
    local keys = {}
    for key, character in pairs(characters) do
        if
            type(character) ~= "table"
            or type(character.name) ~= "string"
            or type(character.realm) ~= "string"
            or (character.realm == "" and not realmless)
        then
            characters[key] = nil
        else
            if type(character.professions) ~= "table" then character.professions = {} end
            if type(character.known) ~= "table" then character.known = {} end
            keys[#keys + 1] = key
        end
    end
    if realmless then
        for _, key in ipairs(keys) do
            local character = characters[key]
            characters[key] = nil
            character.realm = ""
            local kept = characters[character.name]
            if kept then
                Merge(kept, character)
            else
                characters[character.name] = character
            end
        end
    end
    local key = ns.CharacterKey()
    local me = characters[key] or { professions = {}, known = {} }
    characters[key] = me
    me.name = ns.PlayerName()
    me.realm = GetRealmName()
    local _, class = UnitClass("player")
    me.class = class
    me.faction = UnitFactionGroup("player")
    ns.meKey, ns.me = key, me
end

---A profession's name in the client's language, by skill line; nil where the client cannot say.
---WoW: Forever answers through GetProfessionInfoBySkillLineID, Classic Era through
---GetTradeSkillDisplayName.
---@param skill number
---@return string?
function ns.ProfessionName(skill)
    local api = C_TradeSkillUI
    if not api then return nil end
    ---@type string?
    local name
    if api.GetProfessionInfoBySkillLineID then
        ---@diagnostic disable-next-line: wrong-flavor-api
        local info = api.GetProfessionInfoBySkillLineID(skill)
        name = info and info.professionName
    elseif api.GetTradeSkillDisplayName then
        name = api.GetTradeSkillDisplayName(skill)
    end
    if name and name ~= "" then return name end
    return nil
end

-- The data's professions by their names in the client's language: Classic Era names a profession
-- in its skill lines and its profession window, not by skill line. Filled on use, and complete
-- once every profession of the data has its name; until then a lookup asks the client again for
-- the missing ones, as a client early in a login may not name them yet.
---@type table<string, number>
local skillByName = {}
local namesComplete = false

---Calls a function for every recipe the addon knows, sold by a vendor or not.
---@param fn fun(recipeID: number, skill: number)
local function ForEveryRecipe(fn)
    for recipeID, recipe in pairs(ns.Data.recipes) do
        fn(recipeID, recipe.skill)
    end
    for recipeID, recipe in pairs(ns.Data.others) do
        fn(recipeID, recipe.skill)
    end
end

---The skill line of the data's profession with this name, or nil.
---@param name string
---@return number?
local function SkillLineNamed(name)
    if not namesComplete then
        namesComplete = true
        for _, recipe in pairs(ns.Data.recipes) do
            local professionName = ns.ProfessionName(recipe.skill)
            if professionName then
                skillByName[professionName] = recipe.skill
            else
                namesComplete = false
            end
        end
    end
    return skillByName[name]
end

---Reads this character's professions and their skill: on WoW: Forever from GetProfessions, which
---returns up to seven indexes with gaps (no second profession, no archaeology), hence the fixed
---loop; on Classic Era from the skill lines, by name, the headers and the skills that are no
---profession of the data left out. Classic Era has a GetProfessions too, which answers nothing:
---a client whose GetProfessions gives no profession is asked for its skill lines.
function ns.ReadProfessions()
    if not (GetProfessions and GetProfessionInfo) and not (GetNumSkillLines and GetSkillLineInfo) then return end
    ---@type table<number, ReagentRecipeVendorTooltipsProfession>
    local professions = {}
    if GetProfessions and GetProfessionInfo then
        local indexes = { GetProfessions() }
        for slot = 1, 7 do
            local index = indexes[slot]
            if index then
                local _, _, rank, maxRank, _, _, skillLine = GetProfessionInfo(index)
                if skillLine then professions[skillLine] = { rank = rank, max = maxRank } end
            end
        end
    end
    if not next(professions) and GetNumSkillLines and GetSkillLineInfo then
        for index = 1, GetNumSkillLines() do
            local name, isHeader, _, rank, _, _, maxRank = GetSkillLineInfo(index)
            local skill = not isHeader and SkillLineNamed(name)
            if skill then professions[skill] = { rank = rank, max = maxRank } end
        end
    end
    ns.me.professions = professions
end

---Marks every recipe the spellbook says this character knows.
function ns.ScanSpellbook()
    local isKnown = C_SpellBook and C_SpellBook.IsSpellKnown or IsSpellKnown
    if not isKnown then return end
    ForEveryRecipe(function(recipeID)
        if isKnown(recipeID) then ns.me.known[recipeID] = true end
    end)
end

---Classic Era's profession window lists only the recipes the character knows, each with a link
---holding its spell ID ("enchant:7755"); those of the data are marked known. A recipe the window
---does not list proves nothing: a collapsed header or a filter can hide it. Era has no window of
---someone else's recipes. Only reached where the client has this window (ns.ScanTradeSkill).
local function ScanOldTradeSkill()
    ---@diagnostic disable-next-line: wrong-flavor-api
    local skill = SkillLineNamed((GetTradeSkillLine()))
    if not skill then return end
    ---@diagnostic disable-next-line: wrong-flavor-api
    for index = 1, GetNumTradeSkills() do
        ---@diagnostic disable-next-line: wrong-flavor-api
        local link = GetTradeSkillRecipeLink(index)
        local recipeID = link and tonumber(link:match("enchant:(%d+)"))
        if recipeID and (ns.Data.recipes[recipeID] or ns.Data.others[recipeID]) then ns.me.known[recipeID] = true end
    end
end

---Reads `learned` for every recipe of the profession the profession window shows, unless it shows
---someone else's (a link, a guild member, an NPC) or its data is not ready yet. Classic Era's old
---window: ScanOldTradeSkill.
function ns.ScanTradeSkill()
    local api = C_TradeSkillUI
    if GetTradeSkillLine and GetNumTradeSkills and GetTradeSkillRecipeLink and not (api and api.GetRecipeInfo) then
        return ScanOldTradeSkill()
    end
    if not api or not api.GetRecipeInfo or not api.GetBaseProfessionInfo then return end
    for _, name in ipairs({ "IsTradeSkillLinked", "IsTradeSkillGuild", "IsNPCCrafting" }) do
        local check = api[name]
        if check and check() then return end
    end
    if api.IsTradeSkillReady and not api.IsTradeSkillReady() then return end
    -- WoW: Forever's window, checked for above.
    ---@diagnostic disable-next-line: wrong-flavor-api
    local info = api.GetBaseProfessionInfo()
    if not info then return end
    ForEveryRecipe(function(recipeID, skill)
        if skill == info.professionID or skill == info.parentProfessionID then
            ---@diagnostic disable-next-line: wrong-flavor-api
            local data = api.GetRecipeInfo(recipeID)
            if data and type(data.learned) == "boolean" then ns.me.known[recipeID] = data.learned end
        end
    end)
end

---@param recipeID number
function ns.Learned(recipeID)
    ns.me.known[recipeID] = true
end

---Whether this character knows a recipe.
---@param recipeID number
---@return boolean
function ns.KnowsSelf(recipeID)
    return ns.me.known[recipeID] == true
end

---The player's other characters, sorted by name, so lists read the same every time.
---@return ReagentRecipeVendorTooltipsCharacter[]
local function Others()
    ---@type ReagentRecipeVendorTooltipsCharacter[]
    local others = {}
    for key, character in pairs(ns.Characters()) do
        if key ~= ns.meKey then others[#others + 1] = character end
    end
    ---@param a ReagentRecipeVendorTooltipsCharacter
    ---@param b ReagentRecipeVendorTooltipsCharacter
    ---@return boolean
    local function byName(a, b)
        if a.name ~= b.name then return a.name < b.name end
        return a.realm < b.realm
    end
    table.sort(others, byName)
    return others
end

---What the player's other characters have to do with a recipe: who knows it, and who has its
---profession without knowing it (with their skill, which may still be too low).
---@param recipeID number
---@return ReagentRecipeVendorTooltipsCharacter[] knownBy
---@return ReagentRecipeVendorTooltipsLearner[] learners
function ns.OtherCharacters(recipeID)
    local recipe = ns.Data.recipes[recipeID]
    ---@type ReagentRecipeVendorTooltipsCharacter[], ReagentRecipeVendorTooltipsLearner[]
    local knownBy, learners = {}, {}
    for _, character in ipairs(Others()) do
        local profession = character.professions[recipe.skill]
        if character.known[recipeID] == true then
            knownBy[#knownBy + 1] = character
        elseif type(profession) == "table" and type(profession.rank) == "number" then
            learners[#learners + 1] = { character = character, rank = profession.rank }
        end
    end
    return knownBy, learners
end

---Whether another of the player's characters knows a recipe.
---@param recipeID number
---@return boolean
function ns.KnownByOther(recipeID)
    local knownBy = ns.OtherCharacters(recipeID)
    return #knownBy > 0
end

---Whether any of the player's characters, this one included, could learn a recipe now: it has the
---profession and the skill, and does not know the recipe.
---@param recipeID number
---@return boolean
function ns.AnyoneCanLearn(recipeID)
    local recipe = ns.Data.recipes[recipeID] or ns.Data.others[recipeID]
    for _, character in pairs(ns.Characters()) do
        local profession = character.professions[recipe.skill]
        local rank = type(profession) == "table" and profession.rank
        if type(rank) == "number" and rank >= recipe.learnedAt and character.known[recipeID] ~= true then
            return true
        end
    end
    return false
end

---The factions of the player's other characters that have a profession, other than this
---character's own: their vendors are worth listing for those characters.
---@param skill number the profession's skill line
---@return table<string, true>
function ns.AltFactions(skill)
    ---@type table<string, true>
    local factions = {}
    for _, character in ipairs(Others()) do
        if character.professions[skill] and character.faction ~= ns.me.faction then
            factions[character.faction] = true
        end
    end
    return factions
end

---A character's name for a tooltip: in its class colour, with its realm when that is not this
---character's.
---@param character ReagentRecipeVendorTooltipsCharacter
---@return string
function ns.CharacterName(character)
    local name = character.name
    if character.realm ~= ns.me.realm then name = name .. "-" .. character.realm end
    ---@type ReagentRecipeVendorTooltipsClassColor?
    local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[character.class]
    if color and color.colorStr then return "|c" .. color.colorStr .. name .. "|r" end
    return name
end

---Finds a saved character by "Name-Realm", by its full name, or by its first name alone, ignoring
---case. Without a realm, a character of this realm wins over one elsewhere.
---@param text string
---@return string? key
function ns.FindCharacter(text)
    local wanted = text:lower()
    ---@type string?
    local found
    for key, character in pairs(ns.Characters()) do
        if key:lower() == wanted then return key end
        local name = character.name:lower()
        local named = name == wanted or name:match("^(%S+)") == wanted
        if named and (not found or character.realm == ns.me.realm) then found = key end
    end
    return found
end
