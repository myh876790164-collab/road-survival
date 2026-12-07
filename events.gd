# 公路随机事件和路障（照网页版 rdRandomEvent / rdCheckObstacles / rdEmergencyRepair / rdHike）
# 每开几百米，前面路边会出现一件事：翻倒的废车、挥红布求救的人、流动商人、降落伞补给箱、坠落的外星探测器，或者收音机收到信号。
# 开着「自动停车」会自己停下来问你；关了的话开到旁边按 F。补给箱开车撞上去就捡到。
# 路障：挡住一两条车道（自动驾驶会自己换道躲开）或整条路（只能撞过去：车受伤、减速；有撞角就没事）。
extends Node3D

const LP = preload("res://scripts/lp.gd")
const D = preload("res://scripts/data.gd")
const Vehicles = preload("res://scripts/vehicles.gd")
const ShowCar = preload("res://scripts/show_car.gd")
const Looks = preload("res://scripts/looks.gd")
const Clothes = preload("res://scripts/clothes.gd")
const Monster = preload("res://scripts/monster.gd")

const NAMES := {"wreck": "翻倒的废车", "distress": "求救的人", "trader": "流动商人", "drop": "补给箱", "alien": "外星探测器"}
const COLS := {"wreck": "ffb060", "distress": "ff8a7a", "trader": "ffe08a", "drop": "a7f070", "alien": "73eff7"}
const LANES := [-3.5, 0.0, 3.5]

var main: Node
var next_ev := 350.0       # 再开多少米出下一件事
var next_ob := 500.0       # 再开多少米出下一处路障
var last_x := 0.0
var evs: Array = []        # {kind, x, z, node, done, seen}
var obs: Array = []        # {x, lanes, node}
var stopping := {}         # 正在为它停车
var stuck_t := 0.0         # 车动不了多久了
var force := ""            # 测试：只出这种事件
var t := 0.0

func clear_all() -> void:
	for e in evs + obs:
		if is_instance_valid(e.node):
			e.node.queue_free()
	evs.clear()
	obs.clear()
	if not stopping.is_empty():
		stopping = {}
		main.car.locked = false

func _physics_process(dt: float) -> void:
	if not main.started or main.over or main.dun.active:
		visible = false
		return
	visible = true
	t += dt
	var cx: float = main.car.position.x
	var moved := clampf(cx - last_x, 0.0, 50.0)
	last_x = cx
	next_ev -= moved
	next_ob -= moved
	if next_ev <= 0.0:
		next_ev = randf_range(450.0, 850.0)
		_spawn_event(cx)
	if next_ob <= 0.0:
		next_ob = randf_range(260.0, 620.0)
		if main.car.dist > 800.0:
			_spawn_block(cx + 95.0)
	_tick_events(cx, dt)
	_tick_blocks(cx)

# 前面 80 米左右找一个离建筑远一点的地方
func _free_x(cx: float) -> float:
	if force != "":
		return cx + 34.0
	for k in 8:
		var x := cx + 85.0 + k * 9.0
		var ok := true
		for b in main.road.buildings.values():
			if absf(b.x - x) < 26.0:
				ok = false
		if ok:
			return x
	return -1.0

func _spawn_event(cx: float) -> void:
	var km: float = main.car.dist / 1000.0
	var w := {"trader": 2.5 + main.car.trade_bonus * 15.0, "drop": 2.5, "wreck": 3.0, "radio": 1.5, "distress": 2.0}
	if km > 2.0:
		w["alien"] = 1.2
	var tot := 0.0
	for k in w:
		tot += w[k]
	var r := randf() * tot
	var kind := "wreck"
	for k in w:
		r -= w[k]
		if r <= 0.0:
			kind = k
			break
	if force != "":
		kind = force
	if kind == "radio":
		_radio()
		return
	var x := _free_x(cx)
	if x < 0.0:
		next_ev = 60.0   # 这一片建筑太密，再开一会儿
		return
	var side := 1.0 if randf() < 0.5 and force == "" else -1.0
	var e := {"kind": kind, "x": x, "z": side * (6.4 if kind == "drop" else 9.0), "done": false, "t": 0.0, "arms": []}
	e.node = Node3D.new()
	add_child(e.node)
	e.node.position = Vector3(x, 0, e.z)
	call("_mk_" + kind, e, side)
	var l: Label3D = main.dun._label3d(e.node, NAMES[kind], 3.4 if kind != "drop" else 2.0, Color(COLS[kind]))
	e.lbl = l
	evs.append(e)

# ---------------- 外观 ----------------
func _smoke(p: Node3D, pos: Vector3, col: Color) -> void:
	var s := CPUParticles3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.22
	bm.height = 0.4
	bm.radial_segments = 10
	bm.rings = 3
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = m
	s.mesh = bm
	s.amount = 18
	s.lifetime = 3.0
	s.preprocess = 3.0
	s.local_coords = false
	s.direction = Vector3(0.2, 1, 0)
	s.spread = 12.0
	s.gravity = Vector3(0.3, 0.2, 0)
	s.initial_velocity_min = 0.8
	s.initial_velocity_max = 1.5
	var cv := Curve.new()
	cv.max_value = 4.0
	cv.add_point(Vector2(0, 0.6))
	cv.add_point(Vector2(1, 1.9))
	s.scale_amount_curve = cv
	var gr := Gradient.new()
	gr.set_color(0, Color(col, 0.55))
	gr.set_color(1, Color(col, 0.0))
	s.color_ramp = gr
	s.position = pos
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(s)

func _person(p: Node3D, pos: Vector3, yaw: float) -> Array:
	var h := Node3D.new()
	h.position = pos
	h.rotation.y = yaw
	p.add_child(h)
	var lk: String = Looks.for_person("ev%d" % randi())
	return Looks.build(h, Clothes.dress(lk, Clothes.default_wear(lk))).arms

func _car(p: Node3D, id: String) -> Node3D:
	var c := ShowCar.new()
	c.veh_id = id
	p.add_child(c)
	Vehicles.build(c, id)
	return c

func _mk_wreck(e: Dictionary, side: float) -> void:
	var c := _car(e.node, ["pickup", "courier", "icecream"].pick_random())
	c.position = Vector3(0, 2.35, side * 1.6)   # 四轮朝天
	c.rotation = Vector3(PI + 0.12, randf_range(-0.5, 0.5), 0.06)
	_smoke(e.node, Vector3(1.4, 1.6, side * 1.4), Color("3a3634"))
	for k in 9:   # 散了一地的碎片
		LP.box(e.node, Vector3(randf_range(0.15, 0.5), 0.06, randf_range(0.1, 0.35)), Vector3(randf_range(-3.5, 3.5), 0.05, randf_range(-1.2, 1.2) * side), [Color("6a6a6e"), Color("8a4a2a"), Color("2e2c2a")][k % 3], Vector3(0, randf() * 3.0, 0))
	LP.cyl(e.node, 0.42, 0.3, Vector3(-2.8, 0.16, -side * 0.4), Color("26221e"), Vector3.ZERO, 12)
	LP.box(e.node, Vector3(3.2, 0.02, 1.6), Vector3(0.3, 0.035, 0), Color("2a2420"))   # 油渍

func _mk_distress(e: Dictionary, side: float) -> void:
	var c := _car(e.node, "pickup" if randf() < 0.5 else "courier")
	c.position = Vector3(-3.2, 0, side * 1.2)
	c.rotation.y = side * 0.25
	_smoke(e.node, Vector3(-1.0, 1.4, side * 0.9), Color("b8b4ac"))
	e.arms = _person(e.node, Vector3(1.0, 0, 0), side * PI / 2.0 + 0.5)
	var cl := Node3D.new()   # 手里的红布
	cl.position = Vector3(0, -0.5, 0)
	e.arms[0].add_child(cl)
	LP.box(cl, Vector3(0.03, 0.7, 0.03), Vector3(0, -0.2, 0), Color("8a6a48"))
	LP.box(cl, Vector3(0.5, 0.36, 0.02), Vector3(0.26, -0.42, 0), Color("e03a2a"), Vector3.ZERO, 0.3)
	LP.box(e.node, Vector3(0.5, 0.35, 0.35), Vector3(2.0, 0.18, side * 0.4), Color("8a6440"))

func _mk_trader(e: Dictionary, side: float) -> void:
	var c := _car(e.node, "trike")
	c.position = Vector3(-1.5, 0, side * 1.0)
	# 挂满杂货 + 遮阳棚 + 小摊
	for k in 6:
		LP.box(e.node, Vector3(0.45, 0.4, 0.4), Vector3(-3.4 + k * 0.5, 2.3 + (k % 2) * 0.12, side * 1.0), [Color("c84a3a"), Color("4a7a4a"), Color("b8905c"), Color("4a6a9a")][k % 4], Vector3(0, k * 0.4, 0))
	for k in 5:
		LP.box(e.node, Vector3(0.5, 0.05, 1.5), Vector3(1.0 + k * 0.5, 2.15, 0), Color("e8e0cc") if k % 2 else Color("d8503a"), Vector3(0.12 * side, 0, 0))
	for x in [0.85, 3.2]:
		LP.box(e.node, Vector3(0.06, 2.1, 0.06), Vector3(x, 1.05, side * 0.65), Color("8a6a48"))
		LP.box(e.node, Vector3(0.06, 2.1, 0.06), Vector3(x, 1.05, -side * 0.65), Color("8a6a48"))
	LP.box(e.node, Vector3(2.2, 0.75, 0.6), Vector3(2.0, 0.38, -side * 0.3), Color("8a6440"))
	for k in 7:
		LP.box(e.node, Vector3(0.2, 0.18, 0.2), Vector3(1.15 + k * 0.28, 0.84, -side * 0.3), Color.from_hsv(k * 0.13, 0.55, 0.85), Vector3(0, k, 0))
	e.arms = _person(e.node, Vector3(2.0, 0, side * 0.35), side * PI / 2.0)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(2.0, 1.9, 0)
	lamp.light_color = Color("ffc070")
	lamp.omni_range = 5.0
	lamp.light_energy = 1.2
	e.node.add_child(lamp)

func _mk_drop(e: Dictionary, _side: float) -> void:
	e.z = LANES.pick_random()
	e.node.position = Vector3(e.x, 26.0, e.z)   # 从天上慢慢飘下来
	LP.box(e.node, Vector3(1.1, 0.9, 1.1), Vector3(0, 0.45, 0), Color("6a7a4a"))
	for s in [-1, 1]:
		LP.box(e.node, Vector3(1.14, 0.94, 0.12), Vector3(0, 0.45, s * 0.3), Color("3a4430"))
	LP.box(e.node, Vector3(0.4, 0.4, 0.02), Vector3(0, 0.5, 0.56), Color("e8e0cc"))
	var ch := Node3D.new()
	e.node.add_child(ch)
	e.chute = ch
	for k in 8:   # 降落伞：一圈红白布
		var a := k * TAU / 8.0
		LP.box(ch, Vector3(1.15, 0.05, 1.0), Vector3(cos(a) * 0.95, 4.2, sin(a) * 0.95), Color("e8503a") if k % 2 else Color("f0e8d8"), Vector3(0, -a, -0.45))
		LP.box(ch, Vector3(0.02, 3.2, 0.02), Vector3(cos(a) * 0.9, 2.5, sin(a) * 0.9), Color("d8d0b8"), Vector3(sin(a) * 0.4, 0, -cos(a) * 0.4))
	LP.box(ch, Vector3(1.1, 0.05, 1.1), Vector3(0, 4.45, 0), Color("f0e8d8"), Vector3(0, 0.4, 0))
	LP.cyl(e.node, 1.1, 0.03, Vector3(0, 0.03, 0), Color("a7f070"), Vector3.ZERO, 16, -1.0, 1.5)
	_smoke(e.node, Vector3(0.5, 0.9, 0.4), Color("e8503a"))

func _mk_alien(e: Dictionary, side: float) -> void:
	for k in 8:   # 砸出来的土坑
		var a := k * TAU / 8.0
		LP.ball(e.node, randf_range(0.5, 0.8), Vector3(cos(a) * 1.9, 0.0, side * 1.6 + sin(a) * 1.5), Color("7a5c48"), Vector3(1.2, 0.6, 1.0), 0.0, 5)
	LP.ball(e.node, 1.0, Vector3(0, 0.5, side * 1.6), Color("4a4278"), Vector3(1.2, 0.8, 1.2), 0.0, 8)
	e.core = LP.ball(e.node, 0.5, Vector3(0, 1.1, side * 1.6), Color("73eff7"), Vector3.ONE, 4.0, 8)
	for k in 3:
		var a := k * TAU / 3.0
		LP.cyl(e.node, 0.12, 1.8, Vector3(cos(a) * 1.2, 0.9, side * 1.6 + sin(a) * 1.2), Color("6a5a9a"), Vector3(-sin(a) * 0.5, 0, cos(a) * 0.5), 5, 0.02)
	LP.cyl(e.node, 0.12, 40.0, Vector3(0, 20, side * 1.6), Color(0.45, 0.94, 0.97), Vector3.ZERO, 6, -1.0, 2.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := OmniLight3D.new()
	l.position = Vector3(0, 1.6, side * 1.2)
	l.light_color = Color("73eff7")
	l.omni_range = 9.0
	l.light_energy = 3.0
	e.node.add_child(l)

# ---------------- 每帧 ----------------
func near_event() -> Dictionary:
	for e in evs:
		if not e.done and e.kind != "drop" and absf(e.x - main.car.position.x) < 12.0:
			return e
	return {}

# 按 F：停车处理旁边的事件
func interact() -> bool:
	var e := near_event()
	if e.is_empty() or not stopping.is_empty():
		return not stopping.is_empty()
	stopping = e
	main.car.locked = true
	return true

func _tick_events(cx: float, dt: float) -> void:
	var car: Node3D = main.car
	for e in evs.duplicate():
		if e.x < cx - 45.0:
			if is_instance_valid(e.node):
				e.node.queue_free()
			evs.erase(e)
			continue
		e.t += dt
		e.lbl.visible = not e.done
		match e.kind:
			"distress":
				if not e.done:
					e.arms[0].rotation.z = 2.6 + sin(t * 7.0) * 0.5
			"trader":
				e.arms[1].rotation.z = 2.4 + sin(t * 5.0) * 0.3 if fmod(t, 4.0) < 1.5 else 0.0
			"alien":
				e.core.scale = Vector3.ONE * (1.0 + sin(t * 4.0) * 0.12)
			"drop":
				var n: Node3D = e.node
				if n.position.y > 0.0:
					n.position.y = maxf(0.0, n.position.y - 5.5 * dt)
					n.rotation.z = sin(t * 1.6) * 0.1 * minf(1.0, n.position.y)
				elif is_instance_valid(e.chute):   # 落地：伞塌到一边
					e.chute.rotation.z = move_toward(e.chute.rotation.z, 1.4, dt * 1.2)
					e.chute.scale.y = move_toward(e.chute.scale.y, 0.5, dt * 0.6)
				if not e.done and n.position.y < 1.5 and absf(e.x - cx) < 4.0 and absf(e.z - car.position.z) < 2.6:
					_pick_drop(e)
	if not stopping.is_empty():
		if car.speed < 0.3:
			var e := stopping
			stopping = {}
			e.done = true
			_open(e)
		return
	# 自动停车 / 挂机
	if car.broken or car.hero.outside or not main.pending_search.is_empty() or not main.arm_b.is_empty():
		return
	for e in evs:
		if e.done or e.kind == "drop":
			continue
		var ahead: float = e.x - cx
		if main.afk:
			if absf(ahead) < 4.0:
				e.done = true
				_open(e)
				return
		elif main.auto_stop and ahead < car.speed * car.speed / 40.0 + 2.0 and ahead > -8.0:
			stopping = e
			car.locked = true
			main.say("前面有【%s】，停车看看" % NAMES[e.kind])
			return

# 时间过去几小时
func _hours(h: float) -> void:
	main.time_of_day += h / 24.0
	if main.time_of_day >= 1.0:
		main.time_of_day -= 1.0
		main.day += 1

func _gain(k: String, n: int) -> String:
	var r: Dictionary = main.res
	if k == "fuel":
		n = mini(n, int(main.car.fuel_cap - r.fuel))
	elif k == "power":
		n = mini(n, int(main.car.power_cap() - r.power))
	n = maxi(0, n)
	r[k] += n
	return "%s +%d" % [D.RES[k].name, n] if n > 0 else D.RES[k].name + "装不下了"

func _part(chance: float, bonus := 0) -> String:
	if randf() > chance:
		return ""
	var pid: String = D.random_part()
	var it := {"id": pid, "t": D.clamp_tier(pid, D.roll_tier(main.car.dist / 1000.0, bonus, false))}
	main.car.inv.append(it)
	return "改装件【%s】" % D.item_name(it)

func _fun(n: float) -> void:
	var h = main.car.hero
	h.needs.fun = clampf(h.needs.fun + n, 0.0, 100.0)

func _ambush(x: float, z: float) -> void:
	for k in randi_range(4, 6):
		var m := Monster.new()
		m.setup(main, main._pick_kind(main.car.dist / 1000.0))
		m.position = Vector3(x + randf_range(4, 10), 0, z + randf_range(-4, 4))
		main.monsters.add_child(m)

func _pick_drop(e: Dictionary) -> void:
	e.done = true
	var ks := ["food", "water", "med", "ammo", "fuel", "scrap"]
	ks.shuffle()
	var got := [_gain(ks[0], randi_range(5, 14) if ks[0] != "med" else randi_range(2, 4)), _gain(ks[1], randi_range(4, 9) if ks[1] != "med" else randi_range(1, 3))]
	var p := _part(0.35)
	if p != "":
		got.append(p)
	main.say("捡到补给箱：" + "、".join(got))
	LP.burst(main.fx, e.node.global_position + Vector3(0, 0.6, 0), Color("a7f070"), 26, 6.0, 0.14)
	e.node.visible = false
	main.save_game()

func _radio() -> void:
	_fun(6.0)
	main.say("收音机：" + ["「……这里是绿洲城广播，我们还在，一直往东开……」", "「……今天的天气：辐射指数偏高，请幸存者减少外出……」", "传来一首老歌，主角跟着哼了起来。", "「……有人在吗？有人在吗……」信号断了。", "「……铁颅帮昨晚又抢了两辆车，走夜路的朋友小心……」"].pick_random())

func _go_on(text: String) -> void:
	main.car.locked = false
	if text != "":
		main.say(text)
	main.save_game()

func _open(e: Dictionary) -> void:
	var r: Dictionary = main.res
	match e.kind:
		"wreck":
			main.ask("路边的废车\n一辆翻倒的车横在路边，看起来还没被人拆过。", [
				["拆点改装件（花 2 小时）", func():
					_hours(2.0)
					var got := [_gain("scrap", randi_range(6, 15))]
					var p := _part(0.7)
					if p != "":
						got.append(p)
					_go_on("拆完废车：" + "、".join(got)), true],
				["抽点油（花 1 小时）", func():
					_hours(1.0)
					_go_on("从废车里抽出：" + _gain("fuel", randi_range(5, 14)))],
				["不管它", func(): _go_on("")],
			])
		"distress":
			var rich: bool = r.food >= 10.0 and r.water >= 10.0
			main.ask("求救信号\n「我的车坏了，求你分我一点水和食物吧！」", [
				["给 3 食物 + 3 水" + ("" if r.food >= 3.0 and r.water >= 3.0 else "（不够）"), func():
					if r.food < 3.0 or r.water < 3.0:
						_go_on("你自己也没多少吃的了，只好抱歉地摇摇头")
						return
					r.food -= 3.0
					r.water -= 3.0
					_fun(15.0)
					var p := _part(0.6, 1)
					_go_on("对方千恩万谢，" + ("送了你" + p if p != "" else "挥手送你离开") + "（心情 +15）"), rich],
				["下车看看", func():
					if randf() < 0.5:
						_ambush(e.x, e.z)
						_go_on("是个陷阱！埋伏的怪物冲了出来")
					else:
						_fun(8.0)
						_go_on("主角帮忙修好了车，对方塞来谢礼：%s、%s" % [_gain("ammo", randi_range(8, 16)), _gain("scrap", randi_range(4, 9))])],
				["小心有诈，开走", func():
					_fun(-5.0)
					_go_on("后视镜里那个人越来越小……（心情 -5）"), not rich],
			])
		"trader":
			if main.afk:
				main.say("【挂机】路过一个流动商人，没停")
				return
			main.ask("流动商人\n一辆挂满杂货的三轮车停在路边。「朋友，要不要看看货？只收零件。」", [
				["看看货", func():
					_go_on("")
					main.open_trade("流动商人")],
				["不用了，谢谢", func(): _go_on("「一路平安！」"), true],
			])
		"alien":
			main.ask("外星探测器\n土坑里躺着一个发光的小东西，一下一下地发出脉冲信号。", [
				["过去拆开它", func():
					var got := [_gain("alien", randi_range(2, 5)), _gain("power", randi_range(8, 20))]
					var bad := randf() < 0.5
					if bad:
						_ambush(e.x, e.z)
					e.core.visible = false
					_go_on("拆开探测器：%s%s" % ["、".join(got), "。信号引来了一群怪！" if bad else ""]), true],
				["太危险了，走", func(): _go_on("")],
			])

# ---------------- 路障 ----------------
func _spawn_block(x: float) -> void:
	for b in main.road.buildings.values():
		if absf(b.x - x) < 14.0:
			next_ob = 40.0
			return
	var full: bool = randf() < 0.18 and main.car.dist > 2500.0
	var lanes: Array = LANES.duplicate()
	lanes.shuffle()
	lanes = lanes if full else lanes.slice(0, 1 if randf() < 0.6 else 2)
	var n := Node3D.new()
	n.position.x = x
	add_child(n)
	for z in lanes:
		var g := Node3D.new()
		g.position.z = z
		n.add_child(g)
		match randi() % 4:
			0:   # 水泥墩
				for k in 2:
					LP.box(g, Vector3(0.6, 0.5, 1.4), Vector3(0, 0.25, -0.75 + k * 1.5), Color("a8a49a"), Vector3(0, randf_range(-0.2, 0.2), 0))
					LP.box(g, Vector3(0.35, 0.4, 1.4), Vector3(0, 0.65, -0.75 + k * 1.5), Color("b4b0a6"))
					LP.box(g, Vector3(0.37, 0.14, 0.5), Vector3(0, 0.68, -0.75 + k * 1.5), Color("d8503a"))
			1:   # 轮胎堆
				for k in 7:
					LP.cyl(g, 0.45, 0.28, Vector3((k % 2) * 0.5 - 0.2, 0.15 + (k / 4) * 0.29, -1.1 + (k % 4) * 0.75), Color("2a2622"), Vector3(0, k, 0.08 * (k % 3)), 12)
			2:   # 拒马
				for k in 3:
					for a in [0.8, -0.8]:
						LP.box(g, Vector3(0.12, 1.9, 0.12), Vector3(0, 0.65, -1.1 + k * 1.1), Color("7a5a3a"), Vector3(0, 0, a))
				LP.box(g, Vector3(0.14, 0.14, 2.8), Vector3(0, 0.66, 0), Color("6a4a30"))
				LP.box(g, Vector3(0.03, 0.03, 2.9), Vector3(0.2, 1.0, 0), Color("a8a8a8"))
			3:   # 废车壳
				LP.box(g, Vector3(1.7, 0.7, 2.9), Vector3(0, 0.5, 0), Color("8a4a2a"), Vector3(0, 0.15, 0.04))
				LP.box(g, Vector3(1.4, 0.55, 1.5), Vector3(0, 1.1, 0.1), Color("6a3a24"), Vector3(0, 0.15, 0.04))
				LP.box(g, Vector3(1.44, 0.35, 1.1), Vector3(0, 1.12, 0.1), Color("1e2226"), Vector3(0, 0.15, 0.04))
	LP.box(n, Vector3(0.08, 1.1, 0.08), Vector3(-9.0, 0.55, 5.7), Color("8a8a82"))   # 前方路障警示牌
	LP.box(n, Vector3(0.05, 0.6, 0.6), Vector3(-9.0, 1.3, 5.7), Color("f0b030"), Vector3(PI / 4, 0, 0), 0.4)
	obs.append({"x": x, "lanes": lanes, "node": n})

func _tick_blocks(cx: float) -> void:
	var car: Node3D = main.car
	for o in obs.duplicate():
		if o.x < cx - 45.0:
			o.node.queue_free()
			obs.erase(o)
			continue
		if o.lanes.is_empty():
			continue
		var ahead: float = o.x - cx
		# 自动驾驶：提前换到没堵的车道
		if car.auto and ahead > 0.0 and ahead < 22.0 + car.speed and _blocked(o, car.target_lane):
			var best := 99.0
			for z in LANES:
				if not _blocked(o, z) and absf(z - car.position.z) < absf(best - car.position.z):
					best = z
			if best < 90.0:
				car.target_lane = best
		if ahead < car.V.front + 0.5 and ahead > car.V.rear:
			for z in o.lanes.duplicate():
				if absf(z - car.position.z) < 1.45 + car.V.hw and car.hover <= 0.0:
					_crash(o, z)

func _blocked(o: Dictionary, z: float) -> bool:
	for q in o.lanes:
		if absf(q - z) < 1.0:
			return true
	return false

func _crash(o: Dictionary, z: float) -> void:
	var car: Node3D = main.car
	var p := Vector3(o.x, 0.6, z)
	o.lanes.erase(z)
	for g in o.node.get_children():
		if absf(g.position.z - z) < 0.1 and g.get_child_count() > 0:
			g.queue_free()
	LP.burst(main.fx, p, Color("a8a49a"), 34, 8.0, 0.26)
	LP.burst(main.fx, p, Color("6a4a30"), 18, 6.0, 0.18)
	main.snd.play("crash")
	if car.speed < 2.0:
		return
	var cut := clampf(car.ram_bonus * 0.6 + car.ramguard, 0.0, 1.0)   # 有撞角 / 推土铲就推得开
	if cut < 1.0:
		car.take_damage(16.0 * (1.0 + car.dist / 20000.0) * (1.0 - cut))
	car.speed *= lerpf(0.45, 0.92, cut)
	car.shake = maxf(car.shake, 0.25)
	main.say("撞开了路障" + ("（撞角挡住了冲击）" if cut >= 0.5 else "，车受了伤！装个撞角会好很多"))

# ---------------- 走投无路时的兜底（不会卡死） ----------------
# 车瘫了又没零件 / 没油没电又没建筑可搜：按 F 选
func stuck_text() -> String:
	var car: Node3D = main.car
	if car.hero.outside:
		return ""
	if car.broken and main.res.scrap < car.repair_cost():
		return "零件不够修车！按 F 想想办法"
	if not car.broken and no_energy() and car.speed < 0.5 and main.nearby_building().is_empty():
		return "开不动了！按 F 想想办法"
	return ""

func no_energy() -> bool:
	var car: Node3D = main.car
	if car.free_energy:
		return false
	if car.V.has("electric") or car.eng_electric > 0.0:
		return main.res.power <= 0.0
	return car.fuel_pct > -1.0 and main.res.fuel <= 0.0

func ask_stuck() -> void:
	var car: Node3D = main.car
	var n: Dictionary = car.hero.needs
	var opts: Array = []
	if car.broken:
		opts.append(["应急抢修（花 8 小时，饱食 -25、精力 -15，修到三成耐久）", func():
			_hours(8.0)
			n.hunger = maxf(5.0, n.hunger - 25.0)
			n.energy = maxf(5.0, n.energy - 15.0)
			car.hp = maxf(car.hp, car.max_hp * 0.3)
			car.broken = false
			for m in main.monsters.get_children():   # 熬了一整夜，怪物早就散了
				m.queue_free()
			main.say("拆东墙补西墙，忙了 8 小时，把车凑合修好了")
			main.save_game(), true])
	opts.append(["徒步搜寻（花 6 小时，饱食 -20、精力 -20，可能受伤）", func():
		_hours(6.0)
		n.hunger = maxf(5.0, n.hunger - 20.0)
		n.energy = maxf(5.0, n.energy - 20.0)
		var got := [_gain("scrap", randi_range(6, 15)), _gain("fuel", randi_range(5, 12))]
		if car.V.has("electric") or car.eng_electric > 0.0:
			got.append(_gain("power", randi_range(15, 30)))
		var hurt := ""
		if randf() < 0.35:
			var d := randi_range(8, 18)
			car.hero.hp = maxf(5.0, car.hero.hp - d)
			hurt = "，路上被怪物抓伤（血 -%d）" % d
		main.say("徒步在附近搜了 6 小时：" + "、".join(got) + hurt)
		main.save_game(), not car.broken])
	opts.append(["再等等", func(): pass])
	main.ask("走投无路了\n" + ("车瘫在路上，零件也不够。" if car.broken else "没有能源了，附近也没有建筑。"), opts)
