# 衣柜（按 L 或点「衣柜」）：像车辆改装一样——左边是身上 8 个穿衣位置，点一个位置，右边列出收集到的、能穿在那里的衣服。
# 衣服要靠搜建筑、打副本、跟商人买来收集；人物本身（长相、发型、名字）开局定好不能换。多余的衣服可以拆成零件。
# 每件衣服有效果（款式决定加什么、品阶决定加多少），同风格穿够 4 件有套装效果；左下角显示合计。打开时游戏暂停，换上立刻生效。
extends Control

const Looks = preload("res://scripts/looks.gd")
const Clothes = preload("res://scripts/clothes.gd")
const D = preload("res://scripts/data.gd")

var main: Node
var slot := "top"
var pivot: Node3D
var model: Node3D
var title: Label
var progress: Label
var slot_list: VBoxContainer
var item_list: VBoxContainer
var item_head: Label
var sum_lbl: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.05, 0.03, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", main.panel_style())
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -580
	panel.offset_right = 580
	panel.offset_top = -330
	panel.offset_bottom = 330
	add_child(panel)
	main.fit(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	title = main._label(head, 22, Color("ffd860"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close: Button = main._btn(head, "关闭（L）", close_ui)
	close.custom_minimum_size = Vector2(110, 38)
	var hb := BoxContainer.new()
	main.flip(hb)
	hb.add_theme_constant_override("separation", 12)
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(hb)
	# ---- 左：3D 预览 + 收集进度 ----
	var left := VBoxContainer.new()
	hb.add_child(left)
	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(260, 470)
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
	cam.position = Vector3(5.0, 1.5, 1.8)
	cam.fov = 30.0
	sv.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(0, 0.8, 0))
	pivot = Node3D.new()
	pivot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sv.add_child(pivot)
	progress = main._label(left, 15, Color("c8b89a"))
	progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# ---- 中：8 个穿衣位置 ----
	var mid := VBoxContainer.new()
	mid.custom_minimum_size = Vector2(330, 0)
	if main.portrait:
		mid.custom_minimum_size.y = 470
		svc.custom_minimum_size.y = 320
	mid.add_theme_constant_override("separation", 6)
	hb.add_child(mid)
	var ml: Label = main._label(mid, 16, Color("ffd860"))
	ml.text = "身上穿的（点一个位置换衣服）"
	slot_list = VBoxContainer.new()
	slot_list.add_theme_constant_override("separation", 5)
	mid.add_child(slot_list)
	var ssc := ScrollContainer.new()   # 身上衣服的效果合计 + 套装进度
	ssc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ssc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mid.add_child(ssc)
	sum_lbl = main._label(ssc, 14, Color("a7f070"))
	sum_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sum_lbl.custom_minimum_size = Vector2(320, 0)
	# ---- 右：这个位置能穿的衣服 ----
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_child(right)
	item_head = main._label(right, 16, Color("ffd860"))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(sc)
	item_list = VBoxContainer.new()
	item_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item_list.add_theme_constant_override("separation", 4)
	sc.add_child(item_list)

func open() -> void:
	visible = true
	get_tree().paused = true
	refresh()

func close_ui() -> void:
	visible = false
	get_tree().paused = false
	main.ticker_key = ""
	main.save_game()

func _tier_col(id: String) -> Color:
	var it := Clothes.get_item(id)
	return Color(D.TIERS[it.get("tier", 1)].col) if not it.is_empty() else Color("94b0c2")

func refresh() -> void:
	var h: Node3D = main.car.hero
	title.text = "衣柜 · %s（%s）" % [main.chat.me, Looks.get_look(h.look).n]
	progress.text = "已收集 %d / %d 件衣服\n更多衣服在搜建筑、副本、商人那里" % [h.closet.size(), Clothes.all_ids().size()]
	var et := Clothes.eff_text(h.ce())
	var st := Clothes.set_text(h.wear)
	sum_lbl.text = "身上衣服的效果：\n" + (et if et != "" else "（没有）") + ("\n\n套装（同风格穿够 %d 件）：\n%s" % [Clothes.SET_NEED, st] if st != "" else "")
	# 位置列表
	for c in slot_list.get_children():
		c.queue_free()
	for s in Clothes.SLOTS:
		var id: String = h.wear.get(s, "")
		var txt := "%s：%s" % [Clothes.SLOT_NAMES[s], Clothes.get_item(id).name if id != "" else "（没穿）"]
		var ss: String = s
		var b: Button = main._btn(slot_list, txt, func():
			slot = ss
			refresh())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(320, 34)
		b.add_theme_color_override("font_color", _tier_col(id) if id != "" else Color("8a8070"))
		b.modulate = Color(1.3, 1.22, 0.85) if s == slot else Color.WHITE
	# 这个位置的衣服
	for c in item_list.get_children():
		c.queue_free()
	var cur: String = h.wear.get(slot, "")
	var mine := _owned_in(slot)
	item_head.text = "%s：收集到的（%d 种）" % [Clothes.SLOT_NAMES[slot], mine.size()]
	if cur != "":
		var off: Button = main._btn(item_list, "脱下【%s】" % Clothes.get_item(cur).name, func():
			h.set_wear(slot, "")
			refresh())
		off.custom_minimum_size = Vector2(0, 38)
	for id in mine:
		var it := Clothes.get_item(id)
		var n: int = h.closet[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		item_list.add_child(row)
		var l: Label = main._label(row, 15, Color(D.TIERS[it.tier].col))
		l.text = "【%s】%s\n%s" % [it.name, ("  ×%d" % n) if n > 1 else "", Clothes.desc(id)]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var wearing: bool = id == cur
		var iid: String = id
		var b: Button = main._btn(row, "穿着" if wearing else "穿上", func():
			h.set_wear(slot, iid)
			refresh())
		b.disabled = wearing
		b.custom_minimum_size = Vector2(70, 40)
		# 多余的（或者没穿着的）可以拆
		if n > 1 or not wearing:
			var v := Clothes.scrap_value(id)
			var db: Button = main._btn(row, "拆掉\n+%d零件" % v, func():
				h.remove_cloth(iid)
				main.res.scrap += v
				main.say("拆掉了【%s】，零件 +%d" % [Clothes.get_item(iid).name, v])
				refresh())
			db.custom_minimum_size = Vector2(80, 40)
			db.add_theme_font_size_override("font_size", 13)
	if mine.is_empty():
		var e: Label = main._label(item_list, 15, Color("a89878"))
		e.text = "这个位置还没有收集到衣服。去路边建筑搜一搜吧。"
	# 预览
	if model:
		model.queue_free()
	model = Node3D.new()
	pivot.add_child(model)
	Looks.build(model, h.dressed())

func _owned_in(s: String) -> Array:
	var h: Node3D = main.car.hero
	var a: Array = []
	for id in Clothes.all_ids():
		if h.closet.has(id) and Clothes.get_item(id).slot == s:
			a.append(id)
	a.sort_custom(func(x, y): return Clothes.get_item(x).tier > Clothes.get_item(y).tier)
	return a

func _process(dt: float) -> void:
	if visible and pivot:
		pivot.rotation.y += dt * 0.7

func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and (e.physical_keycode == KEY_ESCAPE or e.physical_keycode == KEY_L):
		close_ui()
		get_viewport().set_input_as_handled()
