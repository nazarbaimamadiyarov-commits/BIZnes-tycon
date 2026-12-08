extends Node
# Barcha bizneslar ma'lumoti va hisob-kitob formulalari.
# Yangi biznes qo'shish uchun ro'yxatga yangi qator qo'shing (+ lang.gd da nom va city.gd da joy).

const MAX_LEVEL := 10

var list: Array = [
    {"id": "grocery", "cost": 500.0, "income": 5.0, "req": 1, "color": Color(0.96, 0.62, 0.2), "height": 2.4},
    {"id": "cafe", "cost": 3000.0, "income": 20.0, "req": 2, "color": Color(0.85, 0.45, 0.35), "height": 2.6},
    {"id": "clothes", "cost": 10000.0, "income": 50.0, "req": 3, "color": Color(0.8, 0.4, 0.8), "height": 3.0},
    {"id": "restaurant", "cost": 30000.0, "income": 110.0, "req": 4, "color": Color(0.9, 0.25, 0.25), "height": 3.2},
    {"id": "supermarket", "cost": 80000.0, "income": 240.0, "req": 5, "color": Color(0.25, 0.7, 0.4), "height": 3.6},
    {"id": "carsalon", "cost": 250000.0, "income": 600.0, "req": 6, "color": Color(0.3, 0.6, 0.95), "height": 3.4},
    {"id": "hotel", "cost": 800000.0, "income": 1500.0, "req": 7, "color": Color(0.95, 0.8, 0.3), "height": 6.5},
    {"id": "factory", "cost": 2500000.0, "income": 3800.0, "req": 8, "color": Color(0.55, 0.58, 0.65), "height": 4.2},
    {"id": "bank", "cost": 10000000.0, "income": 12000.0, "req": 9, "color": Color(0.2, 0.5, 0.55), "height": 5.5},
    {"id": "mall", "cost": 40000000.0, "income": 40000.0, "req": 10, "color": Color(0.95, 0.5, 0.7), "height": 5.0},
]


func index_of(id: String) -> int:
    for i in range(list.size()):
        if list[i]["id"] == id:
            return i
    return -1


func get_def(id: String) -> Dictionary:
    var i := index_of(id)
    if i < 0:
        return {}
    return list[i]


# Biznesning soniyasiga daromadi (daraja bo'yicha).
func income(id: String, lvl: int) -> float:
    var d := get_def(id)
    if d.is_empty() or lvl <= 0:
        return 0.0
    return float(d["income"]) * float(lvl) * pow(1.12, float(lvl - 1))


# lvl darajadan lvl+1 ga o'tish narxi.
func upgrade_cost(id: String, lvl: int) -> float:
    var d := get_def(id)
    if d.is_empty():
        return 0.0
    return float(d["cost"]) * 0.6 * pow(1.9, float(lvl - 1))


func buy_xp(id: String) -> float:
    return 100.0 * pow(float(index_of(id) + 1), 1.5)


func upgrade_xp(id: String) -> float:
    return 25.0 * float(index_of(id) + 1)
