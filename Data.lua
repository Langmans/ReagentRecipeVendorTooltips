local _, ns = ...

-- The recipe vendor data. The files in Data\ fill it, one per profession. They are generated from
-- Wowhead's Forever database and are not edited by hand; README.md > The data says how. Their
-- shape is in annotations\ReagentRecipeVendorTooltips.lua.

---@type ReagentRecipeVendorTooltipsData
ns.Data = { recipes = {}, npcs = {} }
