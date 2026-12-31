local ADDON_NAME, ns = ...

-- The panel in the game's settings (Esc > Options > AddOns, or /recipe config). From top to bottom:
--   - the version, author and license from the .toc, and the website in a box to copy it from (a
--     link in the game cannot open a browser) when the .toc names one, and what the addon does;
--   - the settings: checkboxes for /recipe recipes and /recipe knowntime; a matrix with a row per visibility setting
--     (/recipe known, altknown, knownby, canlearn, time, altfaction, faction) and a column per
--     visibility (always, with Shift, never); a slider for /recipe max, and beside it the route addon; a checkbox for /recipe deals
--     and sliders for /recipe dealpercent and dealsilver.
-- Everything is filled from ns.db every time the panel is shown, so a change made with /recipe in
-- the meantime shows up; a click writes straight to ns.db.
-- The whole page scrolls: the settings window neither scrolls nor clips a page that is too high.
-- Registered through the Settings API, which every targeted flavor has.

local L = ns.L

local panel = CreateFrame("Frame")
ns.OptionsPanel = panel

-- Everything is laid out on `content`, the scroll child. Its width follows the scroll frame, whose
-- size the settings window decides, and its height what is on it (FitContent); this size only holds
-- until then. UIPanelScrollFrameTemplate puts its scroll bar just outside the frame's right edge,
-- hence the room on the right.
local CONTENT_WIDTH, CONTENT_HEIGHT = 600, 800
local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 0, -4)
scroll:SetPoint("BOTTOMRIGHT", -28, 4)
local content = CreateFrame("Frame", nil, scroll)
content:SetWidth(CONTENT_WIDTH)
content:SetHeight(CONTENT_HEIGHT)
scroll:SetScrollChild(content)
ns.OptionsScroll = scroll

-- Where UICheckButtonTemplate's label starts, from the box's left edge (the box is 32 wide).
local CHECKBOX_LABEL_X = 30

---Stretches a text anchored at its top left to 16 pixels from the content's right edge, so it
---wraps there.
---@param fontString FontString
local function toRightEdge(fontString)
    fontString:SetPoint("RIGHT", content, "RIGHT", -16, 0)
    fontString:SetJustifyH("LEFT")
end

local title = content:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 16, -16)
title:SetText(L.OPTIONS_TITLE)

-- C_AddOns has GetAddOnMetadata on newer clients, the global on older ones.
---@type fun(addon: string, key: string): string?
local GetMetadata = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
---A "## Key: value" line of this addon's .toc.
---@param key string
---@return string?
local function Metadata(key)
    return GetMetadata(ADDON_NAME, key)
end

local about = content:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
about:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
about:SetText(
    ns.Format("OPTION_ABOUT", Metadata("Version") or "?", Metadata("Author") or "?", Metadata("X-License") or "?")
)
---@type Region
local below = about

local URL = Metadata("X-Website")
if URL then
    local websiteLabel = content:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    websiteLabel:SetPoint("TOPLEFT", about, "BOTTOMLEFT", 0, -12)
    websiteLabel:SetText(L.OPTION_WEBSITE)
    local website = CreateFrame("EditBox", nil, content, "InputBoxTemplate")
    -- InputBoxTemplate draws its border outside the box; the extra x keeps it clear.
    website:SetPoint("LEFT", websiteLabel, "RIGHT", 12, 0)
    website:SetSize(340, 20)
    website:SetAutoFocus(false)
    website:SetFontObject("GameFontHighlightSmall")
    website:SetText(URL)
    website:SetCursorPosition(0)
    -- Read-only: whatever is typed is put back, and a click selects it all for Ctrl+C.
    ---@param _ EditBox the website box
    ---@param userInput boolean true when the player typed, false when code set the text
    local function onTextChanged(_, userInput)
        if not userInput then return end
        website:SetText(URL)
        website:HighlightText()
    end
    website:SetScript("OnTextChanged", onTextChanged)
    website:SetScript("OnEditFocusGained", function()
        website:HighlightText()
    end)
    website:SetScript("OnEditFocusLost", function()
        website:HighlightText(0, 0)
    end)
    website:SetScript("OnEscapePressed", function()
        website:ClearFocus()
    end)
    website:SetScript("OnEnterPressed", function()
        website:ClearFocus()
    end)
    ns.WebsiteBox = website
    below = websiteLabel
end

-- From here on each element goes under the one before (`below`), at `x` pixels from the column's
-- left edge. `belowX` is where `below` itself sits, so an indented line (a checkbox's note) does
-- not push everything after it to the right.
local belowX = 0

---Anchors `region` `gap` pixels under the element before, `x` pixels into the column.
---@param region Region
---@param x number
---@param gap number
local function Place(region, x, gap)
    region:SetPoint("TOPLEFT", below, "BOTTOMLEFT", x - belowX, -gap)
    below, belowX = region, x
end

local description = content:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
Place(description, 0, 20)
toRightEdge(description)
description:SetText(L.OPTION_DESCRIPTION)

local heading = content:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
Place(heading, 0, 24)
heading:SetText(L.OPTION_SETTINGS)

-- Functions that put a setting's current value into its control, run when the panel is shown.
---@type fun()[]
local syncs = {}

---A check button's label: the parentKey Text on newer clients, text on older ones (the language
---server's stubs know neither, hence rawget).
---@param button CheckButton
---@return FontString
local function LabelOf(button)
    return (rawget(button, "Text") or rawget(button, "text")) --[[@as FontString]]
end

---A checkbox for one boolean setting, with a line of explanation under it.
---@param key "recipeItems"|"travelKnown"|"deals"
---@param label string
---@param note string
---@return CheckButton
local function AddCheckbox(key, label, note)
    local box = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
    -- The box has a few pixels of padding; two to the left lines it up with the text above.
    Place(box, -2, 10)
    local text = LabelOf(box)
    text:SetFontObject("GameFontHighlight")
    text:SetText(label)
    -- The note goes under the box, indented to where its label starts.
    local noteText = content:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    Place(noteText, CHECKBOX_LABEL_X, 0)
    toRightEdge(noteText)
    noteText:SetText(note)
    box:SetScript("OnClick", function()
        -- GetChecked returns 1/nil on some clients; the saved value must be a boolean.
        local db = ns.db
        db[key] = box:GetChecked() and true or false
    end)
    syncs[#syncs + 1] = function()
        box:SetChecked(ns.db[key])
    end
    return box
end

---@type CheckButton
ns.RecipesBox = AddCheckbox("recipeItems", L.OPTION_RECIPES, L.OPTION_RECIPES_NOTE)
---@type CheckButton
ns.TravelKnownBox = AddCheckbox("travelKnown", L.OPTION_TRAVEL_KNOWN, L.OPTION_TRAVEL_KNOWN_NOTE)

-- The matrix: one row per visibility setting, one column per visibility, a radio button in each
-- cell. The labels sit in a fixed-width column so the buttons line up.
local MATRIX_LABEL_WIDTH = 260
local MATRIX_COLUMN_WIDTH = 80
---@type RecipeHoundVisibility[]
local COLUMNS = { "always", "shift", "off" }
local COLUMN_TITLES = { L.VISIBILITY_ALWAYS, L.VISIBILITY_SHIFT, L.VISIBILITY_OFF }
local ROW_LABELS = {
    knownSelf = L.ROW_KNOWN_SELF,
    knownAlt = L.ROW_KNOWN_ALT,
    knownBy = L.ROW_KNOWN_BY,
    canLearn = L.ROW_CAN_LEARN,
    travelTime = L.ROW_TRAVEL_TIME,
    altFaction = L.ROW_ALT_FACTION,
    otherFaction = L.ROW_OTHER_FACTION,
    vendorSold = L.ROW_VENDOR_SOLD,
    craftCost = L.ROW_CRAFT_COST,
}

-- The column titles, on a row of their own above the first setting.
local matrixHeader = content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
Place(matrixHeader, 0, 16)
matrixHeader:SetWidth(MATRIX_LABEL_WIDTH)
matrixHeader:SetText(L.OPTION_MATRIX)
matrixHeader:SetJustifyH("LEFT")
for column, columnTitle in ipairs(COLUMN_TITLES) do
    local text = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    text:SetPoint("LEFT", matrixHeader, "LEFT", MATRIX_LABEL_WIDTH + (column - 1) * MATRIX_COLUMN_WIDTH, 0)
    text:SetWidth(MATRIX_COLUMN_WIDTH)
    text:SetText(columnTitle)
end

---The radio buttons of the matrix, by setting and then by visibility.
---@type table<string, table<RecipeHoundVisibility, CheckButton>>
ns.MatrixButtons = {}
for _, setting in ipairs(ns.VISIBILITY_SETTINGS) do
    local key = setting.key
    local label = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    Place(label, 0, 8)
    label:SetWidth(MATRIX_LABEL_WIDTH)
    label:SetJustifyH("LEFT")
    label:SetText(ROW_LABELS[key])
    ---@type table<RecipeHoundVisibility, CheckButton>
    local buttons = {}
    for column, visibility in ipairs(COLUMNS) do
        local radio = CreateFrame("CheckButton", nil, content, "UIRadioButtonTemplate")
        -- Centred under its column title.
        radio:SetPoint("CENTER", label, "LEFT", MATRIX_LABEL_WIDTH + (column - 0.5) * MATRIX_COLUMN_WIDTH, 0)
        radio:SetScript("OnClick", function()
            local db = ns.db
            db[key] = visibility
            ns.ClearTravelCache()
            for other, button in pairs(buttons) do
                button:SetChecked(other == visibility)
            end
        end)
        buttons[visibility] = radio
    end
    syncs[#syncs + 1] = function()
        for visibility, button in pairs(buttons) do
            button:SetChecked(ns.db[key] == visibility)
        end
    end
    ns.MatrixButtons[key] = buttons
end

---A slider for one whole-number setting, its title a locale entry with %d for the value.
---OptionsSliderTemplate's labels have parentKeys on newer clients and only global names
---($parentText, ...) on older ones, hence a global name per slider, made from the addon's.
---@param key "max"|"dealPercent"|"dealSilver"
---@param low number
---@param high number
---@param step number
---@param titleKey string
---@return Slider
local function AddSlider(key, low, high, step, titleKey)
    local name = ADDON_NAME .. key:gsub("^%l", string.upper) .. "Slider"
    local slider = CreateFrame("Slider", name, content, "OptionsSliderTemplate")
    -- Room above for the title, which the template puts over the bar.
    Place(slider, 6, 32)
    slider:SetWidth(300)
    slider:SetMinMaxValues(low, high)
    slider:SetValueStep(step)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    ---@type FontString
    local sliderText = slider.Text or _G[name .. "Text"]
    ---@type FontString
    local lowText = slider.Low or _G[name .. "Low"]
    ---@type FontString
    local highText = slider.High or _G[name .. "High"]
    lowText:SetText(tostring(low))
    highText:SetText(tostring(high))
    ---@param _ Slider
    ---@param value number
    local function onValueChanged(_, value)
        local db = ns.db
        db[key] = ns.Clamp(value + 0.5, low, high)
        sliderText:SetText(ns.Format(titleKey, db[key]))
    end
    slider:SetScript("OnValueChanged", onValueChanged)
    syncs[#syncs + 1] = function()
        slider:SetValue(ns.db[key])
        -- SetValue only reports a change; the title must show an unchanged value too.
        sliderText:SetText(ns.Format(titleKey, ns.db[key]))
    end
    return slider
end

ns.MaxSlider = AddSlider("max", ns.MAX_LOW, ns.MAX_HIGH, 1, "OPTION_MAX")

-- Which addon shows the way (Route.lua): a dropdown to the right of the slider, its title level with
-- the slider's. The addons the player does not have are in it, greyed out. The menu is filled again
-- each time the panel shows.
local route = ns.RouteOption()
local routeTitle = content:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
routeTitle:SetPoint("BOTTOMLEFT", ns.MaxSlider, "TOPRIGHT", 40, 4)
routeTitle:SetText(route.name)
local dropdown = CreateFrame("DropdownButton", nil, content, "WowStyle1DropdownTemplate")
dropdown:SetPoint("TOPLEFT", routeTitle, "BOTTOMLEFT", 0, -4)
dropdown:SetWidth(230)

---@param id string
---@return boolean
local function IsRoute(id)
    return route.get() == id
end

---@param id string
local function SetRoute(id)
    route.set({}, id)
end

---@param _ Frame the dropdown
---@param root RecipeHoundMenu
local function FillMenu(_, root)
    local names, missing = route.values(), ns.MissingRoutes()
    for _, id in ipairs(route.sorting()) do
        root:CreateRadio(names[id], IsRoute, SetRoute, id):SetEnabled(not missing[id])
    end
end
dropdown:SetupMenu(FillMenu)
dropdown:HookScript("OnEnter", function()
    GameTooltip:SetOwner(dropdown, "ANCHOR_RIGHT")
    GameTooltip:AddLine(route.name)
    GameTooltip:AddLine(route.desc, 1, 1, 1, true)
    GameTooltip:Show()
end)
dropdown:HookScript("OnLeave", function()
    GameTooltip:Hide()
end)
syncs[#syncs + 1] = function()
    dropdown:GenerateMenu()
end
ns.RouteDropdown = dropdown

-- Recipes cheaper on the AH (Deals.lua): on or off, and how cheap.
---@type CheckButton
ns.DealsBox = AddCheckbox("deals", L.OPTION_DEALS, L.OPTION_DEALS_NOTE)
ns.DealPercentSlider = AddSlider("dealPercent", ns.DEAL_PERCENT_LOW, ns.DEAL_PERCENT_HIGH, 5, "OPTION_DEAL_PERCENT")
ns.DealSilverSlider = AddSlider("dealSilver", ns.DEAL_SILVER_LOW, ns.DEAL_SILVER_HIGH, 1, "OPTION_DEAL_SILVER")

-- Room under the last element, a slider, for the labels under its bar.
local BOTTOM_ROOM = 32

---Makes the scrolled page as high as what is on it: `below` is the last element by now. The game
---knows no positions until the page has been laid out.
local function FitContent()
    local top, bottom = content:GetTop(), below:GetBottom()
    if top and bottom then content:SetHeight(top - bottom + BOTTOM_ROOM) end
end

---@param _ ScrollFrame
---@param width number
local function onScrollSized(_, width)
    content:SetWidth(width)
    -- Another width wraps the texts differently.
    FitContent()
end
scroll:SetScript("OnSizeChanged", onScrollSized)

-- Fills every control. The settings window calls a canvas frame's OnRefresh each time it shows
-- it; OnShow alone is not enough, since showing a frame that is already shown (the canvas was up
-- for another addon's panel) fires no OnShow.
local function Refresh()
    for i = 1, #syncs do
        syncs[i]()
    end
    FitContent()
end
panel.OnRefresh = Refresh
panel:SetScript("OnShow", Refresh)

---@type RecipeHoundSettingsCategory
local category = Settings.RegisterCanvasLayoutCategory(panel, L.OPTIONS_TITLE)
Settings.RegisterAddOnCategory(category)

-- In combat the settings window is not opened from an addon: the call can be blocked or taint
-- the window. /recipe config then waits for the end of combat and opens it once.
local afterCombat = CreateFrame("Frame")
afterCombat:SetScript("OnEvent", function()
    afterCombat:UnregisterEvent("PLAYER_REGEN_ENABLED")
    Settings.OpenToCategory(category:GetID())
end)

---Opens the panel in the game's settings, or once combat ends.
function ns.OpenOptions()
    if InCombatLockdown() then
        afterCombat:RegisterEvent("PLAYER_REGEN_ENABLED")
        ns.Print(L.OPTIONS_AFTER_COMBAT)
        return
    end
    Settings.OpenToCategory(category:GetID())
end
