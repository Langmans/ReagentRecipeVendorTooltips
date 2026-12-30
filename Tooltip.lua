local ADDON_NAME, ns = ...

-- The lines added to item tooltips, and the event frame (one method per event).
--
-- An item that is a reagent of a vendor-sold recipe (or, with the recipeItems setting on, a
-- recipe item itself) gets a block:
--
--   Recipe vendors
--   Bristle Whisker Catfish (100)
--     Known by: Kaldor
--     Can learn: Mirabel (85/100)
--     Lindea Rabonne                 Hillsbrad Foothills, 320 yd
--   Hold Shift for more
--
-- Without Shift: the first COLLAPSED_RECIPES recipes, each with its nearest vendor. With Shift
-- held: up to `max` recipes, each with up to `max` vendors. The visibility settings (the options
-- panel's matrix) decide per part whether it shows always, only with Shift, or never: recipes this
-- character or another one knows, the "Known by" and "Can learn" lines, and vendors of another
-- faction. Pressing or letting go of Shift while the tooltip is up rebuilds it
-- (GameTooltip:RefreshData, where the client has it).

local L = ns.L

---The last item a tooltip found recipes for: where /recipe route and the key binding go (Route.lua).
---@type number?
ns.lastItemID = nil

---Recipes shown without Shift, one vendor each.
local COLLAPSED_RECIPES = 3

-- Tooltip colours: the header like a tooltip's own section titles, recipes white (grey when
-- known), places and character lines grey.
local HEADER_COLOR = { 1, 0.82, 0 }
local RECIPE_COLOR = { 1, 1, 1 }
local KNOWN_COLOR = { 0.6, 0.6, 0.6 }
local VENDOR_COLOR = { 0.9, 0.9, 0.9 }
local PLACE_COLOR = { 0.6, 0.6, 0.6 }
local OTHER_FACTION_COLOR = { 0.8, 0.3, 0.3 }
local HINT_COLOR = { 0.5, 0.5, 0.5 }

-- The tooltips showing our block now, with the item they show it for; RefreshData on Shift goes
-- only to these. A tooltip drops out when it is cleared.
---@type table<GameTooltip, number>
local showing = {}

---"Hillsbrad Foothills 50.4, 61.0, 320 yd": where a vendor stands, as on the map, with the
---distance when it is known; for a vendor summoned with an item, whether the bags hold one.
---@param vendor RecipeHoundVendor
---@return string
function ns.Place(vendor)
    -- A summoned vendor is wherever its item is used; whether that item is in the bags matters more.
    if vendor.summonedBy then
        local count = C_Item and C_Item.GetItemCount and C_Item.GetItemCount(vendor.summonedBy) or 0
        return count > 0 and L.SUMMONED_HAVE or L.SUMMONED
    end
    if not vendor.zone or not vendor.mapX or not vendor.mapY then return L.UNKNOWN_PLACE end
    local place = ns.Format("PLACE", vendor.zone, vendor.mapX, vendor.mapY)
    if not vendor.distance then return place end
    return ns.Format("PLACE_DISTANCE", place, math.floor(vendor.distance + 0.5))
end

---The visibility of a recipe: by knownSelf when this character knows it, by knownAlt when only
---another of the player's characters does, else always.
---@param recipeID number
---@return RecipeHoundVisibility
local function RecipeVisibility(recipeID)
    if ns.KnowsSelf(recipeID) then return ns.db.knownSelf end
    if ns.KnownByOther(recipeID) then return ns.db.knownAlt end
    return "always"
end

---Adds a grey line under a recipe naming characters, when there are any and the setting lets it
---show. Returns whether Shift would show it while it does not show now.
---@param tooltip GameTooltip
---@param visibility RecipeHoundVisibility
---@param expanded boolean
---@param key string the locale entry, with %s for the names
---@param names string[]
---@return boolean
local function AddCharacterLine(tooltip, visibility, expanded, key, names)
    if #names == 0 then return false end
    if not ns.Visible(visibility, expanded) then return ns.Visible(visibility, true) end
    tooltip:AddLine("  " .. ns.Format(key, table.concat(names, ", ")), PLACE_COLOR[1], PLACE_COLOR[2], PLACE_COLOR[3])
    return false
end

---The "Known by" and "Can learn" lines of a recipe. Returns whether Shift would show more.
---@param tooltip GameTooltip
---@param recipeID number
---@param expanded boolean
---@return boolean
local function AddCharacterLines(tooltip, recipeID, expanded)
    local knownBy, learners = ns.OtherCharacters(recipeID)
    local learnedAt = ns.Data.recipes[recipeID].learnedAt
    ---@type string[], string[]
    local knownNames, learnerNames = {}, {}
    for _, character in ipairs(knownBy) do
        knownNames[#knownNames + 1] = ns.CharacterName(character)
    end
    for _, learner in ipairs(learners) do
        local name = ns.CharacterName(learner.character)
        -- A skill still too low says how far it has to go.
        if learner.rank < learnedAt then name = ns.Format("LEARNER_LOW", name, learner.rank, learnedAt) end
        learnerNames[#learnerNames + 1] = name
    end
    local more = AddCharacterLine(tooltip, ns.db.knownBy, expanded, "KNOWN_BY", knownNames)
    return AddCharacterLine(tooltip, ns.db.canLearn, expanded, "CAN_LEARN", learnerNames) or more
end

---The recipes of an item the tooltip lists, with Shift held or not, by the known-recipe settings;
---and whether Shift would list more.
---@param itemID number
---@param expanded boolean
---@return number[] shown
---@return boolean more
function ns.VisibleRecipes(itemID, expanded)
    ---@type number[]
    local shown = {}
    local more = false
    for _, recipeID in ipairs(ns.RecipesForItem(itemID)) do
        local visibility = RecipeVisibility(recipeID)
        if ns.Visible(visibility, expanded) then
            shown[#shown + 1] = recipeID
        elseif ns.Visible(visibility, true) then
            more = true
        end
    end
    return shown, more
end

---"~4 min": the travel time to a recipe's fastest vendor, when it shows and a route addon has one
---(LibGoThere: Shortest Path Forever, MoveFast). Also whether Shift would show it while it does not show now. A recipe this character knows
---gets none unless the travelKnown setting says so: there is nothing to go to its vendor for (and
---/recipe route leaves it out too).
---@param recipeID number
---@param expanded boolean
---@param known boolean whether this character knows the recipe
---@return string?
---@return boolean more
local function TravelText(recipeID, expanded, known)
    local visibility = ns.db.travelTime
    if known and not ns.db.travelKnown then return nil, false end
    if not ns.Visible(visibility, true) or not ns.HasTravelTimes() then return nil, false end
    if not ns.Visible(visibility, expanded) then return nil, true end
    local seconds = ns.TravelTime(recipeID)
    if not seconds then return nil, false end
    return ns.Format("TRAVEL_TIME", math.max(1, math.ceil(seconds / 60))), false
end

---Adds the vendor block for `itemID` to `tooltip`, if it has one. Returns whether it did.
---@param tooltip GameTooltip
---@param itemID number
---@param moreAbove? boolean Shift would show more in the lines above the block
---@return boolean
function ns.AddVendorLines(tooltip, itemID, moreAbove)
    local recipes = ns.RecipesForItem(itemID)
    if #recipes == 0 then return false end
    -- What /recipe route and the key binding go to; their recipe items loaded for its chat links.
    ns.lastItemID = itemID
    ns.LoadRecipeItems(recipes)
    local expanded = IsShiftKeyDown() and true or false
    -- A reagent vendors sell without a stock limit (Fine Thread) is used by dozens of recipes:
    -- by the vendorSold setting its block waits for Shift, with only the header and the hint.
    if ns.VendorSold(itemID) and not ns.Visible(ns.db.vendorSold, expanded) then
        if not ns.Visible(ns.db.vendorSold, true) then return false end
        showing[tooltip] = itemID
        tooltip:AddLine(L.HEADER, HEADER_COLOR[1], HEADER_COLOR[2], HEADER_COLOR[3])
        tooltip:AddLine(L.SHIFT_HINT, HINT_COLOR[1], HINT_COLOR[2], HINT_COLOR[3])
        tooltip:Show()
        return true
    end
    local max = ns.db.max
    -- `more`: whether Shift would show something that is not shown now, for the hint.
    local shown, more = ns.VisibleRecipes(itemID, expanded)
    -- Watched for Shift even with nothing shown, when Shift would show something.
    if more then showing[tooltip] = itemID end
    if #shown == 0 then return false end
    more = more or moreAbove or false
    local recipeCount = math.min(#shown, expanded and max or COLLAPSED_RECIPES)
    local vendorCount = expanded and max or 1
    local player = ns.PlayerPoint()
    if recipeCount < #shown and not expanded then more = true end

    tooltip:AddLine(L.HEADER, HEADER_COLOR[1], HEADER_COLOR[2], HEADER_COLOR[3])
    for i = 1, recipeCount do
        local recipeID = shown[i]
        local recipe = ns.Data.recipes[recipeID]
        local name = ns.SpellName(recipeID) or recipe.name
        local known = ns.KnowsSelf(recipeID)
        local color = known and KNOWN_COLOR or RECIPE_COLOR
        local recipeText = ns.Format(known and "RECIPE_KNOWN" or "RECIPE", name, recipe.learnedAt)
        -- The icon of what the recipe makes; the client knows it without loading the item.
        local icon = recipe.creates and C_Item and C_Item.GetItemIconByID(recipe.creates)
        if icon then recipeText = "|T" .. icon .. ":0|t " .. recipeText end
        local travel, travelMore = TravelText(recipeID, expanded, known)
        if travelMore then more = true end
        if travel then
            tooltip:AddDoubleLine(
                recipeText,
                travel,
                color[1],
                color[2],
                color[3],
                PLACE_COLOR[1],
                PLACE_COLOR[2],
                PLACE_COLOR[3]
            )
        else
            tooltip:AddLine(recipeText, color[1], color[2], color[3])
        end
        if AddCharacterLines(tooltip, recipeID, expanded) then more = true end
        local vendors = ns.VendorsFor(recipeID, player, expanded)
        if not expanded and (#vendors > vendorCount or #ns.VendorsFor(recipeID, player, true) > #vendors) then
            more = true
        end
        if #vendors == 0 then tooltip:AddLine("  " .. L.NO_VENDOR, PLACE_COLOR[1], PLACE_COLOR[2], PLACE_COLOR[3]) end
        for j = 1, math.min(#vendors, vendorCount) do
            local vendor = vendors[j]
            local color = vendor.otherFaction and OTHER_FACTION_COLOR or VENDOR_COLOR
            local label = vendor.limited and ns.Format("LIMITED", vendor.name) or vendor.name
            tooltip:AddDoubleLine(
                "  " .. label,
                ns.Place(vendor),
                color[1],
                color[2],
                color[3],
                PLACE_COLOR[1],
                PLACE_COLOR[2],
                PLACE_COLOR[3]
            )
        end
    end
    if more then
        tooltip:AddLine(L.SHIFT_HINT, HINT_COLOR[1], HINT_COLOR[2], HINT_COLOR[3])
    elseif #shown > recipeCount then
        tooltip:AddLine(ns.Format("MORE_RECIPES", #shown - recipeCount), HINT_COLOR[1], HINT_COLOR[2], HINT_COLOR[3])
    end
    showing[tooltip] = itemID
    tooltip:Show()
    return true
end

---The item ID in an item link, or nil.
---@param link string?
---@return number?
local function ItemIDFromLink(link)
    local id = link and link:match("item:(%d+)")
    return id and tonumber(id)
end

---Adds everything the addon has to say about an item.
---@param tooltip GameTooltip
---@param itemID number
local function AddLines(tooltip, itemID)
    ns.AddPriceComparison(tooltip, itemID)
    ns.AddTokenPrice(tooltip, itemID)
    local more = ns.AddCraftLines(tooltip, itemID)
    -- The vendor block has the hint about Shift; without the block it stands on its own.
    if not ns.AddVendorLines(tooltip, itemID, more) and more then
        showing[tooltip] = itemID
        tooltip:AddLine(L.SHIFT_HINT, HINT_COLOR[1], HINT_COLOR[2], HINT_COLOR[3])
        tooltip:Show()
    end
    ns.AddSourceLines(tooltip, itemID)
end

---TooltipDataProcessor's post-call for item tooltips: data.id is the item ID.
---@param tooltip GameTooltip
---@param data {id: number?}?
local function OnItemData(tooltip, data)
    local itemID = data and data.id
    if type(itemID) == "number" then AddLines(tooltip, itemID) end
end

---OnTooltipSetItem, for clients without TooltipDataProcessor.
---@param tooltip GameTooltip
local function OnTooltipSetItem(tooltip)
    local _, link = tooltip:GetItem()
    local itemID = ItemIDFromLink(link)
    if itemID then AddLines(tooltip, itemID) end
end

---@param tooltip GameTooltip
local function OnTooltipCleared(tooltip)
    showing[tooltip] = nil
end

---Hooks the item tooltips: through TooltipDataProcessor where the client has it (every item
---tooltip), else GameTooltip's and ItemRefTooltip's OnTooltipSetItem.
function ns.HookTooltips()
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnItemData)
    else
        for _, tooltip in ipairs({ GameTooltip, ItemRefTooltip }) do
            tooltip:HookScript("OnTooltipSetItem", OnTooltipSetItem)
        end
    end
    for _, tooltip in ipairs({ GameTooltip, ItemRefTooltip }) do
        tooltip:HookScript("OnTooltipCleared", OnTooltipCleared)
    end
end

local frame = CreateFrame("Frame")

-- Stays registered after this addon has loaded: the auction house's UI loads only when the AH is
-- first opened (Deals.lua).
---@param name string the addon that finished loading
function frame:ADDON_LOADED(name)
    if name == "Blizzard_AuctionHouseUI" then ns.HookAuctionHouse() end
    if name ~= ADDON_NAME then return end
    ns.LoadSettings()
    ns.LoadLibraryRecipes()
    ns.LoadCharacter()
    ns.HookTooltips()
    for _, event in ipairs({
        "PLAYER_LOGIN",
        "PLAYER_LOGOUT",
        "MODIFIER_STATE_CHANGED",
        "SKILL_LINES_CHANGED",
        "TRADE_SKILL_SHOW",
        "TRADE_SKILL_LIST_UPDATE",
        "TRADE_SKILL_UPDATE",
        "NEW_RECIPE_LEARNED",
    }) do
        -- Each client knows only its own profession window's events, and an unknown one is an
        -- error: WoW: Forever has no TRADE_SKILL_UPDATE.
        if not C_EventUtils or C_EventUtils.IsEventValid(event) then self:RegisterEvent(event) end
    end
end

-- The professions are known by now, and the spellbook says which recipes it holds.
function frame:PLAYER_LOGIN()
    ns.ReadProfessions()
    ns.ScanSpellbook()
end

function frame:PLAYER_LOGOUT()
    ns.StripDefaults()
end

-- A profession learned, dropped or its skill gone up.
function frame:SKILL_LINES_CHANGED()
    ns.ReadProfessions()
end

-- The profession window opened or its list filled: it knows `learned` for every recipe. Classic
-- Era's window says TRADE_SKILL_UPDATE where WoW: Forever's says TRADE_SKILL_LIST_UPDATE.
frame.TRADE_SKILL_SHOW = ns.ScanTradeSkill
frame.TRADE_SKILL_LIST_UPDATE = ns.ScanTradeSkill
frame.TRADE_SKILL_UPDATE = ns.ScanTradeSkill

---@param recipeID number
function frame:NEW_RECIPE_LEARNED(recipeID)
    ns.Learned(recipeID)
end

-- Shift pressed or let go: rebuild the tooltips showing a block, so it grows or shrinks.
---@param key string "LSHIFT", "RCTRL", ...
function frame:MODIFIER_STATE_CHANGED(key)
    if key ~= "LSHIFT" and key ~= "RSHIFT" then return end
    -- Copied first: a refresh clears the tooltip and adds it again, which must not happen to the
    -- table being walked.
    ---@type GameTooltip[]
    local tooltips = {}
    for tooltip in pairs(showing) do
        tooltips[#tooltips + 1] = tooltip
    end
    for _, tooltip in ipairs(tooltips) do
        if tooltip:IsShown() and tooltip.RefreshData then tooltip:RefreshData() end
    end
end

---@param self Frame
---@param event string
---@param ... any the event's own arguments
local function onEvent(self, event, ...)
    self[event](self, ...)
end
frame:SetScript("OnEvent", onEvent)
frame:RegisterEvent("ADDON_LOADED")
