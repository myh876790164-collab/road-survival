# 对战里的对手：外面看是一只「怪」（你的武器、虫子、无人机都会打它），里面是一辆按对战数据搭出来的真车（car.gd 的 ghost 模式）
extends "res://scripts/monster.gd"

var g: Node3D          # 对手的车
var dun: Node
var lane := 0.0
var ox := 8.0          # 想开在你前面 / 后面多远
var plan_t := 3.0
var skill_t := 10.0
var bump_cd := 0.0
var pref := 12.0       # 喜欢的交战距离（按武器射程）
var ram_run := false   # 正冲过来撞你

func info() -> Dictionary:
	return {"name": "对手", "hp": 100.0, "dmg": 0.0, "spd": 0.0, "col": "5a5a5a", "glow": "ffb050", "heavy": true, "boss": true}

func _build() -> void:
	low = Node3D.new()
	add_child(low)

# 车尾（算上挂车、车厢）在车上的位置
static func tail(c: Node3D) -> float:
	var r: float = c.V.rear
	if c.trailer != "":
		r = minf(r, c.dust.position.x - 0.2)
	for q in c.carriages:
		r = minf(r, float(q.x) - c.CAR_L / 2.0)
	return r

func begin() -> void:
	var mr := 99.0
	for w in g.weapons:
		mr = minf(mr, float(w.def.range))
	pref = clampf(mr * 0.6, 7.0, 13.0)
	hp_max = g.max_hp
	hp = g.hp

func _physics_process(dt: float) -> void:
	anim_t += dt
	bump_cd -= dt
	if dmg_t > 0.0:
		dmg_t -= dt
		if dmg_t <= 0.0:
			_dmg_flush()
	var car: Node3D = main.car
	var want := 0.0
	if dun.phase == "run" and not dead and not car.broken:
		_think(dt, car)
		var mx: float = maxf(car.V.cruise * car._speed_mul(), g.V.cruise) * 1.55
		want = clampf(car.speed + (car.position.x + ox - g.position.x) * 0.8, 0.0, mx)
	g.speed = move_toward(g.speed, want, (6.0 if dead else 14.0) * dt)
	g.vz = clampf((lane - g.position.z) * 2.0, -4.0, 4.0) if g.speed > 1.0 else 0.0
	g.position.x += g.speed * dt
	g.position.z += g.vz * dt
	g.dist += g.speed * dt
	g.rotation.y = lerp_angle(g.rotation.y, -atan2(g.vz, maxf(g.speed, 3.0)), 1.0 - exp(-8.0 * dt))
	_contact(car)
	position = g.position
	hp = g.hp

# 每隔几秒换一种打法：跑前面 / 咬后面 / 并排；有撞角的会从后面撞你
func _think(dt: float, car: Node3D) -> void:
	plan_t -= dt
	var my_lane: float = clampf(round(car.position.z / 3.5) * 3.5, -3.5, 3.5)
	if plan_t <= 0.0:
		plan_t = randf_range(4.0, 7.0)
		ram_run = false
		var r := randf()
		if g.ram_bonus > 0.0 and r < 0.3 and g.position.x < car.position.x:
			ram_run = true
			plan_t = 5.0
		elif r < 0.5:
			ox = pref
		elif r < 0.8:
			ox = -pref
		else:
			ox = randf_range(-2.0, 2.0)
		lane = [-3.5, 0.0, 3.5].filter(func(x): return absf(x - my_lane) > 1.0).pick_random()
		if ram_run:   # 看准你现在的车道冲过来：换车道就能躲开
			lane = my_lane
			dun.note_t = 3.0
			dun.duel_note = "%s从后面冲过来撞你：快换车道！" % dun.duel.name
	if ram_run:
		ox = tail(car) - float(g.V.front) + 2.5
	elif absf(lane - my_lane) < 1.0:   # 你换到它这条道：让开
		lane = [-3.5, 0.0, 3.5].filter(func(x): return absf(x - my_lane) > 1.0 and absf(x - my_lane) < 4.0).pick_random()
	# 绝招：往你前面的路上砸几个红圈，看到就换车道 / 刹车 / 冲刺
	skill_t -= dt
	if skill_t <= 0.0:
		skill_t = randf_range(9.0, 13.0)
		var n: int = 2 + int(g.vlv / 4.0)
		dun.note_t = 2.5
		dun.duel_note = "%s放出【%s】：躲开地上的红圈！" % [dun.duel.name, {"bio": "酸液暴雨", "tech": "轨道打击", "train": "重炮覆盖"}.get(g.vpath, "火箭弹")]
		for k in n:
			dun._mark(car.position.x + car.speed * 1.8 + (k - (n - 1) / 2.0) * 6.0, car.position.z if k == 0 else [-3.5, 0.0, 3.5].pick_random(), 1.9, 1.8, "rocket")

# 两辆车碰上：分开，各掉一点血；撞的一方有撞角更疼
func _contact(car: Node3D) -> void:
	var f1: float = g.position.x + g.V.front - (car.position.x + tail(car))     # 对手车头超过你车尾多少
	var f2: float = car.position.x + car.V.front - (g.position.x + tail(g))     # 你车头超过对手车尾多少
	var dz: float = g.position.z - car.position.z
	var hz: float = g.V.hw + car.V.hw + 0.15
	if f1 <= 0.0 or f2 <= 0.0 or absf(dz) >= hz:
		return
	var px := minf(f1, f2)
	var pz := hz - absf(dz)
	var rear_end := px < 1.6 and px < pz * 2.0   # 追尾（不是侧面蹭）
	if bump_cd <= 0.0 and not dead and dun.phase == "run" and not dun.done:
		bump_cd = 1.6
		var i_hit: bool = f2 < f1 if rear_end else absf(car.vz) > absf(g.vz)   # 是你撞它
		var atk: Node3D = car if i_hit else g
		var vic: Node3D = g if i_hit else car
		var d: float = vic.max_hp * (0.055 if rear_end else 0.04) * (1.0 + minf(2.0, atk.ram_bonus))
		vic.take_damage(d)
		atk.take_damage(atk.max_hp * (0.012 if atk.ram_bonus > 0.0 else 0.03) * (1.0 - atk.ramguard))
		if i_hit:
			_dmg_num(d)
		car.shake = maxf(car.shake, 0.35)
		main.snd.play("thud", g.global_position)
		LP.burst(main.fx, (g.global_position + car.global_position) / 2.0 + Vector3(0, 0.9, 0), Color("ffcd75"), 14, 5.0, 0.08)
		if ram_run:
			plan_t = 0.0
		if g.broken:
			die()
	if rear_end:
		if f2 < f1:
			g.position.x += px + 0.05
			g.speed = maxf(g.speed, car.speed + 3.0)
		else:
			g.position.x -= px + 0.05
			g.speed = minf(g.speed, car.speed * 0.8)
	else:
		g.position.z = clampf(car.position.z + (1.0 if dz >= 0.0 else -1.0) * hz, -5.6, 5.6)
		lane = clampf(round(g.position.z / 3.5) * 3.5, -3.5, 3.5)

func hurt(dmg: float) -> void:
	if dead or dun.phase != "run" or dun.done:
		return
	var d: float = dmg * dun.duel_k
	g.take_damage(d)
	_dmg_num(d)
	if g.broken:
		die()

func hit_by_car(_dmg: float, _push: Vector3) -> void:
	pass   # 碰撞在 _contact 里算

func die() -> void:
	if dead:
		return
	dead = true
	_dmg_flush()
	main.snd.play("boom", global_position)
	for c in [Color("ff8a30"), Color("4a4038"), Color("ffd080")]:
		LP.burst(main.fx, global_position + Vector3(randf_range(-2, 2), 1.2, randf_range(-0.8, 0.8)), c, 26, 7.0, 0.22)
