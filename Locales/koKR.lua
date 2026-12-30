local _, ns = ...

ns.Locales.koKR = {
    strings = {
        HEADER = "제조법 상인",
        RECIPE = "%s (%d)",
        RECIPE_KNOWN = "%s (%d), 배움",
        KNOWN_BY = "배운 캐릭터: %s",
        CAN_LEARN = "배울 수 있는 캐릭터: %s",
        LEARNER_LOW = "%s (%d/%d)",
        PLACE = "%s %.1f, %.1f",
        PLACE_DISTANCE = "%s, %d m",
        UNKNOWN_PLACE = "위치 알 수 없음",
        SUMMONED = "아이템으로 소환",
        SUMMONED_HAVE = "소환: 가지고 있음",
        LIMITED = "%s (한정)",
        NO_VENDOR = "같은 진영의 상인 없음",
        SHIFT_HINT = "Shift를 누르면 더 표시합니다",
        MORE_RECIPES = "제조법 %d개 더",
        TRAVEL_TIME = "약 %d분",

        MAP_PIN = "지도 표시 위치",
        PIN_LINE = "  %s: %s %s",
        ROUTE_NO_ITEM = "먼저 재료에 마우스를 올리세요. 그 재료의 제조법 상인으로 안내합니다.",
        ROUTE_NO_RECIPE = "그 아이템에는 찾아갈 제조법 상인이 없습니다.",
        ROUTE_ALL_KNOWN = "이 캐릭터는 상인이 파는 그 아이템의 제조법을 이미 모두 배웠습니다.",
        BINDING_ROUTE = "마우스 아래 재료의 제조법 상인으로 경로 안내",

        VISIBILITY_ALWAYS = "항상",
        VISIBILITY_SHIFT = "Shift",
        VISIBILITY_OFF = "안 함",
        ROW_KNOWN_SELF = "이 캐릭터가 배운 제조법",
        ROW_KNOWN_ALT = "다른 캐릭터만 배운 제조법",
        ROW_KNOWN_BY = "배운 캐릭터",
        ROW_CAN_LEARN = "배울 수 있는 캐릭터",
        ROW_TRAVEL_TIME = "이동 시간 (SPF/MoveFast)",
        ROW_ALT_FACTION = "다른 캐릭터 진영의 상인",
        ROW_OTHER_FACTION = "다른 모든 진영의 상인",
        ROW_VENDOR_SOLD = "상인이 파는 재료",

        STATUS = "Shift로 제조법마다 상인 최대 %d명; 제조법 툴팁 %s; 배운 제조법의 이동 시간 %s.",
        COMMANDS = "명령어:",
        STATUS_ON = "켜짐",
        STATUS_OFF = "꺼짐",
        VISIBILITY_SET = "%s: %s.",
        MAX_SET = "Shift: 제조법마다 상인 최대 %d명.",
        RECIPES_ON = "제조법 아이템의 툴팁에도 상인을 표시합니다.",
        RECIPES_OFF = "재료에만 제조법 상인을 표시합니다.",
        TRAVEL_KNOWN_ON = "이미 배운 제조법에도 이동 시간을 표시합니다.",
        TRAVEL_KNOWN_OFF = "아직 배우지 않은 제조법에만 이동 시간을 표시합니다.",
        CHARACTER_LINE = "%s: %s; 배운 제조법 %d개.",
        FORGET_UNKNOWN = "%s(이)라는 캐릭터가 없습니다.",
        FORGET_SELF = "지금 접속한 캐릭터입니다. 바로 다시 저장됩니다.",
        FORGOTTEN = "%s 삭제함.",
        OPTIONS_AFTER_COMBAT = "전투 중: 전투가 끝나면 설정이 열립니다.",

        OPTION_ABOUT = "버전 %s, 제작자 %s, %s 라이선스.",
        OPTION_WEBSITE = "웹사이트 (Ctrl+C로 복사):",
        OPTION_DESCRIPTION = "재료의 툴팁에 그 재료를 쓰는 제조법과 각 제조법을 파는 가장 가까운 "
            .. "상인을 직선 거리와 함께 표시합니다. Shift를 누르면 더 표시합니다.\n\n"
            .. "어떤 캐릭터가 제조법을 배웠는지는 계정 전체에 저장됩니다. 각 캐릭터에서 전문 기술 창을 "
            .. "한 번 열어 채우세요.\n\n"
            .. "/rrvt route (또는 단축키)는 상인으로 안내합니다. SPF/MoveFast가 있으면 가장 빠른 상인까지 경로와 "
            .. "툴팁의 이동 시간을, 없으면 채팅에 지도 표시 링크를 보여 주며 AzerothGPS는 이를 경로 정류장으로 "
            .. "만듭니다. /rrvt 를 입력하면 명령어가 나옵니다.",
        OPTION_SETTINGS = "설정",
        OPTION_RECIPES = "제조법 툴팁에 상인 표시",
        OPTION_RECIPES_NOTE = "제조법 아이템의 툴팁에도 판매처를 표시합니다. /rrvt recipes on, off 와 같습니다.",
        OPTION_TRAVEL_KNOWN = "배운 제조법의 이동 시간",
        OPTION_TRAVEL_KNOWN_NOTE = "이 캐릭터가 이미 배운 제조법에도 SPF/MoveFast의 이동 시간을 표시합니다. "
            .. "/rrvt knowntime on, off 와 같습니다.",
        OPTION_MATRIX = "툴팁에 표시",
        OPTION_MAX = "Shift: 제조법마다 상인 최대 %d명",
        COMPARE_CHEAPER = "경매장이 %d%% 더 저렴",
        COMPARE_DEARER = "경매장이 %d%% 더 비쌈",
        COMPARE_SAME = "경매장과 같은 가격",
        COMPARE_AH = "경매장에서 구매",
        COMPARE_VENDOR = "상인에게서 구매",
        COMPARE_RESELL = "경매장에서 되팔기",
        COMPARE_CUT = "수수료 %d%% 제외",
        DEALS_STATUS = "경매장의 저렴한 제조법 %s: 상인 가격의 최대 %d%% + %d실버.",
        DEALS_ON = "저렴한 제조법은 경매장 목록에서 금색 줄로 표시되고, 제조법 툴팁은 경매장과 상인의 가격을 비교합니다.",
        DEALS_OFF = "경매장의 금색 줄과 제조법 툴팁의 가격 비교를 표시하지 않습니다.",
        OPTION_DEALS = "경매장의 저렴한 제조법",
        OPTION_DEALS_NOTE = "상인보다 경매장에서 더 저렴한 제조법은 경매장 목록에서 금색 줄로 표시되고, 툴팁은 두 가격을 "
            .. "비교합니다. 가격은 ItemDB 또는 Auctionator에서 가져옵니다. "
            .. "/rrvt deals on 및 off와 같습니다.",
        OPTION_DEAL_PERCENT = "상인 가격의 최대 %d%%이면 저렴",
        OPTION_DEAL_SILVER = "추가 %d실버",
    },
}
