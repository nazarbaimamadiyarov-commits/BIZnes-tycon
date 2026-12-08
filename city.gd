extends Node3D
# 3D izometrik shahar: yer, yo'llar, daraxtlar, mashinalar, odamlar, bino uchastkalari va kamera.

const PLOT := 6.0

# Har bir biznes uchun uchastka joyi (biz_data.gd dagi tartib bo'yicha).
var spots: Array = [
    Vector3(-4, 0, -6.5), Vector3(4, 0, -6.5), Vector3(-4, 0, 6.5), Vector3(4, 0, 6.5),
    Vector3(-12, 0, -6.5), Vector3(12, 0, -6.5), Vector3(-12, 0, 6.5), Vector3(12, 0, 6.5),
    Vector3(-20, 0, -6.5), Vector3(20, 0, -6.5),
]
# Mashina yo'laklari: [z, yo'nalish]
var lanes: Array = [[-1.2, 1.0], [1.2, -1.0], [-12.0, 1.0], [-14.0, -1.0], [12.0, 1.0], [14.0, -1.0]]

var input_enabled: bool = true

var _rig: Node3D
var _pitch: Node3D
var _cam: Camera3D
var _yaw: float = 0.6
var _dist: float = 34.0
var _target: Vector3 = Vector3.ZERO

var _plots: Dictionary = {}
var _cars: Array = []
var _people: Array = []
var _first: bool = true
var _rng := RandomNumberGenerator.new()

var _touches: Dictionary = {}
var _touch_mode: bool = false
var _dragging: bool = false
var _pan_dragging: bool = false


func _ready() -> void:
    _rng.seed = 12345
    _build_environment()
    _build_camera()
    _build_ground_and_roads()
    _build_trees()
    _build_plots()
    Game.state_changed.connect(_refresh)
    Lang.language_changed.connect(_refresh)
    _refresh()
    _apply_camera()


# ---------- Yasash yordamchilari ----------

func _mat(c: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = c
    m.roughness = 0.9
    return m


func _box(parent: Node3D, size: Vector3, color: Color, pos: Vector3) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    mi.mesh = bm
    mi.material_override = _mat(color)
    mi.position = pos
    parent.add_child(mi)
    return mi


func _label(parent: Node3D, text: String, pos: Vector3, color: Color) -> void:
    var l := Label3D.new()
    l.text = text
    l.position = pos
    l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    l.pixel_size = 0.012
    l.font_size = 72
    l.outline_size = 18
    l.modulate = color
    l.no_depth_test = true
    parent.add_child(l)


func _tree(pos: Vector3, s: float) -> void:
    var t := Node3D.new()
    t.position = pos
    var trunk := MeshInstance3D.new()
    var cm := CylinderMesh.new()
    cm.top_radius = 0.15 * s
    cm.bottom_radius = 0.2 * s
    cm.height = 1.0 * s
    trunk.mesh = cm
    trunk.material_override = _mat(Color(0.45, 0.3, 0.15))
    trunk.position = Vector3(0, 0.5 * s, 0)
    t.add_child(trunk)
    var crown := MeshInstance3D.new()
    var sm := SphereMesh.new()
    sm.radius = 0.9 * s
    sm.height = 1.8 * s
    crown.mesh = sm
    crown.material_override = _mat(Color(0.2, 0.62 + _rng.randf() * 0.15, 0.25))
    crown.position = Vector3(0, 1.5 * s, 0)
    t.add_child(crown)
    add_child(t)


# ---------- Shahar qurilishi ----------

func _build_environment() -> void:
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.53, 0.78, 0.95)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(1, 1, 1)
    env.ambient_light_energy = 0.55
    var we := WorldEnvironment.new()
    we.environment = env
    add_child(we)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-55, -35, 0)
    sun.light_energy = 0.9
    add_child(sun)


func _build_camera() -> void:
    _rig = Node3D.new()
    add_child(_rig)
    _pitch = Node3D.new()
    _pitch.rotation_degrees = Vector3(-50, 0, 0)
    _rig.add_child(_pitch)
    _cam = Camera3D.new()
    _cam.fov = 55.0
    _cam.far = 250.0
    _cam.position = Vector3(0, 0, _dist)
    _pitch.add_child(_cam)


func _build_ground_and_roads() -> void:
    _box(self, Vector3(84, 0.2, 54), Color(0.45, 0.75, 0.38), Vector3(0, -0.1, 0))
    var road := Color(0.22, 0.23, 0.27)
    _box(self, Vector3(58, 0.06, 5), road, Vector3(0, 0.03, 0))
    _box(self, Vector3(58, 0.06, 4), road, Vector3(0, 0.03, -13))
    _box(self, Vector3(58, 0.06, 4), road, Vector3(0, 0.03, 13))
    _box(self, Vector3(4, 0.06, 30), road, Vector3(-27, 0.03, 0))
    _box(self, Vector3(4, 0.06, 30), road, Vector3(27, 0.03, 0))
    var walk := Color(0.82, 0.82, 0.8)
    _box(self, Vector3(58, 0.08, 1), walk, Vector3(0, 0.04, -3.0))
    _box(self, Vector3(58, 0.08, 1), walk, Vector3(0, 0.04, 3.0))
    var x := -26.0
    while x <= 26.0:
        _box(self, Vector3(1.6, 0.02, 0.15), Color(1, 1, 1), Vector3(x, 0.07, 0))
        x += 4.0


func _build_trees() -> void:
    for i in range(36):
        var sign_z := -1.0 if _rng.randf() < 0.5 else 1.0
        _tree(Vector3(_rng.randf_range(-38, 38), 0, sign_z * _rng.randf_range(18, 25)), _rng.randf_range(0.9, 1.4))
    for i in range(14):
        var sign_x := -1.0 if _rng.randf() < 0.5 else 1.0
        _tree(Vector3(sign_x * _rng.randf_range(31, 40), 0, _rng.randf_range(-20, 20)), _rng.randf_range(0.9, 1.4))
    for zz in [-6.5, 6.5]:
        for xx in [-16.0, -8.0, 0.0, 8.0, 16.0]:
            _tree(Vector3(xx, 0.12, zz), 0.8)
    _tree(Vector3(-20, 0.12, 6.5), 1.1)
    _tree(Vector3(20, 0.12, 6.5), 1.1)


func _build_plots() -> void:
    for i in range(Biz.list.size()):
        var id: String = Biz.list[i]["id"]
        var holder := Node3D.new()
        holder.position = spots[i]
        add_child(holder)
        _box(holder, Vector3(PLOT, 0.12, PLOT), Color(0.78, 0.78, 0.74), Vector3(0, 0.06, 0))
        _plots[id] = {"node": holder, "sig": "", "lvl": 0}


func _refresh() -> void:
    var count := 0
    for i in range(Biz.list.size()):
        var id: String = Biz.list[i]["id"]
        var lvl: int = Game.get_level(id)
        if lvl > 0:
            count += 1
        var sig := "%d_%s" % [lvl, Lang.current]
        var p: Dictionary = _plots[id]
        if p["sig"] != sig:
            var was: int = p["lvl"]
            p["sig"] = sig
            p["lvl"] = lvl
            _rebuild_plot(i, lvl, (not _first) and lvl > was)
    _first = false
    _sync_actors(count)


func _rebuild_plot(i: int, lvl: int, animate: bool) -> void:
    var d: Dictionary = Biz.list[i]
    var id: String = d["id"]
    var p: Dictionary = _plots[id]
    var holder: Node3D = p["node"]
    var old := holder.get_node_or_null("Content")
    if old != null:
        holder.remove_child(old)
        old.queue_free()
    var content := Node3D.new()
    content.name = "Content"
    holder.add_child(content)
    var front := 1.0 if holder.position.z < 0.0 else -1.0

    if lvl <= 0:
        # "Sotiladi" belgisi
        _box(content, Vector3(0.15, 1.6, 0.15), Color(0.45, 0.3, 0.15), Vector3(0, 0.92, 0))
        _box(content, Vector3(2.2, 0.9, 0.15), Color(0.9, 0.2, 0.2), Vector3(0, 1.9, 0))
        _label(content, Lang.format_money(float(d["cost"])), Vector3(0, 3.0, 0), Color(1, 0.95, 0.5))
    else:
        var col: Color = d["color"]
        var h: float = float(d["height"]) * (1.0 + 0.06 * float(lvl - 1))
        var w := 4.4
        _box(content, Vector3(w, h, w), col, Vector3(0, 0.12 + h * 0.5, 0))
        _box(content, Vector3(w + 0.3, 0.25, w + 0.3), col.darkened(0.35), Vector3(0, 0.12 + h + 0.12, 0))
        _box(content, Vector3(1.0, 1.3, 0.1), Color(0.25, 0.2, 0.15), Vector3(0, 0.77, front * (w * 0.5 + 0.03)))
        var rows := int((h - 1.8) / 1.1) + 1
        for r in range(maxi(rows, 0)):
            var y := 2.0 + float(r) * 1.1
            if y > h - 0.3:
                break
            for cx in [-1.4, 0.0, 1.4]:
                _box(content, Vector3(0.8, 0.6, 0.1), Color(0.7, 0.9, 1.0), Vector3(cx, 0.12 + y, front * (w * 0.5 + 0.03)))
        if id == "factory":
            var chim := MeshInstance3D.new()
            var cm := CylinderMesh.new()
            cm.top_radius = 0.3
            cm.bottom_radius = 0.35
            cm.height = 3.0
            chim.mesh = cm
            chim.material_override = _mat(Color(0.4, 0.4, 0.42))
            chim.position = Vector3(1.3, 0.12 + h + 1.5, -front * 1.0)
            content.add_child(chim)
        _label(content, "%s  Lv.%d" % [Lang.t("biz_" + id), lvl], Vector3(0, h + 1.8, 0), Color(1, 1, 1))
        if animate:
            content.scale = Vector3(0.05, 0.05, 0.05)
            var tw := content.create_tween()
            tw.tween_property(content, "scale", Vector3.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------- Mashinalar va odamlar ----------

func _sync_actors(count: int) -> void:
    var car_target := mini(2 + count * 2, 14)
    var ppl_target := mini(3 + count * 2, 20)
    while _cars.size() < car_target:
        _spawn_car()
    while _cars.size() > car_target:
        var c: Dictionary = _cars.pop_back()
        var cn: Node = c["node"]
        cn.queue_free()
    while _people.size() < ppl_target:
        _spawn_person()
    while _people.size() > ppl_target:
        var pp: Dictionary = _people.pop_back()
        var pn: Node = pp["node"]
        pn.queue_free()


func _spawn_car() -> void:
    var lane: Array = lanes[_cars.size() % lanes.size()]
    var car := Node3D.new()
    var col := Color.from_hsv(_rng.randf(), 0.7, 0.95)
    _box(car, Vector3(2.0, 0.6, 1.0), col, Vector3(0, 0.4, 0))
    _box(car, Vector3(1.0, 0.5, 0.9), Color(0.85, 0.92, 1.0), Vector3(0, 0.9, 0))
    car.position = Vector3(_rng.randf_range(-24, 24), 0.06, float(lane[0]))
    add_child(car)
    var spd: float = float(lane[1]) * _rng.randf_range(4.0, 7.0)
    _cars.append({"node": car, "speed": spd})


func _spawn_person() -> void:
    var person := MeshInstance3D.new()
    var cm := CapsuleMesh.new()
    cm.radius = 0.2
    cm.height = 1.0
    person.mesh = cm
    person.material_override = _mat(Color.from_hsv(_rng.randf(), 0.6, 0.9))
    var sign_z := -1.0 if _people.size() % 2 == 0 else 1.0
    person.position = Vector3(_rng.randf_range(-22, 22), 0.6, sign_z * 3.0)
    add_child(person)
    var dir := 1.0 if _rng.randf() < 0.5 else -1.0
    _people.append({"node": person, "speed": dir * _rng.randf_range(0.8, 1.4)})


func _move(a: Dictionary, delta: float, limit: float) -> void:
    var n: Node3D = a["node"]
    var s: float = a["speed"]
    n.position.x += s * delta
    if n.position.x > limit:
        n.position.x = -limit
    elif n.position.x < -limit:
        n.position.x = limit


func _process(delta: float) -> void:
    for c in _cars:
        _move(c, delta, 28.0)
    for p in _people:
        _move(p, delta, 25.0)
    _apply_camera()


# ---------- Kamera boshqaruvi ----------

func _apply_camera() -> void:
    _rig.rotation.y = _yaw
    _rig.position = _target
    _cam.position.z = _dist


func _rotate(rel: Vector2) -> void:
    _yaw -= rel.x * 0.006


func _zoom(factor: float) -> void:
    _dist = clampf(_dist * factor, 12.0, 60.0)


func _pan(rel: Vector2) -> void:
    var b := Basis(Vector3.UP, _yaw)
    var right := b * Vector3.RIGHT
    var fwd := b * Vector3.FORWARD
    var k := _dist * 0.0016
    _target += (-right * rel.x + fwd * rel.y) * k
    _target.x = clampf(_target.x, -25.0, 25.0)
    _target.z = clampf(_target.z, -14.0, 14.0)


func _unhandled_input(event: InputEvent) -> void:
    if not input_enabled:
        return
    if event is InputEventScreenTouch:
        var st := event as InputEventScreenTouch
        _touch_mode = true
        if st.pressed:
            _touches[st.index] = st.position
        else:
            _touches.erase(st.index)
    elif event is InputEventScreenDrag:
        var sd := event as InputEventScreenDrag
        _touch_mode = true
        if _touches.size() >= 2 and _touches.has(sd.index):
            var keys := _touches.keys()
            var a_old: Vector2 = _touches[keys[0]]
            var b_old: Vector2 = _touches[keys[1]]
            _touches[sd.index] = sd.position
            var a_new: Vector2 = _touches[keys[0]]
            var b_new: Vector2 = _touches[keys[1]]
            var d_old := a_old.distance_to(b_old)
            var d_new := a_new.distance_to(b_new)
            if d_old > 1.0 and d_new > 1.0:
                _zoom(d_old / d_new)
            _pan(((a_new + b_new) - (a_old + b_old)) * 0.5)
        else:
            _touches[sd.index] = sd.position
            _rotate(sd.relative)
    elif event is InputEventMouseButton:
        var mb := event as InputEventMouseButton
        match mb.button_index:
            MOUSE_BUTTON_WHEEL_UP:
                _zoom(0.9)
            MOUSE_BUTTON_WHEEL_DOWN:
                _zoom(1.1)
            MOUSE_BUTTON_LEFT:
                _dragging = mb.pressed
            MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
                _pan_dragging = mb.pressed
    elif event is InputEventMouseMotion and not _touch_mode:
        var mm := event as InputEventMouseMotion
        if _dragging:
            _rotate(mm.relative)
        elif _pan_dragging:
            _pan(mm.relative)
