# Technical documentation

For people who want to change the addon.

## Files

There is a `.toc` per client, which the client picks by its suffix:
`RecipeHound_Forever.toc` (WoW: Forever, interface 16001) and
`RecipeHound_Vanilla.toc` (Classic Era, 11509). They differ
only in their interface and their data folder (`tests/toc_spec.lua` holds
them to that). In `.toc` order; all share the addon namespace `ns`.

- `Locales\*.lua` — one file per locale with its `strings`. `enUS.lua` loads
  first and creates `ns.Locales`.
- `Locale.lua` — picks the client's locale; `ns.L`, `ns.Format`.
- `Core.lua` — the saved settings (`ns.DEFAULTS`, `ns.db`, `ns.LoadSettings`,
  `ns.StripDefaults`), the visibilities (`ns.VISIBILITIES`,
  `ns.VISIBILITY_SETTINGS`, `ns.Visible`), `ns.Print`, `ns.SpellName`, and the
  tooltip's colours and lines (`ns.COLORS`, `ns.AddLine`).
- `Debug.lua` — with _DebugLog installed, a log in a tab of its own under
  `/dl` (`ns.Log`).
- `Data.lua` — creates `ns.Data = { recipes = {}, npcs = {}, others = {} }`.
- `Data\Forever\Cooking.lua`, `Data\Era\Cooking.lua` — generated, see below.
  One file per profession, one folder per client.
- `Libraries.lua` — the professions without data of their own, from
  LibProfessionDB-1.0 and LibItemDB-1.0 (`ns.LoadLibraryRecipes`, on
  ADDON_LOADED). A recipe goes in only when a vendor sells it and it has a
  recipe item. With ItemDB, a vendor it has no place for is left out (a
  creature borrowed from another expansion, or one with nowhere to go), and so
  is a recipe left without vendors; a profession the `Data\` files cover keeps that data, because on
  Forever the libraries borrow Classic's vendors where Forever has no source
  of its own, and ItemDB has no place for Forever's own vendors. Both libraries
  are separate, optional addons (`## OptionalDeps`, so they load first when
  installed; CurseForge `optional-dependencies` in `.pkgmeta`); they have no
  public repository to embed from.
  [LibForeverProfessions-1.0](https://github.com/Danpiel/LibForeverProfessions)
  (WoW: Forever only, `ns.ForeverProfessions`) goes last and only fills in
  recipes that have no vendor with a place yet; it never changes a recipe the
  other two gave. A vendor's place is ItemDB's, else the library's own; its
  faction is only in ItemDB. The library is embedded (MIT, about 0.6 MB of Lua), in
  `RecipeHound_Forever.toc` alone. Its data is rebuilt three times a day; who
  wants it that fresh installs it as an addon too, and LibStub takes the newest
  copy. It lists at most three vendors per recipe and no faction, so the Cooking
  data, ProfessionDB and ItemDB still add to it.
- `.github/workflows/library.yml` looks daily for a new release of that library,
  runs CI with it (`tests/foreverlib_spec.lua` tests the real library, in an
  environment of its own) and commits the new tag to `.pkgmeta` when that
  passes; else it opens an issue. Players get it with this addon's next release.
- `Adapters.lua` — the addons and libraries that answer a question about an
  item: what a vendor asks (`ns.VendorPrice`), what it costs on the AH
  (`ns.AuctionPrice`), whether vendors have it without limit (`ns.VendorSold`),
  what drops it, and its price in tokens. Each is an adapter in `Adapters\`: a
  table with a name, `Get` for its API and a function per question. The first
  with an answer counts, in the .toc's order.
  [LibAskAround-1.0](https://github.com/Langmans/LibAskAround-1.0) does the
  asking, in a `pcall`: an addon that changes costs its own answer, which `/dl`
  says once. A new source is one
  file and a line in both .toc files.
  - `ItemDB.lua` — prices, and on Classic Era the drops. `GetItemPlaces` gives
    the creatures and chests, at most 8 and 6 per item, and `GetSources` whether
    it is a world drop, and the bosses for items without places. Its drops on
    Forever are Classic's, so they are not used there. Its chances come from the
    [CMaNGOS](https://github.com/cmangos) Classic database (the header of its
    `ItemPlaces.lua` says so).
  - `Auctionator.lua` — the prices of its last scan and its vendor cache.
  - `LibForeverProfessions.lua` — reagents' vendor prices, and where a recipe
    comes from.
  - `SourceSeekDB.lua` — a separate GPL-3 addon read through its documented
    functions, never copied from. `ns.AddSeekVendors` runs at login for every
    recipe outside the addon's own Cooking data: it adds vendors with a known
    price and a place, and fills in faction and limited stock. Of the 232 Cooking
    sales in `Data/Forever/Cooking.lua` it has 231, 225 with the same stock. Drops
    count when seen three times or more, unless there is nothing better. For a
    recipe no vendor sells for money it gives the currencies or items it costs;
    the client names the currencies.
- `Sources.lua` — "Where it comes from" in the tooltip of a recipe item no
  vendor sells (`ns.AddSourceLines`), from the adapters' `Drops`; the lines are
  made once per item.
- `Deals.lua` — recipe items' AH price next to their vendor's
  (`ns.VendorPrice`, `ns.AuctionPrice`). The tooltip compares the two
  (`ns.AddPriceComparison`): the bars are inline textures in the line's text,
  so no frames are added to the tooltip. A deal (`ns.IsDeal`) gets a tint on
  its line of the AH's browse list, hooked on the ScrollBox's `Update` once
  `Blizzard_AuctionHouseUI` loads (`ns.HookAuctionHouse`). A line is read through its `rowData`, never its cells, so
  addons that add columns (CaerdonWardrobe) do not matter. The ScrollBox's
  element data is only the line's index: the list's data provider holds
  indexes and its table builder fills `rowData`.
- `Craft.lua` — what crafting an item costs and leaves (`ns.AddCraftLines`), on
  the item and its recipe item. The index of crafts is built on the first item
  tooltip, not at login: LibForeverProfessions' recipes first, then
  LibProfessionDB's for the rest. A reagent costs the lower of
  `ns.VendorPrice` and `ns.AuctionPrice`; of several recipes for one item, the
  one with the fewest unknown prices and then the lowest cost per item counts.
  How many a craft makes is LibForeverProfessions' `made`; LibProfessionDB does
  not say, so Classic Era has `Data/Era/Yields.lua`, from the client's
  [SpellEffect](https://wago.tools/db2/SpellEffect?build=1.15.9.70576) table: the
  create item effects (24) of the professions' spells, `EffectBasePoints + 1` to
  `EffectBasePoints + EffectDieSides` items, averaged and rounded down.
- `AuctionFilters.lua` — the recipe filters in the AH's filter menu
  (`ns.HookAuctionFilters`, with `Menu.ModifyMenu`). The server takes a search
  text, levels, qualities and categories, nothing about vendor prices or your
  characters, so a filter selects Blizzard's Recipes category and the rest
  happens on the results: a hook on the browse frame's `UpdateBrowseResults`
  removes what does not pass from its `browseResults`, page by page, and asks
  for the next page. One request at a time, only while the list is visible
  and the AH's throttle is ready (`AUCTION_HOUSE_THROTTLED_SYSTEM_READY`), and
  again after `AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED`. An addon that sorts
  the list out too (DeltaSim) puts its own table in `browseResults` later on:
  a hook on the list's `DirtyScrollFrame` filters that one as well.
  The recipes the libraries have an item for but no vendor the addon can
  place are in `ns.Data.others` (skill, level, item, and `sold` when it does
  name a vendor); the filters, the known-recipe scans and `Sources.lua` read them.
- `InGame\AuctionCheck.lua` — checks in the running game, not in a release (the
  .toc names it between `#@debug@` lines). `/recipe check` on the AH's Buy tab
  goes through the filters, the gold lines and the tooltips, about a minute,
  takes screenshots and puts the filters and the category back. It only starts
  on that command, and stops when another addon or the player searches in
  between. A purchase from a filtered list, a vendor's price and the AH's cut
  are noted as they happen. Results are in the saved variables' `journal`
  (steps `ah`, `buy`, `vendor`, `cut`), which
  [Mod Todo](https://www.curseforge.com/wow/addons/mod-todo) reads as proof.
- `Characters.lua` — what each character knows (`ns.LoadCharacter`,
  `ns.ReadProfessions`, `ns.ScanSpellbook`, `ns.ScanTradeSkill`,
  `ns.Learned`) and the lookups over them (`ns.KnowsSelf`,
  `ns.OtherCharacters`, `ns.KnownByOther`, `ns.AltFactions`,
  `ns.CharacterName`, `ns.FindCharacter`).
- `Vendors.lua` — item to recipes (`ns.RecipesForItem`, an index built on
  first use), the player's position (`ns.PlayerPoint`) and a recipe's vendors
  sorted (`ns.VendorsFor`).
- `Tooltip.lua` — the tooltip block (`ns.AddVendorLines`, `ns.VisibleRecipes`,
  `ns.Place`), the hooks (`ns.HookTooltips`) and the event frame, one method
  per event.
- `Route.lua` — getting there, through LibGoThere-1.0 (`ns.HasTravelTimes`,
  `ns.TravelTime`, `ns.ClearTravelCache`), map pin links (`ns.MapPinLink`),
  recipe item links (`ns.RecipeLink`) and `ns.Route`.
- `Libs\` — LibStub, LibGoThere-1.0 and LibAskAround-1.0, fetched from the `.pkgmeta` externals
  at their pinned commit or tag: by the packager for a release, by
  `tests/libs.lua` for the tests and the lint. Not committed.
- `Commands.lua` — `/recipe`: one function per subcommand in a `Commands`
  table; anything unknown shows the status line. Also the key binding's
  function and names.
- `Bindings.xml` — the route key binding. The client loads it from the addon
  folder by itself; it is not in the `.toc`.
- `Options.lua` — the panel (`ns.OpenOptions`): version, author, license and
  website from the .toc, the checkboxes, the matrix, the sliders and the route
  addon. All of it sits in a scroll frame as high as what is on the page.
- `annotations\` — editor-only types (`---@meta`). Not in the `.toc`;
  `.wowluarc.json` gives the folder to WoW Lua LS as a library, and `.pkgmeta`
  leaves it out of the zip.

`RecipeHoundDB` holds the settings (only those that differ
from their default; `ns.db` reads the rest through a metatable) and
`characters`, keyed `"Name-Realm"`. WoW: Forever has no realms for addons
(`GetRealmName()` returns `""`; players are grouped by ruleset and a full name
is unique in the region), so there the key is the name alone and entries saved
under a realm are merged into it at load.

## The data

`Data\<Client>\<Profession>.lua` is generated from Wowhead's database for
that client (`/forever` for WoW: Forever, `/classic` for Classic Era) by a
local parser, which is not part of this repository, and is not edited by
hand. Per profession it reads:

1. the profession's spell listing (`/forever/spells/secondary-skills/cooking`):
   reagents, the item each recipe creates and the skill it is learned at;
2. the recipe item listing (`/forever/items/recipes/cooking`);
3. each recipe item's page: its `sold-by` vendors (faction reaction, stock)
   and what it `creates`, which links it to its spell. Classic's item pages
   have no `creates` tab; there "Recipe: Fish Stew" is linked to the spell
   named "Fish Stew";
4. each vendor's page: its spawn points from `g_mapperData`, or, when its
   `summoned-by` tab names an item, that item (`summonedBy`) and no spawn
   points: the map then shows where players summoned it, not where it is.

That is about 165 pages for Cooking on Forever, 160 on Classic Era. The
parser treats Wowhead with care: it
waits 4 seconds between requests, backs off for minutes when Wowhead answers
that it is rate-limiting, and caches every page for a week, so a rerun asks
Wowhead for nothing it already has.

Each recipe: `name`, `skill` (skill line), `learnedAt`, `item` (the recipe
item), `reagents` (item IDs), `vendors` (`{ npc = id, limited = true? }`) and
`creates` (the item it makes; its icon, from `C_Item.GetItemIconByID`, leads
the recipe's line in the tooltip).
Each NPC: `name`, `side` (`"Alliance"` or `"Horde"` when only that faction can
buy; absent for both), `spawns` (`{ uiMapID, x, y }` in percent) and, for a
summoned one, `summonedBy` (an item ID).

## How it works

- **Item to recipes.** On first use `Vendors.lua` indexes every recipe by its
  reagents and by its recipe item, each list sorted by `learnedAt`, then name.
- **Hooks.** `TooltipDataProcessor.AddTooltipPostCall` for item tooltips,
  which Forever has (it is defined in Lua, in Blizzard_SharedXMLGame);
  without it, `OnTooltipSetItem` on GameTooltip and ItemRefTooltip.
- **Shift.** `MODIFIER_STATE_CHANGED` for either Shift key calls
  `RefreshData` on every shown tooltip that carries the block, or would
  carry one with Shift. Without `RefreshData` the tooltip stays as it is
  until it is shown again.
- **Distance.** `C_Map.GetBestMapForUnit` and `C_Map.GetPlayerMapPosition`
  for the player, `C_Map.GetWorldPosFromMapPos` for both the player and each
  spawn point, which gives a continent and world yards. Spawn points are
  converted once per NPC and zone names (`C_Map.GetMapInfo`) once per map;
  everything else is cheap enough to do on every tooltip (at most 20 recipes
  times 20 vendors).
- **Faction.** `UnitFactionGroup("player")` against the NPC's `side`.
  `ns.AltFactions` gives the factions of your other characters that have the
  recipe's profession.
- **What a character knows.** Three sources, none complete on its own:
  `C_SpellBook.IsSpellKnown` at login (only a true is stored; a false proves
  nothing), `C_TradeSkillUI.GetRecipeInfo(id).learned` for every recipe of the
  profession the profession window shows (`TRADE_SKILL_SHOW`,
  `TRADE_SKILL_LIST_UPDATE`; not for a linked, guild or NPC window, and not
  before `IsTradeSkillReady`), and `NEW_RECIPE_LEARNED`. Professions and skill
  come from `GetProfessions` and `GetProfessionInfo` at login and on
  `SKILL_LINES_CHANGED`.
- **Classic Era** has no `GetRecipeInfo`, and its `GetProfessions` answers
  nothing. Its professions come from the skill lines (`GetSkillLineInfo`),
  read whenever `GetProfessions` gives no profession, matched by name
  against `C_TradeSkillUI.GetTradeSkillDisplayName` of the data's skill lines.
  Its old profession window (`GetTradeSkillLine`, `GetNumTradeSkills`,
  `GetTradeSkillRecipeLink`, whose link holds `enchant:<spell ID>`) lists only
  the recipes the character knows, so it gives trues alone, on
  `TRADE_SKILL_SHOW` and `TRADE_SKILL_UPDATE`.
- **Routes and travel times** go through
  [LibGoThere-1.0](https://github.com/Langmans/LibGoThere-1.0), which hands
  them to the best addon the player has: Shortest Path Forever, PathLab,
  Polestar, Move Fast (all but PathLab with travel times), TomTom (an arrow)
  and others, the game's waypoint, a map pin link. `Route.lua` gives it every spawn point of the vendors the tooltip
  lists (`{ uiMapID, x, y, name }`, 0 to 1): `TravelTimeNearest` for the
  tooltip's time, `NavigateNearest` for `/recipe route`, which goes there only
  through an addon, not through the game's waypoint or the single link
  (`Providers()` says which it would use); otherwise the map pin links below, which say more than one
  waypoint. A travel time is kept once per recipe for 60 seconds while the
  player stays in the same zone (`C_Map.GetBestMapForUnit`); a visibility
  setting changed clears them all, the library's too (`ForgetTravelTimes`).
- **Map pins.** `|Hworldmap:<uiMapID>:<x>:<y>|h`, x and y in hundredths of a
  percent, the link the game's own map pins use (`LinkTypes.WorldMapWaypoint`
  in LinkUtil); the text is `MAP_PIN_HYPERLINK` where the client has it. The
  game's handler sets its waypoint; AzerothGPS hooks the same click to add a
  route stop. AzerothGPS's own API (version 17) only draws on its map and has
  no route length to ask for.
- **Recipe links.** `C_Item.GetItemInfo` (or the global `GetItemInfo`) gives
  the client's own link to a recipe item once it is loaded. A tooltip with a
  block asks for the recipe items of its reagent that are not loaded yet
  (`ns.LoadRecipeItems`, `C_Item.RequestLoadItemDataByID`, once per item), so
  they are there by the time `/recipe pins` prints. Still not loaded,
  `ns.RecipeLink` writes `|Hitem:<id>|h[<recipe name>]|h` in white; both open
  the right item.
- **Names.** Forever characters have a first name and a surname:
  `UnitName("player")` returns the surname as its second value. The addon
  joins them with `Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR`
  (a space), as `NameUtil.GetUnitFullName` does, so two characters with the
  same first name stay apart.

## Development

Needs Lua 5.1 with busted and luacov, StyLua, and git. On Windows,
`tests/setup-lua.ps1` installs all of it into `.lua\` (gitignored), with the
test rocks pinned in `recipehound-dev-1.rockspec`. Then, from the
repository root:

```
lua tests/check.lua           StyLua, WoW Lua LS, then the tests with coverage
lua tests/check.lua test      the tests only; extra arguments go to busted
lua tests/check.lua lint      StyLua format check, then WoW Lua LS
lua tests/check.lua format    formats all Lua with StyLua
lua tests/check.lua libs      fetches Libs\ from the .pkgmeta externals
```

(`.lua\bin\lua.exe tests\check.lua` without activating the environment.)

- The tests are busted specs, `tests/*_spec.lua`, run against a simulated WoW
  client (`tests/wow.lua`) with the real libraries: `tests/libs.lua` fetches
  `Libs\` from the `.pkgmeta` externals at their pinned commits, and
  `tests/helper.lua` loads the files in `.toc` order, a library's `lib.xml`
  unfolded. `lua tests/check.lua test --filter=tooltip` runs only matching
  tests. They run on a small fixture (`Fixture` in `tests/wow.lua`); only
  `data_spec.lua` loads the generated data. `NewClient({ era = true })` is a
  Classic Era client: its own `.toc`, skill lines and old profession window
  (`era_spec.lua`).
- Both coverages are held at 100%: a full run fails below 100% line coverage
  of the addon's own files (luacov; `coverage/index.html` shows each line), and
  below 100% WoW Lua LS type coverage.
- CI (`.github/workflows/ci.yml`) runs the same on every push, with a JUnit
  report of every test on the run and the coverage reports as its artifact.
