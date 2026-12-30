# Changelog

## 1.0.0 - not released yet

- A reagent's tooltip lists the recipes that use it, each with its nearest
  vendor: zone, map coordinates and the distance as the crow flies. Hold
  Shift for up to 10 vendors per recipe (`/recipe max`).
- A recipe item's own tooltip lists its vendors too (`/recipe recipes`).
- Recipes cheaper on the auction house than at their vendor get a gold line
  in the AH (Forever); by default at most the vendor price plus 5 silver
  (`/recipe deals`, `dealpercent`, `dealsilver`). Prices from ItemDB or
  Auctionator.
- A recipe's tooltip compares its AH price with its vendor's, a bar for each,
  and says what reselling it on the AH leaves after the 5% cut.
- What crafting an item costs, reagent by reagent with Shift, and what selling
  it on the AH leaves after the 5% cut, in the tooltip of the item and its
  recipe (`/recipe craft`).
- Recipe filters in the AH's own filter menu (Forever): cheaper than the
  vendor, worth reselling, not known yet, one of my characters can learn it,
  drops and others without a vendor (with ProfessionDB or
  LibForeverProfessions).
- Each recipe's line starts with the icon of the dish it makes.
- Choose which route addon shows you the way, in the options.
- Remembers what each of your characters knows. Recipes you know hide until
  Shift; "Known by" and "Can learn" lines name your other characters, with
  their skill when it is still too low.
- Vendors of the other faction when one of your characters belongs to it, or
  always if you like; your own faction's come first.
- A matrix in the options panel: each part of the tooltip always, with Shift,
  or never.
- A price or drop addon that breaks after an update costs only its own answer,
  not the tooltip.
- Getting there: a key binding and `/recipe route` start a route to the
  fastest vendor with Shortest Path Forever, PathLab, Polestar or Move Fast (an
  arrow with TomTom), and the tooltip shows the travel time when one of them
  knows it (PathLab does not); through LibGoThere-1.0.
  Without them, `[Map Pin Location]` links in chat set the game's waypoint or
  an AzerothGPS stop (`/recipe pins`).
- Cooking: 72 recipes from 93 vendors, from Wowhead's Forever database.
- Classic Era too, with its own `.toc` and its own data: professions from the
  skill lines, known recipes from the old profession window. Cooking: 64
  recipes from 76 vendors, from Wowhead's Classic Era database.
- The other professions' vendor recipes, with ProfessionDB and ItemDB
  installed (optional, recommended).
- On Forever every profession works without other addons:
  LibForeverProfessions is built in. A recipe item no vendor sells says where it
  comes from, with the drop chance.
- With SourceSeekDB installed (optional, Forever): more vendors, their faction,
  limited stock and prices, also in a currency or items, and drops for more
  recipes.
- On Classic Era a recipe item no vendor sells says where it comes from as well:
  creatures, chests and bosses with their chance, with ProfessionDB and ItemDB.
- Reagents vendors sell without a stock limit, such as Fine Thread, show
  their block only with Shift (`/recipe vendorsold`; needs ItemDB).
- English, German, French, Spanish, Korean and Russian.
- With _DebugLog installed, a tab under `/dl` with the recipes ProfessionDB
  adds and the routes asked for.
