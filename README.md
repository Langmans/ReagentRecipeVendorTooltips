# RecipeHound

[![CI](https://github.com/Langmans/RecipeHound/actions/workflows/ci.yml/badge.svg)](https://github.com/Langmans/RecipeHound/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/Langmans/RecipeHound?include_prereleases)](https://github.com/Langmans/RecipeHound/releases)
![Coverage](https://img.shields.io/badge/coverage-100%25-brightgreen)
![WoW: Forever](https://img.shields.io/badge/WoW-Forever%20%2816001%29-c79c6e)
![Classic Era](https://img.shields.io/badge/WoW-Classic%20Era%20%2811509%29-c79c6e)
[![License: MIT](https://img.shields.io/badge/license-MIT-yellow)](https://github.com/Langmans/RecipeHound/blob/main/LICENSE)

RecipeHound sniffs out recipes: at a vendor, on the auction house or on the
boss that drops them.

![Four tooltips. Raw Bristle Whisker Catfish: the recipe Bristle Whisker Catfish is sold by Catherine Leland in Stormwind City, 150 yards away. Recipe: Curiously Tasty Omelet: 25% cheaper on the AH, 12s against 16s at the vendor. Elixir of Lion's Strength: reagents 3s 20c, sells for 5s on the AH, a profit of 1s 55c after the 5% cut. Plans: Golden Iron Destroyer: drops from Caverndeep Ambusher in Gnomeregan, 3.4%, and Defias Captive in Stormwind Stockades, 2.9%.](media/overview.svg)

Everything is in the tooltip, on the item it is about:

- **A reagent:** which recipes use it, and the nearest vendor for each.
- **A recipe:** where it is sold or what drops it, what it costs on the auction
  house against the vendor, and which of your characters can learn it.
- **Something you can craft:** [what the reagents cost](#what-crafting-costs)
  and what selling it leaves.

The auction house itself gets [gold lines](#cheap-recipes-on-the-auction-house)
for cheap recipes and [filters](#filters), and one key press
[takes you to a vendor](#getting-there).

> [!NOTE]
> **Inspiration:** standing with a stack of Raw Bristle Whisker Catfish and no idea where to buy
> the recipe that cooks it.

> **Recommended: install
> [ProfessionDB](https://www.curseforge.com/wow/addons/libprofessiondb) and
> [ItemDB](https://www.curseforge.com/wow/addons/libitemdb).** On Classic Era the
> addon on its own knows Cooking. With ProfessionDB it knows the vendor recipes of every
> profession, Alchemy to Tailoring; with ItemDB as well, it shows where those
> vendors stand, with distance and coordinates, and what drops the other recipes.
> On WoW: Forever the addon already knows every profession by itself, with
> [LibForeverProfessions](https://www.curseforge.com/wow/addons/libforeverprofessions)
> (by Danpiel) built in. There the two add more vendors per recipe, which
> faction a vendor sells to, and what a recipe costs. The much smaller
> [SourceSeekDB](https://www.curseforge.com/wow/addons/sourceseekdb) does that too.

![On its own: Cooking. With ProfessionDB: every profession, vendors by name. With ItemDB too: where those vendors stand and, on Classic Era, what drops the rest. Built in on WoW: Forever, LibForeverProfessions: every profession with vendors and their places, and where a recipe without a vendor comes from, such as Caverndeep Ambusher in Gnomeregan, 3.4%.](media/optional-addons.svg)

## Where recipes are sold

Hover over a reagent, say Raw Bristle Whisker Catfish: its tooltip lists the
recipes that use it, each with its nearest vendor. Hold Shift for every vendor
of every recipe (up to 10 each, nearest first), and for the parts you set to
show only with Shift.

![Tooltips of Raw Bristle Whisker Catfish, Fine Thread and Heavy Leather, without Shift (three recipes, the nearest vendor each) and with Shift (more recipes and vendors).](media/tooltip-examples.svg)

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
**gold line** in the AH's list. By default a deal costs at most the vendor
price plus 5 silver (`/recipe dealpercent`, `/recipe dealsilver`).

A recipe's **tooltip compares the two prices**, cheap or not: how much cheaper
or more expensive the AH is, and a bar for each. When the AH is more
expensive, it also says what is left if you buy the recipe from the vendor and
**resell it on the AH**. `/recipe deals off` turns all of this off.

![The AH's list with two recipes in gold, Curiously Tasty Omelet at 12s against 16s at the vendor and Barbecued Buzzard Wing at 14s 80c against 10s plus 5 silver. The omelet's tooltip reads "25% cheaper on the AH", with a bar per price; that of Big Bear Steak reads "119% more expensive on the AH" and "Resell on the AH +17s 25c, after the 5% cut".](media/ah-deals.svg)

### Filters

The AH's own **Filter** menu gets five more checkboxes, under "Recipes" (WoW:
Forever):

![The filter menu with the title "Recipes" and five checkboxes: Cheaper than the vendor (on), Worth reselling, Not known yet, One of my characters can learn it (on) and Drops and others without a vendor. The list beside it shows the two recipes that pass both.](media/ah-filters.svg)

- **Cheaper than the vendor**: the gold lines alone.
- **Worth reselling**: the AH price leaves a profit over the vendor's, after
  the 5% cut.
- **Not known yet**: what this character does not know.
- **One of my characters can learn it**: any of your characters, this one too,
  has the profession and the skill and does not know it.
- **Drops and others without a vendor**: what no vendor is known to sell,
  mostly drops.

Tick more than one and a recipe has to pass them all. A filter picks the AH's
**Recipes** category, so the server sends recipes alone, and the addon fetches
the pages that are left by itself; the list fills up while it does. Recipes
without a vendor come from ProfessionDB and the built-in LibForeverProfessions. For what a character already knows of them, open its
profession window once. The filters are off again after a `/reload`,
and the red cross on the Filter button clears them.

### Where the prices come from

- The vendor price is what the vendor charges you, not what it pays for the
  recipe.
- Reselling counts a 5% cut, what
  [guides](https://epiccarry.com/blogs/wow-forever-auction-house-deposit/)
  give for a faction's auction house; the neutral one takes 15%. The deposit
  is not counted: you get it back when the recipe sells, and lose it when it
  does not. The AH price is the last one known, no promise that someone buys.
- The vendor price comes from **ItemDB**: a price your account saw at the
  vendor itself (with your reputation discount) when there is one, else the
  price a Neutral player pays; without ItemDB, from **Auctionator**'s vendor
  prices. Which faction a vendor belongs to is in no data, so a discount you
  have but never saw is not counted: lower the percentage to allow for it.
- The AH line uses the lowest price the AH itself shows. The tooltip uses
  ItemDB's auction price (whichever price source you picked in ItemDB), else
  Auctionator's last scan.
- The gold lines are in WoW: Forever's auction house; Classic Era has only
  the comparison in the tooltip.
- With **Already Known** (WindTools' module or the AlreadyKnown addon) the two
  go together: it colours a recipe you know green, this addon the cheap ones
  gold, and a cheap recipe you know gets both (still worth it for an alt).

![With Already Known: a cheap recipe gold, a known one green, a cheap and known one both.](media/ah-deals-alreadyknown.svg)

## What crafting costs

The tooltip of an item you can craft, and of the recipe that teaches it, adds up
what the **reagents** cost, each where it is cheapest: at a vendor or on the
auction house. It then says what the item sells for on the AH and what is left
after the 5% cut. Hold Shift for the price of each reagent.

![Two tooltips. Elixir of Lion's Strength: reagents to craft it 3s 20c, sell it on the AH 5s, profit after the 5% cut 1s 55c. Elixir of Minor Defense, with Shift: 2 Silverleaf 2s 36c and 1 Empty Vial 4c, sell it on the AH 2s, a loss of 50c.](media/craft-cost.svg)

- Without a price for one of the reagents there is no profit line, and the
  tooltip says how many prices are missing.
- A recipe that makes several counts them all; for one that varies (2 to 4), the
  average.
- The prices are per piece, as of the last scan. Buying many at once can cost
  more, and a listing's deposit is not counted: it comes back with a sale.
- `/recipe craft always|shift|off` chooses when it shows.

The prices come from ItemDB or Auctionator.

## Getting there

Bind **Route to a recipe vendor of the reagent under the mouse** (Esc >
Options > Keybindings > AddOns), or type `/recipe route` for the last reagent
you hovered:

- With **Shortest Path Forever** or
  [Move Fast](https://www.curseforge.com/wow/addons/move-fast) installed, it
  plans a route to whichever vendor you reach fastest, by flight paths,
  boats, hearth and teleports you have, and that addon guides you there. The
  tooltip then also shows that travel time on the recipe line: "~4 min";
  for recipes you already know only when you ask for it (**Travel time on
  recipes you know**, `/recipe knowntime on`). With **TomTom** instead, an arrow
  to the nearest vendor.
- Without them, your chat gets a **[Map Pin Location]** link for the nearest
  three vendors of each recipe, under a link to the recipe itself (hover over
  it, or Shift-click it into chat). Click one to set the game's waypoint; with
  AzerothGPS it becomes a stop on your route. `/recipe pins` gives these links
  with a route addon too.

Made for WoW: Forever (1.60) and Classic Era (1.15). Cooking comes from the
addon's own data: on Forever 72 recipes from 93 vendors, on Classic Era 64
recipes from 76 vendors. The other professions' vendor recipes come from two
optional addons: **ProfessionDB** (LibProfessionDB-1.0) for the recipes, their
reagents and who sells them, and **ItemDB** (LibItemDB-1.0) for where those
vendors stand. Without ItemDB those vendors are listed by name only.

On WoW: Forever, **LibForeverProfessions** (by Danpiel) is built in and fills the
gaps: recipes the other two have no vendor with a place for, so there every
profession works without them. The tooltip of a recipe item
that no vendor sells says **Where it comes from**: creatures with their drop
chance, dungeons, chests, quests, the likeliest first. Its data is rebuilt daily
from what players see; for the very newest, install it as an addon of its own
too. It does not say which faction a vendor belongs to: one
that ItemDB does not know either is listed as if it sells to everyone.

On Classic Era, a recipe item that no vendor sells says **Where it comes from**
too, with ProfessionDB and ItemDB installed: the creatures, chests and bosses
with the best chance. ItemDB takes those from the
[CMaNGOS](https://github.com/cmangos) emulator's database, so they are its
estimate, not counts from the game. A **World drop** can come from many more
creatures than the ones listed.

[SourceSeekDB](https://www.curseforge.com/wow/addons/sourceseekdb) (by Fitzee, optional,
23 MB) adds to that on WoW: Forever, from Wowhead's Forever data: more vendors per
recipe, the faction each sells to, limited stock, what a recipe costs (in money, or in a currency or items, red when
you have too few), and drops for recipes the built-in library has none for. With it you hardly need
ProfessionDB and ItemDB there. Drops it saw only once or twice are left out when
there are better ones.

## Settings

Open the panel with `/recipe config`, or through Esc > Options > AddOns >
RecipeHound. Most settings are a matrix: for each part of
the tooltip, choose **Always**, **With Shift** or **Never**.

| Row | Default | Command |
| --- | --- | --- |
| Recipes this character knows | With Shift | `/recipe known` |
| Recipes only another character knows | Always | `/recipe altknown` |
| Who knows it | With Shift | `/recipe knownby` |
| Who could learn it | Always | `/recipe canlearn` |
| Travel time (SPF/MoveFast) | Always | `/recipe time` |
| Vendors of your other characters' faction | With Shift | `/recipe altfaction` |
| Vendors of any other faction | Never | `/recipe faction` |
| Reagents sold by vendors (Fine Thread, Mild Spices; needs ItemDB) | With Shift | `/recipe vendorsold` |
| Craft cost and profit | Always | `/recipe craft` |

Each command takes `always`, `shift` or `off`. Besides those:

- **Vendors on recipe tooltips** (`/recipe recipes on|off`, default on).
- **Travel time on recipes you know** (`/recipe knowntime on|off`, default off).
- **With Shift: up to N vendors per recipe** (`/recipe max <1-20>`, default 10).
  Also caps how many recipes Shift lists.
- **Route addon** (in the panel, default "The best one I have"): which addon
  `/recipe route` and the travel times go through. The ones you do not have are
  greyed out; if you remove the one you chose, the best of the others takes over
  until it is back. "A link in the chat" gives the map pin links also with a
  route addon.
- **Cheap recipes on the AH** (`/recipe deals on|off`, default on), **Cheap at
  up to N% of the vendor price** (`/recipe dealpercent <50-150>`, default 100)
  and **plus N silver** (`/recipe dealsilver <0-100>`, default 5).
- `/recipe chars` lists the characters the addon remembers, with their
  professions and how many recipes each knows.
- `/recipe forget <name>` drops one (a deleted or transferred character). The
  first name is enough.
- `/recipe` alone shows the settings and the commands; `/recipehound`
  works as well.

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

## For developers

[Technical documentation](docs/technical.md): the files, where the data comes from, how it works, tests.

## License

MIT, see [LICENSE](LICENSE). The libraries it brings keep [their own](https://github.com/Langmans/RecipeHound/blob/main/Licenses/README.md).
