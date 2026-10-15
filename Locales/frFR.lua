local _, ns = ...

ns.Locales.frFR = {
    strings = {
        HEADER = "Vendeurs de recettes",
        RECIPE = "%s (%d)",
        RECIPE_KNOWN = "%s (%d), connue",
        KNOWN_BY = "Connue par : %s",
        CAN_LEARN = "Peut l'apprendre : %s",
        LEARNER_LOW = "%s (%d/%d)",
        PLACE = "%s %.1f, %.1f",
        PLACE_DISTANCE = "%s, %d m",
        UNKNOWN_PLACE = "emplacement inconnu",
        SUMMONED = "invoqué avec un objet",
        SUMMONED_HAVE = "invoqué : vous en avez un",
        LIMITED = "%s (limité)",
        NO_VENDOR = "aucun vendeur de votre faction",
        SHIFT_HINT = "Maintenez Maj pour en voir plus",
        MORE_RECIPES = "%d recettes de plus",
        TRAVEL_TIME = "~%d min",

        MAP_PIN = "Repère de carte",
        PIN_LINE = "  %s : %s %s",
        ROUTE_NO_ITEM = "Survolez d'abord un composant ; on ira vers ses vendeurs de recettes.",
        ROUTE_NO_RECIPE = "Cet objet n'a aucun vendeur de recettes où aller.",
        ROUTE_ALL_KNOWN = "Ce personnage connaît déjà toutes les recettes de cet objet vendues par des marchands.",
        ROUTE_FAILED = "MoveFast n'a trouvé aucun itinéraire (%s) ; voici les repères de carte à la place.",
        BINDING_ROUTE = "Itinéraire vers un vendeur de recettes du composant sous la souris",

        VISIBILITY_ALWAYS = "Toujours",
        VISIBILITY_SHIFT = "Avec Maj",
        VISIBILITY_OFF = "Jamais",
        ROW_KNOWN_SELF = "Recettes connues de ce personnage",
        ROW_KNOWN_ALT = "Recettes connues seulement d'un autre personnage",
        ROW_KNOWN_BY = "Qui la connaît",
        ROW_CAN_LEARN = "Qui pourrait l'apprendre",
        ROW_TRAVEL_TIME = "Temps de trajet (MoveFast)",
        ROW_ALT_FACTION = "Vendeurs de la faction de vos autres personnages",
        ROW_OTHER_FACTION = "Vendeurs de toute autre faction",

        STATUS = "Avec Maj jusqu'à %d vendeurs par recette ; sur les recettes %s ; "
            .. "temps de trajet sur les recettes connues %s.",
        COMMANDS = "Commandes :",
        STATUS_ON = "activé",
        STATUS_OFF = "désactivé",
        VISIBILITY_SET = "%s : %s.",
        MAX_SET = "Avec Maj : jusqu'à %d vendeurs par recette.",
        RECIPES_ON = "L'infobulle d'une recette affiche aussi ses vendeurs.",
        RECIPES_OFF = "Seuls les composants affichent les vendeurs de recettes.",
        TRAVEL_KNOWN_ON = "Les recettes que vous connaissez déjà affichent aussi leur temps de trajet.",
        TRAVEL_KNOWN_OFF = "Seules les recettes que vous ne connaissez pas encore affichent un temps de trajet.",
        CHARACTER_LINE = "%s : %s ; %d recettes connues.",
        FORGET_UNKNOWN = "Aucun personnage nommé %s.",
        FORGET_SELF = "C'est le personnage que vous jouez ; il serait aussitôt enregistré de nouveau.",
        FORGOTTEN = "%s oublié.",
        OPTIONS_AFTER_COMBAT = "En combat : les options s'ouvriront à la fin du combat.",

        OPTION_ABOUT = "Version %s par %s, licence %s.",
        OPTION_WEBSITE = "Site web (Ctrl+C pour copier) :",
        OPTION_DESCRIPTION = "L'infobulle d'un composant affiche les recettes qui l'utilisent et le "
            .. "vendeur le plus proche de chaque recette, avec la distance à vol d'oiseau. Maintenez Maj "
            .. "pour en voir plus.\n\nLes recettes connues de vos personnages sont retenues pour tout le "
            .. "compte ; ouvrez une fois la fenêtre de métier sur chaque personnage pour les remplir.\n\n"
            .. "/rrvt route (ou son raccourci) mène à un vendeur : avec MoveFast, un itinéraire vers le plus "
            .. "rapide et son temps de trajet dans l'infobulle ; sans lui, des repères de carte dans le chat, "
            .. "dont AzerothGPS fait une étape. Tapez /rrvt pour les commandes.",
        OPTION_SETTINGS = "Paramètres",
        OPTION_RECIPES = "Vendeurs sur les recettes",
        OPTION_RECIPES_NOTE = "L'infobulle d'une recette indique aussi où elle est vendue. "
            .. "Comme /rrvt recipes on et off.",
        OPTION_TRAVEL_KNOWN = "Temps de trajet sur les recettes connues",
        OPTION_TRAVEL_KNOWN_NOTE = "Le temps de trajet de MoveFast aussi sur les recettes que ce personnage "
            .. "connaît déjà. Comme /rrvt knowntime on et off.",
        OPTION_MATRIX = "Afficher dans l'infobulle",
        OPTION_MAX = "Avec Maj : jusqu'à %d vendeurs par recette",
    },
}
