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
        BINDING_ROUTE = "Ruta a un vendedor de recetas del componente bajo el ratón",

        VISIBILITY_ALWAYS = "Siempre",
        VISIBILITY_SHIFT = "Con Mayús",
        VISIBILITY_OFF = "Nunca",
        ROW_KNOWN_SELF = "Recetas que conoce este personaje",
        ROW_KNOWN_ALT = "Recetas que solo conoce otro personaje",
        ROW_KNOWN_BY = "Quién la conoce",
        ROW_CAN_LEARN = "Quién podría aprenderla",
        ROW_TRAVEL_TIME = "Tiempo de viaje (SPF/MoveFast)",
        ROW_ALT_FACTION = "Vendedores de la facción de tus otros personajes",
        ROW_OTHER_FACTION = "Vendedores de cualquier otra facción",
        ROW_VENDOR_SOLD = "Componentes que venden los vendedores",
        ROW_CRAFT_COST = "Coste de fabricación y beneficio",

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
            .. "/recipe route (o su atajo) lleva a un vendedor: con SPF/MoveFast, una ruta al más rápido y su "
            .. "tiempo de viaje en la descripción; sin ellos, marcadores del mapa en el chat, que AzerothGPS "
            .. "convierte en una parada de ruta. Escribe /recipe para ver los comandos.",
        OPTION_SETTINGS = "Ajustes",
        OPTION_RECIPES = "Vendedores en las recetas",
        OPTION_RECIPES_NOTE = "La descripción de una receta también muestra dónde se vende. "
            .. "Igual que /recipe recipes on y off.",
        OPTION_TRAVEL_KNOWN = "Tiempo de viaje en recetas conocidas",
        OPTION_TRAVEL_KNOWN_NOTE = "El tiempo de viaje de SPF/MoveFast también en recetas que este personaje ya "
            .. "conoce. Igual que /recipe knowntime on y off.",
        OPTION_MATRIX = "Mostrar en la descripción",
        OPTION_MAX = "Con Mayús: hasta %d vendedores por receta",
        COMPARE_CHEAPER = "%d%% más barata en la subasta",
        COMPARE_DEARER = "%d%% más cara en la subasta",
        COMPARE_SAME = "El mismo precio en la subasta",
        COMPARE_AH = "Comprar en la subasta",
        COMPARE_VENDOR = "Comprar al vendedor",
        COMPARE_RESELL = "Revender en la subasta",
        COMPARE_CUT = "tras la comisión del %d%%",
        CRAFT_COST = "Componentes para fabricarlo",
        CRAFT_COST_COUNT = "Componentes para fabricar %d",
        CRAFT_REAGENT = "  %d x %s",
        CRAFT_LOADING = "...",
        CRAFT_NO_PRICE = "sin precio",
        CRAFT_MISSING = "  sin precio para %d de ellos",
        CRAFT_SELL = "Venderlo en la casa de subastas",
        CRAFT_SELL_COUNT = "Vender %d en la casa de subastas",
        CRAFT_PROFIT = "Beneficio tras el %d%% de comisión",
        CRAFT_LOSS = "Pérdida tras el %d%% de comisión",
        FILTER_TITLE = "Recetas",
        FILTER_CHEAP = "Más barata que en el vendedor",
        FILTER_RESELL = "Vale la pena revenderla",
        FILTER_UNKNOWN = "Aún no conocida",
        FILTER_LEARN = "Uno de mis personajes puede aprenderla",
        FILTER_DROP = "Botín y otras sin vendedor",
        SOURCE_HEADER = "De dónde sale",
        SOURCE_QUEST = "Misión: %s",
        SOURCE_WORLD = "%d criaturas distintas",
        SOURCE_SHARED = "Botín común de los jefes",
        SOURCE_TRASH = "Botín de otros enemigos",
        SOURCE_WORLD_DROP = "Botín de mundo, las mejores probabilidades:",
        DEALS_STATUS = "Recetas baratas en la casa de subastas %s: hasta el %d%% del precio del vendedor + %d de plata.",
        DEALS_ON = "Las recetas baratas tienen una línea dorada en la subasta; la descripción de una receta "
            .. "compara la subasta con su vendedor.",
        DEALS_OFF = "Sin líneas doradas en la subasta ni comparación de precios en la descripción de una receta.",
        OPTION_DEALS = "Recetas baratas en la casa de subastas",
        OPTION_DEALS_NOTE = "Una receta más barata en la casa de subastas que en su vendedor tiene una línea dorada "
            .. "en la lista de la subasta; su descripción compara ambos precios. Vienen de ItemDB o "
            .. "Auctionator. Igual que /recipe deals on y off.",
        OPTION_DEAL_PERCENT = "Barata hasta el %d%% del precio del vendedor",
        OPTION_DEAL_SILVER = "más %d de plata",
    },
}

ns.Locales.esMX = ns.Locales.esES
