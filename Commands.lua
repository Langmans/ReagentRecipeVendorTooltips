local _, ns = ...

-- /rrvt and its subcommands. Commands: one function per subcommand, named after it (lower case)
-- and called with what was typed after it; the slash handler only splits the message and looks
-- the subcommand up. Anything it does not know shows the status with the list of commands.
-- Settings are read from ns.db, which exists once the addon has loaded (before anyone can type).
--
-- Globals this file writes, besides the slash command: the key binding's function and the names
-- Esc > Options > Keybindings shows for it (Bindings.xml).

local L, Print = ns.L, ns.Print

-- The commands, one per line in the status. Chat reads "|" as the start of an escape sequence
-- ("|t" a texture, "|a" an atlas icon), which eats the letter after it, so a "|" meant as text is
-- written "||".
local COMMAND_LIST = {
    "/rrvt route",
    "/rrvt pins",
    "/rrvt known||altknown||knownby||canlearn||time||altfaction||faction||vendorsold always||shift||off",
    "/rrvt max <" .. ns.MAX_LOW .. "-" .. ns.MAX_HIGH .. ">",
    "/rrvt recipes on||off",
    "/rrvt knowntime on||off",
    "/rrvt deals on||off",
    "/rrvt dealpercent <" .. ns.DEAL_PERCENT_LOW .. "-" .. ns.DEAL_PERCENT_HIGH .. ">",
    "/rrvt dealsilver <" .. ns.DEAL_SILVER_LOW .. "-" .. ns.DEAL_SILVER_HIGH .. ">",
    "/rrvt chars",
    "/rrvt forget <name>",
    "/rrvt config",
}

---The first word of what was typed after the subcommand, lower case.
---@param rest string
---@return string
local function firstWord(rest)
    local lowered = rest:lower()
    return lowered:match("^%S*") or ""
end

-- How each visibility is named in chat.
---@type table<ReagentRecipeVendorTooltipsVisibility, string>
local VISIBILITY_NAMES = { always = L.VISIBILITY_ALWAYS, shift = L.VISIBILITY_SHIFT, off = L.VISIBILITY_OFF }

-- The name of each visibility setting in chat, the same as its row in the options panel.
---@type table<string, string>
local SETTING_NAMES = {
    knownSelf = L.ROW_KNOWN_SELF,
    knownAlt = L.ROW_KNOWN_ALT,
    knownBy = L.ROW_KNOWN_BY,
    canLearn = L.ROW_CAN_LEARN,
    travelTime = L.ROW_TRAVEL_TIME,
    altFaction = L.ROW_ALT_FACTION,
    otherFaction = L.ROW_OTHER_FACTION,
    vendorSold = L.ROW_VENDOR_SOLD,
}

---"Cheap recipes on the AH on: up to 100% of the vendor price + 5 silver."
---@return string
local function dealStatus()
    local db = ns.db
    return ns.Format("DEALS_STATUS", db.deals and L.STATUS_ON or L.STATUS_OFF, db.dealPercent, db.dealSilver)
end

---The current settings and the list of commands: the first line with the addon's name, then the
---deal settings and a line per visibility setting and per command, indented and plain.
local function status()
    local db = ns.db
    Print(
        ns.Format(
            "STATUS",
            db.max,
            db.recipeItems and L.STATUS_ON or L.STATUS_OFF,
            db.travelKnown and L.STATUS_ON or L.STATUS_OFF
        )
    )
    print("  " .. dealStatus())
    for _, setting in ipairs(ns.VISIBILITY_SETTINGS) do
        local key = setting.key
        print("  " .. SETTING_NAMES[key] .. ": " .. VISIBILITY_NAMES[db[key]])
    end
    print(L.COMMANDS)
    for _, command in ipairs(COMMAND_LIST) do
        print("  " .. command)
    end
end

---@type table<string, fun(rest: string)>
local Commands = {}
ns.Commands = Commands

---The command for one visibility setting: /rrvt known always|shift|off, and so on.
---@param key string the setting
---@return fun(rest: string)
local function VisibilityCommand(key)
    ---@param rest string
    local function command(rest)
        local visibility = firstWord(rest)
        if not ns.VISIBILITIES[visibility] then return status() end
        local db = ns.db
        db[key] = visibility
        -- Which vendors count can change, and with them the travel times.
        ns.ClearTravelCache()
        Print(ns.Format("VISIBILITY_SET", SETTING_NAMES[key], VISIBILITY_NAMES[visibility]))
    end
    return command
end
for _, setting in ipairs(ns.VISIBILITY_SETTINGS) do
    Commands[setting.command] = VisibilityCommand(setting.key)
end

---The command for an on/off setting: set from "on" or "off", answered with one of two locale
---entries; any other word shows the status.
---@param key "recipeItems"|"travelKnown"|"deals" the setting
---@param onKey string the locale entry answering "on"
---@param offKey string the locale entry answering "off"
---@return fun(rest: string)
local function SwitchCommand(key, onKey, offKey)
    ---@param rest string
    local function command(rest)
        local word = firstWord(rest)
        if word ~= "on" and word ~= "off" then return status() end
        local db = ns.db
        db[key] = word == "on"
        Print(L[db[key] and onKey or offKey])
    end
    return command
end

-- /rrvt recipes on|off: list vendors on a recipe item's own tooltip as well.
Commands.recipes = SwitchCommand("recipeItems", "RECIPES_ON", "RECIPES_OFF")
-- /rrvt knowntime on|off: the travel time on recipes this character knows as well.
Commands.knowntime = SwitchCommand("travelKnown", "TRAVEL_KNOWN_ON", "TRAVEL_KNOWN_OFF")
-- /rrvt deals on|off: gold AH lines and a tooltip line for recipes cheaper on the AH (Deals.lua).
Commands.deals = SwitchCommand("deals", "DEALS_ON", "DEALS_OFF")

---The command for a whole-number deal setting, kept between low and high; answered with the deal
---status. Anything that is no number shows the status.
---@param key "dealPercent"|"dealSilver"
---@param low number
---@param high number
---@return fun(rest: string)
local function DealCommand(key, low, high)
    ---@param rest string
    local function command(rest)
        local value = tonumber(firstWord(rest))
        if not value then return status() end
        local db = ns.db
        db[key] = ns.Clamp(value, low, high)
        Print(dealStatus())
    end
    return command
end

-- /rrvt dealpercent <50-150> and /rrvt dealsilver <0-100>: how cheap a deal is.
Commands.dealpercent = DealCommand("dealPercent", ns.DEAL_PERCENT_LOW, ns.DEAL_PERCENT_HIGH)
Commands.dealsilver = DealCommand("dealSilver", ns.DEAL_SILVER_LOW, ns.DEAL_SILVER_HIGH)

---/rrvt max <1-20>: how many vendors (and recipes) a tooltip lists with Shift held.
function Commands.max(rest)
    local value = tonumber(firstWord(rest))
    if not value then return status() end
    local db = ns.db
    db.max = ns.ClampMax(value)
    Print(ns.Format("MAX_SET", db.max))
end

---/rrvt chars: the characters the addon knows, with their professions' skill.
function Commands.chars()
    ---@type string[]
    local keys = {}
    local characters = ns.Characters()
    for key in pairs(characters) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    for _, key in ipairs(keys) do
        local character = characters[key]
        ---@type string[]
        local skills = {}
        for skill, profession in pairs(character.professions) do
            skills[#skills + 1] = (ns.ProfessionName(skill) or tostring(skill)) .. " " .. tostring(profession.rank)
        end
        table.sort(skills)
        local known = 0
        for _, learned in pairs(character.known) do
            if learned == true then known = known + 1 end
        end
        Print(ns.Format("CHARACTER_LINE", key, table.concat(skills, ", "), known))
    end
end

---/rrvt forget <name>: drops a character the addon remembers (one deleted or transferred). Not the
---one the player is on: it would be saved again at once.
function Commands.forget(rest)
    local key = ns.FindCharacter(rest)
    if not key then return Print(ns.Format("FORGET_UNKNOWN", rest)) end
    if key == ns.meKey then return Print(L.FORGET_SELF) end
    ns.Characters()[key] = nil
    Print(ns.Format("FORGOTTEN", key))
end

---/rrvt route: to a recipe vendor of the last reagent a tooltip showed, through a route or arrow
---addon when there is one (Route.lua), else as map pin links in chat.
function Commands.route()
    ns.Route(nil, false)
end

---/rrvt pins: the map pin links, with a route addon or without.
function Commands.pins()
    ns.Route(nil, true)
end

function Commands.config()
    ns.OpenOptions()
end
Commands.options = Commands.config

SLASH_REAGENTRECIPEVENDORTOOLTIPS1 = "/rrvt"
SLASH_REAGENTRECIPEVENDORTOOLTIPS2 = "/recipevendors"
SLASH_REAGENTRECIPEVENDORTOOLTIPS3 = "/recipe"
---@param message string? what was typed after /rrvt
SlashCmdList.REAGENTRECIPEVENDORTOOLTIPS = function(message)
    local typed = message or ""
    local name, rest = typed:match("^%s*(%S*)%s*(.-)%s*$")
    local key = name or ""
    local command = Commands[key:lower()]
    if command then
        command(rest or "")
    else
        status()
    end
end

-- The key binding: like /rrvt route, for the reagent under the mouse (the last tooltip with a block).
BINDING_HEADER_REAGENTRECIPEVENDORTOOLTIPS = L.OPTIONS_TITLE
BINDING_NAME_REAGENTRECIPEVENDORTOOLTIPS_ROUTE = L.BINDING_ROUTE
function ReagentRecipeVendorTooltips_Route()
    Commands.route()
end
