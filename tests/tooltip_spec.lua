-- The block in item tooltips: collapsed and with Shift, the visibility settings, and the hooks.
-- Item 500 is a reagent of four recipes, 501 of one (Fish Stew); see tests/wow.lua.

describe("a reagent vendors sell without a stock limit (LibItemDB)", function()
    it("shows its block only with Shift by default: the header and the hint", function()
        local client = NewClient({ itemDB = true }):login()
        local lines = client:hover(501)
        assert.same({ "Recipe vendors", "Hold Shift for more" }, { lines[2], lines[3] })
        assert.equal(3, #lines)
        client.shift = true
        assert.truthy(HasLine(client:hover(501), "Fish Stew (50)"))
    end)

    it("always or never, by /recipe vendorsold", function()
        local client = NewClient({ itemDB = true }):login()
        client:slash("vendorsold always")
        assert.truthy(HasLine(client:hover(501), "Fish Stew (50)"))
        client:slash("vendorsold off")
        client.shift = true
        assert.equal(1, #client:hover(501))
    end)

    it("without LibItemDB, or for an item no vendor sells like that, nothing changes", function()
        assert.truthy(HasLine(NewClient():login():hover(501), "Fish Stew (50)"))
        assert.truthy(HasLine(NewClient({ itemDB = true }):login():hover(500), "Fish Stew (50)"))
    end)
end)

describe("the tooltip block", function()
    it("collapsed: three recipes with their nearest vendor, and the Shift hint", function()
        local lines = NewClient():login():hover(500)
        assert.equal("Recipe vendors", lines[2])
        assert.equal("Old Recipe (10)", lines[3])
        assert.equal("  no vendor of your faction", lines[4], "its only vendor is Horde")
        assert.equal("Fish Stew (50)", lines[5])
        assert.equal("  Near Vendor | Elwynn Forest 50.0, 50.0, 100 yd", lines[6])
        assert.equal("Fried Fish (100)", lines[7])
        assert.equal("  Near Vendor | Elwynn Forest 50.0, 50.0, 100 yd", lines[8])
        assert.equal("Hold Shift for more", lines[9])
        assert.equal(9, #lines)
    end)

    it("with Shift: every recipe and every vendor, limited stock and unknown places marked", function()
        local client = NewClient():login()
        client.shift = true
        local lines = client:hover(500)
        assert.truthy(HasLine(lines, "Fourth Dish (150)"), "a recipe the client has no name for keeps the data's name")
        assert.truthy(HasLine(lines, "  Nowhere | location unknown"))
        assert.truthy(
            HasLine(lines, "  Far Vendor | Hillsbrad Foothills 10.0, 10.0, 2729 yd"),
            "its nearer spawn point"
        )
        assert.truthy(HasLine(lines, "  Kalimdor Vendor (limited) | Thunder Bluff 50.0, 50.0"))
        assert.truthy(HasLine(lines, "  Unmapped | location unknown"))
        assert.falsy(HasLine(lines, "Hold Shift"))
    end)

    it("with Shift, max caps recipes and vendors, and says how many recipes are left", function()
        local client = NewClient():login()
        client:slash("max 2")
        client.shift = true
        local lines = client:hover(500)
        assert.truthy(HasLine(lines, "2 more recipes"))
        assert.truthy(HasLine(lines, "  Far Vendor"))
        assert.falsy(HasLine(lines, "Kalimdor Vendor"))
    end)

    it("a recipe's line starts with the icon of the item it makes", function()
        local client = NewClient():login()
        client.ns.Data.recipes[100].creates = 950
        client.icons[950] = 133890
        assert.equal("|T133890:0|t Fish Stew (50)", client:hover(501)[3])
        client.icons[950] = nil
        assert.equal("Fish Stew (50)", client:hover(501)[3], "no icon from the client: none")
    end)

    it("a client without C_Item names the recipe without an icon", function()
        local client = NewClient({ oldItemAPI = true }):login()
        client.ns.Data.recipes[100].creates = 950
        client.icons[950] = 133890
        assert.equal("Fish Stew (50)", client:hover(501)[3])
    end)

    it("an item that belongs to no recipe gets nothing", function()
        assert.equal(1, #NewClient():login():hover(12345))
    end)

    it("a single recipe with a single vendor needs no hint", function()
        local client = NewClient():login()
        client.ns.Data.recipes[100].vendors = { { npc = 1 } }
        local lines = client:hover(501)
        assert.equal("  Near Vendor | Elwynn Forest 50.0, 50.0, 100 yd", lines[#lines])
    end)
end)

describe("known recipes and the other characters", function()
    it("a recipe this character knows hides until Shift, then shows as known", function()
        local client = NewClient()
        client.spellbook[100] = true
        client:login()
        assert.equal(1, #client:hover(501), "nothing shows")
        client:setShift(true)
        local lines = GameTooltip:texts()
        assert.truthy(HasLine(lines, "Fish Stew (50), known"), "Shift rebuilt the tooltip")
        assert.equal(0.6, GameTooltip.lines[3][3], "known recipes are grey")
        client:slash("known off")
        assert.falsy(HasLine(client:hover(501), "Fish Stew"))
        client:slash("known always")
        client.shift = false
        assert.truthy(HasLine(client:hover(501), "Fish Stew (50), known"))
    end)

    it("a recipe only an alt knows shows by default; Known by waits for Shift", function()
        local client = NewClient({
            savedDB = { characters = { ["Mira-Camelot"] = Alt("Mira", { known = { [100] = true } }) } },
        }):login()
        local lines = client:hover(501)
        assert.truthy(HasLine(lines, "Fish Stew (50)"))
        assert.falsy(HasLine(lines, "Known by"))
        assert.equal("Hold Shift for more", lines[#lines])
        client:setShift(true)
        assert.truthy(HasLine(GameTooltip:texts(), "  Known by: Mira"))
        client:slash("altknown off")
        assert.falsy(HasLine(client:hover(501), "Fish Stew"))
    end)

    it("Can learn names alts with the profession, with their skill when still too low", function()
        local client = NewClient({
            savedDB = {
                characters = {
                    ["Mira-Camelot"] = Alt("Mira", { professions = { [185] = { rank = 40, max = 75 } } }),
                    ["Rex-Other"] = Alt(
                        "Rex",
                        { class = "HUNTER", realm = "Other", professions = { [185] = { rank = 60 } } }
                    ),
                },
            },
        }):login()
        local lines = client:hover(501)
        assert.truthy(HasLine(lines, "  Can learn: Mira (40/50), |cffaad372Rex-Other|r"))
        client:slash("canlearn shift")
        assert.falsy(HasLine(client:hover(501), "Can learn"))
        client:slash("canlearn off")
        client.shift = true
        assert.falsy(HasLine(client:hover(501), "Can learn"))
    end)
end)

describe("the tooltip hooks", function()
    it("Shift rebuilds only shown tooltips that carry a block, and only for Shift", function()
        local client = NewClient():login()
        local refreshed = 0
        local refresh = GameTooltip.RefreshData
        GameTooltip.RefreshData = function(self)
            refreshed = refreshed + 1
            refresh(self)
        end
        client:hover(501)
        client:fire("MODIFIER_STATE_CHANGED", "LCTRL", 1)
        assert.equal(0, refreshed, "another key")
        client:setShift(true)
        assert.equal(1, refreshed)
        client:hover(12345)
        client:setShift(false)
        assert.equal(1, refreshed, "the tooltip moved on to an item without a block")
        client:hover(501)
        GameTooltip:Hide()
        client:setShift(true)
        assert.equal(1, refreshed, "a hidden tooltip")
    end)

    it("a client without RefreshData leaves the tooltip as it is", function()
        local client = NewClient({ noRefresh = true }):login()
        client:hover(501)
        client:setShift(true)
        assert.truthy(HasLine(GameTooltip:texts(), "Hold Shift for more"))
    end)

    it("ItemRefTooltip, a chat link, gets the block too", function()
        assert.truthy(HasLine(NewClient():login():hover(501, ItemRefTooltip), "Fish Stew (50)"))
    end)

    it("a post-call without data adds nothing", function()
        NewClient():login()
        GameTooltip:SetItem(nil)
        assert.equal(1, #GameTooltip.lines)
    end)

    it("without TooltipDataProcessor, OnTooltipSetItem reads the item from its link", function()
        local client = NewClient({ oldTooltips = true }):login()
        assert.truthy(HasLine(client:hover(501), "Fish Stew (50)"))
        assert.truthy(HasLine(client:hover(501, ItemRefTooltip), "Fish Stew (50)"))
        -- false, not nil: a missing field reads as a no-op function on simulated frames.
        GameTooltip.itemID = false
        GameTooltip:ClearLines()
        GameTooltip.hooks.OnTooltipSetItem[1](GameTooltip)
        assert.equal(0, #GameTooltip.lines, "a tooltip without an item")
    end)
end)
