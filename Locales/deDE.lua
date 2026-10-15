local _, ns = ...

ns.Locales.deDE = {
    strings = {
        HEADER = "Rezepthändler",
        RECIPE = "%s (%d)",
        RECIPE_KNOWN = "%s (%d), bekannt",
        KNOWN_BY = "Bekannt bei: %s",
        CAN_LEARN = "Kann lernen: %s",
        LEARNER_LOW = "%s (%d/%d)",
        PLACE = "%s %.1f, %.1f",
        PLACE_DISTANCE = "%s, %d m",
        UNKNOWN_PLACE = "Ort unbekannt",
        SUMMONED = "mit einem Gegenstand beschworen",
        SUMMONED_HAVE = "beschworen: du hast einen",
        LIMITED = "%s (begrenzt)",
        NO_VENDOR = "kein Händler deiner Fraktion",
        SHIFT_HINT = "Umschalt halten für mehr",
        MORE_RECIPES = "%d weitere Rezepte",
        TRAVEL_TIME = "~%d Min.",

        MAP_PIN = "Kartenmarkierung",
        PIN_LINE = "  %s: %s %s",
        ROUTE_NO_ITEM = "Fahre zuerst mit der Maus über ein Reagenz; zu dessen Rezepthändlern geht es dann.",
        ROUTE_NO_RECIPE = "Für diesen Gegenstand gibt es keinen Rezepthändler.",
        ROUTE_ALL_KNOWN = "Dieser Charakter kennt schon jedes bei Händlern erhältliche Rezept dieses Gegenstands.",
        ROUTE_FAILED = "MoveFast hat keine Route gefunden (%s); hier stattdessen die Kartenmarkierungen.",
        BINDING_ROUTE = "Route zu einem Rezepthändler des Reagenz unter der Maus",

        VISIBILITY_ALWAYS = "Immer",
        VISIBILITY_SHIFT = "Mit Umschalt",
        VISIBILITY_OFF = "Nie",
        ROW_KNOWN_SELF = "Rezepte, die dieser Charakter kennt",
        ROW_KNOWN_ALT = "Rezepte, die nur ein anderer Charakter kennt",
        ROW_KNOWN_BY = "Wer es kennt",
        ROW_CAN_LEARN = "Wer es lernen könnte",
        ROW_TRAVEL_TIME = "Reisezeit (MoveFast)",
        ROW_ALT_FACTION = "Händler der Fraktion deiner anderen Charaktere",
        ROW_OTHER_FACTION = "Händler jeder anderen Fraktion",

        STATUS = "Mit Umschalt bis zu %d Händler pro Rezept; bei Rezepten %s; "
            .. "Reisezeit bei bekannten Rezepten %s.",
        COMMANDS = "Befehle:",
        STATUS_ON = "an",
        STATUS_OFF = "aus",
        VISIBILITY_SET = "%s: %s.",
        MAX_SET = "Mit Umschalt: bis zu %d Händler pro Rezept.",
        RECIPES_ON = "Der Tooltip eines Rezepts zeigt auch seine Händler.",
        RECIPES_OFF = "Nur Reagenzien zeigen Rezepthändler.",
        TRAVEL_KNOWN_ON = "Auch bekannte Rezepte zeigen ihre Reisezeit.",
        TRAVEL_KNOWN_OFF = "Nur Rezepte, die du noch nicht kennst, zeigen eine Reisezeit.",
        CHARACTER_LINE = "%s: %s; %d Rezepte bekannt.",
        FORGET_UNKNOWN = "Kein Charakter namens %s.",
        FORGET_SELF = "Das ist der Charakter, auf dem du bist; er würde sofort wieder gespeichert.",
        FORGOTTEN = "%s vergessen.",
        OPTIONS_AFTER_COMBAT = "Im Kampf: die Optionen öffnen sich, wenn der Kampf endet.",

        OPTION_ABOUT = "Version %s von %s, Lizenz %s.",
        OPTION_WEBSITE = "Webseite (Strg+C zum Kopieren):",
        OPTION_DESCRIPTION = "Der Tooltip eines Reagenz zeigt die Rezepte, die es verwenden, und den "
            .. "nächsten Händler für jedes Rezept, mit der Entfernung in Luftlinie. Umschalt halten für "
            .. "mehr.\n\nWelche deiner Charaktere ein Rezept kennen, wird accountweit gespeichert; öffne "
            .. "auf jedem Charakter einmal das Berufsfenster, um es zu füllen.\n\n"
            .. "/rrvt route (oder seine Tastenbelegung) führt zu einem Händler: mit MoveFast eine Route zum "
            .. "schnellsten und seine Reisezeit im Tooltip; ohne MoveFast Kartenmarkierungen im Chat, die "
            .. "AzerothGPS zu einem Routenhalt macht. /rrvt zeigt die Befehle.",
        OPTION_SETTINGS = "Einstellungen",
        OPTION_RECIPES = "Händler bei Rezept-Tooltips",
        OPTION_RECIPES_NOTE = "Der Tooltip eines Rezepts zeigt auch, wo es verkauft wird. "
            .. "Wie /rrvt recipes on und off.",
        OPTION_TRAVEL_KNOWN = "Reisezeit bei bekannten Rezepten",
        OPTION_TRAVEL_KNOWN_NOTE = "Die Reisezeit von MoveFast auch bei Rezepten, die dieser Charakter schon "
            .. "kennt. Wie /rrvt knowntime on und off.",
        OPTION_MATRIX = "Im Tooltip zeigen",
        OPTION_MAX = "Mit Umschalt: bis zu %d Händler pro Rezept",
    },
}
