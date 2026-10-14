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
        LIMITED = "%s (한정)",
        NO_VENDOR = "같은 진영의 상인 없음",
        SHIFT_HINT = "Shift를 누르면 더 표시합니다",
        MORE_RECIPES = "제조법 %d개 더",

        VISIBILITY_ALWAYS = "항상",
        VISIBILITY_SHIFT = "Shift",
        VISIBILITY_OFF = "안 함",
        ROW_KNOWN_SELF = "이 캐릭터가 배운 제조법",
        ROW_KNOWN_ALT = "다른 캐릭터만 배운 제조법",
        ROW_KNOWN_BY = "배운 캐릭터",
        ROW_CAN_LEARN = "배울 수 있는 캐릭터",
        ROW_ALT_FACTION = "다른 캐릭터 진영의 상인",
        ROW_OTHER_FACTION = "다른 모든 진영의 상인",

        STATUS = "%s. Shift로 제조법마다 상인 최대 %d명; 제조법 툴팁 %s. 명령어: %s",
        STATUS_ON = "켜짐",
        STATUS_OFF = "꺼짐",
        VISIBILITY_SET = "%s: %s.",
        MAX_SET = "Shift: 제조법마다 상인 최대 %d명.",
        RECIPES_ON = "제조법 아이템의 툴팁에도 상인을 표시합니다.",
        RECIPES_OFF = "재료에만 제조법 상인을 표시합니다.",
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
            .. "한 번 열어 채우세요. /rrvt 를 입력하면 명령어가 나옵니다.",
        OPTION_SETTINGS = "설정",
        OPTION_RECIPES = "제조법 툴팁에 상인 표시",
        OPTION_RECIPES_NOTE = "제조법 아이템의 툴팁에도 판매처를 표시합니다. /rrvt recipes on, off 와 같습니다.",
        OPTION_MATRIX = "툴팁에 표시",
        OPTION_MAX = "Shift: 제조법마다 상인 최대 %d명",
    },
}
