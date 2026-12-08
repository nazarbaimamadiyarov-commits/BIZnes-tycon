extends Node
# Tillar: O'zbekcha (uz), Ruscha (ru), Inglizcha (en).

signal language_changed

var current: String = "uz"

const TEXTS := {
    "uz": {
        "tab_business": "Biznes", "tab_map": "Xarita", "tab_shop": "Do'kon",
        "tab_workers": "Ishchilar", "tab_settings": "Sozlamalar",
        "level": "Daraja", "income": "Daromad", "buy": "Sotib olish",
        "upgrade": "Yangilash", "max": "MAKS", "locked": "Daraja %d",
        "bought": "%s ochildi!", "upgraded": "%s yangilandi!",
        "not_enough": "Pul yetarli emas", "level_up": "Yangi daraja: %d!",
        "offline": "Siz yo'qligingizda topildi: +%s",
        "coming_soon": "Tez orada",
        "shop_desc": "Do'kon (reklama ko'rib bonus olish, premium versiya) keyingi bosqichda qo'shiladi.",
        "workers_desc": "Ishchilar va menejerlar keyingi bosqichda qo'shiladi.",
        "language": "Til", "reset": "O'yinni boshidan boshlash",
        "reset_confirm": "Ishonchingiz komilmi? Yana bosing",
        "version": "Versiya 0.1 (MVP)",
        "hint_first": "Boshlash uchun birinchi do'koningizni oching!",
        "biz_grocery": "Oziq-ovqat do'koni", "biz_cafe": "Kafe",
        "biz_clothes": "Kiyim do'koni", "biz_restaurant": "Restoran",
        "biz_supermarket": "Supermarket", "biz_carsalon": "Avtomobil saloni",
        "biz_hotel": "Mehmonxona", "biz_factory": "Zavod",
        "biz_bank": "Bank", "biz_mall": "Savdo markazi",
    },
    "ru": {
        "tab_business": "Бизнес", "tab_map": "Карта", "tab_shop": "Магазин",
        "tab_workers": "Персонал", "tab_settings": "Настройки",
        "level": "Уровень", "income": "Доход", "buy": "Купить",
        "upgrade": "Улучшить", "max": "МАКС", "locked": "Ур. %d",
        "bought": "%s открыт!", "upgraded": "%s улучшен!",
        "not_enough": "Недостаточно денег", "level_up": "Новый уровень: %d!",
        "offline": "Пока вас не было: +%s",
        "coming_soon": "Скоро",
        "shop_desc": "Магазин (бонусы за рекламу, премиум-версия) появится на следующем этапе.",
        "workers_desc": "Работники и менеджеры появятся на следующем этапе.",
        "language": "Язык", "reset": "Начать игру заново",
        "reset_confirm": "Уверены? Нажмите ещё раз",
        "version": "Версия 0.1 (MVP)",
        "hint_first": "Откройте свой первый магазин!",
        "biz_grocery": "Продуктовый магазин", "biz_cafe": "Кафе",
        "biz_clothes": "Магазин одежды", "biz_restaurant": "Ресторан",
        "biz_supermarket": "Супермаркет", "biz_carsalon": "Автосалон",
        "biz_hotel": "Отель", "biz_factory": "Завод",
        "biz_bank": "Банк", "biz_mall": "Торговый центр",
    },
    "en": {
        "tab_business": "Business", "tab_map": "Map", "tab_shop": "Shop",
        "tab_workers": "Workers", "tab_settings": "Settings",
        "level": "Level", "income": "Income", "buy": "Buy",
        "upgrade": "Upgrade", "max": "MAX", "locked": "Level %d",
        "bought": "%s opened!", "upgraded": "%s upgraded!",
        "not_enough": "Not enough money", "level_up": "New level: %d!",
        "offline": "While you were away: +%s",
        "coming_soon": "Coming soon",
        "shop_desc": "The shop (ad rewards, premium version) will be added in the next stage.",
        "workers_desc": "Workers and managers will be added in the next stage.",
        "language": "Language", "reset": "Restart the game",
        "reset_confirm": "Are you sure? Tap again",
        "version": "Version 0.1 (MVP)",
        "hint_first": "Open your first shop to get started!",
        "biz_grocery": "Grocery Store", "biz_cafe": "Cafe",
        "biz_clothes": "Clothing Store", "biz_restaurant": "Restaurant",
        "biz_supermarket": "Supermarket", "biz_carsalon": "Car Dealership",
        "biz_hotel": "Hotel", "biz_factory": "Factory",
        "biz_bank": "Bank", "biz_mall": "Shopping Mall",
    },
}


func t(key: String) -> String:
    var d: Dictionary = TEXTS.get(current, TEXTS["en"])
    if d.has(key):
        return str(d[key])
    var en: Dictionary = TEXTS["en"]
    return str(en.get(key, key))


func set_language(code: String) -> void:
    if TEXTS.has(code) and code != current:
        current = code
        language_changed.emit()


func _group(n: int) -> String:
    var s := str(n)
    var out := ""
    var count := 0
    for i in range(s.length() - 1, -1, -1):
        out = s[i] + out
        count += 1
        if count % 3 == 0 and i > 0:
            out = " " + out
    return out


func format_money(v: float) -> String:
    var neg := v < 0.0
    var x := absf(v)
    var text := ""
    if x < 1000000.0:
        text = "$" + _group(int(x))
    else:
        var suffixes := ["", "K", "M", "B", "T", "Qa", "Qi"]
        var i := 0
        while x >= 1000.0 and i < suffixes.size() - 1:
            x /= 1000.0
            i += 1
        text = "$%.2f%s" % [x, suffixes[i]]
    return "-" + text if neg else text


func format_rate(v: float) -> String:
    if v < 100.0:
        return "$%.1f" % v
    return format_money(v)
