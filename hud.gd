extends CanvasLayer
# Interfeys: yuqorida pul/daraja/tajriba, pastda 5 ta tugma, o'rtada panel.

const NAV_ITEMS := ["business", "map", "shop", "workers", "settings"]
const LANG_NAMES := {"uz": "O'zbekcha", "ru": "Русский", "en": "English"}

var city = null   # main.gd tomonidan beriladi

var _root: VBoxContainer
var _money_label: Label
var _income_label: Label
var _level_label: Label
var _xp_bar: ProgressBar
var _panel: PanelContainer
var _title_label: Label
var _body: VBoxContainer
var _toast_label: Label
var _toast_tween: Tween
var _cards: Array = []
var _tab: String = ""
var _nav: Dictionary = {}
var _reset_btn: Button = null
var _reset_armed: bool = false


func _ready() -> void:
    layer = 10
    _build_ui()
    Game.money_changed.connect(_on_money_changed)
    Game.state_changed.connect(_on_state_changed)
    Game.toast.connect(_show_toast)
    Lang.language_changed.connect(_on_language_changed)
    _update_top()
    _update_nav_text()
    if Game.owned.is_empty():
        _open_tab("business")
        _show_toast(Lang.t("hint_first"))
    else:
        _close_panel()
    if Game.pending_offline > 0.0:
        _show_toast(Lang.t("offline") % Lang.format_money(Game.pending_offline))
        Game.pending_offline = 0.0


# ---------- Uslublar ----------

func _flat(color: Color, radius: int = 18, margin: float = 12.0) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = color
    s.set_corner_radius_all(radius)
    s.set_content_margin_all(margin)
    return s


func _style_button(b: Button, color: Color, font_size: int = 26) -> void:
    b.add_theme_stylebox_override("normal", _flat(color, 16, 10))
    b.add_theme_stylebox_override("hover", _flat(color.lightened(0.1), 16, 10))
    b.add_theme_stylebox_override("pressed", _flat(color.darkened(0.25), 16, 10))
    b.add_theme_stylebox_override("disabled", _flat(Color(0.3, 0.32, 0.38), 16, 10))
    b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    b.add_theme_font_size_override("font_size", font_size)
    b.add_theme_color_override("font_disabled_color", Color(0.7, 0.72, 0.78))


func _make_label(text: String, size: int, color: Color = Color.WHITE) -> Label:
    var l := Label.new()
    l.text = text
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", color)
    return l


# ---------- Interfeysni qurish ----------

func _build_ui() -> void:
    _root = VBoxContainer.new()
    _root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.add_theme_constant_override("separation", 0)
    add_child(_root)
    _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    # Yuqori panel
    var top := PanelContainer.new()
    top.add_theme_stylebox_override("panel", _flat(Color(0.08, 0.1, 0.16, 0.92), 0, 14))
    _root.add_child(top)
    var tv := VBoxContainer.new()
    tv.add_theme_constant_override("separation", 4)
    top.add_child(tv)
    var row := HBoxContainer.new()
    tv.add_child(row)
    _money_label = _make_label("", 54, Color(1.0, 0.85, 0.3))
    _money_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(_money_label)
    _level_label = _make_label("", 32, Color(0.6, 0.85, 1.0))
    row.add_child(_level_label)
    _income_label = _make_label("", 26, Color(0.5, 0.95, 0.55))
    tv.add_child(_income_label)
    _xp_bar = ProgressBar.new()
    _xp_bar.show_percentage = false
    _xp_bar.custom_minimum_size = Vector2(0, 20)
    _xp_bar.add_theme_stylebox_override("background", _flat(Color(0.2, 0.22, 0.3), 10, 0))
    _xp_bar.add_theme_stylebox_override("fill", _flat(Color(0.3, 0.75, 1.0), 10, 0))
    tv.add_child(_xp_bar)

    # O'rta qism (panel shu yerda ochiladi)
    var mid := Control.new()
    mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
    mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _root.add_child(mid)
    _panel = PanelContainer.new()
    _panel.add_theme_stylebox_override("panel", _flat(Color(0.1, 0.12, 0.2, 0.96), 24, 16))
    mid.add_child(_panel)
    _panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
    var pv := VBoxContainer.new()
    pv.add_theme_constant_override("separation", 10)
    _panel.add_child(pv)
    _title_label = _make_label("", 40)
    pv.add_child(_title_label)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    pv.add_child(scroll)
    _body = VBoxContainer.new()
    _body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _body.add_theme_constant_override("separation", 12)
    scroll.add_child(_body)

    # Pastki tugmalar
    var bottom := PanelContainer.new()
    bottom.add_theme_stylebox_override("panel", _flat(Color(0.08, 0.1, 0.16, 0.95), 0, 8))
    _root.add_child(bottom)
    var nrow := HBoxContainer.new()
    nrow.add_theme_constant_override("separation", 8)
    bottom.add_child(nrow)
    for key in NAV_ITEMS:
        var b := Button.new()
        b.custom_minimum_size = Vector2(0, 118)
        b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _style_button(b, Color(0.2, 0.45, 0.85), 21)
        b.pressed.connect(_on_nav.bind(key))
        nrow.add_child(b)
        _nav[key] = b

    # Xabar (toast)
    _toast_label = Label.new()
    add_child(_toast_label)
    _toast_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
    _toast_label.offset_top = 210.0
    _toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _toast_label.add_theme_font_size_override("font_size", 34)
    _toast_label.add_theme_color_override("font_color", Color.WHITE)
    _toast_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
    _toast_label.add_theme_constant_override("outline_size", 10)
    _toast_label.modulate.a = 0.0


func _show_toast(msg: String) -> void:
    if _toast_label.modulate.a > 0.05:
        _toast_label.text += "\n" + msg
    else:
        _toast_label.text = msg
    _toast_label.modulate.a = 1.0
    if _toast_tween != null:
        _toast_tween.kill()
    _toast_tween = create_tween()
    _toast_tween.tween_interval(1.8)
    _toast_tween.tween_property(_toast_label, "modulate:a", 0.0, 0.6)


# ---------- Yangilanishlar ----------

func _update_top() -> void:
    _money_label.text = Lang.format_money(Game.money)
    _income_label.text = "+%s/s" % Lang.format_rate(Game.income_per_second())
    _level_label.text = "%s %d" % [Lang.t("level"), Game.level]
    _xp_bar.max_value = Game.xp_needed()
    _xp_bar.value = Game.xp


func _update_nav_text() -> void:
    for key in NAV_ITEMS:
        var b: Button = _nav[key]
        b.text = Lang.t("tab_" + key)


func _on_money_changed() -> void:
    _update_top()
    if _tab == "business":
        _refresh_cards()


func _on_state_changed() -> void:
    _update_top()
    if _tab == "business":
        _refresh_cards()


func _on_language_changed() -> void:
    _update_nav_text()
    _update_top()
    if _tab != "":
        _rebuild_tab()


# ---------- Panel va tablar ----------

func _set_city_input(on: bool) -> void:
    if city != null:
        city.input_enabled = on


func _open_tab(tab: String) -> void:
    _tab = tab
    _panel.visible = true
    _set_city_input(false)
    _rebuild_tab()


func _close_panel() -> void:
    _tab = ""
    _panel.visible = false
    _set_city_input(true)


func _on_nav(key: String) -> void:
    if key == "map":
        _close_panel()
    elif _panel.visible and _tab == key:
        _close_panel()
    else:
        _open_tab(key)


func _rebuild_tab() -> void:
    for c in _body.get_children():
        _body.remove_child(c)
        c.queue_free()
    _cards.clear()
    _reset_btn = null
    _reset_armed = false
    _title_label.text = Lang.t("tab_" + _tab)
    match _tab:
        "business":
            _build_business_tab()
        "shop":
            _build_info_tab("shop_desc")
        "workers":
            _build_info_tab("workers_desc")
        "settings":
            _build_settings_tab()


func _build_business_tab() -> void:
    for d in Biz.list:
        var id: String = d["id"]
        var card := PanelContainer.new()
        card.add_theme_stylebox_override("panel", _flat(Color(0.18, 0.2, 0.28), 18, 14))
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 12)
        card.add_child(row)
        var swatch := ColorRect.new()
        swatch.color = d["color"]
        swatch.custom_minimum_size = Vector2(16, 0)
        row.add_child(swatch)
        var info := _make_label("", 24)
        info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        info.custom_minimum_size = Vector2(200, 0)
        info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        row.add_child(info)
        var btn := Button.new()
        btn.custom_minimum_size = Vector2(210, 92)
        _style_button(btn, Color(0.2, 0.65, 0.35), 24)
        btn.pressed.connect(_on_card_pressed.bind(id))
        row.add_child(btn)
        _body.add_child(card)
        _cards.append({"id": id, "info": info, "btn": btn})
    _refresh_cards()


func _refresh_cards() -> void:
    for c in _cards:
        var id: String = c["id"]
        var d: Dictionary = Biz.get_def(id)
        var lvl: int = Game.get_level(id)
        var info: Label = c["info"]
        var btn: Button = c["btn"]
        var nm := Lang.t("biz_" + id)
        if lvl == 0:
            info.text = "%s\n%s %s/s" % [nm, Lang.t("income"), Lang.format_rate(Biz.income(id, 1))]
            if Game.level < int(d["req"]):
                btn.text = Lang.t("locked") % int(d["req"])
                btn.disabled = true
            else:
                btn.text = "%s\n%s" % [Lang.t("buy"), Lang.format_money(float(d["cost"]))]
                btn.disabled = Game.money < float(d["cost"])
        elif lvl >= Biz.MAX_LEVEL:
            info.text = "%s  Lv.%d\n%s %s/s" % [nm, lvl, Lang.t("income"), Lang.format_rate(Biz.income(id, lvl))]
            btn.text = Lang.t("max")
            btn.disabled = true
        else:
            var uc := Biz.upgrade_cost(id, lvl)
            info.text = "%s  Lv.%d\n%s %s/s" % [nm, lvl, Lang.t("income"), Lang.format_rate(Biz.income(id, lvl))]
            btn.text = "%s\n%s" % [Lang.t("upgrade"), Lang.format_money(uc)]
            btn.disabled = Game.money < uc


func _on_card_pressed(id: String) -> void:
    if Game.get_level(id) == 0:
        Game.buy(id)
    else:
        Game.upgrade(id)


func _build_info_tab(desc_key: String) -> void:
    _body.add_child(_make_label(Lang.t("coming_soon"), 34, Color(1.0, 0.85, 0.3)))
    var l := _make_label(Lang.t(desc_key), 28)
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _body.add_child(l)


func _build_settings_tab() -> void:
    _body.add_child(_make_label(Lang.t("language"), 30))
    for code in ["uz", "ru", "en"]:
        var b := Button.new()
        b.text = LANG_NAMES[code]
        b.custom_minimum_size = Vector2(0, 90)
        var active := Lang.current == code
        _style_button(b, Color(0.2, 0.65, 0.35) if active else Color(0.3, 0.34, 0.45), 30)
        b.pressed.connect(Lang.set_language.bind(code))
        _body.add_child(b)
    _reset_btn = Button.new()
    _reset_btn.text = Lang.t("reset")
    _reset_btn.custom_minimum_size = Vector2(0, 90)
    _style_button(_reset_btn, Color(0.75, 0.2, 0.2), 26)
    _reset_btn.pressed.connect(_on_reset_pressed)
    _body.add_child(_reset_btn)
    _body.add_child(_make_label(Lang.t("version"), 22, Color(0.6, 0.62, 0.7)))


func _on_reset_pressed() -> void:
    if not _reset_armed:
        _reset_armed = true
        _reset_btn.text = Lang.t("reset_confirm")
        get_tree().create_timer(4.0).timeout.connect(_disarm_reset)
    else:
        _reset_armed = false
        Game.reset_game()
        _rebuild_tab()


func _disarm_reset() -> void:
    if _reset_armed and is_instance_valid(_reset_btn):
        _reset_armed = false
        _reset_btn.text = Lang.t("reset")
