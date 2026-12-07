# 创建人物：只在开始界面「新游戏」时用（选人物 + 起名字 → 再选车）。人物选定后游戏里不能再换，只能换装扮（wardrobe_ui.gd）。
# 左边一个会慢慢转的 3D 预览，右边 24 款形象（男女各 12），上面可以改名字。打开时游戏暂停。
extends Control

const Looks = preload("res://scripts/looks.gd")

var main: Node
var on_done: Callable      # 选好以后调用（参数：形象 id、名字）
var sel := "m1"
var start_mode := false
var title: Label
var name_edit: LineEdit
var look_name: Label
var pivot: Node3D
var model: Node3D
var cards := {}
var ok_btn: Button
var cancel_btn: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.05, 0.03, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", main.panel_style())
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -560
	panel.offset_right = 560
	panel.offset_top = -330
	panel.offset_bottom = 330
	add_child(panel)
	main.fit(panel, 780)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	title = main._label(vb, 26, Color("ffd860"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hb := BoxContainer.new()
	main.flip(hb)
	hb.add_theme_constant_override("separation", 14)
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(hb)
	# ---- 左边：3D 预览 ----
	var left := VBoxContainer.new()
	hb.add_child(left)
	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(300, 440)
	svc.stretch = true
	left.add_child(svc)
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	svc.add_child(sv)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.85, 0.8)
	env.ambient_light_energy = 0.7
	we.environment = env
	sv.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.9, 0)
	sun.light_energy = 1.2
	sv.add_child(sun)
	var cam := Camera3D.new()
	cam.position = Vector3(3.9, 1.35, 1.4)
	cam.fov = 30.0
	sv.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(0, 0.8, 0))
	pivot = Node3D.new()
	pivot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # 暂停时也在转
	sv.add_child(pivot)
	var floor := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.6
	cm.bottom_radius = 0.6
	cm.height = 0.05
	floor.mesh = cm
	floor.position.y = -0.03
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("6a4a32")
	floor.material_override = fm
	sv.add_child(floor)
	look_name = main._label(left, 20, Color("ffd860"))
	look_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# ---- 右边：名字 + 24 款 ----
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	hb.add_child(right)
	var nr := HBoxContainer.new()
	nr.add_theme_constant_override("separation", 8)
	right.add_child(nr)
	var nl: Label = main._label(nr, 18)
	nl.text = "你的名字"
	name_edit = LineEdit.new()
	name_edit.max_length = 12
	name_edit.custom_minimum_size = Vector2(260, 38)
	name_edit.placeholder_text = "聊天室里别人看到的名字"
	nr.add_child(name_edit)
	var rb: Button = main._btn(nr, "随机", func(): name_edit.text = Looks.random_name())
	rb.custom_minimum_size = Vector2(80, 38)
	for half in [["男", 0], ["女", 12]]:
		var hl: Label = main._label(right, 16, Color("c8b89a"))
		hl.text = half[0]
		var grid := GridContainer.new()
		grid.columns = 6
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		right.add_child(grid)
		for i in range(half[1], half[1] + 12):
			var L: Dictionary = Looks.LOOKS[i]
			var id: String = L.id
			var b: Button = main._btn(grid, L.n, func(): _select(id))
			b.icon = Looks.icon(id)
			b.expand_icon = true
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			b.add_theme_font_size_override("font_size", 14)
			b.custom_minimum_size = Vector2(118, 104)
			cards[id] = b
	# ---- 底下 ----
	var br := HBoxContainer.new()
	br.alignment = BoxContainer.ALIGNMENT_CENTER
	br.add_theme_constant_override("separation", 16)
	vb.add_child(br)
	ok_btn = main._btn(br, "就是这个了！", _confirm)
	ok_btn.custom_minimum_size = Vector2(220, 48)
	cancel_btn = main._btn(br, "取消", close_ui)
	cancel_btn.custom_minimum_size = Vector2(140, 48)

# start = 开新游戏时（不能取消，选完去选车）
func open(look: String, pname: String, start: bool) -> void:
	start_mode = start
	title.text = "创建你的人物（选好就不能再换了，游戏里可以换装扮）" if start else "换个形象"
	cancel_btn.visible = not start
	ok_btn.text = "就是这个了！下一步：选车" if start else "换上"
	name_edit.text = pname
	_select(look)
	visible = true
	if not start:
		get_tree().paused = true

func close_ui() -> void:
	visible = false
	get_tree().paused = false

func _select(id: String) -> void:
	sel = id
	for k in cards:
		cards[k].modulate = Color(1.25, 1.25, 1.25) if k == id else Color(0.62, 0.62, 0.62)
	var L := Looks.get_look(id)
	look_name.text = L.n
	if model:
		model.queue_free()
	model = Node3D.new()
	pivot.add_child(model)
	Looks.build(model, L)

func _confirm() -> void:
	var n := name_edit.text.strip_edges()
	if n == "":
		n = Looks.random_name()
	visible = false
	get_tree().paused = false
	on_done.call(sel, n)

func _process(dt: float) -> void:
	if visible and pivot:
		pivot.rotation.y += dt * 0.7

func _unhandled_input(e: InputEvent) -> void:
	if visible and not start_mode and e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
		close_ui()
		get_viewport().set_input_as_handled()
