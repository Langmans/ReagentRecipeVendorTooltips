-- The recipe filters in the auction house's filter menu. Item 900 teaches Fish Stew (recipe 100,
-- learned at Cooking 50; 12s at the vendor), 901 Fried Fish (101, at 100; no vendor price); 501 is
-- a reagent. See tests/wow.lua for the AH's own side.

local CHEAP, RESELL = "Cheaper than the vendor", "Worth reselling"
local UNKNOWN, LEARN = "Not known yet", "One of my characters can learn it"
local DROP = "Drops and others without a vendor"

describe("the auction house's recipe filters", function()
    ---A client with an open AH, on a character with this Cooking skill (none without).
    local function atAuctionHouse(rank)
        local client = NewClient({ itemDB = true }):login():openAuctionHouse({})
        client.ns.me.professions = rank and { [185] = { rank = rank, max = 300 } } or {}
        return client
    end

    it("are checkboxes under their own title in the filter menu, all off", function()
        local entries = atAuctionHouse():auctionFilterMenu()
        assert.same({ text = "Recipes", title = true }, entries[1])
        for i, text in ipairs({ CHEAP, RESELL, UNKNOWN, LEARN, DROP }) do
            assert.equal(text, entries[i + 1].text)
            assert.equal(false, entries[i + 1].checked)
        end
        assert.equal(6, #entries)
    end)

    it("leave the list alone when none is on", function()
        local client = atAuctionHouse():searchAuctionHouse({ { 900, 1000 }, { 501, 1 } }, { { 901, 1 } })
        assert.same({ 900, 501 }, client:auctionItems())
        assert.equal(0, client.ahRequests)
        assert.truthy(AuctionHouseFrame.BrowseResultsFrame.ItemList.refreshCallback)
    end)

    it("cheap: the gold lines alone", function()
        local client = atAuctionHouse():toggleAuctionFilter(CHEAP)
        client:searchAuctionHouse({ { 501, 1 }, { 900, 1000 }, { 900, 5000 }, { 901, 1 }, { 900, 0 }, { 900, 1700 } })
        assert.same({ 900, 900 }, client:auctionItems())
    end)

    it("resell: what sells for more than the vendor asks, after the AH's cut", function()
        local client = atAuctionHouse():toggleAuctionFilter(RESELL)
        client:searchAuctionHouse({ { 900, 1250 }, { 901, 9000 }, { 900, 3600 }, { 501, 9000 }, { 900, 1000 } })
        assert.same({ 900 }, client:auctionItems())
        assert.equal(3600, AuctionHouseFrame.BrowseResultsFrame.browseResults[1].minPrice)
    end)

    it("not known yet: what this character does not know, whatever it costs", function()
        local client = atAuctionHouse():toggleAuctionFilter(UNKNOWN)
        client.ns.me.known = { [100] = true }
        client:searchAuctionHouse({ { 900, 1 }, { 901, 0 }, { 501, 1 } })
        assert.same({ 901 }, client:auctionItems())
    end)

    it("can learn: a character with the profession, the skill and not the recipe", function()
        local client = atAuctionHouse(60):toggleAuctionFilter(LEARN)
        local rows = { { 900, 1 }, { 901, 1 }, { 501, 1 } }
        assert.same({ 900 }, client:searchAuctionHouse(rows):auctionItems())
        client.ns.me.known = { [100] = true }
        assert.same({}, client:searchAuctionHouse(rows):auctionItems())
        client.ns.db.characters.Alt = {
            name = "Alt",
            realm = "",
            faction = "Horde",
            professions = { [185] = { rank = 100, max = 150 } },
            known = {},
        }
        assert.same({ 900, 901 }, client:searchAuctionHouse(rows):auctionItems())
        client.ns.db.characters.Alt.professions[185] = { max = 150 }
        assert.same({}, client:searchAuctionHouse(rows):auctionItems(), "a skill that was never read")
    end)

    -- With ProfessionDB: item 950 is sold by a vendor, 951 is not, 952 is sold but not in the
    -- addon's own Cooking data (FakeProfessionDB in tests/wow.lua).
    describe("with recipes no vendor sells", function()
        local ROWS = { { 900, 1 }, { 950, 1 }, { 951, 1 }, { 952, 1 }, { 501, 1 } }

        local function withDrops(filter)
            local client = NewClient({ itemDB = true, professionDB = true }):login():openAuctionHouse({})
            return client:toggleAuctionFilter(filter)
        end

        it("drop: those alone", function()
            assert.same({ 951 }, withDrops(DROP):searchAuctionHouse(ROWS):auctionItems())
        end)

        it("not known yet: they are in it, until the character knows them", function()
            local client = withDrops(UNKNOWN):searchAuctionHouse(ROWS)
            assert.same({ 900, 950, 951, 952 }, client:auctionItems())
            client.ns.Learned(201)
            assert.same({ 900, 950, 952 }, client:searchAuctionHouse(ROWS):auctionItems())
        end)

        it("can learn: they are in it, for a character with the skill", function()
            local client = withDrops(LEARN)
            client.ns.me.professions = { [171] = { rank = 1, max = 75 } }
            assert.same({ 951 }, client:searchAuctionHouse(ROWS):auctionItems())
        end)

        it("resell: they are not, even with a vendor price", function()
            local client = withDrops(RESELL)
            local itemDB = LibStub.libs["LibItemDB-1.0"]
            itemDB.GetVendorBuyPrice = function()
                return 10
            end
            assert.same({ 950 }, client:searchAuctionHouse({ { 950, 900 }, { 951, 900 } }):auctionItems())
        end)
    end)

    it("together: only what passes them all", function()
        local client = atAuctionHouse(60):toggleAuctionFilter(CHEAP):toggleAuctionFilter(UNKNOWN)
        client:searchAuctionHouse({ { 900, 1000 }, { 900, 5000 }, { 901, 1 } })
        assert.same({ 900 }, client:auctionItems())
    end)

    it("filter the results at once, and give them back when turned off", function()
        local client = atAuctionHouse():searchAuctionHouse({ { 900, 1000 }, { 501, 1 } })
        client:toggleAuctionFilter(CHEAP)
        assert.same({ 900 }, client:auctionItems())
        assert.equal(true, client:auctionFilterMenu()[2].checked)
        client:toggleAuctionFilter(CHEAP)
        assert.same({ 900, 501 }, client:auctionItems())
    end)

    it("turned on, pick the Recipes category, so the server sends recipes alone", function()
        local client = atAuctionHouse():searchAuctionHouse({ { 900, 1000 }, { 501, 1 } })
        local categories = AuctionHouseFrame.CategoriesList
        client:toggleAuctionFilter(CHEAP)
        assert.equal(2, categories.category)
        assert.same({ 2 }, client.ahSearches, "the search on screen runs again, for recipes")
        assert.same({ 900 }, client:auctionItems())
        client:toggleAuctionFilter(UNKNOWN):toggleAuctionFilter(CHEAP)
        assert.same({ 2 }, client.ahSearches, "the category was there already")
    end)

    it("keep a profession picked under Recipes, and leave a list of favorites a list of favorites", function()
        local client = atAuctionHouse():searchAuctionHouse({ { 900, 1000 }, { 501, 1 } })
        local categories = AuctionHouseFrame.CategoriesList
        categories.category, categories.subCategory = 2, 5
        client:toggleAuctionFilter(CHEAP)
        assert.equal(5, categories.subCategory)
        assert.same({}, client.ahSearches)
        client:toggleAuctionFilter(CHEAP)
        categories.category, AuctionHouseFrame.isDisplayingFavorites = nil, true
        client:toggleAuctionFilter(CHEAP)
        assert.same({}, client.ahSearches)
        assert.same({ 900 }, client:auctionItems())
    end)

    it("still filter on a client without that category", function()
        local client = atAuctionHouse():searchAuctionHouse({ { 900, 1000 }, { 501, 1 } })
        table.remove(AuctionCategories)
        assert.same({ 900 }, client:toggleAuctionFilter(CHEAP):auctionItems())
        assert.same({}, client.ahSearches)
    end)

    it("without a search only wait for one", function()
        local client = atAuctionHouse():toggleAuctionFilter(CHEAP)
        assert.equal(false, AuctionHouseFrame.BrowseResultsFrame.searchStarted)
        assert.same({}, client:auctionItems())
    end)

    it("filter the list another addon puts in place of the results later (DeltaSim)", function()
        local client = atAuctionHouse():toggleAuctionFilter(CHEAP)
        client:searchAuctionHouse({ { 900, 1000 }, { 501, 1 } })
        local browse = AuctionHouseFrame.BrowseResultsFrame
        browse.browseResults = C_AuctionHouse.GetBrowseResults()
        browse.ItemList:DirtyScrollFrame()
        browse.ItemList:RefreshScrollFrame()
        assert.same({ 900 }, client:auctionItems())
        client:toggleAuctionFilter(CHEAP)
        browse.ItemList:DirtyScrollFrame()
        assert.same({ 900, 501 }, client:auctionItems())
    end)

    it("fetch the pages that are left, one at a time", function()
        local client = atAuctionHouse():toggleAuctionFilter(CHEAP)
        client:searchAuctionHouse({ { 501, 1 } }, { { 900, 1000 }, { 501, 2 } }, { { 900, 1100 } })
        assert.equal(1, client.ahRequests)
        assert.is_nil(AuctionHouseFrame.BrowseResultsFrame.ItemList.refreshCallback, "the list asks too")
        client:nextAuctionPage()
        assert.same({ 900 }, client:auctionItems())
        assert.equal(2, client.ahRequests)
        client:nextAuctionPage()
        assert.same({ 900, 900 }, client:auctionItems())
        assert.equal(2, client.ahRequests, "that was the last page")
    end)

    it("wait with the next page until the AH takes requests again", function()
        local client = atAuctionHouse():toggleAuctionFilter(CHEAP)
        client.ahBusy = true
        client:searchAuctionHouse({ { 501, 1 } }, { { 900, 1000 } })
        assert.equal(0, client.ahRequests)
        client.ahBusy = false
        client:fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
        assert.equal(1, client.ahRequests)
        client:fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
        assert.equal(1, client.ahRequests, "already on its way")
    end)

    it("ask again for a page whose request was dropped", function()
        local client = atAuctionHouse():toggleAuctionFilter(CHEAP)
        client:searchAuctionHouse({ { 501, 1 } }, { { 900, 1000 } })
        client:fire("AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED")
        assert.equal(1, client.ahRequests, "not before the AH is ready")
        client:fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
        assert.equal(2, client.ahRequests)
        client:nextAuctionPage()
        assert.same({ 900 }, client:auctionItems())
    end)

    it("fetch nothing while the list is hidden, and go on when it shows again", function()
        local client = atAuctionHouse():toggleAuctionFilter(CHEAP)
        local browse = AuctionHouseFrame.BrowseResultsFrame
        browse:Hide()
        client:searchAuctionHouse({ { 501, 1 } }, { { 900, 1000 } })
        assert.equal(0, client.ahRequests, "another addon's scan asks for its own pages")
        browse:Show()
        browse.hooks.OnShow[1](browse)
        assert.equal(1, client.ahRequests)
        browse.hooks.OnShow[1](browse)
        assert.equal(1, client.ahRequests, "already on its way")
    end)

    it("show Blizzard's cross on the filter button, which clears them too", function()
        local client = atAuctionHouse():searchAuctionHouse({ { 900, 1000 }, { 501, 1 } })
        local bar = AuctionHouseFrame.SearchBar
        local cross = bar.FilterButton.ClearFiltersButton
        client:toggleAuctionFilter(CHEAP)
        assert.equal(true, cross.shown)
        bar:UpdateClearFiltersButton()
        assert.equal(true, cross.shown, "after one of Blizzard's own filters changed")
        cross:Hide()
        bar.hooks.OnShow[1](bar)
        assert.equal(true, cross.shown, "after the AH was opened again")
        bar.FilterButton:Reset()
        assert.equal(false, cross.shown)
        assert.equal(false, client:auctionFilterMenu()[2].checked)
        assert.same({ 900, 501 }, client:auctionItems())
        client:toggleAuctionFilter(CHEAP):toggleAuctionFilter(CHEAP)
        assert.equal(false, cross.shown, "the last one turned off by hand")
    end)
end)
