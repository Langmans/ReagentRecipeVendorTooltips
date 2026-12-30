local _, ns = ...

-- The recipe vendor data. The files in Data\ fill it, one per profession. They are generated from
-- Wowhead's Forever database and are not edited by hand; docs/technical.md says how. Their
-- shape is in annotations\RecipeHound.lua.

---@type RecipeHoundData
ns.Data = { recipes = {}, npcs = {}, others = {}, made = {} }
