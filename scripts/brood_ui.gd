# 虫巢界面（外星生物路线 Lv3 起，按 J 或点「虫巢」）：生物质、虫子数量和上限、孵化队列；每个品种能孵化、进化。
# 打开时游戏暂停（孵化队列也停）。
extends Control

const Brood = preload("res://scripts/brood.gd")

var main: Node
var title: Label
var info: Label
var body: VBoxContainer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.06, 0.03, 0.6)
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
	panel.offset_top = -320
	panel.offset_bottom = 320
	add_child(panel)
	main.fit(panel, 760)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	title = main._label(head, 24, Color("9be05a"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close: Button = main._btn(head, "关闭（J）", close_ui)
	close.custom_minimum_size = Vector2(110, 38)
	info = main._label(vb, 16, Color("d8e8c0"))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	sc.add_child(body)

func open() -> void:
	visible = true
	get_tree().paused = true
	refresh()

func close_ui() -> void:
	visible = false
	get_tree().paused = false
	main.save_game()

func refresh() -> void:
	var car: Node3D = main.car
	title.text = "虫巢 · %s「异巢」Lv%d" % [car.V.name, car.vlv]
	var q := ""
	if not car.hatch_q.is_empty():
		var parts: Array = []
		for i in car.hatch_q.size():
			var h: Dictionary = car.hatch_q[i]
			var K: Dictionary = Brood.KINDS[h.k]
			parts.append("%s %d%%" % [K.name, int(float(h.t) / float(K.time) * 100.0)] if i == 0 else String(K.name))
		q = "\n正在孵：" + " → ".join(parts)
	var pool: bool = car.has_furn("hatchpool")
	info.text = "生物质 %d（打怪掉落，孵化池每分钟产 2）　虫子 %d / %d 只（车辆升级能养更多）%s%s" % [
		int(main.res.bio), car.brood_total(), Brood.cap(car.vlv), q,
		"" if pool else "\n⚠ 车里还没摆孵化池：孵不了虫子（按 B 布置车内，在仓库里找「孵化池」）"]
	if car.vlv >= 10:
		info.text += "\n虫后已经诞生：孵化速度 ×2、虫子上限 +2，虫群风暴一次孵 6 只"
	for c in body.get_children():
		c.queue_free()
	for k in Brood.ORDER:
		var K: Dictionary = Brood.KINDS[k]
		var open_lv: bool = car.vlv >= int(K.lv)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _card_style(Color(K.col).lightened(0.3) if open_lv else Color("5a5040")))
		body.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)
		var l: Label = main._label(row, 16, Color("e8f0d0") if open_lv else Color("8a8070"))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var lv: int = car.brood_lv(k)
		var stat := ""
		if K.dmg > 0.0:
			stat = "血量 %d、咬一口 %d" % [int(Brood.max_hp(k, lv)), int(Brood.dmg(k, lv))]
		else:
			stat = "血量 %d" % int(Brood.max_hp(k, lv))
		if not open_lv:
			l.text = "【%s】车辆 Lv%d 解锁\n%s" % [K.name, K.lv, K.desc]
		elif not K.ready:
			l.text = "【%s】（下一步开放）\n%s" % [K.name, K.desc]
		else:
			l.text = "【%s】现有 %d 只 · 进化 %d / %d 级 · %s%s\n%s" % [K.name, car.brood_n(k), lv, Brood.MAX_EVO, stat, _status(k), K.desc]
		if not open_lv or not K.ready:
			continue
		var kk: String = k
		var hb: Button = main._btn(row, "孵一只\n生物质 %d" % K.cost, func():
			var e: String = main.car.queue_hatch(kk)
			if e != "":
				main.say(e)
			refresh())
		hb.custom_minimum_size = Vector2(120, 56)
		if k == "flyer":
			var home: int = car.live_bugs("flyer")
			var fb: Button = main._btn(row, "派去远征\n在家 %d 只" % home, func():
				var e: String = main.car.send_flyer()
				if e != "":
					main.say(e)
				refresh())
			fb.custom_minimum_size = Vector2(120, 56)
			fb.disabled = home <= 0
		hb.disabled = not pool or car.brood_total() >= Brood.cap(car.vlv) or main.res.bio < float(K.cost)
		if lv < Brood.MAX_EVO:
			var c2 := Brood.evo_cost(lv)
			var eb: Button = main._btn(row, "进化到 %d 级\n生物质 %d" % [lv + 1, c2], func():
				var e: String = main.car.evolve(kk)
				if e != "":
					main.say(e)
				refresh())
			eb.custom_minimum_size = Vector2(130, 56)
			eb.disabled = main.res.bio < float(c2)

# 每种虫子现在在干什么
func _status(k: String) -> String:
	var car: Node3D = main.car
	match k:
		"worker":
			var busy: int = car.brood_n("worker") - car.idle_workers()
			return "\n· 正在搜建筑 %d 只（路边有没搜过的建筑会自己爬过去，车不用停）" % maxi(0, busy)
		"flyer":
			if car.expeds.is_empty():
				return "\n· 都在家（在车上空盘旋，咬飞行怪）；远征 %d 秒，回不来的几率 %d%%" % [int(Brood.EXPED_TIME), roundi(Brood.exped_risk(car.brood_lv("flyer")) * 100.0)]
			var soon := 9999.0
			for e in car.expeds:
				soon = minf(soon, float(e.t))
			return "\n· 远征中 %d 只，最快 %d 秒后回来" % [car.expeds.size(), int(soon)]
		"tank":
			return "\n· 每只活着的巨甲虫让车少挨打 10%（最多 30%）"
		"acid":
			return "\n· 趴在车顶，射程 14 米"
	return ""

func _card_style(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.08, 0.1, 0.06, 0.9)
	s.border_color = c
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.set_content_margin_all(10)
	return s

func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and (e.physical_keycode == KEY_ESCAPE or e.physical_keycode == KEY_J):
		close_ui()
		get_viewport().set_input_as_handled()
