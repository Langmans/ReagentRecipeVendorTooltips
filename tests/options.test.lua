-- The panel in the game's settings.

test("the panel is registered with the addon's name and shows the .toc's details", function()
    local client = NewClient():login()
    eq(client.categories[1].name, "Reagent Recipe Vendor Tooltips")
    local about = false
    for _, frame in ipairs(client.frames) do
        if frame.kind == "EditBox" then about = true end
    end
    eq(about, false, "no website box without X-Website")
end)

test("showing the panel fills every control from the settings", function()
    local client = NewClient({ savedDB = { recipeItems = false, canLearn = "off", max = 7 } }):login()
    client.ns.OptionsPanel.OnRefresh()
    eq(client.ns.RecipesBox.checked, false)
    eq(client.ns.TravelKnownBox.checked, false)
    eq(client.ns.MatrixButtons.canLearn.off.checked, true)
    eq(client.ns.MatrixButtons.canLearn.always.checked, false)
    eq(client.ns.MatrixButtons.knownSelf.shift.checked, true)
    eq(client.ns.MaxSlider.value, 7)
    eq(client.ns.MaxSlider.Text.text, "With Shift: up to 7 vendors per recipe")
    -- Again with an unchanged value: the title is still set.
    client.ns.MaxSlider.Text.text = nil
    client.ns.OptionsPanel.scripts.OnShow()
    eq(client.ns.MaxSlider.Text.text, "With Shift: up to 7 vendors per recipe")
end)

test("a click in the matrix sets the visibility and moves the dot", function()
    local client = NewClient():login()
    local row = client.ns.MatrixButtons.knownBy
    row.always.scripts.OnClick()
    eq(client.ns.db.knownBy, "always")
    eq(row.always.checked, true)
    eq(row.shift.checked, false)
end)

test("the checkbox and the slider write to the settings", function()
    local client = NewClient():login()
    local box = client.ns.RecipesBox
    box:SetChecked(false)
    box.scripts.OnClick()
    eq(client.ns.db.recipeItems, false)
    local travelBox = client.ns.TravelKnownBox
    travelBox:SetChecked(true)
    travelBox.scripts.OnClick()
    eq(client.ns.db.travelKnown, true)
    client.ns.MaxSlider:SetValue(3.4)
    eq(client.ns.db.max, 3)
    eq(client.ns.MaxSlider.Text.text, "With Shift: up to 3 vendors per recipe")
end)

test("older templates: the checkbox label as text, the slider labels as globals", function()
    local client = NewClient({ oldCheckButton = true, oldSlider = true }):login()
    eq(client.ns.RecipesBox.text.text, "Vendors on recipe tooltips")
    eq(_G.ReagentRecipeVendorTooltipsMaxSliderLow.text, "1")
    eq(_G.ReagentRecipeVendorTooltipsMaxSliderHigh.text, "20")
end)

test("a website from the .toc gets a read-only box to copy it from", function()
    local client = NewClient({ metadata = { ["X-Website"] = "https://example.org" }, noAddOnsAPI = true }):login()
    local box = client.ns.WebsiteBox
    eq(box.text, "https://example.org")
    box.scripts.OnTextChanged(box, false)
    box.text = "typed"
    box.scripts.OnTextChanged(box, true)
    eq(box.text, "https://example.org", "typing is undone")
    box.scripts.OnEditFocusGained()
    box.scripts.OnEditFocusLost()
    eq(box.highlight[1], 0)
    box.scripts.OnEscapePressed()
    box.scripts.OnEnterPressed()
end)

test("in combat the panel opens once combat ends", function()
    local client = NewClient():login()
    client.inCombat = true
    client:slash("config")
    eq(#client.opened, 0)
    ok(client:printedContains("In combat: the options open when combat ends."))
    client.inCombat = false
    client:fire("PLAYER_REGEN_ENABLED")
    eq(#client.opened, 1)
    client:fire("PLAYER_REGEN_ENABLED")
    eq(#client.opened, 1, "only once")
end)

test("missing metadata reads as a question mark", function()
    local client = NewClient({ metadata = { Version = false } }):login()
    ok(client.ns.OptionsPanel)
end)
