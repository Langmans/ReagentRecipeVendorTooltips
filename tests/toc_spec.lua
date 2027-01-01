-- The .toc per client: each client loads the one with its suffix (RecipeHound_Vanilla.toc
-- on Classic Era, RecipeHound_Camelot.toc on WoW: Forever). They differ only in the
-- Interface line and in the client's own Data files.

local sh = require("tests.sh")

local TOCS = {
    ["RecipeHound_Vanilla.toc"] = { "11509" },
    ["RecipeHound_Camelot.toc"] = { "16001" },
}

---A .toc's metadata lines (Interface left out) and its files (Data files left out), and its
---interface numbers and Data files.
local function read(name)
    local meta, files, interfaces, data = {}, {}, {}, {}
    for line in sh.read(name):gmatch("[^\r\n]+") do
        local interface = line:match("^## Interface:%s*(.+)$")
        if interface then
            for number in interface:gmatch("%d+") do
                interfaces[#interfaces + 1] = number
            end
        elseif line:match("^##") then
            meta[#meta + 1] = line
        elseif line:match("^Data\\") then
            data[#data + 1] = line
        elseif line ~= "" then
            files[#files + 1] = line
        end
    end
    return meta, files, interfaces, data
end

describe("the .toc files", function()
    it("are one per client, each with its interface number", function()
        for name, interfaces in pairs(TOCS) do
            local _, _, found = read(name)
            assert.are.same(interfaces, found, name)
        end
        assert.is_false(sh.exists("RecipeHound.toc"), "no .toc for the clients without data")
    end)

    it("load the same files with the same metadata, but for each client's own data", function()
        local meta, files, _, forever = read("RecipeHound_Camelot.toc")
        local eraMeta, eraFiles, _, era = read("RecipeHound_Vanilla.toc")
        -- What only exists for WoW: Forever is no optional dependency on Classic Era.
        for _, list in ipairs({ meta, eraMeta }) do
            for i = #list, 1, -1 do
                if list[i]:find("^## OptionalDeps") then table.remove(list, i) end
            end
        end
        assert.are.same(meta, eraMeta)
        -- LibForeverProfessions is about WoW: Forever alone.
        local library = "Libs\\LibForeverProfessions\\lib.xml"
        assert.truthy(Contains(files, library))
        for i, file in ipairs(files) do
            if file == library then table.remove(files, i) end
        end
        assert.are.same(files, eraFiles)
        assert.are.same({ "Data\\Forever\\Cooking.lua" }, forever)
        assert.are.same({ "Data\\Era\\Cooking.lua", "Data\\Era\\Yields.lua" }, era)
    end)

    it("name the repository as the website, which the options panel shows", function()
        local meta = read("RecipeHound_Camelot.toc")
        assert.truthy(Contains(meta, "## X-Website: https://github.com/Langmans/RecipeHound"))
    end)

    it("load ProfessionDB and ItemDB first when installed, without needing them, and Libraries.lua", function()
        local meta, files = read("RecipeHound_Camelot.toc")
        local eraMeta = read("RecipeHound_Vanilla.toc")
        local deps = "## OptionalDeps: ProfessionDB, ItemDB, LibForeverProfessions, SourceSeekDB, Auctionator, "
            .. "ShortestPathForever, Pathlab, Polestar, MoveFast, WaypointUI, Carbonite, TomTom, _DebugLog"
        assert.truthy(Contains(meta, deps))
        assert.truthy(
            Contains(
                eraMeta,
                "## OptionalDeps: ProfessionDB, ItemDB, Auctionator, MoveFast, Carbonite, TomTom, _DebugLog"
            )
        )
        for _, line in ipairs(meta) do
            assert.falsy(line:match("^## Dependencies"), "Cooking works without them")
        end
        assert.truthy(Contains(files, "Libraries.lua"))
    end)
end)
