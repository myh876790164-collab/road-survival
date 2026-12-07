# 游戏开始界面：黄昏的公路边，你的车停着、主角站在篝火旁，镜头慢慢绕圈。
# 菜单：继续游戏（有存档时）/ 新游戏（创建人物 → 选车）/ 退出。人物在这里选好，游戏里只能换装扮。
extends Node3D

const LP = preload("res://scripts/lp.gd")
const Looks = preload("res://scripts/looks.gd")
const Vehicles = preload("res://scripts/vehicles.gd")
const Road = preload("res://scripts/road.gd")
const ShowCar = preload("res://scripts/show_car.gd")
const Clothes = preload("res://scripts/clothes.gd")

var main: Node
var saved: Dictionary = {}
var on_continue: Callable
var on_new: Callable
var t := 0.0
var cam: Camera3D
var anchor: Node3D        # 路要跟着的「假车」（停在原地）
var road: Node3D
var show_car: Node3D
var hero_root: Node3D
var hero_arms: Array = []
var fire_light: OmniLight3D
var flame: MeshInstance3D
var layer: CanvasLayer
var menu: VBoxContainer
var confirm_box: PanelContainer

func _ready() -> void:
	# ---------- 3D 场景 ----------
	anchor = Node3D.new()
	add_child(anchor)
	road = Road.new()
	road.car = anchor
	add_child(road)
	var veh := "courier"
	var look := "m1"
	var wear := {}
	if not saved.is_empty():
		veh = saved.get("car", {}).get("veh", "courier")
		var h: Dictionary = saved.get("car", {}).get("hero", {})
		look = String(h.get("look", "m1"))
		wear = h.get("wear", {})
	set_vehicle(veh)
	set_hero(look, wear)
	# 篝火
	var fire := Node3D.new()
	fire.position = Vector3(16.5, 0, 10.6)
	add_child(fire)
	for k in 5:
		var a := k * TAU / 5.0
		LP.box(fire, Vector3(0.9, 0.16, 0.16), Vector3(cos(a) * 0.2, 0.1, sin(a) * 0.2), Color("6a4a2c"), Vector3(0, -a, 0.15))
	for k in 8:
		var a := k * TAU / 8.0
		LP.box(fire, Vector3(0.28, 0.2, 0.28), Vector3(cos(a) * 0.75, 0.1, sin(a) * 0.75), Color("7a7064"))
	flame = LP.cyl(fire, 0.3, 0.75, Vector3(0, 0.5, 0), Color("ff8a30"), Vector3.ZERO, 7, 0.0, 2.2)
	LP.cyl(flame, 0.17, 0.5, Vector3(0.02, -0.08, 0.1), Color("ffe080"), Vector3.ZERO, 6, 0.0, 3.0)
	LP.cyl(flame, 0.15, 0.5, Vector3(0.2, -0.12, -0.06), Color("ff6a20"), Vector3(0, 0, -0.2), 5, 0.0, 2.0)
	LP.cyl(flame, 0.14, 0.45, Vector3(-0.2, -0.14, 0.04), Color("ff6a20"), Vector3(0, 0, 0.25), 5, 0.0, 2.0)
	_sparks(fire)
	_camp()
	fire_light = OmniLight3D.new()
	fire_light.position = Vector3(0, 1.2, 0)
	fire_light.light_color = Color("ff9a40")
	fire_light.light_energy = 2.5
	fire_light.omni_range = 12.0
	fire.add_child(fire_light)
	# 一个木箱当凳子
	cam = Camera3D.new()
	cam.fov = 42.0
	cam.far = 600.0
	add_child(cam)
	cam.make_current()
	_light()
	# ---------- 界面 ----------
	layer = CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var th := Theme.new()
	th.default_font = main.ui_font
	th.default_font_size = 18
	root.theme = th
	layer.add_child(root)
	var shade := TextureRect.new()   # 左边一层渐暗，字看得清
	var sg := Gradient.new()
	sg.set_color(0, Color(0.05, 0.03, 0.06, 0.82))
	sg.set_color(1, Color(0.05, 0.03, 0.06, 0.0))
	var stx := GradientTexture2D.new()
	stx.gradient = sg
	if main.portrait:   # 竖屏：从上往下变淡
		stx.fill_to = Vector2(0, 0.6)
	shade.texture = stx
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.anchor_bottom = 1.0
	shade.offset_right = 700 if not main.portrait else 1400
	if main.phone:   # 铺到刘海和圆角外面
		shade.offset_left = -200
		shade.offset_top = -200
		shade.offset_bottom = 200
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	var vb := VBoxContainer.new()
	vb.anchor_bottom = 1.0
	vb.offset_left = 60
	vb.offset_right = 480
	vb.offset_top = 70
	vb.offset_bottom = -40
	vb.add_theme_constant_override("separation", 14)
	root.add_child(vb)
	var tl: Label = main._label(vb, 50, Color("ffd860"))
	tl.text = "全民穿越\n公路求生"
	tl.add_theme_constant_override("outline_size", 12)
	tl.add_theme_color_override("font_outline_color", Color("3a1a08"))
	tl.add_theme_constant_override("line_spacing", -6)
	var st: Label = main._label(vb, 20, Color("f0d8a8"))
	st.text = "3D 版 · 末日里的一辆车、一条没有尽头的路"
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 30)
	vb.add_child(gap)
	menu = VBoxContainer.new()
	menu.add_theme_constant_override("separation", 12)
	vb.add_child(menu)
	if not saved.is_empty():
		var b: Button = _big(menu, "继续游戏", func(): on_continue.call())
		b.grab_focus.call_deferred()
		var info: Label = main._label(menu, 16, Color("c8b89a"))
		info.text = _save_text()
	_big(menu, "新游戏", _ask_new)
	_big(menu, "设置", func(): main.open_menu())
	if not main.phone:   # 手机上没有「退出」这回事
		_big(menu, "退出游戏", func(): get_tree().quit())
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sp)
	var ft: Label = main._label(vb, 14, Color("a89878"))
	ft.text = "方向键 / WASD 开车 · 空格 自动驾驶 · F 搜索 · G 改装 · B 布置车内 · L 衣柜\n存档自动保存在本机"
	if main.phone:
		ft.text = "左下角摇杆开车 · 单指拖动转镜头 · 两指捏合拉近拉远\n存档自动保存在本机"
	ft.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# 「新游戏会覆盖存档」确认框
	confirm_box = PanelContainer.new()
	confirm_box.add_theme_stylebox_override("panel", main.panel_style())
	confirm_box.anchor_left = 0.5
	confirm_box.anchor_right = 0.5
	confirm_box.anchor_top = 0.5
	confirm_box.anchor_bottom = 0.5
	confirm_box.offset_left = -250
	confirm_box.offset_right = 250
	confirm_box.offset_top = -110
	confirm_box.offset_bottom = 110
	confirm_box.visible = false
	root.add_child(confirm_box)
	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_theme_constant_override("separation", 12)
	confirm_box.add_child(cv)
	var cl: Label = main._label(cv, 19)
	cl.text = "开新游戏会删掉现在的存档（%s），确定吗？" % _save_text().replace("\n", "，")
	cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cl.custom_minimum_size = Vector2(460, 0)
	var ch := HBoxContainer.new()
	ch.alignment = BoxContainer.ALIGNMENT_CENTER
	ch.add_theme_constant_override("separation", 16)
	cv.add_child(ch)
	var yes: Button = main._btn(ch, "确定，重新开始", func():
		confirm_box.visible = false
		on_new.call())
	yes.custom_minimum_size = Vector2(190, 44)
	var no: Button = main._btn(ch, "算了", func(): confirm_box.visible = false)
	no.custom_minimum_size = Vector2(120, 44)

func _big(parent: Node, text: String, cb: Callable) -> Button:
	var b: Button = main._btn(parent, text, cb)
	b.custom_minimum_size = Vector2(300, 58)
	b.add_theme_font_size_override("font_size", 24)
	return b

func _save_text() -> String:
	var c: Dictionary = saved.get("car", {})
	var v: String = c.get("veh", "courier")
	var nm: String = saved.get("chat", {}).get("me", "")
	return "%s%s · 已开 %.1f 公里 · 第 %d 天" % [(nm + " · ") if nm != "" else "", Vehicles.VEH.get(v, Vehicles.VEH.courier).name, float(c.get("dist", 0.0)) / 1000.0, int(saved.get("day", 1))]

func _ask_new() -> void:
	if saved.is_empty():
		on_new.call()
	else:
		confirm_box.visible = true

# 创建人物 / 选车时，菜单藏起来，背景的车和人跟着变
func hide_menu() -> void:
	layer.visible = false

func set_vehicle(id: String) -> void:
	if show_car:
		show_car.queue_free()
	show_car = ShowCar.new()
	show_car.veh_id = id
	show_car.position = Vector3(10.0, 0, 1.2)
	show_car.rotation.y = 0.18
	add_child(show_car)
	Vehicles.build(show_car, id)

func set_hero(look: String, wear: Dictionary) -> void:
	if wear.is_empty():
		wear = Clothes.default_wear(look)
	if hero_root:
		hero_root.queue_free()
	hero_root = Node3D.new()
	hero_root.position = Vector3(15.0, 0, 9.3)
	hero_root.rotation.y = 0.9
	add_child(hero_root)
	var r: Dictionary = Looks.build(hero_root, Clothes.dress(look, wear))
	hero_arms = r.arms

func _light() -> void:
	main.time_of_day = 0.74
	main.sun.rotation = Vector3(deg_to_rad(-12), deg_to_rad(-40), 0)
	main.sun.light_color = Color("ffb27a")
	main.sun.light_energy = 1.0
	main.sky_mat.sky_top_color = Color("3a2a5a")
	main.sky_mat.sky_horizon_color = Color("f08a4a")
	main.sky_mat.ground_horizon_color = Color("c0703a")
	main.sky_mat.ground_bottom_color = Color("3a2418")
	main.env.fog_light_color = Color("a8788a")
	main.env.ambient_light_color = Color(0.52, 0.52, 0.85)
	main.env.ambient_light_energy = 0.75
	main.env.adjustment_saturation = 1.05

# 主角的小营地：帐篷、木箱凳、煤油灯、锅、靠着的轮胎
func _camp() -> void:
	var n := Node3D.new()
	n.position = Vector3(20.2, 0, 8.6)
	n.rotation.y = 0.9
	add_child(n)
	for s in [-1, 1]:   # 帐篷
		LP.box(n, Vector3(2.6, 0.06, 1.75), Vector3(0, 0.78, s * 0.52), Color("7a8a5a") if s > 0 else Color("68784c"), Vector3(s * 0.98, 0, 0))
		LP.box(n, Vector3(0.06, 1.75, 0.06), Vector3(-1.32, 0.78, s * 0.5), Color("6a4a2c"), Vector3(-s * 0.6, 0, 0))
		for x in [-1.2, 1.2]:
			LP.cyl(n, 0.02, 0.9, Vector3(x, 0.28, s * 1.35), Color("d8ccb0"), Vector3(-s * 1.0, 0, 0), 4)
	LP.box(n, Vector3(2.2, 0.1, 1.2), Vector3(0, 0.05, 0), Color("8a5a4a"))
	LP.box(self, Vector3(0.8, 0.45, 0.6), Vector3(14.0, 0.22, 11.0), Color("8a6440"), Vector3(0, 0.3, 0))
	for x in [-0.3, 0.3]:
		LP.box(self, Vector3(0.07, 0.47, 0.62), Vector3(14.0 + x, 0.22, 11.0 - x * 0.3), Color("6e4e30"), Vector3(0, 0.3, 0))
	LP.cyl(self, 0.1, 0.22, Vector3(14.0, 0.56, 11.0), Color("ffd890"), Vector3.ZERO, 8, -1.0, 2.5)   # 灯
	LP.cyl(self, 0.12, 0.05, Vector3(14.0, 0.7, 11.0), Color("3a3430"), Vector3.ZERO, 8, 0.04)
	LP.cyl(self, 0.12, 0.05, Vector3(14.0, 0.46, 11.0), Color("3a3430"), Vector3.ZERO, 8)
	for s in [-1, 1]:   # 吊锅的架子
		LP.cyl(self, 0.03, 1.3, Vector3(16.5 + s * 0.75, 0.62, 10.6), Color("5a4630"), Vector3(0, 0, s * 0.12), 5)
	LP.cyl(self, 0.025, 1.5, Vector3(16.5, 1.24, 10.6), Color("5a4630"), Vector3(0, 0, PI / 2), 5)
	LP.cyl(self, 0.2, 0.22, Vector3(16.5, 0.98, 10.6), Color("3a3632"), Vector3.ZERO, 10, 0.24)

func _sparks(p: Node3D) -> void:
	var s := CPUParticles3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.035, 0.035, 0.035)
	bm.material = LP.mat(Color("ffb050"), 4.0)
	s.mesh = bm
	s.amount = 16
	s.lifetime = 1.8
	s.direction = Vector3.UP
	s.spread = 18.0
	s.gravity = Vector3(0.4, 0.6, 0)
	s.initial_velocity_min = 0.7
	s.initial_velocity_max = 1.7
	s.position.y = 0.6
	p.add_child(s)

# 清掉营地这一块的护栏和石头、仙人掌，免得挡住人和车
var cleared := false
func _clear() -> void:
	for ch in road.get_children():
		for q in ch.get_children():
			if q is Node3D and q.position != Vector3.ZERO:
				var g: Vector3 = q.global_position
				if g.x > 6.0 and g.x < 34.0 and g.z > 6.9 and g.z < 23.0:
					q.queue_free()
	cleared = road.get_child_count() > 0

func _process(dt: float) -> void:
	t += dt
	if not cleared:
		_clear()
	cam.h_offset = 0.0 if main.portrait else -2.6
	# 镜头绕着车和人慢慢转
	var c := Vector3(13.5, 1.4, 5.5)
	var a := 0.6 + sin(t * 0.12) * 0.4
	cam.global_position = c + Vector3(cos(a) * 13.0, 4.0, sin(a) * 13.0 + 2.0)
	cam.look_at(c, Vector3.UP)
	# 篝火跳动、主角挥手
	var fl := 0.8 + sin(t * 9.0) * 0.12 + sin(t * 23.0) * 0.08
	flame.scale = Vector3(1, 1.2 * fl, 1)
	fire_light.light_energy = 2.5 * fl
	if hero_arms.size() > 0:
		hero_arms[0].rotation.x = -2.4 + sin(t * 5.0) * 0.35 if fmod(t, 6.0) < 1.6 else 0.0
