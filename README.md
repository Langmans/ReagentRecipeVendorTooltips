# Reagent Recipe Vendor Tooltips

[![CI](https://github.com/Langmans/ReagentRecipeVendorTooltips/actions/workflows/ci.yml/badge.svg)](https://github.com/Langmans/ReagentRecipeVendorTooltips/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/Langmans/ReagentRecipeVendorTooltips?include_prereleases)](https://github.com/Langmans/ReagentRecipeVendorTooltips/releases)
![Coverage](https://img.shields.io/badge/coverage-100%25-brightgreen)
![WoW: Forever](https://img.shields.io/badge/WoW-Forever%20%2816001%29-c79c6e)
![Classic Era](https://img.shields.io/badge/WoW-Classic%20Era%20%2811509%29-c79c6e)
[![License: MIT](https://img.shields.io/badge/license-MIT-yellow)](https://github.com/Langmans/ReagentRecipeVendorTooltips/blob/main/LICENSE)

Hover over a reagent, say Raw Bristle Whisker Catfish, and its tooltip tells
you which recipes use it and where the nearest vendor sells each recipe. Hold
Shift for every vendor of every recipe (up to 10 each, nearest first), and for
the parts you set to show only with Shift.

> [!NOTE]
> **Inspiration:** standing with a stack of Raw Bristle Whisker Catfish and no idea where to buy
> the recipe that cooks it.

![Tooltips of Raw Bristle Whisker Catfish, Fine Thread and Heavy Leather, without Shift (three recipes, the nearest vendor each) and with Shift (more recipes and vendors).](media/tooltip-examples.svg)

> **Recommended: install
> [ProfessionDB](https://www.curseforge.com/wow/addons/libprofessiondb) and
> [ItemDB](https://www.curseforge.com/wow/addons/libitemdb).** On its own the
> addon knows Cooking. With ProfessionDB it knows the vendor recipes of every
> profession, Alchemy to Tailoring; with ItemDB as well, it shows where those
> vendors stand, with distance and coordinates.

![On its own: Cooking. With ProfessionDB: every profession, vendors by name. With ItemDB too: where those vendors stand.](media/optional-addons.svg)

- **Distance** is as the crow flies, in yards, from where you stand to the
  vendor's nearest spawn point. Vendors on another continent, or anywhere while
  you are in an instance, are listed after those, by zone, without a distance.
- **Coordinates** are as the world map shows them: the zone and x, y of that
  spawn point.
- **Your faction first.** Vendors who only sell to the other faction are left
  out, unless one of your other characters belongs to it (with Shift) or you
  ask for them; they are listed in red after your own.
- **Limited stock** is marked: "(limited)".
- **Summoned vendors** (Forever's Reagent Bot and Repair Bot, which a player
  calls up with an item) have no place of their own: they come last, as
  "summoned with an item", or "summoned: you have one" when the item is in
  your bags.
- **Recipes you already know** hide until you hold Shift, then show as
  "known". Recipes only another of your characters knows show as normal.
- **Your other characters.** "Known by" names those who know the recipe;
  "Can learn" names those with the profession who do not, with their skill
  when it is still too low (85/100). The addon remembers this across your
  account: open the profession window once on each character to fill it in.
- A recipe item's own tooltip (Recipe: Bristle Whisker Catfish) lists where it
  is sold too.

## Cheap recipes on the auction house

A recipe that costs less on the auction house than at its vendor gets a
**gold line** in the AH's list, and its tooltip says so: "Cheaper on the AH:
10s (vendor 12s)". By default a deal costs at most the vendor price plus 5
silver (`/rrvt dealpercent`, `/rrvt dealsilver`). Turn it off with
`/rrvt deals off`.

![The AH's list with two recipes in gold, Curiously Tasty Omelet at 12s against 16s at the vendor and Barbecued Buzzard Wing at 14s 80c against 10s plus 5 silver; the omelet's tooltip reads "Cheaper on the AH: 12s (vendor 16s)".](media/ah-deals.svg)

- The vendor price comes from **ItemDB**: a price your account saw at the
  vendor itself (with your reputation discount) when there is one, else the
  price a Neutral player pays; without ItemDB, from **Auctionator**'s vendor
  prices. Which faction a vendor belongs to is in no data, so a discount you
  have but never saw is not counted: lower the percentage to allow for it.
- The AH line uses the lowest price the AH itself shows. The tooltip uses
  ItemDB's auction price (whichever price source you picked in ItemDB), else
  Auctionator's last scan.
- The gold lines are in WoW: Forever's auction house; Classic Era has only
  the tooltip line.
- With **Already Known** (WindTools' module or the AlreadyKnown addon) the two
  go together: it colours a recipe you know green, this addon the cheap ones
  gold, and a cheap recipe you know gets both (still worth it for an alt).

![With Already Known: a cheap recipe gold, a known one green, a cheap and known one both.](media/ah-deals-alreadyknown.svg)

## Getting there

Bind **Route to a recipe vendor of the reagent under the mouse** (Esc >
Options > Keybindings > AddOns), or type `/rrvt route` for the last reagent
you hovered:

- With **Shortest Path Forever** or
  [Move Fast](https://www.curseforge.com/wow/addons/move-fast) installed, it
  plans a route to whichever vendor you reach fastest, by flight paths,
  boats, hearth and teleports you have, and that addon guides you there. The
  tooltip then also shows that travel time on the recipe line: "~4 min";
  for recipes you already know only when you ask for it (**Travel time on
  recipes you know**, `/rrvt knowntime on`). With **TomTom** instead, an arrow
  to the nearest vendor.
- Without them, your chat gets a **[Map Pin Location]** link for the nearest
  three vendors of each recipe, under a link to the recipe itself (hover over
  it, or Shift-click it into chat). Click one to set the game's waypoint; with
  AzerothGPS it becomes a stop on your route. `/rrvt pins` gives these links
  with a route addon too.

Made for WoW: Forever (1.60) and Classic Era (1.15). Cooking comes from the
addon's own data: on Forever 72 recipes from 93 vendors, on Classic Era 64
recipes from 76 vendors. The other professions' vendor recipes come from two
optional addons: **ProfessionDB** (LibProfessionDB-1.0) for the recipes, their
reagents and who sells them, and **ItemDB** (LibItemDB-1.0) for where those
vendors stand. Without ItemDB those vendors are listed by name only.

## Settings

Open the panel with `/rrvt config`, or through Esc > Options > AddOns >
Reagent Recipe Vendor Tooltips. Most settings are a matrix: for each part of
the tooltip, choose **Always**, **With Shift** or **Never**.

| Row | Default | Command |
| --- | --- | --- |
| Recipes this character knows | With Shift | `/rrvt known` |
| Recipes only another character knows | Always | `/rrvt altknown` |
| Who knows it | With Shift | `/rrvt knownby` |
| Who could learn it | Always | `/rrvt canlearn` |
| Travel time (SPF/MoveFast) | Always | `/rrvt time` |
| Vendors of your other characters' faction | With Shift | `/rrvt altfaction` |
| Vendors of any other faction | Never | `/rrvt faction` |
| Reagents sold by vendors (Fine Thread, Mild Spices; needs ItemDB) | With Shift | `/rrvt vendorsold` |

Each command takes `always`, `shift` or `off`. Besides those:

- **Vendors on recipe tooltips** (`/rrvt recipes on|off`, default on).
- **Travel time on recipes you know** (`/rrvt knowntime on|off`, default off).
- **With Shift: up to N vendors per recipe** (`/rrvt max <1-20>`, default 10).
  Also caps how many recipes Shift lists.
- **Cheap recipes on the AH** (`/rrvt deals on|off`, default on), **Cheap at
  up to N% of the vendor price** (`/rrvt dealpercent <50-150>`, default 100)
  and **plus N silver** (`/rrvt dealsilver <0-100>`, default 5).
- `/rrvt chars` lists the characters the addon remembers, with their
  professions and how many recipes each knows.
- `/rrvt forget <name>` drops one (a deleted or transferred character). The
  first name is enough.
- `/rrvt` alone shows the settings and the commands; `/recipevendors` and
  `/recipe` work as well.

The settings and the characters are saved for the whole account.

## Languages

The tooltip, the panel and the chat messages follow your game's language:
English, German, French, Spanish, Korean and Russian. Recipe, zone and
profession names come from the game itself. Cooking's vendor names come from
Wowhead and stay English; the other professions' vendors are named by ItemDB,
in your language where it has one, else in English.

## See also

[HandyNotes: Learnable Recipes](https://github.com/Langmans/HandyNotes_LearnableRecipes) works
the other way round: from the map. It puts a pin at every vendor that sells a recipe your
character can learn now and does not know yet, from the same ProfessionDB and ItemDB data.

## License

MIT, see [LICENSE](LICENSE).

---

## Technical documentation

The rest of this file is for people who want to change the addon.

### Files

There is a `.toc` per client, which the client picks by its suffix:
`ReagentRecipeVendorTooltips_Forever.toc` (WoW: Forever, interface 16001) and
`ReagentRecipeVendorTooltips_Vanilla.toc` (Classic Era, 11509). They differ
only in their interface and their data folder (`tests/toc_spec.lua` holds
them to that). In `.toc` order; all share the addon namespace `ns`.

- `Locales\*.lua` — one file per locale with its `strings`. `enUS.lua` loads
  first and creates `ns.Locales`.
- `Locale.lua` — picks the client's locale; `ns.L`, `ns.Format`.
- `Core.lua` — the saved settings (`ns.DEFAULTS`, `ns.db`, `ns.LoadSettings`,
  `ns.StripDefaults`), the visibilities (`ns.VISIBILITIES`,
  `ns.VISIBILITY_SETTINGS`, `ns.Visible`), `ns.Print`, `ns.SpellName`.
- `Debug.lua` — with _DebugLog installed, a log in a tab of its own under
  `/dl` (`ns.Log`).
- `Data.lua` — creates `ns.Data = { recipes = {}, npcs = {} }`.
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
- `Deals.lua` — recipe items cheaper on the AH than at their vendor
  (`ns.VendorPrice`, `ns.AuctionPrice`, `ns.IsDeal`, `ns.AddDealLine`): a
  tint on each such line of the AH's browse list, hooked on the ScrollBox's
  `Update` once `Blizzard_AuctionHouseUI` loads (`ns.HookAuctionHouse`), and a
  tooltip line. A line is read through its `rowData`, never its cells, so
  addons that add columns (CaerdonWardrobe) do not matter. The ScrollBox's
  element data is only the line's index: the list's data provider holds
  indexes and its table builder fills `rowData`.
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
- `Libs\` — LibStub and LibGoThere-1.0, fetched from the `.pkgmeta` externals
  at their pinned commits: by the packager for a release, by
  `tests/libs.lua` for the tests and the lint. Not committed.
- `Commands.lua` — `/rrvt`: one function per subcommand in a `Commands`
  table; anything unknown shows the status line. Also the key binding's
  function and names.
- `Bindings.xml` — the route key binding. The client loads it from the addon
  folder by itself; it is not in the `.toc`.
- `Options.lua` — the panel (`ns.OpenOptions`): version, author, license and
  website from the .toc, the recipe checkbox, the matrix and the slider.
- `annotations\` — editor-only types (`---@meta`). Not in the `.toc`;
  `.wowluarc.json` gives the folder to WoW Lua LS as a library, and `.pkgmeta`
  leaves it out of the zip.

`ReagentRecipeVendorTooltipsDB` holds the settings (only those that differ
from their default; `ns.db` reads the rest through a metatable) and
`characters`, keyed `"Name-Realm"`. WoW: Forever has no realms for addons
(`GetRealmName()` returns `""`; players are grouped by ruleset and a full name
is unique in the region), so there the key is the name alone and entries saved
under a realm are merged into it at load.

### The data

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

### How it works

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
  them to the best addon the player has: Shortest Path Forever, Move Fast
  (both with travel times), TomTom (an arrow), the game's waypoint, a map pin
  link. `Route.lua` gives it every spawn point of the vendors the tooltip
  lists (`{ uiMapID, x, y, name }`, 0 to 1): `TravelTimeNearest` for the
  tooltip's time, `NavigateNearest` for `/rrvt route`, which goes there only
  through Shortest Path Forever, Move Fast or TomTom (`Providers()` says which
  it would use); otherwise the map pin links below, which say more than one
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
  they are there by the time `/rrvt pins` prints. Still not loaded,
  `ns.RecipeLink` writes `|Hitem:<id>|h[<recipe name>]|h` in white; both open
  the right item.
- **Names.** Forever characters have a first name and a surname:
  `UnitName("player")` returns the surname as its second value. The addon
  joins them with `Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR`
  (a space), as `NameUtil.GetUnitFullName` does, so two characters with the
  same first name stay apart.

### Development

Needs Lua 5.1 with busted and luacov, StyLua, and git. On Windows,
`tests/setup-lua.ps1` installs all of it into `.lua\` (gitignored), with the
test rocks pinned in `reagentrecipevendortooltips-dev-1.rockspec`. Then, from the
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
