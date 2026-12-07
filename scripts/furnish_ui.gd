# 布置车内（B 打开）：游戏暂停，镜头从上面看进车厢，地板上出现格子。
# 点左边的家具 → 它跟着鼠标走（绿色 = 能放，红色 = 放不下）→ 点地板放下；T 或右键转方向；
# 点已经摆好的家具 = 拿起来挪位置；拿着的时候按 Delete（或点「收进仓库」）收起来。
extends Control

const F = preload("res://scripts/furniture.gd")
const D = preload("res://scripts/data.gd")

var main: Node
var look_zone := 0   # 正在看哪节车厢（火车头编组）
var list: VBoxContainer
var info: Label
var hold_id := ""
var hold_r := 0
var hold_from: Dictionary = {}   # 从车里拿起来的：原来的位置（取消时放回去）
var ghost: Node3D
var ghost_mat_ok: StandardMaterial3D
var ghost_mat_bad: StandardMaterial3D
var grid: Node3D
var cell := Vector2i(-99, -99)
var zone := 0       # 鼠标在哪个区域（0 主车厢，1 挂车）
var was := {}
var cat := "全部"          # 家具分类
var cats: HFlowContainer
var tabs: HBoxContainer   # 外星科技：车厢 / 各个舱室

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE    # 点到面板外面 = 点到车厢里
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", main.panel_style())
	panel.anchor_top = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 14
	panel.offset_right = 470
	panel.offset_top = 14
	panel.offset_bottom = -14
	add_child(panel)
	main.fit(panel, 470, 0.5)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	var title: Label = main._label(head, 24, Color("ffd860"))
	title.text = "布置车内"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close: Button = main._btn(head, "完成（B）", close_ui)
	close.custom_minimum_size = Vector2(110, 38)
	var tip: Label = main._label(vb, 15, Color("c8b89a"))
	tip.text = "点下面的家具，再点车厢地板放下（绿色能放，红色放不下）。\nT 或右键：转方向　点车里的家具：拿起来挪位置\n拿着家具时按 Delete：收进仓库\n海报、书架这些会自动贴到最近的墙上，不占地板"
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info = main._label(vb, 16, Color("f0d8a8"))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tabs = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	vb.add_child(tabs)
	var row := HBoxContainer.new()
	vb.add_child(row)
	var rb: Button = main._btn(row, "转方向（T）", _rotate)
	rb.custom_minimum_size = Vector2(140, 38)
	var sb: Button = main._btn(row, "收进仓库（Delete）", _store)
	sb.custom_minimum_size = Vector2(180, 38)
	cats = HFlowContainer.new()
	cats.add_theme_constant_override("h_separation", 4)
	cats.add_theme_constant_override("v_separation", 4)
	vb.add_child(cats)
	for c in F.F2.CATS:
		var b: Button = main._btn(cats, c, _set_cat.bind(c))
		b.custom_minimum_size = Vector2(56, 30)
		b.add_theme_font_size_override("font_size", 14)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	ghost_mat_ok = _ghost_mat(Color(0.4, 1.0, 0.4, 0.55))
	ghost_mat_bad = _ghost_mat(Color(1.0, 0.3, 0.25, 0.55))

func _ghost_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = true
	return m

# ---------------- 打开 / 关闭 ----------------
func open() -> void:
	if main.car.hero.outside:
		main.say("主角在车外，等他回来再布置")
		return
	visible = true
	get_tree().paused = true
	var car: Node3D = main.car
	var cam: Node3D = main.cam
	was = {"roof": car.roof_open, "dist": cam.want_dist, "pitch": cam.pitch, "view": car.view_room}
	car.roof_open = true
	var nz: int = car.zones.size() - car.rooms.size()   # 舱室不算（它们在空间门那边）
	cam.want_dist = 8.5 if nz == 1 else 13.0
	if nz > 1:
		cam.look_shift = Vector3(car.zones[1].off.x * 0.6, 0, 0)
		cam.extra_h = -4.0   # 有挂车：镜头往后挪，主车厢和挂车都看得到
	cam.pitch = deg_to_rad(-70)
	if nz == 1:
		cam.extra_h = -1.6   # 车往右挪，别被左边的面板挡住
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	car.process_mode = Node.PROCESS_MODE_ALWAYS
	car.set_physics_process(false)
	_make_grid()
	for g in grid.get_meta("parts", []):
		g.visible = true
	look_zone = 0
	if car.consist.size() > 0:
		_look_zone(0)
	_make_tabs()
	if car.view_room >= 0:
		_view(car.view_room)
	main.hud_root.visible = false          # 藏起主界面，免得透过面板
	for n in car.mount_nodes.values():     # 藏起车顶炮塔这些，别挡视线
		n.visible = false
	refresh()

func close_ui() -> void:
	_cancel_hold()
	visible = false
	get_tree().paused = false
	var car: Node3D = main.car
	var cam: Node3D = main.cam
	car.roof_open = was.roof
	main.set_view(int(was.view))
	cam.want_dist = was.dist
	cam.pitch = was.pitch
	cam.extra_h = 0.0
	cam.look_shift = Vector3.ZERO
	cam.process_mode = Node.PROCESS_MODE_INHERIT
	car.process_mode = Node.PROCESS_MODE_INHERIT
	car.set_physics_process(true)
	for g in grid.get_meta("parts", []):
		if is_instance_valid(g):
			g.queue_free()
	grid.queue_free()
	grid = null
	main.hud_root.visible = true
	for n in car.mount_nodes.values():
		n.visible = true
	main.save_game()

# 外星科技：在车厢和各个舱室之间切换（镜头跟过去）
func _make_tabs() -> void:
	for c in tabs.get_children():
		c.queue_free()
	var car: Node3D = main.car
	tabs.visible = not car.rooms.is_empty() or car.consist.size() > 0
	if not tabs.visible:
		return
	var names: Array = ["车厢"]
	for R in car.rooms:
		names.append(R.name)
	for k in names.size():
		var kk: int = k - 1
		var b: Button = main._btn(tabs, names[k], func(): _view(kk))
		b.custom_minimum_size = Vector2(70, 34)
		b.add_theme_font_size_override("font_size", 14)
		b.modulate = Color(1.3, 1.2, 0.8) if kk == car.view_room and look_zone <= 0 else Color.WHITE
	# 火车头编组：能摆家具的每节车厢一个按钮
	for z in range(1, car.zones.size()):
		var key: String = car.zones[z].get("key", "")
		if not key.begins_with("car_"):
			continue
		for i in car.consist.size():
			if "car_%d" % int(car.consist[i].uid) == key:
				var zz: int = z
				var b: Button = main._btn(tabs, "%d %s" % [i + 1, car.Consist.TYPES[car.consist[i].type].name], func(): _look_zone(zz))
				b.custom_minimum_size = Vector2(64, 34)
				b.add_theme_font_size_override("font_size", 13)
				b.modulate = Color(1.3, 1.2, 0.8) if z == look_zone else Color.WHITE

# 镜头挪到第 z 个区域（车厢）
func _look_zone(z: int) -> void:
	look_zone = z
	var car: Node3D = main.car
	main.cam.want_dist = 8.5
	main.cam.extra_h = -1.6
	main.cam.look_shift = Vector3(car.zones[z].off.x * car.space_s, 0, 0)
	_make_tabs()

func _view(k: int) -> void:
	look_zone = 0
	if main.car.consist.size() > 0:
		_look_zone(0)
		return
	var car: Node3D = main.car
	var cam: Node3D = main.cam
	main.set_view(k)
	if k >= 0:
		cam.want_dist = 13.0
		cam.look_shift = Vector3.ZERO
		cam.extra_h = -2.2
	else:
		cam.want_dist = 8.5 if car.zones.size() == 1 + car.rooms.size() else 13.0
		cam.look_shift = Vector3(car.zones[1].off.x * 0.6, 0, 0) if car.zones.size() > 1 + car.rooms.size() else Vector3.ZERO
		cam.extra_h = -1.6 if car.zones.size() == 1 + car.rooms.size() else -4.0
	_make_tabs()

func _make_grid() -> void:
	if grid:
		grid.queue_free()
	var car: Node3D = main.car
	grid = Node3D.new()
	car.add_child(grid)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 0.9, 0.6, 0.35)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for zn in car.zones:
		var g := Node3D.new()
		zn.root.add_child(g)
		grid.set_meta("parts", grid.get_meta("parts", []) + [g])
		for i in int(zn.cols) + 1:
			_line(g, Vector3(zn.x0 + i * F.CELL, car.FLOOR_Y + 0.005, 0), Vector3(0.015, 0.005, zn.rows * F.CELL), m)
		for j in int(zn.rows) + 1:
			_line(g, Vector3(0, car.FLOOR_Y + 0.005, zn.z0 + j * F.CELL), Vector3(zn.cols * F.CELL, 0.005, 0.015), m)

func _line(p: Node3D, pos: Vector3, size: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)

# ---------------- 列表 ----------------
func refresh() -> void:
	var car: Node3D = main.car
	var cz: int = car.comfort()
	info.text = "舒适度 %d（心情掉得慢 %d%%）    零件 %d" % [cz, roundi((1.0 - main.car.hero.cozy_mul(cz)) * 100.0), int(main.res.scrap)]
	if hold_id != "":
		info.text += "\n正拿着：" + F.FURN[hold_id].name
	for b in cats.get_children():
		b.modulate = Color(1.3, 1.2, 0.8) if b.text == cat else Color.WHITE
	for ch in list.get_children():
		ch.queue_free()
	if not car.furn_inv.is_empty():
		var l1: Label = main._label(list, 17, Color("ffd860"))
		l1.text = "仓库里的家具（点一下去摆）"
		for k in car.furn_inv.size():
			var id: String = car.furn_inv[k]
			var b: Button = main._btn(list, "%s —— %s" % [F.FURN[id].name, F.FURN[id].desc], _take_inv.bind(k))
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size = Vector2(420, 40)
	var l2: Label = main._label(list, 17, Color("ffd860"))
	l2.text = "用零件造新家具"
	var ids: Array = F.ORDER.filter(func(x): return F.FURN[x].has("need_path")) + F.ORDER.filter(func(x): return not F.FURN[x].has("need_path"))   # 路线专属的排最前面
	for id in ids:
		var f: Dictionary = F.FURN[id]
		if f.has("need_path") and f.need_path[0] != car.vpath:
			continue   # 别的升级路线的家具
		if not F.in_cat(id, cat):
			continue
		var cost: int = f.cost
		var ac: int = f.get("alien", 0)
		var known: bool = main.car.knows_furn(id)
		var extra := ""
		if not known:
			extra = ("（要车辆进化到「%s」Lv%d）" % [main.VPath.PATHS[f.need_path[0]].nick, f.need_path[1]]) if f.has("need_path") else "（要先在工作台研究【%s】）" % D.research(f.need).name
		var ctext := "免费" if cost == 0 else ("%d 零件" % cost + ("、%d 外星晶体" % ac if ac > 0 else ""))
		var b: Button = main._btn(list, "%s（%s）%s\n%s" % [f.name, ctext, extra, f.desc], _build.bind(id))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(420, 52)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # 名字长的外星家具自动换行
		b.disabled = main.res.scrap < cost or main.res.alien < ac or not known

func _set_cat(c: String) -> void:
	cat = c
	refresh()

func _take_inv(k: int) -> void:
	_cancel_hold()
	var car: Node3D = main.car
	_hold(car.furn_inv[k], 0, {})
	car.furn_inv.remove_at(k)
	refresh()

func _build(id: String) -> void:
	var cost: float = F.FURN[id].cost
	var ac: float = F.FURN[id].get("alien", 0)
	if main.res.scrap < cost or main.res.alien < ac:
		return
	_cancel_hold()
	main.res.scrap -= cost
	main.res.alien -= ac
	main.say("造好了【%s】，点车厢地板放下" % F.FURN[id].name)
	_hold(id, 0, {})
	refresh()

# ---------------- 拿着家具 ----------------
func _hold(id: String, r: int, from: Dictionary) -> void:
	hold_id = id
	hold_r = r
	hold_from = from
	if ghost:
		ghost.queue_free()
	ghost = F.build(id)
	main.car.zones[0].root.add_child(ghost)
	ghost.visible = false
	_update_ghost()

func _cancel_hold() -> void:
	if hold_id == "":
		return
	var car: Node3D = main.car
	if not hold_from.is_empty():
		car.place_furn(hold_id, hold_from.i, hold_from.j, hold_from.r, hold_from.get("z", 0))
	else:
		car.furn_inv.append(hold_id)
	_drop_ghost()

func _drop_ghost() -> void:
	hold_id = ""
	hold_from = {}
	if ghost:
		ghost.queue_free()
		ghost = null

func _rotate() -> void:
	if hold_id != "":
		hold_r = (hold_r + 1) % 4
		_update_ghost()

func _store() -> void:
	if hold_id == "":
		return
	main.car.furn_inv.append(hold_id)
	main.say("【%s】收进仓库了" % F.FURN[hold_id].name)
	_drop_ghost()
	refresh()

# 墙上的东西：自动转到背靠最近的车壁，并且贴过去
func _snap_wall() -> void:
	if hold_id == "" or F.layer(hold_id) in ["", "floor"] or cell.x < 0:
		return
	var zn: Dictionary = main.car.zones[zone]
	var ds := [cell.y, cell.x, int(zn.rows) - 1 - cell.y, int(zn.cols) - 1 - cell.x]
	hold_r = ds.find(ds.min())
	var s := F.size_of(hold_id, hold_r)
	match hold_r:
		0:
			cell.y = s.y / 2
		1:
			cell.x = s.x / 2
		2:
			cell.y = int(zn.rows) - s.y + s.y / 2
		3:
			cell.x = int(zn.cols) - s.x + s.x / 2
	if hold_r % 2 == 0:
		cell.x = clampi(cell.x, s.x / 2, maxi(s.x / 2, int(zn.cols) - s.x + s.x / 2))
	else:
		cell.y = clampi(cell.y, s.y / 2, maxi(s.y / 2, int(zn.rows) - s.y + s.y / 2))

func _anchor() -> Vector2i:
	var s := F.size_of(hold_id, hold_r)
	return Vector2i(cell.x - s.x / 2, cell.y - s.y / 2)

func _update_ghost() -> void:
	if ghost == null:
		return
	var car: Node3D = main.car
	var a := _anchor()
	var inside: bool = cell.x >= 0
	ghost.visible = inside
	if not inside:
		return
	# 鬼影挪到鼠标所在的区域（主车厢 / 挂车）
	var root: Node3D = car.zones[zone].root
	if ghost.get_parent() != root:
		ghost.get_parent().remove_child(ghost)
		root.add_child(ghost)
	var ok: bool = car.can_place(hold_id, a.x, a.y, hold_r, null, zone)
	ghost.position = car.furn_center(hold_id, a.x, a.y, hold_r, zone) + Vector3(0, 0.02, 0)
	ghost.rotation.y = hold_r * PI / 2.0
	var m := ghost_mat_ok if ok else ghost_mat_bad
	for mi in ghost.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# 鼠标在车厢地板的哪一格
func _mouse_cell(pos: Vector2) -> Vector2i:
	var car: Node3D = main.car
	var cam: Camera3D = main.cam.cam
	# 每个区域的地板各试一次，落在哪个区域的格子里就是哪个
	for z in car.zones.size():
		var zn: Dictionary = car.zones[z]
		var root: Node3D = zn.root
		var floor_y: float = root.to_global(Vector3(0, car.FLOOR_Y, 0)).y
		var hit = Plane(Vector3.UP, floor_y).intersects_ray(cam.project_ray_origin(pos), cam.project_ray_normal(pos))
		if hit == null:
			continue
		var c: Vector2i = car.cell_of(root.to_local(hit), z)
		if c.x >= 0 and c.y >= 0 and c.x < zn.cols and c.y < zn.rows:
			zone = z
			return c
	return Vector2i(-99, -99)

func _unhandled_input(e: InputEvent) -> void:
	if not visible:
		return
	if e is InputEventMouseMotion:
		cell = _mouse_cell(e.position)
		_snap_wall()
		_update_ghost()
	elif e is InputEventMouseButton and e.pressed:
		cell = _mouse_cell(e.position)
		_snap_wall()
		if e.button_index == MOUSE_BUTTON_LEFT:
			_click()
			get_viewport().set_input_as_handled()
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			_rotate()
			get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_T:
				_rotate()
			KEY_DELETE, KEY_BACKSPACE:
				_store()
			KEY_B, KEY_ESCAPE:
				close_ui()
		get_viewport().set_input_as_handled()

func _click() -> void:
	var car: Node3D = main.car
	if hold_id != "":
		var a := _anchor()
		if cell.x >= 0 and car.can_place(hold_id, a.x, a.y, hold_r, null, zone):
			car.place_furn(hold_id, a.x, a.y, hold_r, zone)
			main.say("放好了【%s】" % F.FURN[hold_id].name)
			_drop_ghost()
			refresh()
		else:
			main.say("这里放不下（撞到别的家具或车壁了），换个地方或按 T 转个方向")
		return
	if cell.x < 0:
		return
	var e: Dictionary = car.furn_at(cell, zone)
	if e.is_empty():
		return
	# 拿起来挪位置
	if car.hero.use_e == e:
		car.hero.interrupt()
	if car.pet and car.pet.use_e == e:
		car.pet._end("")
	car.remove_furn(e)
	_hold(e.id, e.r, {"i": e.i, "j": e.j, "r": e.r, "z": e.z})
	refresh()

# 测试用：直接摆
func test_place(id: String, i: int, j: int, r: int) -> bool:
	return main.car.can_place(id, i, j, r) and not main.car.place_furn(id, i, j, r).is_empty()
