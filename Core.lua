local _, ns = ...

-- Shared helpers and the saved settings. Loaded after Locale.lua (ns.Print needs ns.L) and before
-- every module that uses them.
--
-- Globals this file writes: ReagentRecipeVendorTooltipsDB, the SavedVariables from the .toc. The
-- WoW Lua LS only knows it when it reads the .toc, so .wowluarc.json lists it under globals.write
-- as well. The types of the settings are in annotations\ReagentRecipeVendorTooltips.lua.

-- Saved account-wide. The saved file keeps only what the player changed: ns.db reads a missing
-- value from here through a metatable, and StripDefaults removes values equal to their default
-- at logout. A default changed in a later version so reaches everyone who never changed it.
-- Next to the settings, ns.db.characters holds what each of the player's characters knows
-- (Characters.lua).

---The range of `max`: vendors (and recipes) listed per tooltip with Shift held.
ns.MAX_LOW, ns.MAX_HIGH = 1, 20

---The ranges of the deal settings (Deals.lua): the share of the vendor price an AH price may be,
---in percent, and the silver it may cost on top.
ns.DEAL_PERCENT_LOW, ns.DEAL_PERCENT_HIGH = 50, 150
ns.DEAL_SILVER_LOW, ns.DEAL_SILVER_HIGH = 0, 100

---When a part of the tooltip shows: always, only while Shift is held, or never.
---@type table<string, true>
ns.VISIBILITIES = { always = true, shift = true, off = true }

---The settings that take a visibility, in the order of the options panel's matrix, each with its
---/rrvt subcommand.
---@type ReagentRecipeVendorTooltipsVisibilitySetting[]
ns.VISIBILITY_SETTINGS = {
    { key = "knownSelf", command = "known" },
    { key = "knownAlt", command = "altknown" },
    { key = "knownBy", command = "knownby" },
    { key = "canLearn", command = "canlearn" },
    { key = "travelTime", command = "time" },
    { key = "altFaction", command = "altfaction" },
    { key = "otherFaction", command = "faction" },
    { key = "vendorSold", command = "vendorsold" },
}

---@type ReagentRecipeVendorTooltipsSettings
ns.DEFAULTS = {
    max = 10, -- /rrvt max <1-20>
    recipeItems = true, -- /rrvt recipes on|off
    travelKnown = false, -- travel time on recipes this character knows too: /rrvt knowntime on|off
    knownSelf = "shift", -- recipes this character knows: /rrvt known always|shift|off
    knownAlt = "always", -- recipes only another of your characters knows: /rrvt altknown ...
    knownBy = "shift", -- the line naming your characters who know it: /rrvt knownby ...
    canLearn = "always", -- the line naming your characters who could learn it: /rrvt canlearn ...
    travelTime = "always", -- the travel time on the recipe line (SPF/MoveFast): /rrvt time ...
    altFaction = "shift", -- vendors of a faction only your other characters belong to: /rrvt altfaction ...
    otherFaction = "off", -- vendors of any other faction: /rrvt faction ...
    vendorSold = "shift", -- the block on a reagent vendors sell without a stock limit: /rrvt vendorsold ...
    deals = true, -- gold AH lines and a tooltip line for recipes cheaper on the AH: /rrvt deals on|off
    dealPercent = 100, -- a deal costs at most this share of the vendor price: /rrvt dealpercent <50-150>
    dealSilver = 5, -- plus this much silver: /rrvt dealsilver <0-100>
    route = "auto", -- which addon shows the way, a provider's id of LibGoThere: the options panel
}

---The settings: the defaults until LoadSettings replaces them with the saved table on
---ADDON_LOADED. Nothing writes to them before then (no command or event runs that early).
---@type ReagentRecipeVendorTooltipsSettings
ns.db = ns.DEFAULTS

---@param message string
function ns.Print(message)
    print("|cffffd200" .. ns.L.CHAT_PREFIX .. "|r " .. message)
end

---A spell's name in the client's language: C_Spell on newer clients, GetSpellInfo on older ones.
---@param id number
---@return string?
function ns.SpellName(id)
    if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
    if GetSpellInfo then
        ---@type string?
        local name = GetSpellInfo(id)
        return name
    end
    return nil
end

---Makes a number whole and puts it between low and high.
---@param value number
---@param low number
---@param high number
---@return number
function ns.Clamp(value, low, high)
    ---@type number
    local clamped = math.min(high, math.max(low, math.floor(value)))
    return clamped
end

---Puts a number in the range of `max` and makes it whole.
---@param value number
---@return number
function ns.ClampMax(value)
    return ns.Clamp(value, ns.MAX_LOW, ns.MAX_HIGH)
end

---Creates or repairs the saved settings and makes them ns.db. Called on ADDON_LOADED, when the
---client has filled in the saved table.
function ns.LoadSettings()
    if type(ReagentRecipeVendorTooltipsDB) ~= "table" then ReagentRecipeVendorTooltipsDB = {} end
    ---@type ReagentRecipeVendorTooltipsSettings
    local db = ReagentRecipeVendorTooltipsDB
    -- A broken value is dropped, so the default shows through; so is a string that is no
    -- visibility (rawset: once loaded the field may only hold one).
    for key, default in pairs(ns.DEFAULTS) do
        if db[key] ~= nil and type(db[key]) ~= type(default) then db[key] = nil end
    end
    for _, setting in ipairs(ns.VISIBILITY_SETTINGS) do
        local key = setting.key
        if db[key] ~= nil and not ns.VISIBILITIES[db[key]] then rawset(db, key, nil) end
    end
    if type(db.characters) ~= "table" then db.characters = {} end
    setmetatable(db, { __index = ns.DEFAULTS })
    db.max = ns.ClampMax(db.max)
    db.dealPercent = ns.Clamp(db.dealPercent, ns.DEAL_PERCENT_LOW, ns.DEAL_PERCENT_HIGH)
    db.dealSilver = ns.Clamp(db.dealSilver, ns.DEAL_SILVER_LOW, ns.DEAL_SILVER_HIGH)
    ns.db = db
end

---The saved characters, by "Name-Realm" (Characters.lua). LoadSettings makes sure the table is
---there; before ADDON_LOADED this is an empty table.
---@return table<string, ReagentRecipeVendorTooltipsCharacter>
function ns.Characters()
    return ns.db.characters or {}
end

---Whether a part of the tooltip with this visibility shows, with Shift held or not.
---@param visibility ReagentRecipeVendorTooltipsVisibility
---@param expanded boolean whether Shift is held
---@return boolean
function ns.Visible(visibility, expanded)
    return visibility == "always" or (visibility == "shift" and expanded)
end

---Removes the settings that equal their default, so the saved file keeps only what the player
---changed. Called on PLAYER_LOGOUT, just before the client writes the file; ns.db keeps working
---through its metatable.
function ns.StripDefaults()
    for key, default in pairs(ns.DEFAULTS) do
        if rawget(ns.db, key) == default then ns.db[key] = nil end
    end
end
