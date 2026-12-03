extends Node3D
## MOHALLA STAR - Version 1
## Poora game is ek hi file mein hai. Aage ke updates mein sirf yahi file badlegi.

const GRAVITY := 22.0
const JUMP_SPEED := 8.0
const JOY_RADIUS := 95.0
const WORLD_HALF := 100.0
const SAVE_PATH := "user://mohalla_save.cfg"
const PETROL_POS := Vector3(88.0, 0.0, 15.0)

var SHIRTS: Array = [Color("6a2fd0"), Color("d92b2b"), Color("2a5bd7"), Color("1b1b1f"), Color("f2f2f2"), Color("f2c200")]
var PANTS: Array = [Color("2f5a9e"), Color("1b1b1f"), Color("6b4a2b"), Color("4b5a3a"), Color("8a8a8a")]
var HAIRS: Array = [Color("15110e"), Color("4a2c17"), Color("b8872b"), Color("8a8a8a"), Color("c0392b"), Color("2b6cff")]
var SKINS: Array = [Color("f1c9a5"), Color("d9a47a"), Color("b97a52"), Color("8a5a3a")]
var HAIR_NAMES: Array = ["Short", "Spiky", "Puffy", "Quiff", "Bald"]
var GREENS: Array = [Color("3f8f3a"), Color("4fa03f"), Color("2f7a35")]

var CAR_SPECS: Dictionary = {
	"1234": {"name": "Sports Car", "color": Color("d62020"), "roof": Color("d62020"), "size": Vector3(1.9, 0.55, 4.3), "speed": 30.0, "accel": 16.0, "turn": 1.8, "cargo": false},
	"1111": {"name": "Auto Rickshaw", "color": Color("f2c200"), "roof": Color("1f7a3a"), "size": Vector3(1.4, 0.9, 2.6), "speed": 13.0, "accel": 8.0, "turn": 2.4, "cargo": false},
	"2222": {"name": "Sedan", "color": Color("e8e8e8"), "roof": Color("e8e8e8"), "size": Vector3(1.8, 0.65, 4.2), "speed": 22.0, "accel": 11.0, "turn": 1.9, "cargo": false},
	"3333": {"name": "Jeep", "color": Color("2f6b3a"), "roof": Color("2f6b3a"), "size": Vector3(1.9, 0.8, 3.8), "speed": 19.0, "accel": 10.0, "turn": 2.0, "cargo": false},
	"4444": {"name": "Truck", "color": Color("e07a1f"), "roof": Color("e07a1f"), "size": Vector3(2.3, 1.0, 6.0), "speed": 15.0, "accel": 6.0, "turn": 1.4, "cargo": true},
}

var MISSIONS: Array = [
	{"text": "Phone kholo > DIALER > 1234 dial karke car bulao", "reward": 500},
	{"text": "Car chalao: 300 meter drive karo", "reward": 1000},
	{"text": "Phone > STYLE mein apna look badlo", "reward": 500},
	{"text": "Petrol Pump pahuncho (street ke east end par)", "reward": 1500},
	{"text": "Saare missions poore! Agle update mein aur aayenge", "reward": 0},
]

# ---------------- STATE ----------------
var player: CharacterBody3D
var player_col: CollisionShape3D
var hero: Dictionary = {}
var walk_t := 0.0
var anim_amt := 0.0
var jump_req := false

var cam_pivot: Node3D
var cam: Camera3D
var cam_yaw := 1.5708
var cam_pitch := -0.32
var cam_dist := 5.5
var cam_idle := 0.0

var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var time_of_day := 0.40
var auto_time := true
var time_accum := 0.0
var window_mat: StandardMaterial3D
var lamp_mat: StandardMaterial3D
var mat_cache: Dictionary = {}

var cars: Array = []
var driving := -1
var npcs: Array = []

var money := 0
var mission_idx := 0
var drive_dist := 0.0
var car_called := false
var style_changed := false
var look: Dictionary = {"shirt": 0, "pants": 0, "hair": 0, "skin": 1, "style": 0}

# ---------------- UI STATE ----------------
var ui: CanvasLayer
var ui_theme: Theme
var ui_root: Control
var hud: Control
var joy_draw: Control
var phone: PanelContainer
var phone_open := false
var pages: Dictionary = {}
var page_title: Label
var dial_label: Label
var dial_text := ""
var money_label: Label
var clock_label: Label
var mission_label: Label
var toast_label: Label
var toast_time := 0.0
var home_info: Label
var btn_jump: Button
var btn_action: Button
var btn_phone: Button
var btn_shadow: Button
var btn_auto: Button
var action_btns: Array = []

var joy_id := -1
var joy_center := Vector2.ZERO
var joy_vec := Vector2.ZERO
var cam_id := -1


# =====================================================================
#  START
# =====================================================================
func _ready() -> void:
	randomize()
	_load_game()
	_setup_environment()
	_build_ground()
	_build_street()
	_build_landmarks()
	_build_player()
	_build_npcs()
	_build_camera()
	_build_ui()
	_apply_look(false)
	_update_time_visuals()
	_refresh_hud()
	toast("Mohalla Star mein swagat hai!")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_game()


# =====================================================================
#  SAVE / LOAD
# =====================================================================
func _save_game() -> void:
	var cf := ConfigFile.new()
	cf.set_value("game", "money", money)
	cf.set_value("game", "mission", mission_idx)
	cf.set_value("game", "time", time_of_day)
	for k in look.keys():
		cf.set_value("look", str(k), look[k])
	cf.save(SAVE_PATH)


func _load_game() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return
	money = int(cf.get_value("game", "money", 0))
	mission_idx = clampi(int(cf.get_value("game", "mission", 0)), 0, MISSIONS.size() - 1)
	time_of_day = float(cf.get_value("game", "time", 0.4))
	for k in look.keys():
		look[k] = int(cf.get_value("look", str(k), look[k]))


# =====================================================================
#  HELPERS (shapes, materials)
# =====================================================================
func _mat(c: Color) -> StandardMaterial3D:
	var k := c.to_html()
	if mat_cache.has(k):
		return mat_cache[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.95
	mat_cache[k] = m
	return m


func _box_m(parent: Node, size: Vector3, pos: Vector3, mat: Material, collide := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.visibility_range_end = 130.0
	parent.add_child(mi)
	if collide:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


func _box(parent: Node, size: Vector3, pos: Vector3, color: Color, collide := false) -> MeshInstance3D:
	return _box_m(parent, size, pos, _mat(color), collide)


func _cyl(parent: Node, r: float, h: float, pos: Vector3, mat: Material, collide := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 8
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.visibility_range_end = 130.0
	parent.add_child(mi)
	if collide:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = r
		sh.height = h
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


func _cone(parent: Node, r: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 6
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _sphere(parent: Node, r: float, hgt: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = hgt
	sm.radial_segments = 12
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.visibility_range_end = 130.0
	parent.add_child(mi)
	return mi


func _label3d(txt: String, pos: Vector3, face: float, fsize: int, col: Color) -> void:
	var l := Label3D.new()
	l.text = txt
	l.font_size = fsize
	l.pixel_size = 0.01
	l.modulate = col
	l.outline_size = 8
	l.outline_modulate = Color(0, 0, 0, 1)
	l.position = pos
	if face < 0.0:
		l.rotation.y = PI
	add_child(l)


func _wall(pos: Vector3, size: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	add_child(sb)


# =====================================================================
#  ENVIRONMENT, DAY / NIGHT
# =====================================================================
func _setup_environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.7, 0.8)
	env.ambient_light_energy = 0.8
	env.fog_enabled = true
	env.fog_density = 0.006
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)


func _update_time_visuals() -> void:
	var elev: float = sin((time_of_day - 0.25) * TAU)
	var day: float = clampf(elev * 2.5 + 0.35, 0.0, 1.0)
	sun.rotation_degrees = Vector3(-(time_of_day * 360.0 - 90.0), 30.0, 0.0)
	sun.light_energy = clampf(elev * 3.0, 0.0, 1.0) * 1.1
	sun.light_color = Color("ff9a5a").lerp(Color("fff4e0"), clampf(elev * 2.0, 0.0, 1.0))
	sun.visible = elev > 0.0

	var sunset: float = clampf(1.0 - absf(elev) * 5.0, 0.0, 1.0)
	var top_c := Color("050a1a").lerp(Color("4a90e2"), day)
	var hor_c := Color("141a2e").lerp(Color("bcd8f0"), day)
	hor_c = hor_c.lerp(Color("ff8a4a"), sunset * 0.55)
	sky_mat.sky_top_color = top_c
	sky_mat.sky_horizon_color = hor_c
	sky_mat.ground_horizon_color = hor_c
	sky_mat.ground_bottom_color = top_c
	env.ambient_light_color = Color("26304f").lerp(Color("b8c4d8"), day)
	env.ambient_light_energy = lerpf(0.7, 0.9, day)
	env.fog_light_color = hor_c

	var night: float = 1.0 - day
	window_mat.emission_energy_multiplier = night * 2.0
	lamp_mat.emission_energy_multiplier = night * 3.0


func _set_time(t: float) -> void:
	time_of_day = t
	_update_time_visuals()
	_refresh_hud()


# =====================================================================
#  WORLD
# =====================================================================
func _build_ground() -> void:
	_box(self, Vector3(WORLD_HALF * 2.0, 1.0, WORLD_HALF * 2.0), Vector3(0, -0.5, 0), Color("6f9a4a"), true)
	_box(self, Vector3(WORLD_HALF * 2.0, 0.04, 10.0), Vector3(0, 0.02, 0), Color("3a3a3e"))
	for s in [-1.0, 1.0]:
		var sf: float = s
		_box(self, Vector3(WORLD_HALF * 2.0, 0.08, 3.0), Vector3(0, 0.04, sf * 6.5), Color("9a9690"))
	var x := -WORLD_HALF + 3.0
	while x < WORLD_HALF - 3.0:
		_box(self, Vector3(2.5, 0.05, 0.18), Vector3(x, 0.045, 0), Color("f0f0f0"))
		x += 6.0
	_wall(Vector3(WORLD_HALF + 0.5, 5, 0), Vector3(1, 10, WORLD_HALF * 2.0 + 2.0))
	_wall(Vector3(-WORLD_HALF - 0.5, 5, 0), Vector3(1, 10, WORLD_HALF * 2.0 + 2.0))
	_wall(Vector3(0, 5, WORLD_HALF + 0.5), Vector3(WORLD_HALF * 2.0 + 2.0, 10, 1))
	_wall(Vector3(0, 5, -WORLD_HALF - 0.5), Vector3(WORLD_HALF * 2.0 + 2.0, 10, 1))


func _lamp(x: float, z: float, face: float) -> void:
	var pole_m := _mat(Color("2b2b2f"))
	_cyl(self, 0.08, 5.0, Vector3(x, 2.5, z), pole_m)
	_box_m(self, Vector3(0.12, 0.12, 1.0), Vector3(x, 5.0, z + face * 0.5), pole_m)
	_box_m(self, Vector3(0.35, 0.12, 0.5), Vector3(x, 4.9, z + face * 0.95), lamp_mat)


func _tree(pos: Vector3) -> void:
	var t := Node3D.new()
	t.position = pos
	add_child(t)
	_cyl(t, 0.22, 2.6, Vector3(0, 1.3, 0), _mat(Color("6b4a2b")), true)
	var s: float = randf_range(1.3, 1.9)
	var g: Color = GREENS[randi() % GREENS.size()]
	_sphere(t, s, s * 2.0, Vector3(0, 3.4, 0), _mat(g))


func _build_street() -> void:
	window_mat = StandardMaterial3D.new()
	window_mat.albedo_color = Color("233245")
	window_mat.emission_enabled = true
	window_mat.emission = Color("ffd27a")
	window_mat.emission_energy_multiplier = 0.0
	lamp_mat = StandardMaterial3D.new()
	lamp_mat.albedo_color = Color("fff2c0")
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color("ffe9a0")
	lamp_mat.emission_energy_multiplier = 0.0

	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var palette: Array = [Color("e9a6b8"), Color("7fc8c0"), Color("f2d27a"), Color("f0a35e"), Color("9fc3e8"), Color("c7a6e0"), Color("e8e0c8"), Color("d98a7a")]
	var shop_names: Array = ["CHAI STALL", "KIRANA STORE", "MOBILE SHOP", "MEDICAL", "SWEETS", "TAILOR", "GARAGE", "CYCLE STORE", "DHABA", "SALON"]
	var awning_cols: Array = [Color("d62828"), Color("2a9d8f"), Color("f4a300"), Color("3a5bd9"), Color("8e44ad")]
	var shutter_cols: Array = [Color("3b3b44"), Color("6b3a2e"), Color("2f4f5f"), Color("4a3f2a")]
	var name_i := 0

	for side_i in [-1, 1]:
		var side: float = float(side_i)
		var face: float = -side
		var x := -73.5
		while x <= 73.6:
			var w: float = rng.randf_range(7.0, 9.5)
			var depth := 9.0
			var nfloors: int = rng.randi_range(2, 3)
			var total_h: float = 3.6 + float(nfloors - 1) * 3.0
			var cz: float = side * (8.0 + depth / 2.0)
			var col: Color = palette[rng.randi() % palette.size()]
			var fz: float = cz - side * depth / 2.0

			_box(self, Vector3(w, total_h, depth), Vector3(x, total_h / 2.0, cz), col, true)
			_box(self, Vector3(w + 0.3, 0.5, depth + 0.3), Vector3(x, total_h + 0.25, cz), col.darkened(0.35))
			if rng.randf() < 0.4:
				_cyl(self, 0.9, 1.4, Vector3(x + rng.randf_range(-2.0, 2.0), total_h + 1.2, cz), _mat(Color("2c3e50")))

			var shut: Color = shutter_cols[rng.randi() % shutter_cols.size()]
			var awn: Color = awning_cols[rng.randi() % awning_cols.size()]
			_box(self, Vector3(w * 0.82, 2.5, 0.2), Vector3(x, 1.35, fz + face * 0.1), shut)
			_box(self, Vector3(w * 0.9, 0.12, 1.5), Vector3(x, 3.0, fz + face * 0.8), awn)
			_box(self, Vector3(w * 0.75, 0.75, 0.15), Vector3(x, 3.55, fz + face * 0.075), Color("1b2a49"))
			_label3d(str(shop_names[name_i % shop_names.size()]), Vector3(x, 3.55, fz + face * 0.2), face, 64, Color.WHITE)
			name_i += 1

			for f in range(1, nfloors):
				var fy: float = 3.6 + float(f - 1) * 3.0 + 1.5
				for wx in [-0.24, 0.24]:
					var wxf: float = wx
					_box_m(self, Vector3(1.3, 1.5, 0.12), Vector3(x + wxf * w, fy, fz + face * 0.06), window_mat)
				if rng.randf() < 0.35:
					_box(self, Vector3(w * 0.6, 0.18, 1.2), Vector3(x, fy - 0.9, fz + face * 0.6), Color("8a8a90"))
					_box(self, Vector3(w * 0.6, 0.7, 0.08), Vector3(x, fy - 0.5, fz + face * 1.15), Color("2b2b30"))
			x += 10.5

	var lx := -63.0
	while lx <= 63.0:
		_lamp(lx, -5.4, 1.0)
		_lamp(lx + 10.5, 5.4, -1.0)
		lx += 21.0

	var tx := -73.5 + 5.25
	var ti := 0
	while tx < 73.0:
		if ti % 3 == 0:
			_tree(Vector3(tx, 0, -7.2))
		elif ti % 3 == 1:
			_tree(Vector3(tx, 0, 7.2))
		tx += 10.5
		ti += 1

	for i in 45:
		var tx2: float = rng.randf_range(-95.0, 95.0)
		var tz2: float = rng.randf_range(24.0, 95.0)
		if rng.randf() < 0.5:
			tz2 = -tz2
		_tree(Vector3(tx2, 0, tz2))


func _bench(pos: Vector3) -> void:
	var wood := _mat(Color("8a5a2b"))
	_box_m(self, Vector3(1.8, 0.12, 0.5), pos + Vector3(0, 0.5, 0), wood)
	_box_m(self, Vector3(1.8, 0.5, 0.1), pos + Vector3(0, 0.85, 0.25), wood)
	_box_m(self, Vector3(0.1, 0.5, 0.45), pos + Vector3(-0.8, 0.25, 0), _mat(Color("2b2b2f")))
	_box_m(self, Vector3(0.1, 0.5, 0.45), pos + Vector3(0.8, 0.25, 0), _mat(Color("2b2b2f")))


func _build_landmarks() -> void:
	# ---------- PETROL PUMP ----------
	var c := PETROL_POS
	_box(self, Vector3(18, 0.1, 14), Vector3(c.x, 0.05, c.z), Color("8c8c90"))
	var pm := _mat(Color("e8e8e8"))
	for ox in [-5.0, 5.0]:
		for oz in [-3.0, 3.0]:
			var oxf: float = ox
			var ozf: float = oz
			_box_m(self, Vector3(0.4, 4.0, 0.4), c + Vector3(oxf, 2.0, ozf), pm, true)
	_box(self, Vector3(12, 0.5, 8), c + Vector3(0, 4.25, 0), Color("d62828"))
	_box(self, Vector3(12.1, 0.15, 8.1), c + Vector3(0, 3.95, 0), Color("f2f2f2"))
	_box(self, Vector3(0.7, 1.4, 0.5), c + Vector3(-2.5, 0.7, 0), Color("1f5fbf"), true)
	_box(self, Vector3(0.7, 1.4, 0.5), c + Vector3(2.5, 0.7, 0), Color("d62828"), true)
	_label3d("PETROL PUMP", c + Vector3(0, 4.25, -4.1), -1.0, 80, Color.WHITE)

	# ---------- PARK ----------
	var pc := Vector3(-88, 0, -16)
	_box(self, Vector3(16, 0.06, 16), Vector3(pc.x, 0.03, pc.z), Color("5fae3f"))
	var fence := _mat(Color("f2f2f2"))
	_box_m(self, Vector3(16, 0.5, 0.15), pc + Vector3(0, 0.5, -8), fence)
	_box_m(self, Vector3(0.15, 0.5, 16), pc + Vector3(-8, 0.5, 0), fence)
	_box_m(self, Vector3(0.15, 0.5, 16), pc + Vector3(8, 0.5, 0), fence)
	_box_m(self, Vector3(5.5, 0.5, 0.15), pc + Vector3(-5.25, 0.5, 8), fence)
	_box_m(self, Vector3(5.5, 0.5, 0.15), pc + Vector3(5.25, 0.5, 8), fence)
	_cyl(self, 0.1, 3.2, pc + Vector3(-2.6, 1.6, 8), _mat(Color("2b2b2f")))
	_cyl(self, 0.1, 3.2, pc + Vector3(2.6, 1.6, 8), _mat(Color("2b2b2f")))
	_box(self, Vector3(5.6, 0.9, 0.15), pc + Vector3(0, 3.1, 8), Color("1f6b3a"))
	_label3d("PARK", pc + Vector3(0, 3.1, 8.15), 1.0, 80, Color("fff2a8"))
	_tree(pc + Vector3(-5, 0, -4))
	_tree(pc + Vector3(5, 0, -5))
	_tree(pc + Vector3(-4, 0, 3))
	_tree(pc + Vector3(5, 0, 2))
	_bench(pc + Vector3(0, 0, -5))
	_bench(pc + Vector3(-1, 0, 2))


# =====================================================================
#  HUMAN (player + NPC)
# =====================================================================
func make_human(shirt: Color, pants: Color, skin: Color, hair: Color, style: int) -> Dictionary:
	var root := Node3D.new()
	var shirt_m := StandardMaterial3D.new()
	shirt_m.albedo_color = shirt
	var pants_m := StandardMaterial3D.new()
	pants_m.albedo_color = pants
	var skin_m := StandardMaterial3D.new()
	skin_m.albedo_color = skin
	var hair_m := StandardMaterial3D.new()
	hair_m.albedo_color = hair
	var dark_m := _mat(Color("101010"))
	var shoe_m := _mat(Color("f4f4f4"))

	_box_m(root, Vector3(0.5, 0.62, 0.28), Vector3(0, 1.11, 0), shirt_m)
	_sphere(root, 0.2, 0.4, Vector3(0, 1.62, 0), skin_m)
	_box_m(root, Vector3(0.05, 0.05, 0.04), Vector3(-0.07, 1.60, -0.185), dark_m)
	_box_m(root, Vector3(0.05, 0.05, 0.04), Vector3(0.07, 1.60, -0.185), dark_m)

	var hair_node := Node3D.new()
	hair_node.position = Vector3(0, 1.62, 0)
	root.add_child(hair_node)

	var hip_l := Node3D.new()
	hip_l.position = Vector3(-0.12, 0.8, 0)
	root.add_child(hip_l)
	var hip_r := Node3D.new()
	hip_r.position = Vector3(0.12, 0.8, 0)
	root.add_child(hip_r)
	for hp in [hip_l, hip_r]:
		_box_m(hp, Vector3(0.2, 0.8, 0.22), Vector3(0, -0.4, 0), pants_m)
		_box_m(hp, Vector3(0.22, 0.1, 0.32), Vector3(0, -0.75, -0.04), shoe_m)

	var arm_l := Node3D.new()
	arm_l.position = Vector3(-0.33, 1.38, 0)
	root.add_child(arm_l)
	var arm_r := Node3D.new()
	arm_r.position = Vector3(0.33, 1.38, 0)
	root.add_child(arm_r)
	for ap in [arm_l, arm_r]:
		_box_m(ap, Vector3(0.14, 0.5, 0.16), Vector3(0, -0.25, 0), shirt_m)
		_box_m(ap, Vector3(0.12, 0.12, 0.12), Vector3(0, -0.56, 0), skin_m)

	var h := {
		"root": root, "hip_l": hip_l, "hip_r": hip_r, "arm_l": arm_l, "arm_r": arm_r,
		"shirt": shirt_m, "pants": pants_m, "skin": skin_m, "hair": hair_m, "hair_node": hair_node,
	}
	_build_hair(h, style)
	return h


func _build_hair(h: Dictionary, style: int) -> void:
	var hn: Node3D = h["hair_node"]
	for c in hn.get_children():
		hn.remove_child(c)
		c.queue_free()
	if style == 4:
		return
	var m: StandardMaterial3D = h["hair"]
	if style != 2:
		_sphere(hn, 0.215, 0.26, Vector3(0, 0.06, 0.05), m)
	if style == 1:
		for p in [Vector3(0, 0.2, 0.0), Vector3(-0.1, 0.17, 0.05), Vector3(0.1, 0.17, 0.05), Vector3(0, 0.17, 0.12), Vector3(0, 0.15, -0.08)]:
			var pv: Vector3 = p
			_cone(hn, 0.07, 0.22, pv, m)
	elif style == 2:
		_sphere(hn, 0.27, 0.54, Vector3(0, 0.1, 0.1), m)
	elif style == 3:
		_box_m(hn, Vector3(0.3, 0.14, 0.3), Vector3(0, 0.2, -0.04), m)


func _animate_human(h: Dictionary, t: float, amt: float) -> void:
	var s: float = sin(t) * amt
	var hl: Node3D = h["hip_l"]
	var hr: Node3D = h["hip_r"]
	var al: Node3D = h["arm_l"]
	var ar: Node3D = h["arm_r"]
	hl.rotation.x = s
	hr.rotation.x = -s
	al.rotation.x = -s
	ar.rotation.x = s


func _build_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 0.1, 2)
	player_col = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	player_col.shape = cap
	player_col.position = Vector3(0, 0.9, 0)
	player.add_child(player_col)
	hero = make_human(SHIRTS[0], PANTS[0], SKINS[1], HAIRS[0], 0)
	var model: Node3D = hero["root"]
	player.add_child(model)
	add_child(player)


func _apply_look(flag: bool) -> void:
	var sm: StandardMaterial3D = hero["shirt"]
	var pm: StandardMaterial3D = hero["pants"]
	var km: StandardMaterial3D = hero["skin"]
	var hm: StandardMaterial3D = hero["hair"]
	sm.albedo_color = SHIRTS[int(look["shirt"]) % SHIRTS.size()]
	pm.albedo_color = PANTS[int(look["pants"]) % PANTS.size()]
	km.albedo_color = SKINS[int(look["skin"]) % SKINS.size()]
	hm.albedo_color = HAIRS[int(look["hair"]) % HAIRS.size()]
	_build_hair(hero, int(look["style"]) % HAIR_NAMES.size())
	if flag:
		style_changed = true
		_save_game()


func _set_look(key: String, idx: int) -> void:
	look[key] = idx
	_apply_look(true)


func _build_npcs() -> void:
	for i in 10:
		var h := make_human(SHIRTS[randi() % SHIRTS.size()], PANTS[randi() % PANTS.size()], SKINS[randi() % SKINS.size()], HAIRS[randi() % HAIRS.size()], randi() % HAIR_NAMES.size())
		var side: float = -1.0
		if i % 2 == 1:
			side = 1.0
		var r: Node3D = h["root"]
		r.position = Vector3(randf_range(-60.0, 60.0), 0.0, side * 6.5 + randf_range(-0.6, 0.6))
		add_child(r)
		var d: float = 1.0
		if randf() < 0.5:
			d = -1.0
		npcs.append({"h": h, "dir": d, "spd": randf_range(1.0, 1.8), "t": randf() * 10.0})


func _update_npcs(delta: float) -> void:
	for n in npcs:
		var h: Dictionary = n["h"]
		var r: Node3D = h["root"]
		var d: float = n["dir"]
		var spd: float = n["spd"]
		r.position.x += d * spd * delta
		if r.position.x > 70.0:
			n["dir"] = -1.0
		elif r.position.x < -70.0:
			n["dir"] = 1.0
		if d > 0.0:
			r.rotation.y = -PI / 2.0
		else:
			r.rotation.y = PI / 2.0
		var t: float = n["t"] + delta * spd * 4.0
		n["t"] = t
		_animate_human(h, t, 0.7)


# =====================================================================
#  CAMERA
# =====================================================================
func _build_camera() -> void:
	cam_pivot = Node3D.new()
	add_child(cam_pivot)
	cam = Camera3D.new()
	cam.position = Vector3(0, 0, cam_dist)
	cam.fov = 70.0
	cam.far = 250.0
	cam_pivot.add_child(cam)
	cam.current = true
	cam_pivot.global_position = player.global_position + Vector3(0, 1.5, 0)


func _update_camera(delta: float) -> void:
	var target_pos: Vector3
	var target_dist := 5.5
	if driving >= 0:
		var c: Dictionary = cars[driving]
		var n: Node3D = c["node"]
		var sz: Vector3 = c["spec"]["size"]
		target_pos = n.global_position + Vector3(0, 1.6, 0)
		target_dist = 8.0 + sz.z * 0.5
		cam_idle += delta
		var sp: float = c["speed"]
		if cam_idle > 2.0 and absf(sp) > 1.0:
			cam_yaw = lerp_angle(cam_yaw, n.rotation.y, minf(1.0, delta * 2.0))
	else:
		target_pos = player.global_position + Vector3(0, 1.5, 0)
	cam_pivot.global_position = cam_pivot.global_position.lerp(target_pos, minf(1.0, delta * 12.0))
	cam_pivot.rotation = Vector3(cam_pitch, cam_yaw, 0.0)
	cam_dist = lerpf(cam_dist, target_dist, minf(1.0, delta * 3.0))
	cam.position.z = cam_dist


# =====================================================================
#  INPUT
# =====================================================================
func _input(event: InputEvent) -> void:
	if phone_open:
		return
	var vs := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			if _hit_buttons(e.position):
				return
			if e.position.x < vs.x * 0.45 and e.position.y > vs.y * 0.25 and joy_id == -1:
				joy_id = e.index
				joy_center = e.position
				joy_vec = Vector2.ZERO
			elif cam_id == -1:
				cam_id = e.index
		else:
			if e.index == joy_id:
				joy_id = -1
				joy_vec = Vector2.ZERO
			elif e.index == cam_id:
				cam_id = -1
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == joy_id:
			var v := d.position - joy_center
			joy_vec = (v / JOY_RADIUS).limit_length(1.0)
		elif d.index == cam_id:
			cam_yaw -= d.relative.x * 0.006
			cam_pitch = clampf(cam_pitch - d.relative.y * 0.005, -1.2, -0.05)
			cam_idle = 0.0


func _hit_buttons(pos: Vector2) -> bool:
	for a in action_btns:
		var b: Button = a["b"]
		if b.get_global_rect().has_point(pos):
			var f: Callable = a["f"]
			f.call()
			return true
	return false


func _move_input() -> Vector2:
	var v := joy_vec
	v.x += Input.get_axis("ui_left", "ui_right")
	v.y += Input.get_axis("ui_up", "ui_down")
	return v.limit_length(1.0)


func _jump_pressed() -> void:
	if driving >= 0:
		var c: Dictionary = cars[driving]
		var sp: float = c["speed"]
		c["speed"] = sp * 0.15
	else:
		jump_req = true


# =====================================================================
#  GAME LOOP
# =====================================================================
func _process(delta: float) -> void:
	if auto_time:
		time_of_day = fmod(time_of_day + delta / 480.0, 1.0)
	time_accum += delta
	if time_accum > 0.3:
		time_accum = 0.0
		_update_time_visuals()
		_refresh_hud()
	_update_camera(delta)
	_update_npcs(delta)
	_check_mission()
	if toast_time > 0.0:
		toast_time -= delta
		if toast_time <= 0.0:
			toast_label.visible = false
	joy_draw.queue_redraw()


func _physics_process(delta: float) -> void:
	if driving >= 0:
		_drive(delta)
	else:
		_walk(delta)


func _walk(delta: float) -> void:
	var inp := _move_input()
	var mag: float = minf(inp.length(), 1.0)
	var spd := 0.0
	var v := player.velocity
	if mag > 0.08:
		spd = 3.2
		if mag > 0.7:
			spd = 6.5
		var d := Vector3(inp.x, 0.0, inp.y).rotated(Vector3.UP, cam_yaw).normalized()
		v.x = d.x * spd
		v.z = d.z * spd
		var model: Node3D = hero["root"]
		var target_rot: float = atan2(-d.x, -d.z)
		model.rotation.y = lerp_angle(model.rotation.y, target_rot, minf(1.0, delta * 12.0))
	else:
		v.x = move_toward(v.x, 0.0, 30.0 * delta)
		v.z = move_toward(v.z, 0.0, 30.0 * delta)
	if player.is_on_floor():
		v.y = 0.0
		if jump_req:
			v.y = JUMP_SPEED
	else:
		v.y -= GRAVITY * delta
	jump_req = false
	player.velocity = v
	player.move_and_slide()
	if player.global_position.y < -10.0:
		player.global_position = Vector3(0, 1, 2)
		player.velocity = Vector3.ZERO

	var target_amt := 0.0
	if spd > 0.1:
		target_amt = 0.6
		if spd > 5.0:
			target_amt = 1.0
	anim_amt = move_toward(anim_amt, target_amt, delta * 6.0)
	walk_t += delta * (spd * 2.2 + 1.0)
	_animate_human(hero, walk_t, anim_amt)


func _drive(delta: float) -> void:
	var c: Dictionary = cars[driving]
	var node: CharacterBody3D = c["node"]
	var spec: Dictionary = c["spec"]
	var inp := _move_input()
	var steer: float = inp.x
	var throttle: float = -inp.y
	if absf(throttle) < 0.15:
		throttle = 0.0
	if absf(steer) < 0.1:
		steer = 0.0
	var max_speed: float = spec["speed"]
	var target: float = throttle * max_speed
	if throttle < 0.0:
		target = throttle * max_speed * 0.4
	var spd: float = c["speed"]
	var rate: float = 7.0
	if throttle != 0.0:
		rate = spec["accel"]
	spd = move_toward(spd, target, rate * delta)
	var turn: float = spec["turn"]
	node.rotate_y(-steer * turn * delta * clampf(spd / 5.0, -1.0, 1.0))
	node.velocity = -node.global_transform.basis.z * spd
	node.move_and_slide()
	if node.get_slide_collision_count() > 0:
		spd *= 0.6
	c["speed"] = spd
	drive_dist += absf(spd) * delta
	player.global_position = node.global_position


# =====================================================================
#  CARS
# =====================================================================
func _build_car(spec: Dictionary) -> CharacterBody3D:
	var sz: Vector3 = spec["size"]
	var col: Color = spec["color"]
	var roof_c: Color = spec["roof"]
	var node := CharacterBody3D.new()
	node.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(sz.x, sz.y + 0.6, sz.z)
	cs.shape = bs
	cs.position = Vector3(0, 0.1 + (sz.y + 0.6) / 2.0, 0)
	node.add_child(cs)

	_box(node, sz, Vector3(0, 0.3 + sz.y / 2.0, 0), col)
	var glass := _mat(Color("1d2a38"))
	if bool(spec["cargo"]):
		_box(node, Vector3(sz.x * 0.95, sz.y * 0.9, sz.z * 0.25), Vector3(0, 0.3 + sz.y + sz.y * 0.45, -sz.z * 0.38), col.lightened(0.1))
		_box(node, Vector3(sz.x, sz.y * 1.8, sz.z * 0.6), Vector3(0, 0.3 + sz.y + sz.y * 0.9, sz.z * 0.2), col.darkened(0.3))
	else:
		var ch: float = sz.y * 0.75
		var cy: float = 0.3 + sz.y + ch / 2.0
		_box_m(node, Vector3(sz.x * 0.88, ch, sz.z * 0.5), Vector3(0, cy, sz.z * 0.08), glass)
		_box(node, Vector3(sz.x * 0.92, 0.07, sz.z * 0.54), Vector3(0, cy + ch / 2.0 + 0.03, sz.z * 0.08), roof_c)
	var head_m := _mat(Color("fff6c0"))
	var tail_m := _mat(Color("ff2020"))
	for hx in [-1.0, 1.0]:
		var hxf: float = hx
		_box_m(node, Vector3(0.3, 0.18, 0.08), Vector3(hxf * sz.x * 0.32, 0.3 + sz.y * 0.55, -sz.z / 2.0), head_m)
		_box_m(node, Vector3(0.3, 0.18, 0.08), Vector3(hxf * sz.x * 0.32, 0.3 + sz.y * 0.55, sz.z / 2.0), tail_m)
	var wheel_m := _mat(Color("151515"))
	for wx in [-1.0, 1.0]:
		for wz in [-0.32, 0.32]:
			var wxf: float = wx
			var wzf: float = wz
			var w := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.35
			cm.bottom_radius = 0.35
			cm.height = 0.26
			cm.radial_segments = 10
			w.mesh = cm
			w.material_override = wheel_m
			w.rotation.z = PI / 2.0
			w.position = Vector3(wxf * (sz.x / 2.0 - 0.05), 0.35, wzf * sz.z)
			node.add_child(w)
	return node


func spawn_car(code: String) -> void:
	var spec: Dictionary = CAR_SPECS[code]
	var sz: Vector3 = spec["size"]
	var model: Node3D = hero["root"]
	var fwd := -model.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	if cars.size() >= 4:
		var old: Dictionary = cars.pop_front()
		var old_node: Node = old["node"]
		old_node.queue_free()
	var node := _build_car(spec)
	var pos := player.global_position + fwd * (4.0 + sz.z * 0.5)
	node.position = pos + Vector3(0, 6.0, 0)
	node.rotation.y = model.global_rotation.y
	add_child(node)
	var tw := create_tween()
	tw.tween_property(node, "position:y", 0.0, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	cars.append({"node": node, "speed": 0.0, "spec": spec, "code": code})
	car_called = true
	toast(str(spec["name"]) + " aa gayi! ENTER dabao.")


func _action_pressed() -> void:
	if driving >= 0:
		_exit_car()
		return
	var best := -1
	var best_d := 6.0
	for i in cars.size():
		var n: Node3D = cars[i]["node"]
		var d: float = n.global_position.distance_to(player.global_position)
		if d < best_d:
			best_d = d
			best = i
	if best >= 0:
		_enter_car(best)
	else:
		toast("Paas mein koi car nahi. Phone > DIALER se car bulao!")


func _enter_car(i: int) -> void:
	driving = i
	var model: Node3D = hero["root"]
	model.visible = false
	player_col.set_deferred("disabled", true)
	cam_idle = 0.0
	toast("Car chalao: joystick upar = aage, neeche = peeche")


func _exit_car() -> void:
	if driving < 0:
		return
	var c: Dictionary = cars[driving]
	var n: Node3D = c["node"]
	var sz: Vector3 = c["spec"]["size"]
	c["speed"] = 0.0
	var side := n.global_transform.basis.x
	player.global_position = n.global_position + side * (sz.x / 2.0 + 1.0) + Vector3(0, 0.2, 0)
	player.velocity = Vector3.ZERO
	var model: Node3D = hero["root"]
	model.visible = true
	player_col.set_deferred("disabled", false)
	driving = -1


func _remove_all_cars() -> void:
	if driving >= 0:
		_exit_car()
	for c in cars:
		var n: Node = c["node"]
		n.queue_free()
	cars.clear()


# =====================================================================
#  MISSIONS / HUD
# =====================================================================
func _check_mission() -> void:
	if mission_idx == 0:
		if car_called:
			_complete_mission()
	elif mission_idx == 1:
		if drive_dist >= 300.0:
			_complete_mission()
	elif mission_idx == 2:
		if style_changed:
			_complete_mission()
	elif mission_idx == 3:
		var pp := player.global_position
		if Vector2(pp.x, pp.z).distance_to(Vector2(PETROL_POS.x, PETROL_POS.z)) < 10.0:
			_complete_mission()


func _complete_mission() -> void:
	var m: Dictionary = MISSIONS[mission_idx]
	var r: int = int(m["reward"])
	money += r
	mission_idx = mini(mission_idx + 1, MISSIONS.size() - 1)
	toast("MISSION POORA!  +Rs %d" % r)
	_save_game()
	_refresh_hud()


func _refresh_hud() -> void:
	money_label.text = "Rs %d" % money
	var hh := int(time_of_day * 24.0)
	var mm := int(fmod(time_of_day * 24.0, 1.0) * 60.0)
	clock_label.text = "%02d:%02d" % [hh, mm]
	var m: Dictionary = MISSIONS[mission_idx]
	var txt: String = "MISSION: " + str(m["text"])
	if mission_idx == 1:
		txt += "  (%d/300 m)" % int(minf(drive_dist, 300.0))
	mission_label.text = txt
	if driving >= 0:
		btn_jump.text = "BRAKE"
		btn_action.text = "EXIT"
	else:
		btn_jump.text = "JUMP"
		btn_action.text = "ENTER"
	home_info.text = "Paisa: Rs %d" % money


func toast(t: String) -> void:
	toast_label.text = t
	toast_label.visible = true
	toast_time = 3.5


# =====================================================================
#  UI BUILD
# =====================================================================
func _plain_btn(txt: String, fsize: int) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fsize)
	return b


func _small_label(txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Color(0.7, 0.72, 0.8))
	return l


func _info_label(txt: String, fsize: int) -> Label:
	var l := Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", fsize)
	return l


func _hud_label(x: float, y: float, fsize: int) -> Label:
	var l := Label.new()
	l.position = Vector2(x, y)
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 7)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(l)
	return l


func _corner_btn(txt: String, cx: float, cy: float, mx: float, my: float, w: float, h: float, fsize: int) -> Button:
	var b := Button.new()
	b.text = txt
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.focus_mode = Control.FOCUS_NONE
	b.modulate = Color(1, 1, 1, 0.88)
	b.anchor_left = cx
	b.anchor_right = cx
	b.anchor_top = cy
	b.anchor_bottom = cy
	if cx < 0.5:
		b.offset_left = mx
		b.offset_right = mx + w
	else:
		b.offset_left = -mx - w
		b.offset_right = -mx
	if cy < 0.5:
		b.offset_top = my
		b.offset_bottom = my + h
	else:
		b.offset_top = -my - h
		b.offset_bottom = -my
	b.add_theme_font_size_override("font_size", fsize)
	hud.add_child(b)
	return b


func _color_button(c: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(48, 48)
	b.focus_mode = Control.FOCUS_NONE
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(10)
	sb.set_border_width_all(3)
	sb.border_color = Color(1, 1, 1, 0.55)
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(cb)
	return b


func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	ui_theme = Theme.new()
	ui_theme.default_font_size = 26
	ui_root = Control.new()
	ui.add_child(ui_root)
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.theme = ui_theme

	hud = Control.new()
	ui_root.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE

	joy_draw = Control.new()
	hud.add_child(joy_draw)
	joy_draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	joy_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_draw.draw.connect(_draw_joy)

	money_label = _hud_label(24, 14, 30)
	clock_label = _hud_label(24, 54, 24)
	mission_label = _hud_label(24, 96, 22)
	mission_label.custom_minimum_size = Vector2(560, 0)
	mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	toast_label = Label.new()
	ui_root.add_child(toast_label)
	toast_label.anchor_left = 0.2
	toast_label.anchor_right = 0.8
	toast_label.anchor_top = 0.0
	toast_label.anchor_bottom = 0.0
	toast_label.offset_top = 14
	toast_label.offset_bottom = 70
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.add_theme_font_size_override("font_size", 26)
	toast_label.add_theme_color_override("font_color", Color("ffe566"))
	toast_label.add_theme_color_override("font_outline_color", Color.BLACK)
	toast_label.add_theme_constant_override("outline_size", 8)
	toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_label.visible = false

	btn_phone = _corner_btn("PHONE", 1.0, 0.0, 24, 20, 150, 70, 26)
	btn_jump = _corner_btn("JUMP", 1.0, 1.0, 40, 50, 150, 100, 28)
	btn_action = _corner_btn("ENTER", 1.0, 1.0, 210, 50, 150, 100, 28)
	action_btns.append({"b": btn_phone, "f": _toggle_phone})
	action_btns.append({"b": btn_jump, "f": _jump_pressed})
	action_btns.append({"b": btn_action, "f": _action_pressed})

	_build_phone()


func _draw_joy() -> void:
	var vs := get_viewport().get_visible_rect().size
	var base := Vector2(170.0, vs.y - 170.0)
	if joy_id != -1:
		base = joy_center
	joy_draw.draw_circle(base, JOY_RADIUS, Color(1, 1, 1, 0.12))
	joy_draw.draw_arc(base, JOY_RADIUS, 0.0, TAU, 40, Color(1, 1, 1, 0.45), 4.0)
	joy_draw.draw_circle(base + joy_vec * JOY_RADIUS, 38.0, Color(1, 1, 1, 0.4))


# ---------------- PHONE ----------------
func _build_phone() -> void:
	phone = PanelContainer.new()
	ui_root.add_child(phone)
	phone.visible = false
	phone.anchor_left = 0.5
	phone.anchor_right = 0.5
	phone.anchor_top = 0.5
	phone.anchor_bottom = 0.5
	phone.offset_left = -200
	phone.offset_right = 200
	phone.offset_top = -335
	phone.offset_bottom = 335
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.07, 0.1, 0.97)
	sb.set_corner_radius_all(38)
	sb.set_border_width_all(6)
	sb.border_color = Color(0.45, 0.45, 0.5)
	sb.set_content_margin_all(18)
	phone.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	phone.add_child(vb)

	var head := HBoxContainer.new()
	vb.add_child(head)
	page_title = Label.new()
	page_title.text = "PHONE"
	page_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(page_title)
	var b_home := _plain_btn("HOME", 20)
	b_home.pressed.connect(_show_page.bind("home"))
	head.add_child(b_home)
	var b_close := _plain_btn("X", 20)
	b_close.pressed.connect(_toggle_phone)
	head.add_child(b_close)

	var holder := VBoxContainer.new()
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(holder)

	_build_page_home(holder)
	_build_page_dialer(holder)
	_build_page_style(holder)
	_build_page_modes(holder)
	_build_page_weapons(holder)
	_build_page_settings(holder)
	_build_page_help(holder)
	_show_page("home")


func _toggle_phone() -> void:
	phone_open = not phone_open
	phone.visible = phone_open
	hud.visible = not phone_open
	joy_id = -1
	cam_id = -1
	joy_vec = Vector2.ZERO
	if phone_open:
		_show_page("home")
		dial_text = ""
		dial_label.text = "_"


func _show_page(pname: String) -> void:
	for k in pages.keys():
		var pg: Control = pages[k]
		pg.visible = (k == pname)
	page_title.text = pname.to_upper()


func _new_page(holder: Node, pname: String) -> VBoxContainer:
	var p := VBoxContainer.new()
	p.add_theme_constant_override("separation", 8)
	p.visible = false
	holder.add_child(p)
	pages[pname] = p
	return p


func _build_page_home(holder: Node) -> void:
	var p := _new_page(holder, "home")
	home_info = _info_label("Paisa: Rs 0", 26)
	p.add_child(home_info)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	p.add_child(g)
	var items: Array = [["DIALER", "dialer"], ["STYLE", "style"], ["MODES", "modes"], ["WEAPONS", "weapons"], ["SETTINGS", "settings"], ["HELP", "help"]]
	for it in items:
		var b := _plain_btn(str(it[0]), 26)
		b.custom_minimum_size = Vector2(0, 118)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_show_page.bind(str(it[1])))
		g.add_child(b)


func _build_page_dialer(holder: Node) -> void:
	var p := _new_page(holder, "dialer")
	dial_label = Label.new()
	dial_label.text = "_"
	dial_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dial_label.add_theme_font_size_override("font_size", 40)
	dial_label.custom_minimum_size = Vector2(0, 56)
	p.add_child(dial_label)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	p.add_child(g)
	for k in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "*", "0", "#"]:
		var b := _plain_btn(str(k), 32)
		b.custom_minimum_size = Vector2(0, 70)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_dial_press.bind(str(k)))
		g.add_child(b)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	p.add_child(row)
	var b_del := _plain_btn("DEL", 28)
	b_del.custom_minimum_size = Vector2(0, 66)
	b_del.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_del.pressed.connect(_dial_press.bind("DEL"))
	row.add_child(b_del)
	var b_call := _plain_btn("CALL", 28)
	b_call.custom_minimum_size = Vector2(0, 66)
	b_call.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_call.add_theme_color_override("font_color", Color("5CFF7A"))
	b_call.pressed.connect(_dial_press.bind("CALL"))
	row.add_child(b_call)
	p.add_child(_info_label("1234 Sports | 1111 Auto | 2222 Sedan\n3333 Jeep | 4444 Truck | 9999 Cars hatao", 18))


func _dial_press(key: String) -> void:
	if key == "DEL":
		dial_text = dial_text.substr(0, maxi(dial_text.length() - 1, 0))
	elif key == "CALL":
		_dial_call()
		return
	elif dial_text.length() < 6:
		dial_text += key
	if dial_text == "":
		dial_label.text = "_"
	else:
		dial_label.text = dial_text


func _dial_call() -> void:
	var code := dial_text
	dial_text = ""
	dial_label.text = "_"
	if code == "9999":
		_remove_all_cars()
		toast("Saari cars hata di gayi")
		return
	if CAR_SPECS.has(code):
		if driving >= 0:
			_exit_car()
		_toggle_phone()
		spawn_car(code)
	else:
		toast("Galat code! Dobara try karo")


func _build_page_style(holder: Node) -> void:
	var p := _new_page(holder, "style")
	p.add_theme_constant_override("separation", 4)
	_style_row(p, "SHIRT", SHIRTS, "shirt")
	_style_row(p, "PANTS", PANTS, "pants")
	_style_row(p, "HAIR COLOR", HAIRS, "hair")
	_style_row(p, "SKIN", SKINS, "skin")
	p.add_child(_small_label("HAIR STYLE"))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	p.add_child(hb)
	for i in HAIR_NAMES.size():
		var b := _plain_btn(str(HAIR_NAMES[i]), 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 52)
		b.pressed.connect(_set_look.bind("style", i))
		hb.add_child(b)


func _style_row(parent: Node, title: String, colors: Array, key: String) -> void:
	parent.add_child(_small_label(title))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	parent.add_child(hb)
	for i in colors.size():
		var c: Color = colors[i]
		hb.add_child(_color_button(c, _set_look.bind(key, i)))


func _build_page_modes(holder: Node) -> void:
	var p := _new_page(holder, "modes")
	var names: Array = ["FREE ROAM (chal raha hai)", "CAR RACE", "FIGHT CLUB", "TAXI MISSIONS", "TIME TRIAL", "STUNT MODE"]
	for i in names.size():
		var b := _plain_btn(str(names[i]), 22)
		b.custom_minimum_size = Vector2(0, 66)
		if i == 0:
			b.pressed.connect(toast.bind("Free Roam chal raha hai"))
		else:
			b.pressed.connect(toast.bind("Ye mode agle update mein aayega"))
		p.add_child(b)


func _build_page_weapons(holder: Node) -> void:
	var p := _new_page(holder, "weapons")
	p.add_child(_info_label("Hathiyaar aur fight agle update mein aayenge:\n\n- Danda\n- Cricket bat\n- Hockey stick\n- Mukke (punch)", 24))


func _build_page_settings(holder: Node) -> void:
	var p := _new_page(holder, "settings")
	btn_shadow = _plain_btn("SHADOWS: ON", 24)
	btn_shadow.custom_minimum_size = Vector2(0, 62)
	btn_shadow.pressed.connect(_toggle_shadows)
	p.add_child(btn_shadow)
	btn_auto = _plain_btn("AUTO DIN-RAAT: ON", 24)
	btn_auto.custom_minimum_size = Vector2(0, 62)
	btn_auto.pressed.connect(_toggle_auto_time)
	p.add_child(btn_auto)
	p.add_child(_small_label("SAMAY BADLO"))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	p.add_child(g)
	var times: Array = [["SUBAH", 0.30], ["DOPAHAR", 0.5], ["SHAAM", 0.72], ["RAAT", 0.93]]
	for t in times:
		var b := _plain_btn(str(t[0]), 22)
		b.custom_minimum_size = Vector2(0, 58)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_set_time.bind(float(t[1])))
		g.add_child(b)
	var b_tp := _plain_btn("START PAR WAPAS JAO", 22)
	b_tp.custom_minimum_size = Vector2(0, 62)
	b_tp.pressed.connect(_teleport_start)
	p.add_child(b_tp)
	var b_sv := _plain_btn("GAME SAVE KARO", 22)
	b_sv.custom_minimum_size = Vector2(0, 62)
	b_sv.pressed.connect(_manual_save)
	p.add_child(b_sv)


func _build_page_help(holder: Node) -> void:
	var p := _new_page(holder, "help")
	p.add_child(_info_label("LEFT SIDE: joystick (chalo / car chalao)\nRIGHT SIDE: ungli ghumao = camera\nENTER / EXIT: car mein baitho / utro\nJUMP: kudo (car mein BRAKE)\nPHONE: dialer, style, settings\n\nCAR CODE: 1234 1111 2222 3333 4444", 22))


func _toggle_shadows() -> void:
	sun.shadow_enabled = not sun.shadow_enabled
	if sun.shadow_enabled:
		btn_shadow.text = "SHADOWS: ON"
	else:
		btn_shadow.text = "SHADOWS: OFF"


func _toggle_auto_time() -> void:
	auto_time = not auto_time
	if auto_time:
		btn_auto.text = "AUTO DIN-RAAT: ON"
	else:
		btn_auto.text = "AUTO DIN-RAAT: OFF"


func _teleport_start() -> void:
	if driving >= 0:
		_exit_car()
	player.global_position = Vector3(0.0, 0.3, 2.0)
	player.velocity = Vector3.ZERO
	_toggle_phone()


func _manual_save() -> void:
	_save_game()
	toast("Game save ho gaya")
