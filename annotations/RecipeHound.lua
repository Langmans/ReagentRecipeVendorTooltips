---@meta
-- Editor-only types for the addon's own tables: the saved settings and characters, the generated
-- recipe data and what the lookups return. Not listed in the .toc, so the game never loads this
-- file.

---When a part of the tooltip shows: always, only while Shift is held, or never.
---@alias RecipeHoundVisibility "always"|"shift"|"off"

---A setting that takes a visibility, with its /recipe subcommand (Core.lua's VISIBILITY_SETTINGS).
---@class RecipeHoundVisibilitySetting
---@field key string
---@field command string

---Forever's name constants; the language server's stubs lack them.
---@class Constants
---@field CharacterNameSeparatorConsts {CHARACTERNAME_SURNAME_SEPARATOR: string}?

---What RAID_CLASS_COLORS holds per class file.
---@class RecipeHoundClassColor
---@field colorStr string?

---The account-wide settings, ns.db (RecipeHoundDB). Every setting falls back to
---Core.lua's DEFAULTS through a metatable, so it always reads as a value.
---@class RecipeHoundSettings
---@field max number vendors (and recipes) a tooltip lists with Shift held, 1 to 20 (/recipe max)
---@field recipeItems boolean a recipe item's own tooltip lists its vendors too (/recipe recipes)
---@field travelKnown boolean travel time on recipes this character knows too (/recipe knowntime)
---@field knownSelf RecipeHoundVisibility recipes this character knows (/recipe known)
---@field knownAlt RecipeHoundVisibility recipes only another character knows (/recipe altknown)
---@field knownBy RecipeHoundVisibility the "Known by" line (/recipe knownby)
---@field canLearn RecipeHoundVisibility the "Can learn" line (/recipe canlearn)
---@field travelTime RecipeHoundVisibility the travel time, SPF/MoveFast (/recipe time)
---@field altFaction RecipeHoundVisibility vendors of another character's faction (/recipe altfaction)
---@field otherFaction RecipeHoundVisibility vendors of any other faction (/recipe faction)
---@field vendorSold RecipeHoundVisibility the block on a reagent vendors sell without a stock limit (/recipe vendorsold)
---@field craftCost RecipeHoundVisibility what crafting an item costs and leaves on the AH (/recipe craft)
---@field deals boolean gold AH lines and a tooltip line for recipes cheaper on the AH (/recipe deals)
---@field dealPercent number a deal costs at most this share of the vendor price, 50 to 150 (/recipe dealpercent)
---@field dealSilver number plus this much silver, 0 to 100 (/recipe dealsilver)
---@field route string the provider of LibGoThere the player chose, auto for the best
---@field journal RecipeHoundJournalEntry[]? what the checks in the game found, in development
---@field characters table<string, RecipeHoundCharacter>? by "Name-Realm" (Characters.lua)

---An entry of the checks in the game (InGame/AuctionCheck.lua), in the form Mod Todo reads.
---@class RecipeHoundJournalEntry
---@field t number
---@field step string
---@field ok boolean
---@field info string?

---The part of the client's menu description the options' dropdown fills.
---@class RecipeHoundMenu
---@field CreateRadio fun(self: RecipeHoundMenu, text: string, IsSelected: (fun(id: string): boolean), SetSelected: fun(id: string), id: string): {SetEnabled: fun(self: table, enabled: boolean)}

---One of the player's characters, as saved.
---@class RecipeHoundCharacter
---@field name string
---@field realm string
---@field class string? class file, such as "HUNTER"
---@field faction string? "Alliance" or "Horde"
---@field professions table<number, RecipeHoundProfession> by skill line
---@field known table<number, boolean> recipe spell ID -> learned, as far as anything answered

---A profession of a character.
---@class RecipeHoundProfession
---@field rank number its skill
---@field max number? the skill it can reach now

---Another character with a recipe's profession that does not know the recipe (Characters.lua).
---@class RecipeHoundLearner
---@field character RecipeHoundCharacter
---@field rank number its skill in the profession

---The generated data, ns.Data (Data.lua and Data\*.lua).
---@class RecipeHoundData
---@field recipes table<number, RecipeHoundRecipe> by recipe spell ID
---@field npcs table<number, RecipeHoundNPC> by NPC ID
---@field others table<number, RecipeHoundOtherRecipe> the recipes with an item that are not in recipes, by recipe spell ID; from the libraries
---@field made table<number, number> how many items a craft makes, where more than one, by recipe spell ID; Classic Era

---A way to craft an item (Craft.lua).
---@class RecipeHoundCraft
---@field creates number? the item it makes; nil for an enchantment
---@field made number how many of it one craft makes
---@field reagents number[] item ID, count, item ID, count, ...

---A recipe with a recipe item and no vendor to send the player to, mostly a drop: for the auction
---house's filters and the recipe item's own tooltip.
---@class RecipeHoundOtherRecipe
---@field skill number the profession's skill line
---@field learnedAt number the skill it is learned at
---@field item number the recipe item that teaches it
---@field sold true? a vendor does sell it, one the addon has no place for

---A recipe that NPCs sell.
---@class RecipeHoundRecipe
---@field name string English, from Wowhead or LibProfessionDB; the client's own name is used when it has one
---@field skill number the profession's skill line (185 Cooking)
---@field learnedAt number the skill it is learned at
---@field item number the recipe item that teaches it
---@field reagents number[] item IDs
---@field vendors RecipeHoundSale[]
---@field creates? number the item it makes, for its icon

---One vendor selling a recipe item.
---@class RecipeHoundSale
---@field npc number
---@field limited true? only a few in stock at a time

---A vendor NPC.
---@class RecipeHoundNPC
---@field name string from Wowhead (English) or LibItemDB
---@field side string? "Alliance" or "Horde" when only that faction can buy; nil for both
---@field spawns number[][] { map ID, x, y } per spawn point, x and y in percent
---@field summonedBy number? the item a player summons it with; such a vendor has no spawn points

---The parts of LibProfessionDB-1.0 (addon "ProfessionDB") Libraries.lua uses.
---@class RecipeHoundProfessionDB
---@field GetRecipeSources? fun(self: RecipeHoundProfessionDB, spellID: number): RecipeHoundRecipeSources?
---@field IsReady fun(self: RecipeHoundProfessionDB): boolean
---@field Iterate fun(self: RecipeHoundProfessionDB, profId?: number): (fun(): number, number, RecipeHoundProfessionRecipe)
---@field GetName fun(self: RecipeHoundProfessionDB, profId: number, recipeId: number): string?
---@field GetRecipeItem fun(self: RecipeHoundProfessionDB, spellID: number): number?, boolean
---@field IsHiddenRecipe? fun(self: RecipeHoundProfessionDB, spellID: number): boolean MINOR 9 and later

---The parts of LibForeverProfessions-1.0 Libraries.lua and Sources.lua use.
---@class RecipeHoundForeverProfessions
---@field GetProfessions fun(self: RecipeHoundForeverProfessions): RecipeHoundForeverProfession[]
---@field GetRecipeTaughtBy fun(self: RecipeHoundForeverProfessions, itemID: number): RecipeHoundForeverRecipe?
---@field GetRecipeSources fun(self: RecipeHoundForeverProfessions, recipe: RecipeHoundForeverRecipe): RecipeHoundForeverSource[]
---@field GetNPC fun(self: RecipeHoundForeverProfessions, npcID: number): string?, number?, number?, number? name, uiMapID, x and y (0 to 1)
---@field GetVendorPrice fun(self: RecipeHoundForeverProfessions, itemID: number): number? copper, of a reagent
---@field GetInstanceName fun(self: RecipeHoundForeverProfessions, instance: table): string
---@field IterateReagents fun(self: RecipeHoundForeverProfessions, recipe: RecipeHoundForeverRecipe): (fun(): number?, number?)

---@class RecipeHoundForeverProfession
---@field id number the skill line
---@field recipes RecipeHoundForeverRecipe[]

---@class RecipeHoundForeverRecipe
---@field spell number
---@field name string English
---@field skill number the skill it is learned at
---@field item? number what it makes
---@field recipeItem? number the item that teaches it

---Where a recipe is learned; which fields it has depends on its kind.
---@class RecipeHoundForeverSource
---@field kind "trainer"|"auto"|"vendor"|"quest"|"drop"|"object"|"world"|"instance"
---@field name? string English
---@field npc? number
---@field place? {uiMap: number, x: number?, y: number?} x and y from 0 to 1
---@field instance? table
---@field chance? number percent
---@field count? number how many creatures drop it, for "world"
---@field loot? "shared"|"trash" for "instance"

---A recipe in LibProfessionDB.
---@class RecipeHoundProfessionRecipe
---@field name? string
---@field reagents? table<number, number> item ID -> count
---@field requiredSkill? number
---@field craftedItemId? number

---Where LibProfessionDB says a recipe comes from, by kind; only `vendor` is read.
---@class RecipeHoundRecipeSources
---@field vendor? RecipeHoundRecipeSource[]

---@class RecipeHoundRecipeSource
---@field id number the NPC ID
---@field name? string English

---The parts of LibItemDB-1.0 (addon "ItemDB") Libraries.lua uses.
---@class RecipeHoundItemDB
---@field GetNpcPlaces fun(self: RecipeHoundItemDB, npcID: number): RecipeHoundNpcPlaces? MINOR 51 and later
---@field GetVendorBasePrice? fun(self: RecipeHoundItemDB, itemID: number): number? copper, only for items a vendor sells without a stock limit
---@field GetVendorBuyPrice? fun(self: RecipeHoundItemDB, itemID: number): number? copper: a price seen at a merchant (reputation discount included), else Auctionator's vendor cache, else the base price
---@field GetPrice? fun(self: RecipeHoundItemDB, itemID: number, statistic?: string): number? copper on the AH, from the price source the player picked in ItemDB
---@field GetItemPlaces? fun(self: RecipeHoundItemDB, itemID: number): RecipeHoundItemPlace[]? MINOR 36 and later
---@field GetSources? fun(self: RecipeHoundItemDB, itemID: number): RecipeHoundItemSource[]
---@field IsReady fun(self: RecipeHoundItemDB): boolean

---A creature, vendor or object LibItemDB says an item comes from.
---@class RecipeHoundItemPlace
---@field kind "drop"|"vendor"|"object"|"quest"
---@field name string
---@field chance? number percent
---@field places RecipeHoundNpcPlace[]

---A boss that has an item, or a general place such as "World Drop" (then without a boss).
---@class RecipeHoundItemSource
---@field boss? string
---@field instance? string
---@field rate? number percent

---The parts of SourceSeekDB (a global of the addon of that name) SourceSeek.lua and Sources.lua use.
---@class RecipeHoundSourceSeekDB
---@field Npc {name: (fun(id: number): string?), friendlyToFaction: (fun(id: number): string?)} "A", "H", "AH" or nil
---@field GetVendors fun(self: RecipeHoundSourceSeekDB, itemID: number): number[]
---@field GetVendorPrice fun(self: RecipeHoundSourceSeekDB, itemID: number, npcID: number): RecipeHoundSeekPrice?
---@field GetSources fun(self: RecipeHoundSourceSeekDB, itemID: number): RecipeHoundSeekSource[]
---@field GetSourceCoords fun(self: RecipeHoundSourceSeekDB, kind: string, id: number): table<number, number[][]> { x, y } in percent by area ID; -1, -1 in a dungeon
---@field GetUiMapId fun(self: RecipeHoundSourceSeekDB, area: number): number?
---@field GetZoneName fun(self: RecipeHoundSourceSeekDB, area: number): string?
---@field GetItemName fun(self: RecipeHoundSourceSeekDB, itemID: number): string?
---@field IsUnconfirmed fun(self: RecipeHoundSourceSeekDB, itemID: number): boolean

---@class RecipeHoundSeekPrice
---@field copper number for one purchase, before any reputation discount
---@field stack number how many one purchase gives
---@field stock? number nil without a limit
---@field currencies number[][]
---@field items number[][]

---@class RecipeHoundSeekSource
---@field name string
---@field kind string "npc", "object", "item", ...
---@field id number
---@field category string "drop", "container", "vendor", ...
---@field chance? number percent
---@field count? number how often it was seen
---@field zones? number[] area IDs
---@field unverified? true only in the reference data
---@field unconfirmed? true not seen on Forever yet

---@type RecipeHoundSourceSeekDB?
SourceSeekDB = nil

---The parts of Auctionator's API v1 Deals.lua uses; the first argument is the caller's name.
---@class RecipeHoundAuctionatorAPI
---@field GetAuctionPriceByItemID fun(callerID: string, itemID: number): number?
---@field GetVendorPriceByItemID fun(callerID: string, itemID: number): number?

---@class RecipeHoundAuctionator
---@field API {v1: RecipeHoundAuctionatorAPI}?

---@type RecipeHoundAuctionator?
Auctionator = nil

---A result in the AH's browse list, as the table builder puts it in a line's rowData.
---@class RecipeHoundBrowseResult
---@field itemKey {itemID: number}?
---@field minPrice number? copper

---A line of the AH's browse list.
---@class RecipeHoundBrowseLine : Frame
---@field rowData RecipeHoundBrowseResult|false|nil

---The browse list's ScrollBox: the part Deals.lua uses. Its element data is each line's index.
---@class RecipeHoundScrollBox
---@field ForEachFrame fun(self: RecipeHoundScrollBox, fn: fun(line: RecipeHoundBrowseLine, index: number))
---@field GetView fun(self: RecipeHoundScrollBox): table? nil until the item list's Init
---@field ScrollToBegin fun(self: RecipeHoundScrollBox)
---@field ScrollToEnd fun(self: RecipeHoundScrollBox)

---The AH's browse frame and its item list: the parts AuctionFilters.lua uses.
---@class RecipeHoundBrowseFrame : Frame
---@field browseResults RecipeHoundBrowseResult[]
---@field searchStarted boolean
---@field ItemList RecipeHoundBrowseList
---@field UpdateBrowseResults fun(self: RecipeHoundBrowseFrame, added: RecipeHoundBrowseResult[]?)

---@class RecipeHoundBrowseList
---@field ScrollBox RecipeHoundScrollBox
---@field SetRefreshCallback fun(self: RecipeHoundBrowseList, callback: fun(lastEntry: number)?)
---@field RefreshScrollFrame fun(self: RecipeHoundBrowseList)
---@field DirtyScrollFrame fun(self: RecipeHoundBrowseList)

---@class RecipeHoundSearchBar : Frame
---@field FilterButton RecipeHoundFilterButton
---@field UpdateClearFiltersButton fun(self: RecipeHoundSearchBar)
---@field StartSearch fun(self: RecipeHoundSearchBar)

---@class RecipeHoundFilterButton : Frame
---@field ClearFiltersButton Button
---@field Reset fun(self: RecipeHoundFilterButton)
---@field OpenMenu fun(self: RecipeHoundFilterButton)
---@field CloseMenu fun(self: RecipeHoundFilterButton)

---The AH's categories at the left; a search sends the selected one.
---@class RecipeHoundCategoriesList
---@field GetSelectedCategory fun(self: RecipeHoundCategoriesList): number?, number?, number?
---@field SetSelectedCategory fun(self: RecipeHoundCategoriesList, category: number?, subCategory: number?, subSubCategory: number?)

---@class RecipeHoundAuctionHouseFrame : Frame
---@field BrowseResultsFrame RecipeHoundBrowseFrame
---@field SearchBar RecipeHoundSearchBar
---@field CategoriesList RecipeHoundCategoriesList
---@field isDisplayingFavorites boolean?
---@field SelectBrowseResult fun(self: RecipeHoundAuctionHouseFrame, result: RecipeHoundBrowseResult)
---@field SetDisplayMode fun(self: RecipeHoundAuctionHouseFrame, mode: table)

---@type {name: string}[]
AuctionCategories = {}

---The !BugGrabber addon; nil when it is not loaded.
---@type {GetDB: fun(self: table): {message: string?, stack: string?, counter: number?}[]}?
BugGrabber = nil

---A recipe filter in the AH's filter menu (AuctionFilters.lua).
---@class RecipeHoundAuctionFilter
---@field text string
---@field passes fun(itemID: number, price: number): boolean

---An addon or library that answers questions about an item (Adapters.lua). Every question gets what
---`Get` returned and the item ID, and answers nil when it does not know.
---@class RecipeHoundAdapter : LibAskAroundAdapter
---@field VendorPrice? fun(source: table, itemID: number): number? copper
---@field AuctionPrice? fun(source: table, itemID: number): number? copper
---@field VendorSold? fun(source: table, itemID: number): true? whether a vendor sells it without a stock limit
---@field Drops? fun(source: table, itemID: number): RecipeHoundFoundSource[]?, boolean? in the order to show; whether it is a world drop
---@field TokenPrice? fun(source: table, itemID: number): string?, boolean?, boolean? the price in currencies or items, whether the player has them, whether vendors differ
---@field AddVendors? fun(source: table, itemID: number, vendors: RecipeHoundSale[], ownNpcs: table<number, true>)

---A source of a recipe item, before it is a line.
---@class RecipeHoundFoundSource
---@field name string
---@field where? string
---@field chance? number percent
---@field order number its place in the library's answer, which decides between equal chances

---A line of a recipe item's sources: the name, and the place with the chance.
---@alias RecipeHoundSourceLine {[1]: string, [2]: string?}

---Where LibItemDB says a creature stands.
---@class RecipeHoundNpcPlaces
---@field name? string the client's language where LibItemDB has it, else English
---@field side? string "A", "H", "AH" or ""
---@field places RecipeHoundNpcPlace[]

---One zone (uiMapID with up to three points, 0 to 100) or a dungeon (instance).
---@class RecipeHoundNpcPlace
---@field uiMapID? number
---@field points? {x: number, y: number}[]
---@field instance? string

---A point in world coordinates (Vendors.lua).
---@class RecipeHoundPoint
---@field continentID number
---@field x number
---@field y number

---A vendor spawn point: its map, and in world coordinates where the client can place it.
---@class RecipeHoundSpawn
---@field mapID number
---@field mapX number x on the map, in percent
---@field mapY number y on the map, in percent
---@field continentID number?
---@field x number?
---@field y number?

---A vendor as the tooltip lists it (Vendors.lua).
---@class RecipeHoundVendor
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
---@class RecipeHoundLocale
---@field strings table<string, string>

---What Settings.RegisterCanvasLayoutCategory returns; the language server's stubs leave it
---untyped.
---@class RecipeHoundSettingsCategory
---@field GetID fun(self: RecipeHoundSettingsCategory): string|number

---_DebugLog's global (a window of log tabs); nil when it is not loaded.
---@class DebugLogApi
---@field DebugLog fun(tab: string, format: string, ...: string) adds a line to the tab, made on first use

---@type DebugLogApi?
DLAPI = nil
