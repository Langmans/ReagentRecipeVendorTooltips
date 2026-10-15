local _, ns = ...

ns.Locales.esES = {
    strings = {
        HEADER = "Vendedores de recetas",
        RECIPE = "%s (%d)",
        RECIPE_KNOWN = "%s (%d), conocida",
        KNOWN_BY = "La conoce: %s",
        CAN_LEARN = "Puede aprenderla: %s",
        LEARNER_LOW = "%s (%d/%d)",
        PLACE = "%s %.1f, %.1f",
        PLACE_DISTANCE = "%s, %d m",
        UNKNOWN_PLACE = "ubicación desconocida",
        SUMMONED = "invocado con un objeto",
        SUMMONED_HAVE = "invocado: tienes uno",
        LIMITED = "%s (limitado)",
        NO_VENDOR = "ningún vendedor de tu facción",
        SHIFT_HINT = "Mantén Mayús para ver más",
        MORE_RECIPES = "%d recetas más",
        TRAVEL_TIME = "~%d min",

        MAP_PIN = "Marcador del mapa",
        PIN_LINE = "  %s: %s %s",
        ROUTE_NO_ITEM = "Pasa primero el ratón por un componente; se irá a sus vendedores de recetas.",
        ROUTE_NO_RECIPE = "Ese objeto no tiene vendedor de recetas al que ir.",
        ROUTE_ALL_KNOWN = "Este personaje ya conoce todas las recetas de ese objeto que venden los vendedores.",
        ROUTE_FAILED = "MoveFast no encontró ruta (%s); aquí tienes los marcadores del mapa.",
        BINDING_ROUTE = "Ruta a un vendedor de recetas del componente bajo el ratón",

        VISIBILITY_ALWAYS = "Siempre",
        VISIBILITY_SHIFT = "Con Mayús",
        VISIBILITY_OFF = "Nunca",
        ROW_KNOWN_SELF = "Recetas que conoce este personaje",
        ROW_KNOWN_ALT = "Recetas que solo conoce otro personaje",
        ROW_KNOWN_BY = "Quién la conoce",
        ROW_CAN_LEARN = "Quién podría aprenderla",
        ROW_TRAVEL_TIME = "Tiempo de viaje (MoveFast)",
        ROW_ALT_FACTION = "Vendedores de la facción de tus otros personajes",
        ROW_OTHER_FACTION = "Vendedores de cualquier otra facción",

        STATUS = "Con Mayús hasta %d vendedores por receta; en recetas %s; "
            .. "tiempo de viaje en recetas conocidas %s.",
        COMMANDS = "Comandos:",
        STATUS_ON = "activado",
        STATUS_OFF = "desactivado",
        VISIBILITY_SET = "%s: %s.",
        MAX_SET = "Con Mayús: hasta %d vendedores por receta.",
        RECIPES_ON = "La descripción de una receta también muestra sus vendedores.",
        RECIPES_OFF = "Solo los componentes muestran vendedores de recetas.",
        TRAVEL_KNOWN_ON = "Las recetas que ya conoces también muestran su tiempo de viaje.",
        TRAVEL_KNOWN_OFF = "Solo las recetas que aún no conoces muestran un tiempo de viaje.",
        CHARACTER_LINE = "%s: %s; %d recetas conocidas.",
        FORGET_UNKNOWN = "Ningún personaje llamado %s.",
        FORGET_SELF = "Es el personaje con el que juegas; se guardaría de nuevo enseguida.",
        FORGOTTEN = "%s olvidado.",
        OPTIONS_AFTER_COMBAT = "En combate: las opciones se abrirán cuando termine el combate.",

        OPTION_ABOUT = "Versión %s de %s, licencia %s.",
        OPTION_WEBSITE = "Sitio web (Ctrl+C para copiar):",
        OPTION_DESCRIPTION = "La descripción de un componente muestra las recetas que lo usan y el "
            .. "vendedor más cercano de cada receta, con la distancia en línea recta. Mantén Mayús para "
            .. "ver más.\n\nQué personajes conocen una receta se guarda para toda la cuenta; abre una vez "
            .. "la ventana de profesión en cada personaje para rellenarlo.\n\n"
            .. "/rrvt route (o su atajo) lleva a un vendedor: con MoveFast, una ruta al más rápido y su "
            .. "tiempo de viaje en la descripción; sin él, marcadores del mapa en el chat, que AzerothGPS "
            .. "convierte en una parada de ruta. Escribe /rrvt para ver los comandos.",
        OPTION_SETTINGS = "Ajustes",
        OPTION_RECIPES = "Vendedores en las recetas",
        OPTION_RECIPES_NOTE = "La descripción de una receta también muestra dónde se vende. "
            .. "Igual que /rrvt recipes on y off.",
        OPTION_TRAVEL_KNOWN = "Tiempo de viaje en recetas conocidas",
        OPTION_TRAVEL_KNOWN_NOTE = "El tiempo de viaje de MoveFast también en recetas que este personaje ya "
            .. "conoce. Igual que /rrvt knowntime on y off.",
        OPTION_MATRIX = "Mostrar en la descripción",
        OPTION_MAX = "Con Mayús: hasta %d vendedores por receta",
    },
}

ns.Locales.esMX = ns.Locales.esES
