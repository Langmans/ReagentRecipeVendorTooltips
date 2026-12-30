local _, ns = ...

-- Recipe filters in the auction house's own filter menu (Blizzard_AuctionHouseUI, which Classic
-- Era lacks). The server can only be asked for recipes, which the Recipes category does; what the
-- filters look at it does not know, so they thin out the results the client has: after every page
-- Blizzard's browse frame takes in, and at once when a filter is switched. While one is on, the
-- pages that are left are fetched too, as the list alone only asks for more on scrolling.
-- They know the recipes vendors sell and, with ProfessionDB, the others that have an item (mostly
-- drops); any other item is left out. The two that look at the vendor's price only let through
-- what a vendor sells. Not saved: a list that still hides things a day later is a riddle.

local L = ns.L

local MENU_TAG = "MENU_AUCTION_HOUSE_SEARCH_FILTER"

---Whether `check` holds for a recipe the item teaches.
---@param itemID number
---@param check fun(recipeID: number): boolean
---@return boolean
local function TeachesOne(itemID, check)
    ---@type number[]?
    local recipes = ns.RecipesTaught(itemID)
    if not recipes then return false end
    for _, recipeID in ipairs(recipes) do
        if check(recipeID) then return true end
    end
    return false
end

---@param recipeID number
---@return boolean
local function Unknown(recipeID)
    return not ns.KnowsSelf(recipeID)
end

-- What the filters let through: each gets a recipe item and its lowest price, 0 when it can only
-- be bid on.

---@param itemID number
---@param price number copper
---@return boolean
local function IsCheap(itemID, price)
    return price > 0 and ns.IsDeal(itemID, price)
end

---@param itemID number
---@param price number copper
---@return boolean
local function IsWorthReselling(itemID, price)
    local vendorPrice = ns.IsRecipeItem(itemID) and ns.VendorPrice(itemID)
    return vendorPrice and ns.ResaleProfit(price, vendorPrice) > 0 or false
end

---@param itemID number
---@return boolean
local function IsUnknown(itemID)
    return TeachesOne(itemID, Unknown)
end

---@param itemID number
---@return boolean
local function IsLearnable(itemID)
    return TeachesOne(itemID, ns.AnyoneCanLearn)
end

---@param recipeID number
---@return boolean
local function Unsold(recipeID)
    local recipe = ns.Data.others[recipeID]
    return recipe ~= nil and not recipe.sold
end

---@param itemID number
---@return boolean
local function IsDrop(itemID)
    return TeachesOne(itemID, Unsold)
end

---The filters in the menu's order.
---@type ReagentRecipeVendorTooltipsAuctionFilter[]
local FILTERS = {
    { text = L.FILTER_CHEAP, passes = IsCheap },
    { text = L.FILTER_RESELL, passes = IsWorthReselling },
    { text = L.FILTER_UNKNOWN, passes = IsUnknown },
    { text = L.FILTER_LEARN, passes = IsLearnable },
    { text = L.FILTER_DROP, passes = IsDrop },
}

---The filters that are on, and how many.
---@type table<ReagentRecipeVendorTooltipsAuctionFilter, true>
local active = {}
local activeCount = 0

---@param result ReagentRecipeVendorTooltipsBrowseResult
---@return boolean
local function Passes(result)
    local itemID = result.itemKey and result.itemKey.itemID
    if not itemID or not ns.RecipesTaught(itemID) then return false end
    for filter in pairs(active) do
        if not filter.passes(itemID, result.minPrice or 0) then return false end
    end
    return true
end

-- Whether a next page is on its way: asking twice would fetch two.
local requested = false

---Asks for the next page. Only while the list is on screen: another addon's scan (Auctionator)
---runs through the same results and asks for its own pages. And only when the AH takes a request,
---so what the player does goes first; OnThrottleEvent tries again when it does.
---@param browse ReagentRecipeVendorTooltipsBrowseFrame
local function RequestMore(browse)
    if activeCount == 0 or requested or not browse.searchStarted or not browse:IsVisible() then return end
    local api = C_AuctionHouse
    ---@diagnostic disable-next-line: wrong-flavor-api
    if api.HasFullBrowseResults() or not api.IsThrottledMessageSystemReady() then return end
    requested = true
    ---@diagnostic disable-next-line: wrong-flavor-api
    api.RequestMoreBrowseResults()
end

---@param _frame Frame
---@param event string
local function OnThrottleEvent(_frame, event)
    if event == "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED" then
        requested = false
    else
        ---@type ReagentRecipeVendorTooltipsBrowseFrame
        local browse = AuctionHouseFrame.BrowseResultsFrame
        RequestMore(browse)
    end
end

---Takes out what does not pass, in place, as the frame appends the next page to this same table.
---@param browse ReagentRecipeVendorTooltipsBrowseFrame
local function ThinOut(browse)
    local results, kept = browse.browseResults, 0
    for index = 1, #results do
        local result = results[index]
        results[index] = nil
        if Passes(result) then
            kept = kept + 1
            results[kept] = result
        end
    end
end

---Runs when the list is to be drawn anew on the next frame: an addon that sorts out the list too
---(DeltaSim) puts a table of its own in place of the results, some time after they came in.
local function OnListDirty()
    ---@type ReagentRecipeVendorTooltipsBrowseFrame
    local browse = AuctionHouseFrame.BrowseResultsFrame
    if activeCount > 0 then ThinOut(browse) end
end

---Runs after the browse frame took in results.
---@param browse ReagentRecipeVendorTooltipsBrowseFrame
local function FilterResults(browse)
    requested = false
    if activeCount == 0 then return end
    ThinOut(browse)
    -- The list's own way to ask for more; RequestMore takes over.
    browse.ItemList:SetRefreshCallback(nil)
    browse.ItemList:RefreshScrollFrame()
    RequestMore(browse)
end

---Shows Blizzard's red cross on the filter button while a filter is on; Blizzard's code only looks
---at its own filters.
---@param searchBar ReagentRecipeVendorTooltipsSearchBar
local function ShowClearButton(searchBar)
    if activeCount > 0 then searchBar.FilterButton.ClearFiltersButton:Show() end
end

---Picks the Recipes category at the left when another one or none is, so that Blizzard's search asks
---the server for recipes alone; a profession picked under it stays.
---@return boolean picked whether the category changed
local function PickRecipes()
    local categories = AuctionHouseFrame.CategoriesList
    ---@type {name: string}[]
    local all = AuctionCategories
    for index, category in ipairs(all) do
        if category.name == AUCTION_CATEGORY_RECIPES then
            if categories:GetSelectedCategory() == index then return false end
            categories:SetSelectedCategory(index)
            return true
        end
    end
    return false
end

---Shows the results of the search again, through the filters that are on now.
local function Refresh()
    local browse = AuctionHouseFrame.BrowseResultsFrame
    if browse.searchStarted then browse:UpdateBrowseResults() end
end

---@param filter ReagentRecipeVendorTooltipsAuctionFilter
---@return boolean
local function IsActive(filter)
    return active[filter] == true
end

---@param filter ReagentRecipeVendorTooltipsAuctionFilter
local function Toggle(filter)
    if active[filter] then
        active[filter], activeCount = nil, activeCount - 1
    else
        active[filter], activeCount = true, activeCount + 1
    end
    local searchBar = AuctionHouseFrame.SearchBar
    -- Blizzard's own look at the cross, then ShowClearButton through its hook.
    searchBar:UpdateClearFiltersButton()
    local picked = activeCount > 0 and PickRecipes()
    if
        picked
        and AuctionHouseFrame.BrowseResultsFrame.searchStarted
        and not AuctionHouseFrame.isDisplayingFavorites
    then
        searchBar:StartSearch()
    else
        Refresh()
    end
end

local function Clear()
    if activeCount == 0 then return end
    wipe(active)
    activeCount = 0
    Refresh()
end

---The filters for InGame/AuctionCheck.lua: the list, one's state and switch, and whether a result
---passes those that are on.
ns.AuctionFilters = { list = FILTERS, IsActive = IsActive, Toggle = Toggle, Passes = Passes }

---Adds the filters to the AH's filter menu and hooks its browse list; once, from
---ns.HookAuctionHouse.
function ns.HookAuctionFilters()
    local browse, searchBar = AuctionHouseFrame.BrowseResultsFrame, AuctionHouseFrame.SearchBar
    hooksecurefunc(browse, "UpdateBrowseResults", FilterResults)
    hooksecurefunc(browse.ItemList, "DirtyScrollFrame", OnListDirty)
    browse:HookScript("OnShow", RequestMore)
    local throttle = CreateFrame("Frame")
    throttle:RegisterEvent("AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED")
    throttle:RegisterEvent("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
    throttle:SetScript("OnEvent", OnThrottleEvent)
    hooksecurefunc(searchBar, "UpdateClearFiltersButton", ShowClearButton)
    searchBar:HookScript("OnShow", ShowClearButton)
    hooksecurefunc(searchBar.FilterButton, "Reset", Clear)
    Menu.ModifyMenu(MENU_TAG, function(_, menu)
        menu:CreateTitle(L.FILTER_TITLE)
        for _, filter in ipairs(FILTERS) do
            menu:CreateCheckbox(filter.text, IsActive, Toggle, filter)
        end
    end)
end
