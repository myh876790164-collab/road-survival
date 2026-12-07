# 改装界面（G 打开）：左边是车上 8 个挂载点，点一个挂载点，右边列出仓库里能装在这里的改装件
extends Control

const D = preload("res://scripts/data.gd")
const Vehicles = preload("res://scripts/vehicles.gd")
const Consist = preload("res://scripts/consist.gd")

var main: Node
var sel := "roof_f"
var mode := "car"     # car 车辆改装 / gear 主角装备
var btn_car: Button
var btn_gear: Button
var left: VBoxContainer
var right: VBoxContainer
var stats: Label
var was_roof := false
var was_zoom := 19.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # 游戏暂停时界面还能用
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.25)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", main.panel_style())
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -790
	panel.offset_right = -20
	panel.offset_top = -290
	panel.offset_bottom = 290
	add_child(panel)
	main.fit(panel, 770, 0.6)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	var title: Label = main._label(head, 24, Color("ffd860"))
	title.text = "改装"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_car = main._btn(head, "车辆", func(): _mode("car"))
	btn_gear = main._btn(head, "主角装备", func(): _mode("gear"))
	btn_car.custom_minimum_size = Vector2(90, 38)
	btn_gear.custom_minimum_size = Vector2(110, 38)
	var close: Button = main._btn(head, "关闭（G）", close_ui)
	close.custom_minimum_size = Vector2(110, 38)
	stats = main._label(vb, 16, Color("f0d8a8"))
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats.custom_minimum_size = Vector2(740, 0)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(hb)
	var lsc := ScrollContainer.new()   # 挂载点多了，左边也能滚动
	lsc.custom_minimum_size = Vector2(270, 0)
	lsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hb.add_child(lsc)
	left = VBoxContainer.new()
	left.custom_minimum_size = Vector2(256, 0)
	lsc.add_child(left)
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hb.add_child(sc)
	right = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(right)

func open() -> void:
	visible = true
	get_tree().paused = true
	# 镜头拉近一点，车顶盖上，方便看装上去的样子
	was_roof = main.car.roof_open
	was_zoom = main.cam.want_dist
	main.car.roof_open = false
	main.cam.want_dist = 13.0
	main.cam.dist = 13.0
	main.cam.extra_h = 2.5   # 车往左挪，别被面板挡住
	main.cam.process_mode = Node.PROCESS_MODE_ALWAYS
	main.car.process_mode = Node.PROCESS_MODE_ALWAYS
	main.car.set_physics_process(false)
	refresh()

func close_ui() -> void:
	visible = false
	get_tree().paused = false
	main.car.show_marker("")
	main.car.roof_open = was_roof
	main.cam.want_dist = was_zoom
	main.cam.extra_h = 0.0
	main.cam.look_shift = Vector3.ZERO
	main.cam.process_mode = Node.PROCESS_MODE_INHERIT
	main.car.process_mode = Node.PROCESS_MODE_INHERIT
	main.car.set_physics_process(true)
	main.save_game()

func _unhandled_input(e: InputEvent) -> void:
	if not visible:
		return
	if e.is_action_pressed("garage") or e.is_action_pressed("ui_cancel"):
		close_ui()
		get_viewport().set_input_as_handled()

func _clear(c: Node) -> void:
	for ch in c.get_children():
		ch.queue_free()

func _mode(m: String) -> void:
	mode = m
	refresh()

func refresh() -> void:
	btn_car.modulate = Color(1.3, 1.15, 0.7) if mode == "car" else Color.WHITE
	btn_gear.modulate = Color(1.3, 1.15, 0.7) if mode == "gear" else Color.WHITE
	if mode == "gear":
		_gear_view()
	else:
		_car_view()

# ---------------- 主角装备 ----------------
func _gear_view() -> void:
	var car: Node3D = main.car
	var h: Node3D = car.hero
	car.show_marker("")
	stats.text = "主角下车搜东西时会拿着随身武器自动打靠近的怪；防护服减少受到的伤害，还能挡辐射和冻伤。\n血 %d / %d    零件 %d    弹药 %d" % [int(h.hp), int(h.max_hp()), int(main.res.scrap), int(main.res.ammo)]
	_clear(left)
	var lt: Label = main._label(left, 16, Color("c8b89a"))
	lt.text = "现在穿戴"
	for id in [h.hand, h.suit]:
		var g: Dictionary = D.gear(id)
		var l: Label = main._label(left, 16)
		l.text = "%s：【%s·%s】\n%s" % ["随身武器" if D.HAND.has(id) else "防护服", D.TIERS[g.t].name, g.name, D.gear_desc(id)]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(290, 0)
		_tier_col(l, g.t)
	_clear(right)
	var rt: Label = main._label(right, 18, Color("ffd860"))
	rt.text = "仓库里的装备"
	if car.gear.is_empty():
		var nl: Label = main._label(right, 16, Color("c8b89a"))
		nl.text = "还没有。去警察局、军事检查站、汽修厂、药店这些地方搜，或者在工作台研究后自己做。"
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var shown := {}
	var ids: Array = car.gear.duplicate()
	ids.sort_custom(func(a, b): return D.gear(a).t > D.gear(b).t)
	for id in ids:
		if shown.has(id):
			continue
		shown[id] = true
		var g: Dictionary = D.gear(id)
		var row := HBoxContainer.new()
		right.add_child(row)
		var n: int = car.gear.count(id)
		var b: Button = main._btn(row, "换上【%s·%s】%s\n%s" % [D.TIERS[g.t].name, g.name, " ×%d" % n if n > 1 else "", D.gear_desc(id)], _equip.bind(id))
		b.custom_minimum_size = Vector2(200, 58)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 14)
		_tier_col(b, g.t)
		var v := D.scrap_value({"id": id, "t": g.t})
		var db: Button = main._btn(row, "拆解\n+%d零件" % v.scrap, _dismantle_gear.bind(id))
		db.custom_minimum_size = Vector2(80, 58)

func _equip(id: String) -> void:
	main.car.equip_gear(id)
	main.say("换上了【%s】" % D.gear(id).name)
	refresh()

func _dismantle_gear(id: String) -> void:
	var v: Dictionary = main.car.dismantle_gear(id)
	main.say("拆了【%s】：零件 +%d%s" % [D.gear(id).name, v.scrap, "，外星晶体 +%d" % v.alien if v.has("alien") else ""])
	refresh()

# ---------------- 车辆改装 ----------------
func _car_view() -> void:
	var car: Node3D = main.car
	car.show_marker(sel if car.slot_pos.has(sel) else "")
	stats.text = "车耐久 %d / %d    撞怪伤害 +%d%%    武器 %d 件    油箱 %d    搜索收获 +%d%%    零件 %d\n仓库里的改装件：%s" % [
		int(car.hp), int(car.max_hp), int(car.ram_bonus * 100), car.weapons.size(), int(car.fuel_cap), int((car.loot_bonus + car.furn_sum("loot")) * 100),
		int(main.res.scrap), _inv_text()]
	_clear(left)
	# 空间折叠货舱模块：有的话在这里用
	if car.fold_items > 0 or car.fold_lv > 0:
		var fl: Label = main._label(left, 15, Color("73eff7"))
		fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fl.custom_minimum_size = Vector2(250, 0)
		fl.text = "空间折叠货舱 Lv%d（车内空间 ×%.1f）%s" % [car.fold_lv, car.FOLD_MUL[clampi(car.fold_lv, 0, 3)], ("　仓库里还有 %d 个模块" % car.fold_items) if car.fold_items > 0 else ""]
		if car.fold_items > 0 and car.fold_lv < 3:
			var ub: Button = main._btn(left, "使用折叠模块" + ("（电单车 → 电动三轮车）" if car.veh_id == "ebike" else ""), func():
				var r: String = car.use_fold()
				if r == "trike":
					close_ui()
					main.evolve_trike()
				elif r != "":
					main.say(r)
				else:
					refresh())
			ub.custom_minimum_size = Vector2(250, 44)
			ub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if car.vpath == "train" and car.vlv >= 3:   # 放在挂载点上面，好找
		var cb: Button = main._btn(left, "列车编组：%d / %d 节" % [car.consist.size(), Consist.cap(car.vlv)], _select.bind("__consist"))
		cb.custom_minimum_size = Vector2(250, 46)
		cb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		cb.add_theme_color_override("font_color", Color("ffb070"))
		if sel == "__consist":
			cb.modulate = Color(1.3, 1.15, 0.7)
	var lt: Label = main._label(left, 16, Color("c8b89a"))
	lt.text = "挂载点（点一个来改装）"
	for slot in car.slot_list():
		var s: Dictionary = D.SLOTS[slot]
		var cur: String = D.item_name(car.mounts[slot]) if car.mounts.has(slot) else "（空）"
		var b: Button = main._btn(left, "%s：%s" % [s.name, cur], _select.bind(slot))
		b.custom_minimum_size = Vector2(250, 46)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if car.mounts.has(slot):
			_tier_col(b, car.mounts[slot].t)
		if slot == sel:
			b.modulate = Color(1.3, 1.15, 0.7)
	var tb: Button = main._btn(left, "挂车：%s" % (car.trailer_data().name if car.trailer != "" else "（没挂）"), _select.bind("__trailer"))
	tb.custom_minimum_size = Vector2(250, 46)
	tb.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if sel == "__trailer":
		tb.modulate = Color(1.3, 1.15, 0.7)
	_clear(right)
	_frame_train(sel == "__consist" or sel.begins_with("gun"))
	if sel == "__trailer":
		_trailer_view()
		return
	if sel == "__consist":
		_consist_view()
		return
	if not car.slot_pos.has(sel):
		sel = car.slot_list()[0]
	var s2: Dictionary = D.SLOTS[sel]
	var rt: Label = main._label(right, 18, Color("ffd860"))
	rt.text = "%s（能装：%s改装件）" % [s2.name, D.KIND_NAMES[s2.kind]]
	if car.mounts.has(sel):
		var cur_it: Dictionary = car.mounts[sel]
		var cur_l: Label = main._label(right, 16)
		cur_l.text = "现在装着：%s —— %s（数值 ×%.1f）" % [D.item_name(cur_it), D.PARTS[cur_it.id].desc, D.TIERS[cur_it.t].mul]
		cur_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_tier_col(cur_l, cur_it.t)
		var ub: Button = main._btn(right, "拆下来放回仓库", _uninstall)
		ub.custom_minimum_size = Vector2(200, 40)
	# 仓库里能装在这里的改装件（同种同品阶的合成一行），品阶高的排前面
	var groups := {}
	for it in car.inv:
		if not D.fits(it.id, s2.kind):
			continue
		var key := "%s|%d" % [it.id, it.t]
		if not groups.has(key):
			groups[key] = {"it": it, "n": 0}
		groups[key].n += 1
	var keys := groups.keys()
	keys.sort_custom(func(a, b): return groups[a].it.t > groups[b].it.t)
	for key in keys:
		var g: Dictionary = groups[key]
		var it: Dictionary = g.it
		var row := HBoxContainer.new()
		right.add_child(row)
		var b: Button = main._btn(row, "装上【%s】%s\n%s（×%.1f）" % [D.item_name(it), " ×%d" % g.n if g.n > 1 else "", D.PARTS[it.id].desc, D.TIERS[it.t].mul], _install.bind(it))
		b.custom_minimum_size = Vector2(200, 58)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_tier_col(b, it.t)
		var v := D.scrap_value(it)
		var db: Button = main._btn(row, "拆解\n+%d零件%s" % [v.scrap, "\n+%d晶体" % v.alien if v.has("alien") else ""], _dismantle.bind(it))
		db.custom_minimum_size = Vector2(80, 58)
		if car.has_furn("smelter") and it.t < 5:
			var sb: Button = main._btn(row, "精炼\n%d%%升阶" % int(Consist.SMELT_CHANCE * 100), _smelt.bind(it))
			sb.custom_minimum_size = Vector2(80, 58)
	if groups.is_empty():
		var nl: Label = main._label(right, 16, Color("c8b89a"))
		nl.text = "仓库里没有能装在这里的改装件。\n去路边的汽修厂、警察局、加油站搜一搜吧！"
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# 装不到这个挂载点的改装件也能在这里拆
	var other: Array = []
	for it in car.inv:
		if not D.fits(it.id, s2.kind):
			other.append(it)
	if not other.is_empty():
		var ol: Label = main._label(right, 16, Color("c8b89a"))
		ol.text = "其他改装件（装不到这里，可以拆成零件）："
		for it in other:
			var v := D.scrap_value(it)
			var db: Button = main._btn(right, "拆解【%s】 +%d 零件%s" % [D.item_name(it), v.scrap, "、+%d 外星晶体" % v.alien if v.has("alien") else ""], _dismantle.bind(it))
			db.custom_minimum_size = Vector2(200, 36)
			db.alignment = HORIZONTAL_ALIGNMENT_LEFT
			db.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_tier_col(db, it.t)

func _smelt(it: Dictionary) -> void:
	main.say(main.car.smelt(it))
	refresh()

# ---------------- 列车编组（火车头路线） ----------------
# 镜头：看编组 / 炮车挂点时拉远、往车尾挪，整列车都看得到
func _frame_train(on: bool) -> void:
	var car: Node3D = main.car
	var n: int = car.consist.size() if on else 0
	main.cam.want_dist = 13.0 + n * 3.4
	main.cam.look_shift = Vector3(-n * 1.9, 0, 0)
	main.cam.extra_h = 2.5 + n * 0.75

func _consist_view() -> void:
	var car: Node3D = main.car
	car.show_marker("")
	var n: int = car.consist.size()
	var cap: int = Consist.cap(car.vlv)
	var rt: Label = main._label(right, 18, Color("ffb070"))
	rt.text = "列车编组 %d / %d 节%s" % [n, cap, "（升级能多挂）" if cap < Consist.MAX else ""]
	var il: Label = main._label(right, 15, Color("c8b89a"))
	il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	il.text = "超过 2 节，每多一节车速 -3%%（现在 -%d%%）。换类型 %d 零件，里面的家具和武器会收进仓库。" % [roundi(Consist.slow(n) * 100), Consist.CHANGE_COST]
	for i in n:
		var c: Dictionary = car.consist[i]
		var T: Dictionary = Consist.TYPES[c.type]
		var card := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color(T.col).darkened(0.55)
		st.border_color = Color(T.col).lightened(0.25)
		st.set_border_width_all(2)
		st.set_corner_radius_all(6)
		st.set_content_margin_all(7)
		card.add_theme_stylebox_override("panel", st)
		right.add_child(card)
		var vb := VBoxContainer.new()
		card.add_child(vb)
		var top := HBoxContainer.new()
		vb.add_child(top)
		var l: Label = main._label(top, 15)
		l.text = "第 %d 节【%s】%s" % [i + 1, T.name, T.d]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b1: Button = _small(top, "往前", func():
			car.move_carriage(i, -1)
			refresh())
		b1.disabled = i == 0
		var b2: Button = _small(top, "往后", func():
			car.move_carriage(i, 1)
			refresh())
		b2.disabled = i == n - 1
		_small(top, "拆掉\n+%d零件" % (Consist.build_cost(n - 1) / 2), func():
			car.remove_carriage(i)
			refresh())
		var row := HBoxContainer.new()
		vb.add_child(row)
		var cl: Label = main._label(row, 14, Color("c8b89a"))
		cl.text = "换成："
		for ty in Consist.ORDER:
			if ty == c.type:
				continue
			var T2: Dictionary = Consist.TYPES[ty]
			var b: Button = _small(row, T2.name if car.vlv >= int(T2.lv) else "%s Lv%d" % [T2.name, T2.lv], func():
				var e: String = car.set_carriage_type(i, ty)
				if e != "":
					main.say(e)
				refresh())
			b.disabled = car.vlv < int(T2.lv) or main.res.scrap < float(Consist.CHANGE_COST)
	if n < cap:
		var cost: int = Consist.build_cost(n)
		var bl: Label = main._label(right, 16, Color("ffd860"))
		bl.text = "造一节新车厢挂在最后面（%d 零件）：" % cost
		for ty in Consist.ORDER:
			var T2: Dictionary = Consist.TYPES[ty]
			var ok: bool = car.vlv >= int(T2.lv)
			var b: Button = main._btn(right, "造【%s】%s%s" % [T2.name, T2.d, "" if ok else "（车辆 Lv%d 解锁）" % T2.lv], func():
				var e: String = car.add_carriage(ty)
				main.say(e if e != "" else "新车厢【%s】挂上了" % T2.name)
				refresh())
			b.custom_minimum_size = Vector2(200, 44)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.add_theme_font_size_override("font_size", 14)
			b.disabled = not ok or main.res.scrap < float(cost)
	# 车间里的生产设备：产什么、开关
	var ids: Array = car.machines()
	if not ids.is_empty():
		var ml: Label = main._label(right, 16, Color("ffd860"))
		ml.text = "车间设备（点一下开 / 停）："
		for id in ids:
			var b: Button = main._btn(right, car.machine_text(id), func():
				car.shop_off[id] = not car.shop_off.get(id, false)
				refresh())
			b.custom_minimum_size = Vector2(200, 44)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.add_theme_font_size_override("font_size", 14)

func _small(p: Node, txt: String, f: Callable) -> Button:
	var b: Button = main._btn(p, txt, f)
	b.custom_minimum_size = Vector2(56, 36)
	b.add_theme_font_size_override("font_size", 13)
	return b

# ---------------- 挂车 ----------------
func _trailer_view() -> void:
	var car: Node3D = main.car
	car.show_marker("")
	var rt: Label = main._label(right, 18, Color("ffd860"))
	rt.text = "挂车（挂在车尾，有车厢的挂车里也能摆家具；%s）" % ("皮卡拖着不减速" if car.veh_id == "pickup" else "拖着会变慢、费油")
	rt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if car.trailer != "":
		var t: Dictionary = car.trailer_data()
		var l: Label = main._label(right, 16)
		l.text = "现在挂着：%s —— %s（车速 -%d%%）" % [t.name, t.d, int(car.tow_weight() * 100)]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var ub: Button = main._btn(right, "卸下来放回仓库（里面的家具收进家具仓库）", _unhitch)
		ub.custom_minimum_size = Vector2(380, 40)
	var shown := {}
	for tid in car.trl_inv:
		if shown.has(tid):
			continue
		shown[tid] = true
		var t: Dictionary = Vehicles.TRAILERS[tid]
		var n: int = car.trl_inv.count(tid)
		var b: Button = main._btn(right, "挂上【%s】%s\n%s%s" % [t.name, " ×%d" % n if n > 1 else "", t.d, "（车厢 %d × %d 格）" % [t.cols, t.rows] if t.cols > 0 else ""], _hitch.bind(tid))
		b.custom_minimum_size = Vector2(200, 58)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if car.trl_inv.is_empty():
		var nl: Label = main._label(right, 16, Color("c8b89a"))
		nl.text = "仓库里没有挂车。房车营地、废车场、农场、工厂、军事检查站、外星坠落舱有时能搜到，也可以在工作台研究「拖挂工程」后自己做。"
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _hitch(tid: String) -> void:
	main.car.hitch(tid)
	main.say("挂上了【%s】" % Vehicles.TRAILERS[tid].name)
	refresh()

func _unhitch() -> void:
	main.car.unhitch()
	main.say("挂车卸下来了")
	refresh()

# 按品阶给文字上色（破旧灰、普通绿、精良蓝、军用紫、传说金、外星青）
func _tier_col(c: Control, t: int) -> void:
	c.add_theme_color_override("font_color", Color(D.TIERS[t].col))

func _inv_text() -> String:
	var car: Node3D = main.car
	if car.inv.is_empty():
		return "没有"
	return "%d 个（点左边的挂载点，右边会列出能装的）" % car.inv.size()

func _select(slot: String) -> void:
	sel = slot
	refresh()

func _install(it: Dictionary) -> void:
	main.car.install(sel, it)
	main.say("装上了【%s】" % D.item_name(it))
	refresh()

func _dismantle(it: Dictionary) -> void:
	var v: Dictionary = main.car.dismantle(it)
	main.say("拆了【%s】：零件 +%d%s" % [D.item_name(it), v.scrap, "，外星晶体 +%d" % v.alien if v.has("alien") else ""])
	refresh()

func _uninstall() -> void:
	main.car.uninstall(sel)
	refresh()
