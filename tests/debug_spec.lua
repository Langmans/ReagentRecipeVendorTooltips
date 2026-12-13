-- The log for _DebugLog (Debug.lua), on a stand-in for that addon's DLAPI.

local MISSING = "ReagentRecipeVendorTooltips: WARN~data~not installed, too old or not ready: "

describe("the debug log", function()
    local lines
    before_each(function()
        lines = {}
        _G.DLAPI = {
            DebugLog = function(tab, format, ...)
                lines[#lines + 1] = tab .. ": " .. format:format(...)
            end,
        }
    end)
    after_each(function()
        _G.DLAPI = nil
    end)

    it("has the recipes the libraries add, and their absence", function()
        NewClient({ professionDB = true, itemDB = true }):login()
        assert.truthy(lines[1]:find("^ReagentRecipeVendorTooltips: data~%d+ recipes from ProfessionDB$"), lines[1])
        lines = {}
        NewClient():login()
        assert.are.equal(MISSING .. "ProfessionDB", lines[1])
        lines = {}
        NewClient({ professionDB = true }):login()
        assert.are.equal(MISSING .. "ItemDB", lines[1])
    end)

    it("has where a route goes through", function()
        local client = NewClient({ moveFast = true }):login()
        client:hover(501)
        client:slash("route")
        assert.truthy(lines[#lines]:find("route~%d+ places, by movefast$"), lines[#lines])
        client = NewClient():login()
        client:hover(501)
        client:slash("route")
        assert.truthy(lines[#lines]:find("route~map pins for %d+ recipes$"), lines[#lines])
    end)

    it("keeps a | from colouring the line, a ~ from ending a flag, and a % as it is", function()
        local log = NewClient():login().ns.Log
        lines = {}
        log("skin", "a | b ~8 100%")
        assert.are.same({ "ReagentRecipeVendorTooltips: skin~a || b ≈8 100%" }, lines)
    end)
end)
