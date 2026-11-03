-- Loaded once by busted before the spec files (see .busted). Reads the addon's .toc files the way
-- the client does, every .xml in them expanded to the Lua files it names, and defines NewClient
-- (tests/wow.lua). busted runs from the repository root, so paths are relative to it.

local sh = require("tests.sh")

---The Lua files an .xml loads, in order, following <Include>s. Comments are skipped.
---@param file string
---@return string[]
local function expandXml(file)
    local text = sh.read(file):gsub("<!%-%-.-%-%->", "")
    local dir = file:match("^(.*)/") or "."
    local files = {}
    for tag, path in text:gmatch('<(%a+)%s+file="([^"]+)"') do
        -- A file next to the .toc keeps a bare path, as the coverage report names it.
        local target = (dir == "." and "" or dir .. "/") .. path:gsub("\\", "/")
        if tag == "Include" then
            for _, f in ipairs(expandXml(target)) do
                files[#files + 1] = f
            end
        elseif tag == "Script" then
            files[#files + 1] = target
        end
    end
    return files
end

---A .toc's load order (every file it names, .xml files expanded) and its "## Key: value" lines.
---@param name string
---@return string[] files
---@return table<string, string> metadata
local function readToc(name)
    local toc = sh.read(name)
    local files = {}
    for line in toc:gmatch("[^\r\n]+") do
        line = line:match("^%s*(.-)%s*$")
        if line ~= "" and not line:match("^#") then
            line = line:gsub("\\", "/")
            if line:match("%.xml$") then
                for _, file in ipairs(expandXml(line)) do
                    files[#files + 1] = file
                end
            else
                files[#files + 1] = line
            end
        end
    end
    local metadata = {}
    for key, value in toc:gmatch("## ([^:\r\n]+):%s*([^\r\n]-)%s*\r?\n") do
        metadata[key] = value
    end
    return files, metadata
end

-- WoW: Forever's .toc, and Classic Era's (NewClient's `era` option). They differ only in the data
-- (tests/toc_spec.lua), so their metadata, for GetAddOnMetadata, is the same.
TOC_FILES, TOC_METADATA = readToc("ReagentRecipeVendorTooltips_Forever.toc")
ERA_TOC_FILES = readToc("ReagentRecipeVendorTooltips_Vanilla.toc")
TOC_SAVED = TOC_METADATA.SavedVariables

dofile("tests/wow.lua")
