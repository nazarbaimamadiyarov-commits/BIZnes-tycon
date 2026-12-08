extends Node
# O'yin holati: pul, daraja, bizneslar, daromad, saqlash/yuklash, oflayn daromad.

signal money_changed
signal state_changed
signal toast(message: String)

const SAVE_PATH := "user://savegame.json"
const START_MONEY := 1000.0
const OFFLINE_CAP_SECONDS := 8.0 * 3600.0   # oflayn daromad ko'pi bilan 8 soat
const OFFLINE_EFFICIENCY := 0.5             # oflayn paytda daromadning 50% i
const TICK := 0.25
const AUTOSAVE_SECONDS := 10.0

var money: float = START_MONEY
var level: int = 1
var xp: float = 0.0
var owned: Dictionary = {}          # biznes id -> daraja (1..10)
var pending_offline: float = 0.0    # o'yin ochilganda topilgan oflayn pul

var _tick_acc: float = 0.0
var _save_acc: float = 0.0
var _paused_at: float = 0.0


func _ready() -> void:
    load_game()
    Lang.language_changed.connect(save_game)


func _process(delta: float) -> void:
    _tick_acc += delta
    if _tick_acc >= TICK:
        var earned := income_per_second() * _tick_acc
        _tick_acc = 0.0
        if earned > 0.0:
            add_money(earned)
    _save_acc += delta
    if _save_acc >= AUTOSAVE_SECONDS:
        _save_acc = 0.0
        save_game()


func _notification(what: int) -> void:
    match what:
        NOTIFICATION_APPLICATION_PAUSED:
            _paused_at = Time.get_unix_time_from_system()
            save_game()
        NOTIFICATION_APPLICATION_RESUMED:
            if _paused_at > 0.0:
                var elapsed := Time.get_unix_time_from_system() - _paused_at
                _paused_at = 0.0
                var gain := _offline_gain(elapsed)
                if gain >= 1.0:
                    add_money(gain)
                    toast.emit(Lang.t("offline") % Lang.format_money(gain))
        NOTIFICATION_WM_CLOSE_REQUEST:
            save_game()


func _offline_gain(elapsed_seconds: float) -> float:
    var secs := clampf(elapsed_seconds, 0.0, OFFLINE_CAP_SECONDS)
    return income_per_second() * secs * OFFLINE_EFFICIENCY


func get_level(id: String) -> int:
    return int(owned.get(id, 0))


func income_per_second() -> float:
    var total := 0.0
    for id in owned:
        total += Biz.income(str(id), int(owned[id]))
    return total


func xp_needed() -> float:
    return 100.0 * pow(float(level), 1.5)


func add_money(amount: float) -> void:
    money += amount
    money_changed.emit()


func add_xp(amount: float) -> void:
    xp += amount
    var leveled := false
    while xp >= xp_needed():
        xp -= xp_needed()
        level += 1
        leveled = true
        toast.emit(Lang.t("level_up") % level)
    if leveled:
        state_changed.emit()


func buy(id: String) -> bool:
    var d := Biz.get_def(id)
    if d.is_empty() or owned.has(id):
        return false
    if level < int(d["req"]):
        return false
    var cost := float(d["cost"])
    if money < cost:
        toast.emit(Lang.t("not_enough"))
        return false
    money -= cost
    owned[id] = 1
    toast.emit(Lang.t("bought") % Lang.t("biz_" + id))
    add_xp(Biz.buy_xp(id))
    money_changed.emit()
    state_changed.emit()
    save_game()
    return true


func upgrade(id: String) -> bool:
    var lvl := get_level(id)
    if lvl <= 0 or lvl >= Biz.MAX_LEVEL:
        return false
    var cost := Biz.upgrade_cost(id, lvl)
    if money < cost:
        toast.emit(Lang.t("not_enough"))
        return false
    money -= cost
    owned[id] = lvl + 1
    toast.emit(Lang.t("upgraded") % Lang.t("biz_" + id))
    add_xp(Biz.upgrade_xp(id))
    money_changed.emit()
    state_changed.emit()
    save_game()
    return true


func save_game() -> void:
    var data := {
        "version": 1,
        "money": money,
        "level": level,
        "xp": xp,
        "owned": owned,
        "language": Lang.current,
        "time": Time.get_unix_time_from_system(),
    }
    var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if f == null:
        push_warning("Saqlab bo'lmadi: %s" % error_string(FileAccess.get_open_error()))
        return
    f.store_string(JSON.stringify(data))
    f.close()


func load_game() -> void:
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if f == null:
        return
    var parsed = JSON.parse_string(f.get_as_text())
    f.close()
    if typeof(parsed) != TYPE_DICTIONARY:
        return
    var data: Dictionary = parsed
    money = float(data.get("money", START_MONEY))
    level = maxi(1, int(data.get("level", 1)))
    xp = float(data.get("xp", 0.0))
    owned = {}
    var o = data.get("owned", {})
    if typeof(o) == TYPE_DICTIONARY:
        for k in o:
            if Biz.index_of(str(k)) >= 0:
                owned[str(k)] = clampi(int(o[k]), 1, Biz.MAX_LEVEL)
    var lang_code := str(data.get("language", "uz"))
    if Lang.TEXTS.has(lang_code):
        Lang.current = lang_code
    var last := float(data.get("time", 0.0))
    if last > 0.0:
        var gain := _offline_gain(Time.get_unix_time_from_system() - last)
        if gain >= 1.0:
            money += gain
            pending_offline = gain


func reset_game() -> void:
    money = START_MONEY
    level = 1
    xp = 0.0
    owned = {}
    pending_offline = 0.0
    save_game()
    money_changed.emit()
    state_changed.emit()
