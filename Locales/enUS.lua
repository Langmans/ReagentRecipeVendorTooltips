local _, ns = ...

-- The fallback locale: every other locale falls back to these strings (see Locale.lua). This file
-- loads first, so it also creates the table the other locale files add themselves to.
-- Slash commands stay English in every locale. Recipe, zone and profession names come from the
-- client; Cooking's vendor names come from Wowhead's English data and stay English.
ns.Locales = {}
ns.Locales.enUS = {
    strings = {
        CHAT_PREFIX = "RecipeHound:",

        -- The tooltip block (Tooltip.lua). RECIPE: the recipe's name and the skill it is learned at.
        HEADER = "Recipe vendors",
        RECIPE = "%s (%d)",
        RECIPE_KNOWN = "%s (%d), known",
        -- Lists of the player's other characters.
        KNOWN_BY = "Known by: %s",
        CAN_LEARN = "Can learn: %s",
        -- A character whose skill is still too low: its name, its skill, the skill needed.
        LEARNER_LOW = "%s (%d/%d)",
        -- A vendor's zone with its x and y on the zone map, as the map shows them.
        PLACE = "%s %.1f, %.1f",
        -- That place and the distance in yards.
        PLACE_DISTANCE = "%s, %d yd",
        UNKNOWN_PLACE = "location unknown",
        -- In place of where a vendor stands, for one a player summons with an item.
        SUMMONED = "summoned with an item",
        SUMMONED_HAVE = "summoned: you have one",
        -- A vendor's name, for a recipe it has only a few of.
        LIMITED = "%s (limited)",
        NO_VENDOR = "no vendor of your faction",
        SHIFT_HINT = "Hold Shift for more",
        MORE_RECIPES = "%d more recipes",
        -- The travel time to the fastest vendor (Shortest Path Forever or MoveFast), in whole minutes.
        TRAVEL_TIME = "~%d min",
        -- A recipe item's price on the auction house next to its vendor's (Deals.lua): the
        -- difference in percent, a label per price, what reselling leaves and the AH's cut.
        COMPARE_CHEAPER = "%d%% cheaper on the AH",
        COMPARE_DEARER = "%d%% more expensive on the AH",
        COMPARE_SAME = "The same price on the AH",
        COMPARE_AH = "Buy on the AH",
        COMPARE_VENDOR = "Buy from the vendor",
        -- What a recipe costs that is not sold for money. TOKEN_FROM: vendors differ, this is the lowest.
        -- TOKEN: the amount, its icon and name, how many the player has.
        TOKEN_PRICE = "Price at the vendor",
        TOKEN_FROM = "Price at the vendor, from",
        TOKEN = "%d %s (you have %d)",
        COMPARE_RESELL = "Resell on the AH",
        COMPARE_CUT = "after the %d%% cut",
        -- What crafting an item costs (Craft.lua). CRAFT_COST_COUNT and CRAFT_SELL_COUNT: one craft makes
        -- several. CRAFT_REAGENT: how many, and the item. CRAFT_MISSING: how many reagents have no price.
        CRAFT_COST = "Reagents to craft it",
        CRAFT_COST_COUNT = "Reagents to craft %d",
        CRAFT_REAGENT = "  %d x %s",
        CRAFT_LOADING = "...",
        CRAFT_NO_PRICE = "no price",
        CRAFT_MISSING = "  without a price for %d of them",
        CRAFT_SELL = "Sell it on the AH",
        CRAFT_SELL_COUNT = "Sell %d on the AH",
        CRAFT_PROFIT = "Profit after the %d%% cut",
        CRAFT_LOSS = "Loss after the %d%% cut",
        -- The recipe filters in the AH's filter menu (AuctionFilters.lua): a title, a checkbox each.
        FILTER_TITLE = "Recipes",
        FILTER_CHEAP = "Cheaper than the vendor",
        FILTER_RESELL = "Worth reselling",
        FILTER_UNKNOWN = "Not known yet",
        FILTER_LEARN = "One of my characters can learn it",
        FILTER_DROP = "Drops and others without a vendor",
        -- Where a recipe item without a vendor comes from (Sources.lua): a quest's title, how many
        -- creatures drop it, and a dungeon's or raid's shared boss loot and its other enemies.
        SOURCE_HEADER = "Where it comes from",
        SOURCE_QUEST = "Quest: %s",
        SOURCE_WORLD = "%d different creatures",
        SOURCE_SHARED = "Shared by the bosses",
        SOURCE_TRASH = "Dropped by other enemies",
        SOURCE_WORLD_DROP = "World drop, the best chances:",

        -- Getting there (Route.lua). PIN_LINE: a vendor, its map pin link, its place.
        MAP_PIN = "Map Pin Location",
        PIN_LINE = "  %s: %s %s",
        ROUTE_NO_ITEM = "Hover over a reagent first; its recipe vendors are where this goes.",
        ROUTE_NO_RECIPE = "That item has no recipe vendor to go to.",
        ROUTE_ALL_KNOWN = "This character already knows every recipe of that item that vendors sell.",
        BINDING_ROUTE = "Route to a recipe vendor of the reagent under the mouse",

        -- The visibilities, as matrix columns and in chat.
        VISIBILITY_ALWAYS = "Always",
        VISIBILITY_SHIFT = "With Shift",
        VISIBILITY_OFF = "Never",
        -- The visibility settings, as matrix rows and in chat.
        ROW_KNOWN_SELF = "Recipes this character knows",
        ROW_KNOWN_ALT = "Recipes only another character knows",
        ROW_KNOWN_BY = "Who knows it",
        ROW_CAN_LEARN = "Who could learn it",
        -- SPF: Shortest Path Forever; both are addon names and stay as they are.
        ROW_TRAVEL_TIME = "Travel time (SPF/MoveFast)",
        ROW_ALT_FACTION = "Vendors of your other characters' faction",
        ROW_OTHER_FACTION = "Vendors of any other faction",
        -- A reagent a vendor sells without a stock limit (Fine Thread): its whole block. Needs ItemDB.
        ROW_VENDOR_SOLD = "Reagents sold by vendors",
        ROW_CRAFT_COST = "Craft cost and profit",

        -- /recipe. STATUS: vendors per recipe with Shift, recipe item tooltips on/off, travel time on
        -- known recipes on/off; the matrix rows follow on lines of their own, then COMMANDS and the
        -- commands.
        STATUS = "With Shift up to %d vendors per recipe; on recipe tooltips %s; "
            .. "travel time on known recipes %s.",
        COMMANDS = "Commands:",
        STATUS_ON = "on",
        STATUS_OFF = "off",
        -- A matrix row's name and its new visibility.
        VISIBILITY_SET = "%s: %s.",
        MAX_SET = "With Shift: up to %d vendors per recipe.",
        RECIPES_ON = "A recipe's own tooltip lists its vendors too.",
        RECIPES_OFF = "Only reagents list recipe vendors.",
        TRAVEL_KNOWN_ON = "Recipes you already know show their travel time too.",
        TRAVEL_KNOWN_OFF = "Only recipes you do not know yet show a travel time.",
        -- /recipe deals, dealpercent, dealsilver: on or off, the share of the vendor price in
        -- percent, the silver on top.
        DEALS_STATUS = "Cheap recipes on the AH %s: up to %d%% of the vendor price + %d silver.",
        DEALS_ON = "Cheap recipes get a gold line in the AH; a recipe's tooltip compares the AH with its vendor.",
        DEALS_OFF = "No gold lines in the AH, and no prices compared in a recipe's tooltip.",
        -- /recipe chars: the character's key, its professions with their skill, how many recipes
        -- it knows.
        CHARACTER_LINE = "%s: %s; %d recipes known.",
        FORGET_UNKNOWN = "No character called %s.",
        FORGET_SELF = "That is the character you are on; it would be saved again at once.",
        FORGOTTEN = "Forgot %s.",
        OPTIONS_AFTER_COMBAT = "In combat: the options open when combat ends.",

        -- The options panel (Options.lua).
        OPTIONS_TITLE = "RecipeHound",
        -- Version, author and license from the .toc.
        OPTION_ABOUT = "Version %s by %s, %s license.",
        OPTION_WEBSITE = "Website (Ctrl+C to copy):",
        OPTION_DESCRIPTION = "A reagent's tooltip shows the recipes that use it and the nearest vendor "
            .. "selling each recipe, with the distance as the crow flies. Hold Shift for more.\n\n"
            .. "Which of your characters know a recipe is remembered across your account; open a "
            .. "profession window once on each character to fill it in.\n\n"
            .. "/recipe route (or its key binding) goes to a vendor: with SPF/MoveFast, a route to the fastest one "
            .. "and its travel time in the tooltip (TomTom: an arrow); without them, map pin links in chat, which "
            .. "AzerothGPS turns into a route stop. Type /recipe for the commands.",
        OPTION_SETTINGS = "Settings",
        OPTION_RECIPES = "Vendors on recipe tooltips",
        OPTION_RECIPES_NOTE = "A recipe item's tooltip lists where it is sold too. Same as /recipe recipes on and off.",
        OPTION_TRAVEL_KNOWN = "Travel time on recipes you know",
        OPTION_TRAVEL_KNOWN_NOTE = "The SPF/MoveFast travel time on recipes this character already knows too. "
            .. "Same as /recipe knowntime on and off.",
        OPTION_MATRIX = "Show in the tooltip",
        -- Slider title: a whole number.
        OPTION_MAX = "With Shift: up to %d vendors per recipe",
        OPTION_DEALS = "Cheap recipes on the AH",
        OPTION_DEALS_NOTE = "A recipe cheaper on the auction house than at its vendor gets a gold line in the "
            .. "AH's list; its tooltip compares both prices. They come from ItemDB or Auctionator. "
            .. "Same as /recipe deals on and off.",
        -- Slider titles: a whole number.
        OPTION_DEAL_PERCENT = "Cheap at up to %d%% of the vendor price",
        OPTION_DEAL_SILVER = "plus %d silver",
    },
}
