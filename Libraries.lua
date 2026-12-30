local _, ns = ...

-- The professions this addon has no data of its own for come from two libraries, separate addons
-- the .toc names as optional dependencies: LibProfessionDB-1.0 ("ProfessionDB") for the recipes, their
-- reagents, recipe items and the NPCs that sell them, and LibItemDB-1.0 ("ItemDB") for where those
-- NPCs stand. Both are built per client from the game's and the emulators' databases. A profession
-- the addon's own Data files cover (Cooking, from Wowhead) keeps that data: on WoW: Forever the
-- libraries borrow Classic's vendors where Forever has no source of its own, and ItemDB places
-- creatures from Classic's world, so Forever's own vendors have no place there.

-- LibItemDB's `side`: who can talk to a creature. "AH" and "" are both factions.
local SIDES = { A = "Alliance", H = "Horde" }

-- Why the log says a library is not used.
local UNUSABLE = "not installed, too old or not ready"

---An NPC that sells a recipe, placed where LibItemDB says it stands: every point of every zone
---as a spawn { uiMapID, x, y } in percent. A dungeon place has no map position and is left out.
---@param itemDB ReagentRecipeVendorTooltipsItemDB?
---@param seller ReagentRecipeVendorTooltipsRecipeSource
---@return ReagentRecipeVendorTooltipsNPC
local function Seller(itemDB, seller)
    local row = itemDB and itemDB:GetNpcPlaces(seller.id)
    ---@type ReagentRecipeVendorTooltipsNPC
    local npc = { name = row and row.name or seller.name or ("NPC #" .. seller.id), spawns = {} }
    if not row then return npc end
    npc.side = SIDES[row.side]
    for _, place in ipairs(row.places) do
        if place.uiMapID and place.points then
            for _, point in ipairs(place.points) do
                npc.spawns[#npc.spawns + 1] = { place.uiMapID, point.x, point.y }
            end
        end
    end
    return npc
end

---Whether a vendor sells an item without a stock limit, as LibItemDB says (its buy prices cover
---only those); false without LibItemDB. Asked per tooltip, so it also works for Cooking's reagents
---without LibProfessionDB.
---@param itemID number
---@return boolean
function ns.VendorSold(itemID)
    ---@type ReagentRecipeVendorTooltipsItemDB?
    local itemDB = LibStub("LibItemDB-1.0", true)
    return itemDB ~= nil and itemDB.GetVendorBasePrice ~= nil and itemDB:GetVendorBasePrice(itemID) ~= nil
end

---A recipe's sellers as sales, each NPC added to ns.Data.npcs. With LibItemDB, a seller it has no
---place for is left out: a creature borrowed from another expansion that this client lacks, or one
---with nowhere to send the player.
---@param itemDB ReagentRecipeVendorTooltipsItemDB?
---@param sellers ReagentRecipeVendorTooltipsRecipeSource[]
---@return ReagentRecipeVendorTooltipsSale[]
local function Vendors(itemDB, sellers)
    local npcs = ns.Data.npcs
    ---@type ReagentRecipeVendorTooltipsSale[]
    local vendors = {}
    for _, seller in ipairs(sellers) do
        local npc = npcs[seller.id] or Seller(itemDB, seller)
        if not itemDB or #npc.spawns > 0 or npc.summonedBy then
            npcs[seller.id] = npc
            vendors[#vendors + 1] = { npc = seller.id }
        end
    end
    return vendors
end

---Adds to ns.Data every recipe LibProfessionDB knows a vendor and a recipe item for, of the
---professions the addon has no data of its own for, with the NPCs that sell them. The other
---recipes with an item, of every profession, go into ns.Data.others: mostly drops, for the auction
---house's filters. Books that raise a skill's maximum teach no recipe, and a recipe that never
---existed in the game is no use. Called once, on ADDON_LOADED: the libraries are optional dependencies, loaded before this addon when installed.
function ns.LoadLibraryRecipes()
    ---@type ReagentRecipeVendorTooltipsProfessionDB?
    local professionDB = LibStub("LibProfessionDB-1.0", true)
    if not professionDB or not professionDB.GetRecipeSources or not professionDB:IsReady() then
        ns.Log("data", "ProfessionDB", UNUSABLE)
        return
    end
    ---@type ReagentRecipeVendorTooltipsItemDB?
    local itemDB = LibStub("LibItemDB-1.0", true)
    if itemDB and not (itemDB.GetNpcPlaces and itemDB:IsReady()) then itemDB = nil end
    if not itemDB then ns.Log("data", "ItemDB", UNUSABLE) end
    local added = 0

    local recipes, others = ns.Data.recipes, ns.Data.others
    ---@type table<number, true>
    local own = {}
    for _, recipe in pairs(recipes) do
        own[recipe.skill] = true
    end
    ---@type fun(): number, number, ReagentRecipeVendorTooltipsProfessionRecipe
    local nextRecipe = professionDB:Iterate()
    for profId, recipeId, entry in nextRecipe do
        ---@type number?, boolean?
        local item, isBook
        if not recipes[recipeId] then
            item, isBook = professionDB:GetRecipeItem(recipeId)
        end
        local sources = item and professionDB:GetRecipeSources(recipeId)
        local sellers = sources and sources.vendor
        local vendors = not own[profId] and sellers and entry.reagents and Vendors(itemDB, sellers)
        if item and vendors and #vendors > 0 then
            ---@type number[]
            local reagents = {}
            for reagent in pairs(entry.reagents) do
                reagents[#reagents + 1] = reagent
            end
            table.sort(reagents)
            recipes[recipeId] = {
                name = professionDB:GetName(profId, recipeId) or entry.name or ("Recipe " .. recipeId),
                skill = profId,
                learnedAt = entry.requiredSkill or 0,
                item = item,
                creates = entry.craftedItemId,
                reagents = reagents,
                vendors = vendors,
            }
            added = added + 1
        elseif item and not isBook and not (professionDB.IsHiddenRecipe and professionDB:IsHiddenRecipe(recipeId)) then
            others[recipeId] = {
                skill = profId,
                learnedAt = entry.requiredSkill or 0,
                item = item,
                sold = sellers and #sellers > 0 or nil,
            }
        end
    end
    ns.Log("data", added .. " recipes from ProfessionDB")
end
