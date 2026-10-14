-- The block in item tooltips: collapsed and with Shift, the visibility settings, and the hooks.
-- Item 500 is a reagent of four recipes, 501 of one (Fish Stew); see tests/wow.lua.

test("collapsed: three recipes with their nearest vendor, and the Shift hint", function()
    local lines = NewClient():login():hover(500)
    eq(lines[2], "Recipe vendors")
    eq(lines[3], "Old Recipe (10)")
    eq(lines[4], "  no vendor of your faction", "its only vendor is Horde")
    eq(lines[5], "Fish Stew (50)")
    eq(lines[6], "  Near Vendor | Elwynn Forest 50.0, 50.0, 100 yd")
    eq(lines[7], "Fried Fish (100)")
    eq(lines[8], "  Near Vendor | Elwynn Forest 50.0, 50.0, 100 yd")
    eq(lines[9], "Hold Shift for more")
    eq(#lines, 9)
end)

test("with Shift: every recipe and every vendor, limited stock and unknown places marked", function()
    local client = NewClient():login()
    client.shift = true
    local lines = client:hover(500)
    ok(HasLine(lines, "Fourth Dish (150)"), "a recipe the client has no name for keeps the data's name")
    ok(HasLine(lines, "  Nowhere | location unknown"))
    ok(HasLine(lines, "  Far Vendor | Hillsbrad Foothills 10.0, 10.0, 2729 yd"), "its nearer spawn point")
    ok(HasLine(lines, "  Kalimdor Vendor (limited) | Thunder Bluff 50.0, 50.0"))
    ok(HasLine(lines, "  Unmapped | location unknown"))
    ok(not HasLine(lines, "Hold Shift"))
end)

test("with Shift, max caps recipes and vendors, and says how many recipes are left", function()
    local client = NewClient():login()
    client:slash("max 2")
    client.shift = true
    local lines = client:hover(500)
    ok(HasLine(lines, "2 more recipes"))
    ok(HasLine(lines, "  Far Vendor"))
    ok(not HasLine(lines, "Kalimdor Vendor"))
end)

test("an item that belongs to no recipe gets nothing", function()
    eq(#NewClient():login():hover(12345), 1)
end)

test("a single recipe with a single vendor needs no hint", function()
    local client = NewClient():login()
    client.ns.Data.recipes[100].vendors = { { npc = 1 } }
    local lines = client:hover(501)
    eq(lines[#lines], "  Near Vendor | Elwynn Forest 50.0, 50.0, 100 yd")
end)

test("a recipe this character knows hides until Shift, then shows as known", function()
    local client = NewClient()
    client.spellbook[100] = true
    client:login()
    eq(#client:hover(501), 1, "nothing shows")
    client:setShift(true)
    local lines = GameTooltip:texts()
    ok(HasLine(lines, "Fish Stew (50), known"), "Shift rebuilt the tooltip")
    eq(GameTooltip.lines[3][3], 0.6, "known recipes are grey")
    client:slash("known off")
    ok(not HasLine(client:hover(501), "Fish Stew"))
    client:slash("known always")
    client.shift = false
    ok(HasLine(client:hover(501), "Fish Stew (50), known"))
end)

test("a recipe only an alt knows shows by default; Known by waits for Shift", function()
    local client = NewClient({
        savedDB = { characters = { ["Mira-Camelot"] = Alt("Mira", { known = { [100] = true } }) } },
    }):login()
    local lines = client:hover(501)
    ok(HasLine(lines, "Fish Stew (50)"))
    ok(not HasLine(lines, "Known by"))
    eq(lines[#lines], "Hold Shift for more")
    client:setShift(true)
    ok(HasLine(GameTooltip:texts(), "  Known by: Mira"))
    client:slash("altknown off")
    ok(not HasLine(client:hover(501), "Fish Stew"))
end)

test("Can learn names alts with the profession, with their skill when still too low", function()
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
    ok(HasLine(lines, "  Can learn: Mira (40/50), |cffaad372Rex-Other|r"))
    client:slash("canlearn shift")
    ok(not HasLine(client:hover(501), "Can learn"))
    client:slash("canlearn off")
    client.shift = true
    ok(not HasLine(client:hover(501), "Can learn"))
end)

test("Shift rebuilds only shown tooltips that carry a block, and only for Shift", function()
    local client = NewClient():login()
    local refreshed = 0
    local refresh = GameTooltip.RefreshData
    GameTooltip.RefreshData = function(self)
        refreshed = refreshed + 1
        refresh(self)
    end
    client:hover(501)
    client:fire("MODIFIER_STATE_CHANGED", "LCTRL", 1)
    eq(refreshed, 0, "another key")
    client:setShift(true)
    eq(refreshed, 1)
    client:hover(12345)
    client:setShift(false)
    eq(refreshed, 1, "the tooltip moved on to an item without a block")
    client:hover(501)
    GameTooltip:Hide()
    client:setShift(true)
    eq(refreshed, 1, "a hidden tooltip")
end)

test("a client without RefreshData leaves the tooltip as it is", function()
    local client = NewClient({ noRefresh = true }):login()
    client:hover(501)
    client:setShift(true)
    ok(HasLine(GameTooltip:texts(), "Hold Shift for more"))
end)

test("ItemRefTooltip, a chat link, gets the block too", function()
    ok(HasLine(NewClient():login():hover(501, ItemRefTooltip), "Fish Stew (50)"))
end)

test("a post-call without data adds nothing", function()
    local client = NewClient():login()
    GameTooltip:SetItem(nil)
    eq(#GameTooltip.lines, 1)
end)

test("without TooltipDataProcessor, OnTooltipSetItem reads the item from its link", function()
    local client = NewClient({ oldTooltips = true }):login()
    ok(HasLine(client:hover(501), "Fish Stew (50)"))
    ok(HasLine(client:hover(501, ItemRefTooltip), "Fish Stew (50)"))
    -- false, not nil: a missing field reads as a no-op function on simulated frames.
    GameTooltip.itemID = false
    GameTooltip:ClearLines()
    GameTooltip.hooks.OnTooltipSetItem[1](GameTooltip)
    eq(#GameTooltip.lines, 0, "a tooltip without an item")
end)
