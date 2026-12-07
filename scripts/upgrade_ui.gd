# 车辆升级界面（按 U 或点「升级」）：经验条、升级按钮；第一次升级三选一路线，之后显示这条路线每一级解锁什么。
# 打开时游戏暂停。路线一旦选了就不能换（选的时候要点两下确认）。
extends Control

const VPath = preload("res://scripts/vpath.gd")

var main: Node
var title: Label
var xp_lbl: Label
var xp_bar: ProgressBar
var body: VBoxContainer
var confirm_path := ""   # 点了一下「选这条」，再点一下才确定

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.06, 0.04, 0.03, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", main.panel_style())
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -600
	panel.offset_right = 600
	panel.offset_top = -335
	panel.offset_bottom = 335
	add_child(panel)
	main.fit(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	title = main._label(head, 24, Color("ffd860"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close: Button = main._btn(head, "关闭（U）", close_ui)
	close.custom_minimum_size = Vector2(110, 38)
	xp_lbl = main._label(vb, 16, Color("e2b8ff"))
	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size = Vector2(0, 12)
	xp_bar.show_percentage = false
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color("c27bd6")
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	xp_bar.add_theme_stylebox_override("fill", fg)
	xp_bar.add_theme_stylebox_override("background", bg)
	vb.add_child(xp_bar)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	sc.add_child(body)

func open() -> void:
	confirm_path = ""
	visible = true
	get_tree().paused = true
	refresh()

func close_ui() -> void:
	visible = false
	get_tree().paused = false

func refresh() -> void:
	var car: Node3D = main.car
	var lv: int = car.vlv
	var path: String = car.vpath
	title.text = "车辆升级 · %s Lv%d%s" % [car.V.name, lv, ("　" + VPath.PATHS[path].name + "「" + VPath.PATHS[path].nick + "」") if path != "" else ""]
	if lv >= VPath.MAX_LV:
		xp_lbl.text = "已经满级（Lv%d）了！这辆车已经是完全体的末世战车。" % lv
		xp_bar.max_value = 1
		xp_bar.value = 1
	else:
		var nd := VPath.need(lv)
		xp_lbl.text = "车辆经验 %d / %d（打怪、打副本都能攒）%s" % [int(car.vxp), nd, "　—— 经验够了，可以升级！" if car.vxp >= nd else ""]
		xp_bar.max_value = nd
		xp_bar.value = minf(car.vxp, nd)
	for c in body.get_children():
		c.queue_free()
	if path == "":
		_choose_view()
	else:
		_path_view(path)

# 还没选路线：三张卡
func _choose_view() -> void:
	var car: Node3D = main.car
	var ready: bool = car.vxp >= VPath.need(1)
	var tip: Label = main._label(body, 17, Color("ffd860") if ready else Color("c8b89a"))
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.text = "第一次升级要选一条进化路线，选了以后不能换。" + ("选一条吧！" if ready else "（经验攒够 %d 才能选，先看看三条路线）" % VPath.need(1))
	var row := BoxContainer.new()
	row.vertical = main.portrait
	row.add_theme_constant_override("separation", 10)
	body.add_child(row)
	for id in VPath.ORDER:
		var P: Dictionary = VPath.PATHS[id]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _card_style(Color(P.col)))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)
		var n: Label = main._label(cv, 22, Color(P.col))
		n.text = "%s\n「%s」" % [P.name, P.nick]
		var d: Label = main._label(cv, 15)
		d.text = P.desc
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(340, 0)
		var pe: Label = main._label(cv, 14, Color("a7f070"))
		pe.text = P.per
		pe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pe.custom_minimum_size = Vector2(340, 0)
		var ul: Label = main._label(cv, 14, Color("c8b89a"))
		var lines: Array = []
		for u in P.unlocks:
			lines.append("Lv%d %s：%s" % [u[0], u[1], u[2]])
		ul.text = "\n".join(lines)
		ul.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ul.custom_minimum_size = Vector2(340, 0)
		if ready:
			var pid: String = id
			var b: Button = main._btn(cv, "确定选它？（选了不能换）" if confirm_path == id else "选这条路线，升到 Lv2", func():
				if confirm_path == pid:
					main.car.upgrade(pid)
					confirm_path = ""
				else:
					confirm_path = pid
				refresh())
			b.custom_minimum_size = Vector2(0, 46)
			if confirm_path == id:
				b.modulate = Color(1.4, 1.2, 0.7)

# 选好路线以后：每一级解锁什么、升级按钮
func _path_view(path: String) -> void:
	var car: Node3D = main.car
	var P: Dictionary = VPath.PATHS[path]
	var lv: int = car.vlv
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	body.add_child(top)
	var info: Label = main._label(top, 16, Color(P.col))
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var bn: Dictionary = VPath.bonus(path, lv)
	info.text = "%s\n%s\n现在的加成：%s" % [P.desc, P.per, _bonus_text(bn)]
	if lv < VPath.MAX_LV:
		var ok: bool = car.vxp >= VPath.need(lv)
		var b: Button = main._btn(top, "升级到 Lv%d" % (lv + 1), func():
			main.car.upgrade("")
			refresh())
		b.custom_minimum_size = Vector2(170, 56)
		b.disabled = not ok
		if ok:
			b.modulate = Color(1.3, 1.2, 0.8)
	for u in P.unlocks:
		var got: bool = lv >= u[0]
		var l: Label = main._label(body, 16, Color(P.col) if got else Color("8a8070"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.text = "%s Lv%d【%s】%s%s" % ["✔" if got else "　", u[0], u[1], u[2], "" if u.size() > 3 and u[3] else "（后续开放）"]

func _bonus_text(b: Dictionary) -> String:
	var a: Array = []
	if b.get("hp", 0.0) > 0.0:
		a.append("耐久 +%d%%" % roundi(b.hp * 100))
	if b.get("regen", 0.0) > 0.0:
		a.append("每分钟自愈 %.1f" % b.regen)
	if b.get("ram", 0.0) > 0.0:
		a.append("撞怪 +%d%%" % roundi(b.ram * 100))
	if b.get("dr", 0.0) > 0.0:
		a.append("减伤 +%d%%" % roundi(b.dr * 100))
	if b.get("speed", 0.0) > 0.0:
		a.append("速度 +%d%%" % roundi(b.speed * 100))
	if b.get("shield", 0.0) > 0.0:
		a.append("护盾 %d" % int(b.shield))
	if b.get("gen", 0.0) > 0.0:
		a.append("每分钟发电 +%.1f" % (b.gen * 60.0))
	if b.get("space", 0.0) > 0.0:
		a.append("车内空间 +%d%%" % roundi(b.space * 100))
	if b.get("fuel", 0.0) < 0.0:
		a.append("油耗 %d%%" % roundi(b.fuel * 100))
	if int(b.get("comfort", 0)) > 0:
		a.append("舒适 +%d" % int(b.comfort))
	if b.get("hover", 0.0) > 0.0:
		a.append("悬浮")
	return "、".join(a) if not a.is_empty() else "（还没有）"

func _card_style(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.1, 0.07, 0.05, 0.9)
	s.border_color = c
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.set_content_margin_all(10)
	return s

func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and (e.physical_keycode == KEY_ESCAPE or e.physical_keycode == KEY_U):
		close_ui()
		get_viewport().set_input_as_handled()
