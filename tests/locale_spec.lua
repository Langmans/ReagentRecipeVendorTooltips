-- Locale selection, the enUS fallback chain and the shape of every locale file.

local ALL_LOCALES = { "enUS", "deDE", "esES", "esMX", "frFR", "koKR", "ruRU" }

---The format directives in a string, in order, e.g. "%s%d".
local function formats(text)
    local found = {}
    for directive in text:gmatch("%%[%d%.]*[sdf]") do
        found[#found + 1] = directive
    end
    return table.concat(found)
end

describe("the locale", function()
    it("an unknown client locale falls back to enUS", function()
        local ns = NewClient({ locale = "zhCN" }).ns
        assert.equal("enUS", ns.LocaleCode)
        assert.equal("Recipe vendors", ns.L.HEADER)
    end)

    it("a translated string comes from the client's locale", function()
        local ns = NewClient({ locale = "deDE" }).ns
        assert.equal("deDE", ns.LocaleCode)
        assert.equal("Bekannt bei: Kaldor", ns.Format("KNOWN_BY", "Kaldor"))
    end)

    it("esMX uses the Spanish strings", function()
        local ns = NewClient({ locale = "esMX" }).ns
        assert.equal("esMX", ns.LocaleCode)
        assert.equal("Nunca", ns.L.VISIBILITY_OFF)
    end)

    it("an untranslated string falls back to enUS", function()
        assert.equal("Reagent Recipe Vendor Tooltips:", NewClient({ locale = "deDE" }).ns.L.CHAT_PREFIX)
    end)

    it("a key missing from enUS returns the key instead of looping", function()
        assert.equal("NO_SUCH_KEY", NewClient({ locale = "enUS" }).ns.L.NO_SUCH_KEY)
        assert.equal("NO_SUCH_KEY", NewClient({ locale = "frFR" }).ns.L.NO_SUCH_KEY)
    end)

    it("every locale only has keys enUS has, with the same format directives", function()
        local ns = NewClient().ns
        local enUS = ns.Locales.enUS.strings
        for _, code in ipairs(ALL_LOCALES) do
            local locale = ns.Locales[code]
            assert.truthy(locale, code .. " exists")
            for key, text in pairs(locale.strings) do
                local english = rawget(enUS, key)
                assert.truthy(english, code .. "." .. key .. " is not an enUS key")
                assert.equal(formats(english), formats(text), code .. "." .. key)
            end
        end
    end)

    it("every locale but enUS translates every string shown to the player", function()
        local ns = NewClient().ns
        local enUS = ns.Locales.enUS.strings
        -- The addon's name stays English everywhere.
        local untranslated = { CHAT_PREFIX = true, OPTIONS_TITLE = true }
        for _, code in ipairs(ALL_LOCALES) do
            local strings = ns.Locales[code].strings
            for key in pairs(enUS) do
                if code ~= "enUS" and not untranslated[key] then
                    assert.truthy(rawget(strings, key), code .. " lacks " .. key)
                end
            end
        end
    end)

    it("the tooltip and the panel speak the client's language", function()
        local client = NewClient({ locale = "deDE" }):login()
        local lines = client:hover(501)
        assert.truthy(HasLine(lines, "Rezepthändler"))
        assert.truthy(HasLine(lines, "Fischeintopf (50)"))
        assert.truthy(HasLine(lines, "Near Vendor | Elwynn Forest 50.0, 50.0, 100 m"))
        assert.equal(
            "Reagent Recipe Vendor Tooltips",
            client.categories[1].name,
            "the title is untranslated, so English"
        )
    end)
end)
