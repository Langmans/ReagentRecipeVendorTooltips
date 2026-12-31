-- The panel in the game's settings.

describe("the options panel", function()
    it("is registered with the addon's name and shows the .toc's details", function()
        local client = NewClient():login()
        assert.equal("RecipeHound", client.categories[1].name)
        assert.equal("https://github.com/Langmans/RecipeHound", client.ns.WebsiteBox.text)
    end)

    it("showing it fills every control from the settings", function()
        local client = NewClient({ savedDB = { recipeItems = false, canLearn = "off", max = 7 } }):login()
        client.ns.OptionsPanel.OnRefresh()
        assert.equal(false, client.ns.RecipesBox.checked)
        assert.equal(false, client.ns.TravelKnownBox.checked)
        assert.equal(true, client.ns.MatrixButtons.canLearn.off.checked)
        assert.equal(false, client.ns.MatrixButtons.canLearn.always.checked)
        assert.equal(true, client.ns.MatrixButtons.knownSelf.shift.checked)
        assert.equal(7, client.ns.MaxSlider.value)
        assert.equal("With Shift: up to 7 vendors per recipe", client.ns.MaxSlider.Text.text)
        -- Again with an unchanged value: the title is still set.
        client.ns.MaxSlider.Text.text = nil
        client.ns.OptionsPanel.scripts.OnShow()
        assert.equal("With Shift: up to 7 vendors per recipe", client.ns.MaxSlider.Text.text)
    end)

    it("everything on the page scrolls: only the scroll frame sits on the panel itself", function()
        local client = NewClient():login()
        local panel = client.ns.OptionsPanel
        local onPanel, onContent = {}, 0
        for _, frame in ipairs(client.frames) do
            if frame.parent == panel then onPanel[#onPanel + 1] = frame end
            if frame.parent == client.ns.OptionsScroll.scrollChild then onContent = onContent + 1 end
        end
        assert.equal(1, #onPanel)
        assert.equal(client.ns.OptionsScroll, onPanel[1])
        assert.equal("ScrollFrame", onPanel[1].kind)
        assert.is_true(onContent > 30, "the matrix alone has 27 buttons")
    end)

    it("the scrolled page is as wide as the window and as high as what is on it", function()
        local client = NewClient():login()
        local scroll = client.ns.OptionsScroll
        local content, last = scroll.scrollChild, client.ns.DealSilverSlider
        client.ns.OptionsPanel.OnRefresh()
        local before = content.height
        assert.is_true(before > 0, "not laid out yet: the height it starts with")
        content.GetTop = function()
            return 900
        end
        last.GetBottom = function()
            return 100
        end
        client.ns.OptionsPanel.OnRefresh()
        assert.equal(832, content.height, "room under the last slider for its labels")
        -- A narrower window wraps the texts onto more lines.
        last.GetBottom = function()
            return 60
        end
        scroll.scripts.OnSizeChanged(scroll, 512, 300)
        assert.equal(512, content.width)
        assert.equal(872, content.height)
    end)

    it("a click in the matrix sets the visibility and moves the dot", function()
        local client = NewClient():login()
        local row = client.ns.MatrixButtons.knownBy
        row.always.scripts.OnClick()
        assert.equal("always", client.ns.db.knownBy)
        assert.equal(true, row.always.checked)
        assert.equal(false, row.shift.checked)
    end)

    it("the checkboxes and the slider write to the settings", function()
        local client = NewClient():login()
        local box = client.ns.RecipesBox
        box:SetChecked(false)
        box.scripts.OnClick()
        assert.equal(false, client.ns.db.recipeItems)
        local travelBox = client.ns.TravelKnownBox
        travelBox:SetChecked(true)
        travelBox.scripts.OnClick()
        assert.equal(true, client.ns.db.travelKnown)
        client.ns.MaxSlider:SetValue(3.4)
        assert.equal(3, client.ns.db.max)
        assert.equal("With Shift: up to 3 vendors per recipe", client.ns.MaxSlider.Text.text)
    end)

    it("the route addon is chosen from a dropdown, the ones that are not there greyed out", function()
        local client = NewClient({ moveFast = true }):login()
        local dropdown = client.ns.RouteDropdown
        client.ns.OptionsPanel.OnRefresh()
        assert.equal(true, dropdown.radios.auto.selected())
        assert.equal(true, dropdown.radios.movefast.enabled)
        assert.equal(false, dropdown.radios.tomtom.enabled)
        dropdown.radios.movefast.click()
        assert.equal("movefast", client.ns.db.route)
        assert.equal(true, dropdown.radios.movefast.selected())
        assert.equal(false, dropdown.radios.auto.selected())
        dropdown.hooks.OnEnter[1](dropdown)
        assert.truthy(GameTooltip.lines[#GameTooltip.lines][1]:find("the best of the others takes over", 1, true))
        dropdown.hooks.OnLeave[1](dropdown)
        assert.equal(false, GameTooltip.shown)
    end)

    it("older templates: the checkbox label as text, the slider labels as globals", function()
        local client = NewClient({ oldCheckButton = true, oldSlider = true }):login()
        assert.equal("Vendors on recipe tooltips", client.ns.RecipesBox.text.text)
        assert.equal("1", _G.RecipeHoundMaxSliderLow.text)
        assert.equal("20", _G.RecipeHoundMaxSliderHigh.text)
    end)

    it("a website from the .toc gets a read-only box to copy it from", function()
        local client = NewClient({ metadata = { ["X-Website"] = "https://example.org" }, noAddOnsAPI = true }):login()
        local box = client.ns.WebsiteBox
        assert.equal("https://example.org", box.text)
        box.scripts.OnTextChanged(box, false)
        box.text = "typed"
        box.scripts.OnTextChanged(box, true)
        assert.equal("https://example.org", box.text, "typing is undone")
        box.scripts.OnEditFocusGained()
        box.scripts.OnEditFocusLost()
        assert.equal(0, box.highlight[1])
        box.scripts.OnEscapePressed()
        box.scripts.OnEnterPressed()
    end)

    it("in combat it opens once combat ends", function()
        local client = NewClient():login()
        client.inCombat = true
        client:slash("config")
        assert.equal(0, #client.opened)
        assert.truthy(client:printedContains("In combat: the options open when combat ends."))
        client.inCombat = false
        client:fire("PLAYER_REGEN_ENABLED")
        assert.equal(1, #client.opened)
        client:fire("PLAYER_REGEN_ENABLED")
        assert.equal(1, #client.opened, "only once")
    end)

    it("missing metadata reads as a question mark", function()
        local client = NewClient({ metadata = { Version = false } }):login()
        assert.truthy(client.ns.OptionsPanel)
    end)
end)
