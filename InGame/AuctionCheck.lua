---@diagnostic disable: wrong-flavor-api
local ADDON_NAME, ns = ...

-- Checks in the running game, for development: the packager leaves this file out of a release.
-- /rrvt check, at the auction house, goes through the recipe filters, the gold lines and the
-- tooltips by itself and takes screenshots of what only eyes can judge. It never starts on its
-- own: it searches the auction house, and so do other addons. When one does so in between, the
-- check stops and says which. A purchase, a vendor's prices and the AH's cut are only watched.
--
-- Results go into the saved variables' `journal`, in the form Mod Todo reads: { t, step, ok, info }.

local L = ns.L
local Filters = ns.AuctionFilters
---@type ReagentRecipeVendorTooltipsAuctionFilter[]
local FilterList = Filters.list

local TICK = 0.2
local PATIENCE = 60
local JOURNAL_MAX = 50

---The check that is running: its steps as a coroutine, what it found wrong, what it could not
---check, and the addon that searched in between.
---@class ReagentRecipeVendorTooltipsCheck
---@field routine thread
---@field problems string[]
---@field notes string[]
---@field intruder string?

---@type ReagentRecipeVendorTooltipsCheck?
local running

---@param text string
local function Say(text)
    ns.Print("check: " .. text)
end

---@param step string
---@param ok boolean
---@param info string?
local function Record(step, ok, info)
    ---@type ReagentRecipeVendorTooltipsSettings
    local db = ReagentRecipeVendorTooltipsDB
    local journal = db.journal or {}
    db.journal = journal
    journal[#journal + 1] = { t = time(), step = step, ok = ok, info = info }
    if #journal > JOURNAL_MAX then table.remove(journal, 1) end
    Say(step .. (ok and " ok" or " FAILED") .. (info and info ~= "" and ": " .. info or ""))
end

---What each watched step last came to, so that it is noted once and again when it changes.
---@type table<string, boolean>
local last = {}

---@param step string
---@param ok boolean
---@param info string
local function RecordChange(step, ok, info)
    if last[step] == ok then return end
    last[step] = ok
    Record(step, ok, info)
end

---@return ReagentRecipeVendorTooltipsAuctionHouseFrame
local function House()
    ---@type ReagentRecipeVendorTooltipsAuctionHouseFrame
    local house = AuctionHouseFrame
    return house
end

---@param check ReagentRecipeVendorTooltipsCheck
---@param text string
local function Problem(check, text)
    check.problems[#check.problems + 1] = text
end

-- ---- Waiting ----

---Ends the check without a result.
---@param reason string
local function Stop(reason)
    error({ stop = reason })
end

---Lets the game go on until `done` says so; the check stops when that takes too long.
---@param check ReagentRecipeVendorTooltipsCheck
---@param what string
---@param done fun(): boolean
local function Wait(check, what, done)
    local deadline = GetTime() + PATIENCE
    while not done() do
        if GetTime() > deadline then Stop(what .. " took too long") end
        coroutine.yield()
        if check.intruder then Stop("another search came in between, from " .. check.intruder .. "; try again") end
        if not House():IsShown() then Stop("the auction house was closed") end
    end
end

---@param check ReagentRecipeVendorTooltipsCheck
---@param seconds number
local function Pause(check, seconds)
    local moment = GetTime() + seconds
    Wait(check, "a pause", function()
        return GetTime() >= moment
    end)
end

-- ---- Searches: the check's own and those of others ----

local ownSearch = false
local searches = 0
local arrived = false
local watching = false

---Calls a function that may search the auction house, as the check's own search.
---@param search fun()
local function Own(search)
    ownSearch = true
    search()
    ownSearch = false
end

local function WatchSearches()
    if watching then return end
    watching = true
    hooksecurefunc(C_AuctionHouse, "SendBrowseQuery", function()
        if ownSearch then
            searches = searches + 1
        elseif running then
            running.intruder = debugstack(2):match("AddOns[/\\]([^/\\]+)") or "the player"
        end
    end)
    hooksecurefunc(House().BrowseResultsFrame, "UpdateBrowseResults", function()
        arrived = true
    end)
end

---Switches a filter and waits for the whole list. `search`: search anew when the switch did not.
---@param check ReagentRecipeVendorTooltipsCheck
---@param filter ReagentRecipeVendorTooltipsAuctionFilter
---@param search boolean?
local function Switch(check, filter, search)
    local before = searches
    arrived = false
    Own(function()
        Filters.Toggle(filter)
    end)
    if search and searches == before then
        arrived = false
        Own(function()
            House().SearchBar:StartSearch()
        end)
    end
    Wait(check, "loading the list", function()
        return arrived and C_AuctionHouse.HasFullBrowseResults()
    end)
    -- Another addon may sort the list out as well, a moment later.
    Pause(check, 1)
end

-- ---- The checks ----

---Compares the list with everything the auction house sent.
---@param check ReagentRecipeVendorTooltipsCheck
---@param what string
---@param unfiltered boolean?
local function CheckList(check, what, unfiltered)
    ---@type ReagentRecipeVendorTooltipsBrowseResult[]
    local sent = C_AuctionHouse.GetBrowseResults()
    local shown, expected = House().BrowseResultsFrame.browseResults, 0
    for _, result in ipairs(sent) do
        if unfiltered or Filters.Passes(result) then expected = expected + 1 end
    end
    if #shown ~= expected then
        Problem(check, ("%s: %d lines, %d expected of %d"):format(what, #shown, expected, #sent))
    end
end

---The gold lines on the screen against the prices they show.
---@param check ReagentRecipeVendorTooltipsCheck
---@param what string
local function CheckGold(check, what)
    House().BrowseResultsFrame.ItemList.ScrollBox:ForEachFrame(function(line)
        local result = line.rowData
        local itemID = result and result.itemKey and result.itemKey.itemID
        if not result or not itemID then return end
        local price, tint = result.minPrice or 0, ns.DealTints[line]
        local deal = ns.db.deals and price > 0 and ns.IsDeal(itemID, price)
        local gold = tint ~= nil and tint:IsShown()
        if gold ~= deal then Problem(check, ("%s: item %d gold %s"):format(what, itemID, tostring(gold))) end
    end)
end

---@param check ReagentRecipeVendorTooltipsCheck
local function CheckCategory(check)
    local index = House().CategoriesList:GetSelectedCategory()
    ---@type {name: string}?
    local category = AuctionCategories[index or 0]
    if not category or category.name ~= AUCTION_CATEGORY_RECIPES then Problem(check, "category: not Recipes") end
    ---@type ReagentRecipeVendorTooltipsBrowseResult[]
    local sent = C_AuctionHouse.GetBrowseResults()
    if #sent == 0 then Stop("the auction house has no recipes for this search; empty the search box") end
    for _, result in ipairs(sent) do
        local itemID = result.itemKey and result.itemKey.itemID or 0
        local _, _, _, _, _, class = C_Item.GetItemInfoInstant(itemID)
        if class ~= Enum.ItemClass.Recipe then
            Problem(check, "category: item " .. itemID .. " is no recipe")
            return
        end
    end
end

---@param check ReagentRecipeVendorTooltipsCheck
local function Photo(check)
    Pause(check, 0.5)
    Screenshot()
    Pause(check, 0.5)
end

---Opens a result and goes back to the list.
---@param check ReagentRecipeVendorTooltipsCheck
---@param what string
---@param result ReagentRecipeVendorTooltipsBrowseResult
local function CheckBack(check, what, result)
    ---@type ItemKey
    local key = result.itemKey
    Wait(check, "opening an item", function()
        return C_AuctionHouse.IsThrottledMessageSystemReady() and C_AuctionHouse.GetItemKeyInfo(key) ~= nil
    end)
    House():SelectBrowseResult(result)
    Pause(check, 2)
    House():SetDisplayMode(AuctionHouseFrameDisplayMode.Buy)
    Pause(check, 1)
    CheckList(check, what .. ", back from an item")
end

---@param check ReagentRecipeVendorTooltipsCheck
---@param filter ReagentRecipeVendorTooltipsAuctionFilter
local function CheckCross(check, filter)
    local bar = House().SearchBar
    local cross = bar.FilterButton.ClearFiltersButton
    if cross:IsShown() then
        check.notes[#check.notes + 1] = "cross not checked, the AH's own filters are on"
        return
    end
    Switch(check, filter)
    if not cross:IsShown() then Problem(check, "cross: not shown") end
    cross:Click()
    if Filters.IsActive(filter) then Problem(check, "cross: the filter stays on") end
    CheckList(check, "after the cross", true)
end

---The first recipe that is more expensive on the auction house than at the vendor, or cheaper.
---@param expensive boolean
---@return number?
local function FindRecipe(expensive)
    ---@type ReagentRecipeVendorTooltipsBrowseResult[]
    local sent = C_AuctionHouse.GetBrowseResults()
    for _, result in ipairs(sent) do
        local itemID = result.itemKey and result.itemKey.itemID or 0
        local price = ns.IsRecipeItem(itemID) and ns.AuctionPrice(itemID)
        local vendorPrice = price and ns.VendorPrice(itemID)
        if price and vendorPrice and price ~= vendorPrice and (price > vendorPrice) == expensive then return itemID end
    end
end

---@param check ReagentRecipeVendorTooltipsCheck
---@param expensive boolean
local function CheckTooltip(check, expensive)
    local what = expensive and "tooltip of an expensive recipe" or "tooltip of a cheap recipe"
    local itemID = FindRecipe(expensive)
    if not itemID then
        check.notes[#check.notes + 1] = "no " .. what .. " to check"
        return
    end
    GameTooltip:SetOwner(House().BrowseResultsFrame, "ANCHOR_CURSOR")
    GameTooltip:SetItemByID(itemID)
    local wanted, found = expensive and L.COMPARE_RESELL or L.COMPARE_VENDOR, false
    for i = 1, GameTooltip:NumLines() do
        ---@type FontString?
        local line = _G["GameTooltipTextLeft" .. i]
        local text = line and line:GetText()
        if text and text:find(wanted, 1, true) then found = true end
    end
    if not found then Problem(check, what .. ": no " .. wanted .. " on item " .. itemID) end
    Photo(check)
    GameTooltip:Hide()
end

---How many Lua errors BugGrabber caught that name this addon.
---@return number
local function OwnErrors()
    local count = 0
    if not BugGrabber then return count end
    ---@type {message: string?, stack: string?, counter: number?}[]
    local all = BugGrabber:GetDB()
    for _, caught in ipairs(all) do
        local text = tostring(caught.message) .. tostring(caught.stack)
        if text:find(ADDON_NAME, 1, true) then count = count + (caught.counter or 1) end
    end
    return count
end

---@param check ReagentRecipeVendorTooltipsCheck
local function Steps(check)
    local house, errors, opened = House(), OwnErrors(), false
    local bar, scrollBox = house.SearchBar, house.BrowseResultsFrame.ItemList.ScrollBox
    for index, filter in ipairs(FilterList) do
        Switch(check, filter, index == 1)
        if index == 1 then
            CheckCategory(check)
            bar.FilterButton:OpenMenu()
            Photo(check)
            bar.FilterButton:CloseMenu()
        end
        CheckList(check, filter.text)
        CheckGold(check, filter.text)
        local first = house.BrowseResultsFrame.browseResults[1]
        if first and not opened then
            opened = true
            CheckBack(check, filter.text, first)
        end
        Switch(check, filter)
        CheckList(check, filter.text .. " off", true)
    end
    CheckCross(check, FilterList[1])
    scrollBox:ScrollToEnd()
    Pause(check, 1)
    CheckGold(check, "end of the list")
    scrollBox:ScrollToBegin()
    Pause(check, 1)
    CheckGold(check, "start of the list")
    CheckTooltip(check, false)
    CheckTooltip(check, true)
    if OwnErrors() > errors then Problem(check, "Lua errors, see BugSack") end
end

-- ---- Running ----

---Goes on with the check, and again a moment later until it is through; then puts the filters and
---the category back. An error in a step counts as a problem.
---@param check ReagentRecipeVendorTooltipsCheck
---@param restore fun()
local function Continue(check, restore)
    ---@type boolean, string|{stop: string}|nil
    local fine, failure = coroutine.resume(check.routine, check)
    if fine and coroutine.status(check.routine) ~= "dead" then
        C_Timer.After(TICK, function()
            Continue(check, restore)
        end)
        return
    end
    running = nil
    restore()
    if type(failure) == "table" then
        Say(failure.stop)
        return
    end
    if not fine then Problem(check, tostring(failure)) end
    local ok = #check.problems == 0
    Record("ah", ok, table.concat(ok and check.notes or check.problems, "; "))
end

function ns.Commands.check()
    if running then return Say("already running") end
    local house = AuctionHouseFrame and House()
    if not C_AuctionHouse or not house or not house.BrowseResultsFrame:IsVisible() then
        return Say("open the auction house on its Buy tab first")
    end
    for _, filter in ipairs(FilterList) do
        if Filters.IsActive(filter) then return Say("turn the recipe filters off first") end
    end
    WatchSearches()
    local categories = house.CategoriesList
    local category, subCategory, subSubCategory = categories:GetSelectedCategory()
    ---@type ReagentRecipeVendorTooltipsCheck
    local check = { routine = coroutine.create(Steps), problems = {}, notes = {} }
    running = check
    Say("about a minute; leave the auction house open and the mouse still")
    Continue(check, function()
        ownSearch = false
        for _, filter in ipairs(FilterList) do
            if Filters.IsActive(filter) then Filters.Toggle(filter) end
        end
        categories:SetSelectedCategory(category, subCategory, subSubCategory)
    end)
end

-- ---- Watching what the player does ----

local function CheckMerchant()
    -- Classic Era has the older GetMerchantItemInfo; its check is by hand.
    if not C_MerchantFrame or not C_MerchantFrame.GetItemInfo then return end
    for index = 1, GetMerchantNumItems() do
        local itemID = GetMerchantItemID(index)
        local item = itemID and ns.IsRecipeItem(itemID) and C_MerchantFrame.GetItemInfo(index)
        local known = item and not item.hasExtendedCost and ns.VendorPrice(itemID)
        if known then
            local info = ("item %d: %d asked, %d known"):format(itemID, item.price, known)
            RecordChange("vendor", item.price == known, info)
        end
    end
end

local function CheckInvoices()
    for index = 1, GetInboxNumItems() do
        local kind, _, _, bid, _, _, cut = GetInboxInvoiceInfo(index)
        if kind == "seller" and bid and cut and bid > 0 then
            -- What is left of the sale by the addon's own sum; the game may round the other way.
            local ok = math.abs(ns.ResaleProfit(bid, 0) - (bid - cut)) <= 1
            RecordChange("cut", ok, ("%.1f%% of %d"):format(cut / bid * 100, bid))
        end
    end
end

---@type table<string, fun(name: string|number, call: string)>
local Watch = {
    AUCTION_HOUSE_PURCHASE_COMPLETED = function()
        for _, filter in ipairs(FilterList) do
            if Filters.IsActive(filter) then return RecordChange("buy", true, "from a filtered list") end
        end
    end,
    ---@param name string|number
    ---@param call string
    ADDON_ACTION_BLOCKED = function(name, call)
        if name == ADDON_NAME then RecordChange("buy", false, "blocked: " .. call) end
    end,
    -- A moment later, when ItemDB has read the vendor's prices too.
    MERCHANT_SHOW = function()
        C_Timer.After(1, CheckMerchant)
    end,
    MAIL_INBOX_UPDATE = CheckInvoices,
}

local watcher = CreateFrame("Frame")
for event in pairs(Watch) do
    if C_EventUtils.IsEventValid(event) then watcher:RegisterEvent(event) end
end
---@param _frame Frame
---@param event string
watcher:SetScript("OnEvent", function(_frame, event, ...)
    Watch[event](...)
end)
