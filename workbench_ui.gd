# 工作台界面（K 打开）：两页 —— 研究（学新东西）/ 制作（自己做改装件）
# 这里只是「下单」并付材料；真正干活的是主角：他有空时会自己走到工作台前敲敲打打，进度慢慢涨
extends Control

const D = preload("res://scripts/data.gd")
const Vehicles = preload("res://scripts/vehicles.gd")
const F = preload("res://scripts/furniture.gd")

var main: Node
var tab := "research"
var list: VBoxContainer
var info: Label
var btn_r: Button
var btn_c: Button
var craft_t := {}     # 每种改装件选中的品阶

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", main.panel_style())
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -420
	panel.offset_right = 420
	panel.offset_top = -320
	panel.offset_bottom = 320
	add_child(panel)
	main.fit(panel, 840)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	var title: Label = main._label(head, 24, Color("ffd860"))
	title.text = "工作台"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_r = main._btn(head, "研究", func(): _tab("research"))
	btn_c = main._btn(head, "制作", func(): _tab("craft"))
	var close: Button = main._btn(head, "关闭（K）", close_ui)
	for b in [btn_r, btn_c, close]:
		b.custom_minimum_size = Vector2(100, 38)
	info = main._label(vb, 16, Color("f0d8a8"))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(800, 0)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	sc.add_child(list)

func open() -> void:
	visible = true
	get_tree().paused = true
	refresh()

func close_ui() -> void:
	visible = false
	get_tree().paused = false
	main.save_game()

func _unhandled_input(e: InputEvent) -> void:
	if not visible:
		return
	if e is InputEventKey and e.pressed and not e.echo and (e.physical_keycode == KEY_K or e.physical_keycode == KEY_ESCAPE):
		close_ui()
		get_viewport().set_input_as_handled()

func _tab(t: String) -> void:
	tab = t
	refresh()

func _res_line() -> String:
	var r: Dictionary = main.res
	var s := "零件 %d    外星晶体 %d    弹药 %d    燃油 %d    水 %d" % [int(r.scrap), int(r.alien), int(r.ammo), int(r.fuel), int(r.water)]
	return s

func refresh() -> void:
	var car: Node3D = main.car
	btn_r.modulate = Color(1.3, 1.15, 0.7) if tab == "research" else Color.WHITE
	btn_c.modulate = Color(1.3, 1.15, 0.7) if tab == "craft" else Color.WHITE
	for ch in list.get_children():
		ch.queue_free()
	var job: String = car.job_text()
	if car.best_bench().is_empty():
		info.text = "车里还没有工作台！按 B 用 12 零件造一个摆进车里，主角才能研究和制作。\n" + _res_line()
	else:
		info.text = ("主角有空时会自己去电脑前研究、去工作台制作。现在：%s" % (job if job != "" else "没有活")) + "\n" + _res_line()
	if tab == "research":
		_research_list()
	else:
		_ammo_row()
		_craft_list()
		_gear_list()
		_trailer_list()
		_fold_row()

# 手工造弹药（照网页版 rdMakeAmmo）
func _ammo_row() -> void:
	var b: Button = main._btn(list, "手工造弹药：4 零件 → 10 弹药（马上做好）", func():
		if main.res.scrap >= 4.0:
			main.res.scrap -= 4.0
			main.res.ammo += 10.0
			main.say("造好了 10 发弹药")
			refresh())
	b.custom_minimum_size = Vector2(300, 42)
	b.disabled = main.res.scrap < 4.0 or main.car.best_bench().is_empty()

func _research_list() -> void:
	var car: Node3D = main.car
	# 电脑状态 + 「让主角去研究」
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	list.add_child(top)
	var info: Label = main._label(top, 16, Color("9ff6ff"))
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var pc: Dictionary = car.best_pc()
	if pc.is_empty():
		info.text = "车里没有电脑：只能主角在工作台研究。造一台「旧笔记本电脑」（按 B 布置车内），有电时研究会自己慢慢算。"
		info.add_theme_color_override("font_color", Color("ffcd75"))
	else:
		info.text = "电脑：%s（研究速度 ×%.1f）。%s" % [F.FURN[pc.id].name, F.FURN[pc.id].pc,
			"没电了，电脑算不动！" if main.res.power <= 0.0 else "主角不在电脑前时，电脑自己按一半速度算。"]
	if not car.researching.is_empty():
		var gb: Button = main._btn(top, "让主角去研究", func():
			var why: String = car.hero.go_research()
			main.say(why if why != "" else "主角放下手上的事，去研究了")
			close_ui())
		gb.custom_minimum_size = Vector2(150, 44)
	for r in D.RESEARCH:
		if r.has("path") and r.path != car.vpath:
			continue   # 别的升级路线的研究
		var done: bool = car.learned.has(r.id)
		var row := HBoxContainer.new()
		list.add_child(row)
		var l: Label = main._label(row, 16)
		l.custom_minimum_size = Vector2(600, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var status := ""
		var col := Color("f4e6c8")
		if done:
			status = "✔ 已学会"
			col = Color("a7f070")
		elif not car.researching.is_empty() and car.researching.id == r.id:
			status = "研究中 %d%%" % int(car.researching.p / r.time * 100.0)
			col = Color("ffd860")
		elif r.has("need") and not car.learned.has(r.need):
			status = "要先学会【%s】" % D.research(r.need).name
			col = Color("8a8070")
		elif r.has("plv") and car.vlv < int(r.plv):
			status = "要车辆 Lv%d" % r.plv
			col = Color("8a8070")
		l.text = "【%s】%s\n%s    材料：%s    要干 %d 秒" % [r.name, ("  " + status) if status != "" else "", r.d, D.cost_text(r.cost), int(r.time)]
		l.add_theme_color_override("font_color", col)
		if not done and status == "":
			var b: Button = main._btn(row, "开始研究", _start_research.bind(r.id))
			b.custom_minimum_size = Vector2(150, 52)
			b.disabled = not car.researching.is_empty() or not car.can_afford(r.cost) or car.research_spot().is_empty()
			if not car.researching.is_empty():
				b.text = "一次只能研究一项"

func _craft_list() -> void:
	var car: Node3D = main.car
	var maxt: int = car.craft_tier_max()
	var l0: Label = main._label(list, 16, Color("c8b89a"))
	l0.text = "能做到的最高品阶：%s%s。做好的改装件放进仓库，按 G 装上。" % [D.TIERS[maxt].name, "（还能做外星品阶）" if car.can_alien_tier() else ""]
	if not car.crafts.is_empty():
		var q: Array = []
		for j in car.crafts:
			q.append(D.item_name({"id": j.id, "t": j.t}))
		var lq: Label = main._label(list, 16, Color("ffd860"))
		lq.text = "排队中：" + "、".join(q)
		lq.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for id in D.PARTS:
		var p: Dictionary = D.PARTS[id]
		if p.has("path") and p.path != car.vpath:
			continue   # 别的升级路线专属
		var row := HBoxContainer.new()
		list.add_child(row)
		var l: Label = main._label(row, 16)
		l.custom_minimum_size = Vector2(300, 0)
		if not car.knows_part(id):
			l.text = "【%s】还不会做（去研究）" % p.name
			l.add_theme_color_override("font_color", Color("8a8070"))
			continue
		l.text = "【%s】%s" % [p.name, p.desc]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var tiers: Array = range(1, maxt + 1)
		if car.can_alien_tier():
			tiers.append(6)
		var tr := D.tier_range(id)
		for t in tiers:
			if t < tr.x or t > tr.y:
				continue   # 这个型号做不出这个品阶
			var c := D.part_cost(id, t)
			var b: Button = main._btn(row, "%s\n%s" % [D.TIERS[t].name, D.cost_text(c)], _craft.bind(id, t))
			b.custom_minimum_size = Vector2(78, 52)
			b.add_theme_font_size_override("font_size", 13)
			b.add_theme_color_override("font_color", Color(D.TIERS[t].col))
			b.disabled = not car.can_afford(c) or car.best_bench().is_empty()

func _gear_list() -> void:
	var car: Node3D = main.car
	var l0: Label = main._label(list, 17, Color("ffd860"))
	l0.text = "随身装备（品阶固定）"
	for id in D.HAND.keys() + D.SUIT.keys():
		var g: Dictionary = D.gear(id)
		var row := HBoxContainer.new()
		list.add_child(row)
		var l: Label = main._label(row, 15)
		l.custom_minimum_size = Vector2(620, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if not car.knows_gear(id):
			l.text = "【%s·%s】还不会做（去研究）" % [D.TIERS[g.t].name, g.name]
			l.add_theme_color_override("font_color", Color("8a8070"))
			continue
		var c := D.craft_cost(g.t)
		l.text = "【%s·%s】%s    材料：%s" % [D.TIERS[g.t].name, g.name, D.gear_desc(id), D.cost_text(c)]
		l.add_theme_color_override("font_color", Color(D.TIERS[g.t].col))
		var b: Button = main._btn(row, "制作", _craft_gear.bind(id))
		b.custom_minimum_size = Vector2(100, 44)
		b.disabled = not car.can_afford(c) or car.best_bench().is_empty()

func _trailer_list() -> void:
	var car: Node3D = main.car
	var l0: Label = main._label(list, 17, Color("ffd860"))
	l0.text = "挂车"
	for tid in Vehicles.TRAILER_ORDER:
		var t: Dictionary = Vehicles.TRAILERS[tid]
		var row := HBoxContainer.new()
		list.add_child(row)
		var l: Label = main._label(row, 15)
		l.custom_minimum_size = Vector2(620, 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if not car.knows_trailer(tid):
			l.text = "【%s】还不会做（去研究）" % t.name
			l.add_theme_color_override("font_color", Color("8a8070"))
			continue
		l.text = "【%s】%s    材料：%s" % [t.name, t.d, D.cost_text(t.cost)]
		var b: Button = main._btn(row, "制作", _craft_trailer.bind(tid))
		b.custom_minimum_size = Vector2(100, 44)
		b.disabled = not car.can_afford(t.cost) or car.best_bench().is_empty()

# 空间折叠货舱模块（学会「空间折叠理论」后能做）
func _fold_row() -> void:
	var car: Node3D = main.car
	var l0: Label = main._label(list, 17, Color("ffd860"))
	l0.text = "空间折叠"
	var row := HBoxContainer.new()
	list.add_child(row)
	var l: Label = main._label(row, 15)
	l.custom_minimum_size = Vector2(620, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not car.learned.has("xspace"):
		l.text = "【空间折叠货舱模块】还不会做（去研究「空间折叠理论」）"
		l.add_theme_color_override("font_color", Color("8a8070"))
		return
	l.text = "【空间折叠货舱模块】在改装界面「使用」：车内空间撑大一级（最多 3 级），车内换成银白科技舱；电单车会进化成电动三轮车    材料：%s" % D.cost_text(car.FOLD_COST)
	var b: Button = main._btn(row, "制作", func():
		if car.queue_fold():
			main.say("排进制作队列：【空间折叠货舱模块】")
		refresh())
	b.custom_minimum_size = Vector2(100, 44)
	b.disabled = not car.can_afford(car.FOLD_COST) or car.best_bench().is_empty()

func _craft_trailer(tid: String) -> void:
	if main.car.queue_trailer(tid):
		main.say("排进制作队列：【%s】" % Vehicles.TRAILERS[tid].name)
	refresh()

func _craft_gear(id: String) -> void:
	if main.car.queue_gear(id):
		main.say("排进制作队列：【%s】" % D.gear(id).name)
	refresh()

func _start_research(id: String) -> void:
	if main.car.start_research(id):
		main.say("开始研究【%s】：%s" % [D.research(id).name, "主角有空会去电脑前研究，没人时电脑自己慢慢算" if not main.car.best_pc().is_empty() else "主角有空会去工作台研究"])
	refresh()

func _craft(id: String, t: int) -> void:
	if main.car.queue_craft(id, t):
		main.say("排进制作队列：【%s】" % D.item_name({"id": id, "t": t}))
	refresh()
