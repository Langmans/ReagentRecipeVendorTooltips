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
---@field travelTime ReagentRecipeVendorTooltipsVisibility MoveFast's travel time (/rrvt time)
---@field altFaction ReagentRecipeVendorTooltipsVisibility vendors of another character's faction (/rrvt altfaction)
---@field otherFaction ReagentRecipeVendorTooltipsVisibility vendors of any other faction (/rrvt faction)
---@field characters table<string, ReagentRecipeVendorTooltipsCharacter>? by "Name-Realm" (Characters.lua)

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

---A recipe that NPCs sell.
---@class ReagentRecipeVendorTooltipsRecipe
---@field name string English, from Wowhead; the client's own name is used when it has one
---@field skill number the profession's skill line (185 Cooking)
---@field learnedAt number the skill it is learned at
---@field item number the recipe item that teaches it
---@field reagents number[] item IDs
---@field vendors ReagentRecipeVendorTooltipsSale[]

---One vendor selling a recipe item.
---@class ReagentRecipeVendorTooltipsSale
---@field npc number
---@field limited true? only a few in stock at a time

---A vendor NPC.
---@class ReagentRecipeVendorTooltipsNPC
---@field name string English, from Wowhead
---@field side string? "Alliance" or "Horde" when only that faction can buy; nil for both
---@field spawns number[][] { map ID, x, y } per spawn point, x and y in percent
---@field summonedBy number? the item a player summons it with; such a vendor has no spawn points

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

---The parts of MoveFast (the global MoveFast) that Route.lua uses; MoveFast documents no API, so
---this is what its own code calls.
---@class MoveFastAddon
---@field Router MoveFastRouter
---@field Map MoveFastMap
---@field Tracker MoveFastTracker
---@field Recorder MoveFastRecorder?

---@class MoveFastRouter
---@field nodes table? filled at PLAYER_LOGIN
---@field Route fun(self: MoveFastRouter, start: table?, dest: MoveFastDestination, opts: table?): MoveFastRoute?, string?

---@class MoveFastMap
---@field Point fun(self: MoveFastMap, mapID: number, x: number, y: number): MoveFastPoint?

---@class MoveFastTracker
---@field Start fun(self: MoveFastTracker, route: MoveFastRoute)

---@class MoveFastRecorder
---@field ScanKnown fun(self: MoveFastRecorder, force: boolean?)

---A point MoveFast's Map:Point builds; label names it when the router picks it.
---@class MoveFastPoint
---@field label string?

---A destination for MoveFast's router: the fastest-reached of its points.
---@class MoveFastDestination
---@field kind "point"
---@field name string?
---@field points MoveFastPoint[]
---@field radius number yards from a point that count as arrived

---What MoveFast's router returns.
---@class MoveFastRoute
---@field total number seconds
---@field dest {name: string?}

---One entry of ns.Locales, from a file in Locales\.
---@class ReagentRecipeVendorTooltipsLocale
---@field strings table<string, string>

---What Settings.RegisterCanvasLayoutCategory returns; the language server's stubs leave it
---untyped.
---@class ReagentRecipeVendorTooltipsSettingsCategory
---@field GetID fun(self: ReagentRecipeVendorTooltipsSettingsCategory): string|number
