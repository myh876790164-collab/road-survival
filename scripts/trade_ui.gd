# 交易界面（聊天室里商人开张时点「交易」）：照网页版 rdPanelTrade —— 只收零件
# 买：改装件、家具、物资；卖：物资、改装件。东西通过「系统传送」直接送到车上。游戏暂停。
extends Control

const D = preload("res://scripts/data.gd")
const F = preload("res://scripts/furniture.gd")
const Clothes = preload("res://scripts/clothes.gd")
const PRICES := {"fuel": 3, "food": 3, "water": 2, "med": 7, "ammo": 1}

var main: Node
var title: Label
var info: Label
var list: VBoxContainer
var goods: Array = []     # 这次商人带的货 [{kind: part/furn, it/id, price, sold}]
var disc := 0.0           # 折扣（冰淇淋车、扬声器）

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
	panel.offset_left = -400
	panel.offset_right = 400
	panel.offset_top = -320
	panel.offset_bottom = 320
	add_child(panel)
	main.fit(panel, 760)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	title = main._label(head, 22, Color("ffd860"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close: Button = main._btn(head, "离开", close_ui)
	close.custom_minimum_size = Vector2(100, 38)
	info = main._label(vb, 16, Color("f0d8a8"))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	sc.add_child(list)

# 商人来了：随机带几件货
func open(who: String) -> void:
	var car: Node3D = main.car
	disc = minf(0.3, car.trade_bonus)
	goods.clear()
	var km: float = car.dist / 1000.0
	for i in 4:
		var pid: String = D.random_part()
		var t := D.clamp_tier(pid, D.roll_tier(km, 0, false))
		goods.append({"kind": "part", "it": {"id": pid, "t": t}, "price": roundi(D.craft_cost(t).scrap * 1.5 * (1.0 - disc)), "sold": false})
	for i in 2:
		var fid: String = F.ORDER.pick_random()
		var f: Dictionary = F.FURN[fid]
		if f.get("alien", 0) > 0 or f.has("need_path"):
			continue
		goods.append({"kind": "furn", "id": fid, "price": roundi(maxf(4.0, f.cost * 1.6) * (1.0 - disc)), "sold": false})
	var cid := Clothes.roll(["market", "military", "lab", "electro", "furnstore"].pick_random(), km, 1)
	if cid != "":
		goods.append({"kind": "cloth", "id": cid, "price": roundi(6.0 * Clothes.get_item(cid).tier * (1.0 - disc)), "sold": false})
	title.text = who + "（系统传送）"
	visible = true
	get_tree().paused = true
	refresh()

func close_ui() -> void:
	visible = false
	get_tree().paused = false
	main.save_game()

func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
		close_ui()
		get_viewport().set_input_as_handled()

func _row(text: String, btn: String, can: bool, col: Color, cb: Callable) -> void:
	var row := HBoxContainer.new()
	list.add_child(row)
	var l: Label = main._label(row, 15, col)
	l.text = text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var b: Button = main._btn(row, btn, func():
		cb.call()
		refresh())
	b.custom_minimum_size = Vector2(110, 36)
	b.disabled = not can

func _head(t: String) -> void:
	var l: Label = main._label(list, 17, Color("ffd860"))
	l.text = t

func refresh() -> void:
	var r: Dictionary = main.res
	var car: Node3D = main.car
	info.text = "这里只收零件。你有 %d 零件。%s" % [int(r.scrap), ("（你的车让商人给了 %d%% 折扣）" % int(disc * 100)) if disc > 0.0 else ""]
	for ch in list.get_children():
		ch.queue_free()
	_head("出售的东西")
	for g in goods:
		if g.sold:
			continue
		if g.kind == "part":
			var it: Dictionary = g.it
			_row("【%s】%s" % [D.item_name(it), D.PARTS[it.id].desc], "买 %d" % g.price, r.scrap >= g.price, Color(D.TIERS[it.t].col), func():
				r.scrap -= g.price
				car.inv.append(it)
				g.sold = true
				main.say("买下了【%s】，按 G 装上" % D.item_name(it)))
		elif g.kind == "cloth":
			var it: Dictionary = Clothes.get_item(g.id)
			_row("衣服【%s】%s" % [it.name, Clothes.desc(g.id)], "买 %d" % g.price, r.scrap >= g.price, Color(D.TIERS[it.tier].col), func():
				r.scrap -= g.price
				main.car.hero.add_cloth(g.id)
				g.sold = true
				main.say("买下了衣服【%s】，按 L 换上" % it.name))
		else:
			var f: Dictionary = F.FURN[g.id]
			_row("家具【%s】%s" % [f.name, f.desc], "买 %d" % g.price, r.scrap >= g.price, Color("f4e6c8"), func():
				r.scrap -= g.price
				car.furn_inv.append(g.id)
				g.sold = true
				main.say("买下了家具【%s】，按 B 摆" % f.name))
	_head("买物资（零件换）")
	for k in ["fuel", "food", "water", "med", "ammo"]:
		var n := 10 if k == "ammo" else 5
		var price := int(ceil(PRICES[k] * n * (1.0 - disc)))
		_row("%s ×%d（你有 %d）" % [D.RES[k].name, n, int(r[k])], "买 %d" % price, r.scrap >= price and not (k == "fuel" and r.fuel + n > car.fuel_cap), Color("f4e6c8"), func():
			r.scrap -= price
			r[k] += n)
	_head("卖物资（换零件）")
	for k in ["food", "water", "med", "ammo", "fuel"]:
		var n := 10 if k == "ammo" else 5
		var price := int(floor(PRICES[k] * n * 0.5 * (1.0 + disc)))
		_row("%s ×%d" % [D.RES[k].name, n], "卖 +%d" % price, r[k] >= n, Color("f4e6c8"), func():
			r[k] -= n
			r.scrap += price)
	_head("卖改装件")
	var seen := {}
	for it in car.inv:
		var key := "%s|%d" % [it.id, it.t]
		if seen.has(key):
			continue
		seen[key] = true
		var price := roundi(D.scrap_value(it).scrap * 1.5 * (1.0 + disc))
		_row("【%s】" % D.item_name(it), "卖 +%d" % price, true, Color(D.TIERS[it.t].col), func():
			car.inv.erase(it)
			r.scrap += price)
