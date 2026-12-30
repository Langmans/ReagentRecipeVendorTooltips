---@meta
-- Editor-only types for the addon's own tables: the saved settings and characters, the generated
-- recipe data and what the lookups return. Not listed in the .toc, so the game never loads this
-- file.

---When a part of the tooltip shows: always, only while Shift is held, or never.
---@alias ReagentRecipeVendorTooltipsVisibility "always"|"shift"|"off"

---A setting that takes a visibility, with its /rrvt subcommand (Core.lua's VISIBILITY_SETTINGS).
---@class ReagentRecipeVendorTooltipsVisibilitySetting
---@field key string
---@field command string

---Forever's name constants; the language server's stubs lack them.
---@class Constants
---@field CharacterNameSeparatorConsts {CHARACTERNAME_SURNAME_SEPARATOR: string}?

---What RAID_CLASS_COLORS holds per class file.
---@class ReagentRecipeVendorTooltipsClassColor
---@field colorStr string?

---The account-wide settings, ns.db (ReagentRecipeVendorTooltipsDB). Every setting falls back to
---Core.lua's DEFAULTS through a metatable, so it always reads as a value.
---@class ReagentRecipeVendorTooltipsSettings
---@field max number vendors (and recipes) a tooltip lists with Shift held, 1 to 20 (/rrvt max)
---@field recipeItems boolean a recipe item's own tooltip lists its vendors too (/rrvt recipes)
---@field travelKnown boolean travel time on recipes this character knows too (/rrvt knowntime)
---@field knownSelf ReagentRecipeVendorTooltipsVisibility recipes this character knows (/rrvt known)
---@field knownAlt ReagentRecipeVendorTooltipsVisibility recipes only another character knows (/rrvt altknown)
---@field knownBy ReagentRecipeVendorTooltipsVisibility the "Known by" line (/rrvt knownby)
---@field canLearn ReagentRecipeVendorTooltipsVisibility the "Can learn" line (/rrvt canlearn)
---@field travelTime ReagentRecipeVendorTooltipsVisibility the travel time, SPF/MoveFast (/rrvt time)
---@field altFaction ReagentRecipeVendorTooltipsVisibility vendors of another character's faction (/rrvt altfaction)
---@field otherFaction ReagentRecipeVendorTooltipsVisibility vendors of any other faction (/rrvt faction)
---@field vendorSold ReagentRecipeVendorTooltipsVisibility the block on a reagent vendors sell without a stock limit (/rrvt vendorsold)
---@field deals boolean gold AH lines and a tooltip line for recipes cheaper on the AH (/rrvt deals)
---@field dealPercent number a deal costs at most this share of the vendor price, 50 to 150 (/rrvt dealpercent)
---@field dealSilver number plus this much silver, 0 to 100 (/rrvt dealsilver)
---@field route string the provider of LibGoThere the player chose, auto for the best
---@field journal ReagentRecipeVendorTooltipsJournalEntry[]? what the checks in the game found, in development
---@field characters table<string, ReagentRecipeVendorTooltipsCharacter>? by "Name-Realm" (Characters.lua)

---An entry of the checks in the game (InGame/AuctionCheck.lua), in the form Mod Todo reads.
---@class ReagentRecipeVendorTooltipsJournalEntry
---@field t number
---@field step string
---@field ok boolean
---@field info string?

---The part of the client's menu description the options' dropdown fills.
---@class ReagentRecipeVendorTooltipsMenu
---@field CreateRadio fun(self: ReagentRecipeVendorTooltipsMenu, text: string, IsSelected: (fun(id: string): boolean), SetSelected: fun(id: string), id: string): {SetEnabled: fun(self: table, enabled: boolean)}

---One of the player's characters, as saved.
---@class ReagentRecipeVendorTooltipsCharacter
---@field name string
---@field realm string
---@field class string? class file, such as "HUNTER"
---@field faction string? "Alliance" or "Horde"
---@field professions table<number, ReagentRecipeVendorTooltipsProfession> by skill line
---@field known table<number, boolean> recipe spell ID -> learned, as far as anything answered

---A profession of a character.
---@class ReagentRecipeVendorTooltipsProfession
---@field rank number its skill
---@field max number? the skill it can reach now

---Another character with a recipe's profession that does not know the recipe (Characters.lua).
---@class ReagentRecipeVendorTooltipsLearner
---@field character ReagentRecipeVendorTooltipsCharacter
---@field rank number its skill in the profession

---The generated data, ns.Data (Data.lua and Data\*.lua).
---@class ReagentRecipeVendorTooltipsData
---@field recipes table<number, ReagentRecipeVendorTooltipsRecipe> by recipe spell ID
---@field npcs table<number, ReagentRecipeVendorTooltipsNPC> by NPC ID
---@field others table<number, ReagentRecipeVendorTooltipsOtherRecipe> the recipes with an item that are not in recipes, by recipe spell ID; from the libraries

---A recipe with a recipe item and no vendor to send the player to, mostly a drop: for the auction
---house's filters and the recipe item's own tooltip.
---@class ReagentRecipeVendorTooltipsOtherRecipe
---@field skill number the profession's skill line
---@field learnedAt number the skill it is learned at
---@field item number the recipe item that teaches it
---@field sold true? a vendor does sell it, one the addon has no place for

---A recipe that NPCs sell.
---@class ReagentRecipeVendorTooltipsRecipe
---@field name string English, from Wowhead or LibProfessionDB; the client's own name is used when it has one
---@field skill number the profession's skill line (185 Cooking)
---@field learnedAt number the skill it is learned at
---@field item number the recipe item that teaches it
---@field reagents number[] item IDs
---@field vendors ReagentRecipeVendorTooltipsSale[]
---@field creates? number the item it makes, for its icon

---One vendor selling a recipe item.
---@class ReagentRecipeVendorTooltipsSale
---@field npc number
---@field limited true? only a few in stock at a time

---A vendor NPC.
---@class ReagentRecipeVendorTooltipsNPC
---@field name string from Wowhead (English) or LibItemDB
---@field side string? "Alliance" or "Horde" when only that faction can buy; nil for both
---@field spawns number[][] { map ID, x, y } per spawn point, x and y in percent
---@field summonedBy number? the item a player summons it with; such a vendor has no spawn points

---The parts of LibProfessionDB-1.0 (addon "ProfessionDB") Libraries.lua uses.
---@class ReagentRecipeVendorTooltipsProfessionDB
---@field GetRecipeSources? fun(self: ReagentRecipeVendorTooltipsProfessionDB, spellID: number): ReagentRecipeVendorTooltipsRecipeSources?
---@field IsReady fun(self: ReagentRecipeVendorTooltipsProfessionDB): boolean
---@field Iterate fun(self: ReagentRecipeVendorTooltipsProfessionDB, profId?: number): (fun(): number, number, ReagentRecipeVendorTooltipsProfessionRecipe)
---@field GetName fun(self: ReagentRecipeVendorTooltipsProfessionDB, profId: number, recipeId: number): string?
---@field GetRecipeItem fun(self: ReagentRecipeVendorTooltipsProfessionDB, spellID: number): number?, boolean
---@field IsHiddenRecipe? fun(self: ReagentRecipeVendorTooltipsProfessionDB, spellID: number): boolean MINOR 9 and later

---The parts of LibForeverProfessions-1.0 Libraries.lua and Sources.lua use.
---@class ReagentRecipeVendorTooltipsForeverProfessions
---@field GetProfessions fun(self: ReagentRecipeVendorTooltipsForeverProfessions): ReagentRecipeVendorTooltipsForeverProfession[]
---@field GetRecipeTaughtBy fun(self: ReagentRecipeVendorTooltipsForeverProfessions, itemID: number): ReagentRecipeVendorTooltipsForeverRecipe?
---@field GetRecipeSources fun(self: ReagentRecipeVendorTooltipsForeverProfessions, recipe: ReagentRecipeVendorTooltipsForeverRecipe): ReagentRecipeVendorTooltipsForeverSource[]
---@field GetNPC fun(self: ReagentRecipeVendorTooltipsForeverProfessions, npcID: number): string?, number?, number?, number? name, uiMapID, x and y (0 to 1)
---@field GetInstanceName fun(self: ReagentRecipeVendorTooltipsForeverProfessions, instance: table): string
---@field IterateReagents fun(self: ReagentRecipeVendorTooltipsForeverProfessions, recipe: ReagentRecipeVendorTooltipsForeverRecipe): (fun(): number?, number?)

---@class ReagentRecipeVendorTooltipsForeverProfession
---@field id number the skill line
---@field recipes ReagentRecipeVendorTooltipsForeverRecipe[]

---@class ReagentRecipeVendorTooltipsForeverRecipe
---@field spell number
---@field name string English
---@field skill number the skill it is learned at
---@field item? number what it makes
---@field recipeItem? number the item that teaches it

---Where a recipe is learned; which fields it has depends on its kind.
---@class ReagentRecipeVendorTooltipsForeverSource
---@field kind "trainer"|"auto"|"vendor"|"quest"|"drop"|"object"|"world"|"instance"
---@field name? string English
---@field npc? number
---@field place? {uiMap: number, x: number?, y: number?} x and y from 0 to 1
---@field instance? table
---@field chance? number percent
---@field count? number how many creatures drop it, for "world"
---@field loot? "shared"|"trash" for "instance"

---A recipe in LibProfessionDB.
---@class ReagentRecipeVendorTooltipsProfessionRecipe
---@field name? string
---@field reagents? table<number, number> item ID -> count
---@field requiredSkill? number
---@field craftedItemId? number

---Where LibProfessionDB says a recipe comes from, by kind; only `vendor` is read.
---@class ReagentRecipeVendorTooltipsRecipeSources
---@field vendor? ReagentRecipeVendorTooltipsRecipeSource[]

---@class ReagentRecipeVendorTooltipsRecipeSource
---@field id number the NPC ID
---@field name? string English

---The parts of LibItemDB-1.0 (addon "ItemDB") Libraries.lua uses.
---@class ReagentRecipeVendorTooltipsItemDB
---@field GetNpcPlaces fun(self: ReagentRecipeVendorTooltipsItemDB, npcID: number): ReagentRecipeVendorTooltipsNpcPlaces? MINOR 51 and later
---@field GetVendorBasePrice? fun(self: ReagentRecipeVendorTooltipsItemDB, itemID: number): number? copper, only for items a vendor sells without a stock limit
---@field GetVendorBuyPrice? fun(self: ReagentRecipeVendorTooltipsItemDB, itemID: number): number? copper: a price seen at a merchant (reputation discount included), else Auctionator's vendor cache, else the base price
---@field GetPrice? fun(self: ReagentRecipeVendorTooltipsItemDB, itemID: number, statistic?: string): number? copper on the AH, from the price source the player picked in ItemDB
---@field IsReady fun(self: ReagentRecipeVendorTooltipsItemDB): boolean

---The parts of Auctionator's API v1 Deals.lua uses; the first argument is the caller's name.
---@class ReagentRecipeVendorTooltipsAuctionatorAPI
---@field GetAuctionPriceByItemID fun(callerID: string, itemID: number): number?
---@field GetVendorPriceByItemID fun(callerID: string, itemID: number): number?

---@class ReagentRecipeVendorTooltipsAuctionator
---@field API {v1: ReagentRecipeVendorTooltipsAuctionatorAPI}?

---@type ReagentRecipeVendorTooltipsAuctionator?
Auctionator = nil

---A result in the AH's browse list, as the table builder puts it in a line's rowData.
---@class ReagentRecipeVendorTooltipsBrowseResult
---@field itemKey {itemID: number}?
---@field minPrice number? copper

---A line of the AH's browse list.
---@class ReagentRecipeVendorTooltipsBrowseLine : Frame
---@field rowData ReagentRecipeVendorTooltipsBrowseResult|false|nil

---The browse list's ScrollBox: the part Deals.lua uses. Its element data is each line's index.
---@class ReagentRecipeVendorTooltipsScrollBox
---@field ForEachFrame fun(self: ReagentRecipeVendorTooltipsScrollBox, fn: fun(line: ReagentRecipeVendorTooltipsBrowseLine, index: number))
---@field GetView fun(self: ReagentRecipeVendorTooltipsScrollBox): table? nil until the item list's Init
---@field ScrollToBegin fun(self: ReagentRecipeVendorTooltipsScrollBox)
---@field ScrollToEnd fun(self: ReagentRecipeVendorTooltipsScrollBox)

---The AH's browse frame and its item list: the parts AuctionFilters.lua uses.
---@class ReagentRecipeVendorTooltipsBrowseFrame : Frame
---@field browseResults ReagentRecipeVendorTooltipsBrowseResult[]
---@field searchStarted boolean
---@field ItemList ReagentRecipeVendorTooltipsBrowseList
---@field UpdateBrowseResults fun(self: ReagentRecipeVendorTooltipsBrowseFrame, added: ReagentRecipeVendorTooltipsBrowseResult[]?)

---@class ReagentRecipeVendorTooltipsBrowseList
---@field ScrollBox ReagentRecipeVendorTooltipsScrollBox
---@field SetRefreshCallback fun(self: ReagentRecipeVendorTooltipsBrowseList, callback: fun(lastEntry: number)?)
---@field RefreshScrollFrame fun(self: ReagentRecipeVendorTooltipsBrowseList)
---@field DirtyScrollFrame fun(self: ReagentRecipeVendorTooltipsBrowseList)

---@class ReagentRecipeVendorTooltipsSearchBar : Frame
---@field FilterButton ReagentRecipeVendorTooltipsFilterButton
---@field UpdateClearFiltersButton fun(self: ReagentRecipeVendorTooltipsSearchBar)
---@field StartSearch fun(self: ReagentRecipeVendorTooltipsSearchBar)

---@class ReagentRecipeVendorTooltipsFilterButton : Frame
---@field ClearFiltersButton Button
---@field Reset fun(self: ReagentRecipeVendorTooltipsFilterButton)
---@field OpenMenu fun(self: ReagentRecipeVendorTooltipsFilterButton)
---@field CloseMenu fun(self: ReagentRecipeVendorTooltipsFilterButton)

---The AH's categories at the left; a search sends the selected one.
---@class ReagentRecipeVendorTooltipsCategoriesList
---@field GetSelectedCategory fun(self: ReagentRecipeVendorTooltipsCategoriesList): number?, number?, number?
---@field SetSelectedCategory fun(self: ReagentRecipeVendorTooltipsCategoriesList, category: number?, subCategory: number?, subSubCategory: number?)

---@class ReagentRecipeVendorTooltipsAuctionHouseFrame : Frame
---@field BrowseResultsFrame ReagentRecipeVendorTooltipsBrowseFrame
---@field SearchBar ReagentRecipeVendorTooltipsSearchBar
---@field CategoriesList ReagentRecipeVendorTooltipsCategoriesList
---@field isDisplayingFavorites boolean?
---@field SelectBrowseResult fun(self: ReagentRecipeVendorTooltipsAuctionHouseFrame, result: ReagentRecipeVendorTooltipsBrowseResult)
---@field SetDisplayMode fun(self: ReagentRecipeVendorTooltipsAuctionHouseFrame, mode: table)

---@type {name: string}[]
AuctionCategories = {}

---The !BugGrabber addon; nil when it is not loaded.
---@type {GetDB: fun(self: table): {message: string?, stack: string?, counter: number?}[]}?
BugGrabber = nil

---A recipe filter in the AH's filter menu (AuctionFilters.lua).
---@class ReagentRecipeVendorTooltipsAuctionFilter
---@field text string
---@field passes fun(itemID: number, price: number): boolean

---Where LibItemDB says a creature stands.
---@class ReagentRecipeVendorTooltipsNpcPlaces
---@field name? string the client's language where LibItemDB has it, else English
---@field side? string "A", "H", "AH" or ""
---@field places ReagentRecipeVendorTooltipsNpcPlace[]

---One zone (uiMapID with up to three points, 0 to 100) or a dungeon (instance).
---@class ReagentRecipeVendorTooltipsNpcPlace
---@field uiMapID? number
---@field points? {x: number, y: number}[]
---@field instance? string

---A point in world coordinates (Vendors.lua).
---@class ReagentRecipeVendorTooltipsPoint
---@field continentID number
---@field x number
---@field y number

---A vendor spawn point: its map, and in world coordinates where the client can place it.
---@class ReagentRecipeVendorTooltipsSpawn
---@field mapID number
---@field mapX number x on the map, in percent
---@field mapY number y on the map, in percent
---@field continentID number?
---@field x number?
---@field y number?

---A vendor as the tooltip lists it (Vendors.lua).
---@class ReagentRecipeVendorTooltipsVendor
---@field npcID number
---@field name string
---@field zone string?
---@field mapID number? the map of its nearest spawn point
---@field mapX number? x of its nearest spawn point on the zone map, in percent
---@field mapY number? y of its nearest spawn point on the zone map, in percent
---@field distance number? yards from the player, when on the same continent
---@field limited boolean
---@field otherFaction boolean does not sell to this character's faction
---@field summonedBy number? the item that summons it, for a vendor without a place

---One entry of ns.Locales, from a file in Locales\.
---@class ReagentRecipeVendorTooltipsLocale
---@field strings table<string, string>

---What Settings.RegisterCanvasLayoutCategory returns; the language server's stubs leave it
---untyped.
---@class ReagentRecipeVendorTooltipsSettingsCategory
---@field GetID fun(self: ReagentRecipeVendorTooltipsSettingsCategory): string|number

---_DebugLog's global (a window of log tabs); nil when it is not loaded.
---@class DebugLogApi
---@field DebugLog fun(tab: string, format: string, ...: string) adds a line to the tab, made on first use

---@type DebugLogApi?
DLAPI = nil
