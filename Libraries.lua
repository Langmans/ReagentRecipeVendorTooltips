local _, ns = ...

-- The professions this addon has no data of its own for come from two libraries, separate addons
-- the .toc names as optional dependencies: LibProfessionDB-1.0 ("ProfessionDB") for the recipes, their
-- reagents, recipe items and the NPCs that sell them, and LibItemDB-1.0 ("ItemDB") for where those
-- NPCs stand. Both are built per client from the game's and the emulators' databases. A profession
-- the addon's own Data files cover (Cooking, from Wowhead) keeps that data: on WoW: Forever the
-- libraries borrow Classic's vendors where Forever has no source of its own, and ItemDB places
-- creatures from Classic's world, so Forever's own vendors have no place there.
--
-- LibForeverProfessions-1.0 is about WoW: Forever alone, rebuilt daily from what its players see, and
-- embedded there (Libs\, only in that client's .toc). Installed as an addon too, the newest one counts. It fills the gaps: recipes the other two have no vendor with a place for.

-- LibItemDB's `side`: who can talk to a creature. "AH" and "" are both factions.
local SIDES = { A = "Alliance", H = "Horde" }

-- Why the log says a library is not used.
local UNUSABLE = "not installed, too old or not ready"

-- WoW: Forever's interface numbers: 1.60.x.
local FOREVER_LOW, FOREVER_HIGH = 16000, 16999

---An NPC that sells a recipe, placed where LibItemDB says it stands: every point of every zone
---as a spawn { uiMapID, x, y } in percent. A dungeon place has no map position and is left out.
---@param itemDB RecipeHoundItemDB?
---@param seller RecipeHoundRecipeSource
---@return RecipeHoundNPC
local function Seller(itemDB, seller)
    local row = itemDB and itemDB:GetNpcPlaces(seller.id)
    ---@type RecipeHoundNPC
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
---only those) or, for a reagent on WoW: Forever, LibForeverProfessions. Asked per tooltip, so it also works for Cooking's reagents
---without LibProfessionDB.
---@param itemID number
---@return boolean
function ns.VendorSold(itemID)
    ---@type RecipeHoundItemDB?
    local itemDB = LibStub("LibItemDB-1.0", true)
    if itemDB and itemDB.GetVendorBasePrice and itemDB:GetVendorBasePrice(itemID) then return true end
    local forever = ns.ForeverProfessions()
    if forever and forever:GetVendorPrice(itemID) then return true end
    local _, unlimited = ns.SeekPrice(itemID)
    return unlimited
end

---A recipe's sellers as sales, each NPC added to ns.Data.npcs. With LibItemDB, a seller it has no
---place for is left out: a creature borrowed from another expansion that this client lacks, or one
---with nowhere to send the player.
---@param itemDB RecipeHoundItemDB?
---@param sellers RecipeHoundRecipeSource[]
---@return RecipeHoundSale[]
local function Vendors(itemDB, sellers)
    local npcs = ns.Data.npcs
    ---@type RecipeHoundSale[]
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

---LibItemDB, when it is installed and usable.
---@return RecipeHoundItemDB?
local function UsableItemDB()
    ---@type RecipeHoundItemDB?
    local itemDB = LibStub("LibItemDB-1.0", true)
    if itemDB and itemDB.GetNpcPlaces and itemDB:IsReady() then return itemDB end
    ns.Log("data", "ItemDB", UNUSABLE)
    return nil
end

---LibProfessionDB, when it is installed and usable.
---@return RecipeHoundProfessionDB?
function ns.ProfessionDB()
    ---@type RecipeHoundProfessionDB?
    local professionDB = LibStub("LibProfessionDB-1.0", true)
    if professionDB and professionDB.GetRecipeSources and professionDB:IsReady() then return professionDB end
    ns.Log("data", "ProfessionDB", UNUSABLE)
    return nil
end

---@return boolean
function ns.IsForever()
    local interface = select(4, GetBuildInfo())
    return interface >= FOREVER_LOW and interface <= FOREVER_HIGH
end

---LibItemDB for what drops an item; nil on WoW: Forever, where it only knows Classic's drops.
---@return RecipeHoundDropDB?
function ns.DropDB()
    ---@type RecipeHoundItemDB?
    local itemDB = not ns.IsForever() and LibStub("LibItemDB-1.0", true) or nil
    if itemDB and itemDB.GetItemPlaces and itemDB.GetSources and itemDB:IsReady() then
        return itemDB --[[@as RecipeHoundDropDB]]
    end
    return nil
end

---LibForeverProfessions; nil on any other client than the one it is about.
---@return RecipeHoundForeverProfessions?
function ns.ForeverProfessions()
    if not ns.IsForever() then return nil end
    ---@type RecipeHoundForeverProfessions?
    local lib = LibStub("LibForeverProfessions-1.0", true)
    return lib
end

---Whether LibProfessionDB says a recipe never existed in the game.
---@param professionDB RecipeHoundProfessionDB?
---@param recipeID number
---@return boolean
function ns.IsHidden(professionDB, recipeID)
    return professionDB ~= nil and professionDB.IsHiddenRecipe ~= nil and professionDB:IsHiddenRecipe(recipeID)
end

---Adds LibProfessionDB's recipes. Books that raise a skill's maximum teach no recipe.
---@param professionDB RecipeHoundProfessionDB
---@param itemDB RecipeHoundItemDB?
---@param own table<number, true> the skill lines the addon has data of its own for
local function AddProfessionDB(professionDB, itemDB, own)
    local added = 0
    local recipes, others = ns.Data.recipes, ns.Data.others
    ---@type fun(): number, number, RecipeHoundProfessionRecipe
    local nextRecipe = professionDB:Iterate()
    for profId, recipeId, entry in nextRecipe do
        ---@type number?, boolean?
        local item, isBook
        if not recipes[recipeId] then
            item, isBook = professionDB:GetRecipeItem(recipeId)
        end
        local sources = item and professionDB.GetRecipeSources and professionDB:GetRecipeSources(recipeId)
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
        elseif item and not isBook and not ns.IsHidden(professionDB, recipeId) then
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

---A recipe's vendors in LibForeverProfessions as sales, each NPC added to ns.Data.npcs: those that
---LibItemDB or the library itself has a place for. The library does not say whose side a vendor is
---on; LibItemDB may. Also whether any vendor sells it at all.
---@param lib RecipeHoundForeverProfessions
---@param itemDB RecipeHoundItemDB?
---@param sources RecipeHoundForeverSource[]
---@return RecipeHoundSale[]
---@return boolean sold
local function ForeverVendors(lib, itemDB, sources)
    local npcs = ns.Data.npcs
    local sold = false
    ---@type RecipeHoundSale[]
    local vendors = {}
    for _, source in ipairs(sources) do
        local id = source.kind == "vendor" and source.npc
        if id then
            sold = true
            local npc = npcs[id] or Seller(itemDB, { id = id, name = source.name })
            if #npc.spawns == 0 then
                local _, uiMap, x, y = lib:GetNPC(id)
                if uiMap and x and y then npc.spawns[1] = { uiMap, x * 100, y * 100 } end
            end
            if #npc.spawns > 0 then
                npcs[id] = npc
                vendors[#vendors + 1] = { npc = id }
            end
        end
    end
    return vendors, sold
end

---Adds what LibForeverProfessions knows of the recipes that have no vendor yet.
---@param lib RecipeHoundForeverProfessions
---@param professionDB RecipeHoundProfessionDB?
---@param itemDB RecipeHoundItemDB?
---@param own table<number, true> the skill lines the addon has data of its own for
---@param ownNpcs table<number, true> the NPCs in that data
local function AddForeverProfessions(lib, professionDB, itemDB, own, ownNpcs)
    local added = 0
    local recipes, others = ns.Data.recipes, ns.Data.others
    for _, profession in ipairs(lib:GetProfessions()) do
        for _, entry in ipairs(profession.recipes) do
            local id, item = entry.spell, entry.recipeItem
            if item and not recipes[id] and not ns.IsHidden(professionDB, id) then
                local vendors, sold = ForeverVendors(lib, itemDB, lib:GetRecipeSources(entry))
                if not own[profession.id] then ns.AddSeekVendors(item, vendors, ownNpcs) end
                if #vendors > 0 and not own[profession.id] then
                    ---@type number[]
                    local reagents = {}
                    ---@type fun(): number
                    local nextReagent = lib:IterateReagents(entry)
                    for reagent in nextReagent do
                        reagents[#reagents + 1] = reagent
                    end
                    table.sort(reagents)
                    recipes[id] = {
                        name = entry.name,
                        skill = profession.id,
                        learnedAt = entry.skill,
                        item = item,
                        creates = entry.item,
                        reagents = reagents,
                        vendors = vendors,
                    }
                    others[id] = nil
                    added = added + 1
                else
                    others[id] = others[id] or { skill = profession.id, learnedAt = entry.skill, item = item }
                    if sold then others[id].sold = true end
                end
            end
        end
    end
    ns.Log("data", added .. " recipes from LibForeverProfessions")
end

---Adds to ns.Data every recipe the libraries know a vendor and a recipe item for, of the
---professions the addon has no data of its own for, with the NPCs that sell them. The other
---recipes with an item, of every profession, go into ns.Data.others: mostly drops, for the auction
---house's filters and the recipe item's tooltip (Sources.lua). LibProfessionDB goes first;
---LibForeverProfessions fills in what is left without a vendor, SourceSeekDB adds vendors to both. Called once, on ADDON_LOADED: the
---libraries are optional dependencies, loaded before this addon when installed.
function ns.LoadLibraryRecipes()
    local professionDB, forever = ns.ProfessionDB(), ns.ForeverProfessions()
    if not professionDB and not forever then return end
    local itemDB = UsableItemDB()
    ---@type table<number, true>
    local own = {}
    for _, recipe in pairs(ns.Data.recipes) do
        own[recipe.skill] = true
    end
    ---@type table<number, true>
    local ownNpcs = {}
    for id in pairs(ns.Data.npcs) do
        ownNpcs[id] = true
    end
    if professionDB then AddProfessionDB(professionDB, itemDB, own) end
    for _, recipe in pairs(ns.Data.recipes) do
        if not own[recipe.skill] then ns.AddSeekVendors(recipe.item, recipe.vendors, ownNpcs) end
    end
    if forever then AddForeverProfessions(forever, professionDB, itemDB, own, ownNpcs) end
end
