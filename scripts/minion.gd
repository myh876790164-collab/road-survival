# 外星生物路线的虫子（品种见 brood.gd）。放在 main.fx 下面（不在 monsters 里，车载武器不会打它）。
# persistent = 虫巢（J）里孵的常驻虫子：有血量，会被打死（虫巢里少一只）；没打仗时慢慢回血。
# 不是 persistent 的是「虫群风暴」临时孵的战虫：活一会儿就化成一滩。
# 各品种：
#   warrior 战虫：跟车跑，扑上去咬地上的怪
#   worker  工虫：车上的 car._brood_tick 派它去搜路边建筑（start_job），搜完把东西背回车
#   acid    酸液虫：趴在车顶，远程吐酸（一小片）
#   flyer   飞虫：在车上空盘旋，咬飞行怪；能派去远征（car.send_flyer）
#   tank    巨甲虫：跑在车前面，专顶大怪；活着的巨甲虫让车少挨打
extends Node3D

const LP = preload("res://scripts/lp.gd")
const Brood = preload("res://scripts/brood.gd")
const D = preload("res://scripts/data.gd")

var main: Node
var kind := "warrior"
var evo := 1
var persistent := false
var hp := 40.0
var life := 30.0
var bite_cd := 0.0
var t := 0.0
var hurt_t := 0.0
var off := Vector3.ZERO     # 没事时跟在车旁边的位置（车的坐标系）
var legs: Array = []
var wings: Array = []
var body: Node3D
var sack: Node3D            # 工虫背着的东西
# 工虫搜建筑
var job: Dictionary = {}
var job_phase := ""         # go / search / back
var job_t := 0.0
var job_total := 1.0

func setup(m: Node, k: String, level: int, keep: bool) -> void:
	main = m
	kind = k
	evo = level
	persistent = keep
	hp = Brood.max_hp(kind, evo)
	life = 25.0 + level * 3.0
	var a := randf() * TAU
	match kind:
		"tank":
			off = Vector3(randf_range(4.0, 6.0), 0, randf_range(-1.5, 1.5))
		"acid":
			off = Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.5, 0.5))
		"flyer":
			off = Vector3(cos(a) * 2.5, 0, sin(a) * 2.5)
		_:
			off = Vector3(cos(a) * 3.0 - 1.0, 0, sin(a) * 2.2)

func _ready() -> void:
	_build()

func on_job() -> bool:
	return not job.is_empty()

# ---------------- 外观（进化等级越高：越大、颜色越深、背刺越多，5 级发光） ----------------
func _build() -> void:
	if body:
		body.queue_free()
	legs.clear()
	wings.clear()
	body = Node3D.new()
	add_child(body)
	var c := Color(Brood.KINDS[kind].col).darkened(0.08 * (evo - 1))
	var g := Color("9be05a") if evo < 5 else Color("e0ff70")
	var bone := Color("e8e0c8")
	var gl := 2.0 + evo * 0.4
	var sc := 0.9 + 0.08 * evo
	match kind:
		"worker":
			sc *= 0.8
			LP.ball(body, 0.22, Vector3(-0.1, 0.3, 0), c, Vector3(1.3, 0.8, 1.0), 0.0, 8)
			LP.box(body, Vector3(0.2, 0.15, 0.2), Vector3(0.2, 0.3, 0), c.darkened(0.3))
			for z in [-0.07, 0.07]:   # 一对大钳子
				LP.box(body, Vector3(0.24, 0.05, 0.05), Vector3(0.4, 0.3, z * 2.2), bone, Vector3(0, z * 6.0, 0))
			sack = Node3D.new()
			body.add_child(sack)
			LP.ball(sack, 0.2, Vector3(-0.15, 0.6, 0), Color("a08a5a"), Vector3(1.2, 0.9, 1.0), 0.0, 6)
			sack.visible = false
			_legs(c, [-0.15, 0.05, 0.2], 0.16, 0.28)
		"acid":
			LP.ball(body, 0.3, Vector3(-0.15, 0.32, 0), g.darkened(0.2), Vector3(1.2, 1.0, 1.1), gl, 8)   # 发光酸囊
			LP.ball(body, 0.2, Vector3(0.15, 0.3, 0), c, Vector3(1.0, 0.8, 0.9), 0.0, 8)
			LP.box(body, Vector3(0.08, 0.3, 0.08), Vector3(-0.32, 0.62, 0), c.darkened(0.2), Vector3(0, 0, -0.6))   # 喷口
			LP.box(body, Vector3(0.07, 0.07, 0.07), Vector3(-0.42, 0.75, 0), g, Vector3.ZERO, gl + 1.0)
			_legs(c, [-0.1, 0.15], 0.2, 0.22)
		"flyer":
			LP.ball(body, 0.14, Vector3(0, 0, 0), c, Vector3(2.2, 0.8, 0.8), 0.0, 8)
			LP.ball(body, 0.1, Vector3(0.3, 0.02, 0), c.darkened(0.3), Vector3.ONE, 0.0, 6)
			LP.box(body, Vector3(0.05, 0.05, 0.05), Vector3(0.38, 0.06, 0), g, Vector3.ZERO, gl + 1.0)
			LP.box(body, Vector3(0.2, 0.04, 0.04), Vector3(-0.4, 0, 0), g, Vector3.ZERO, gl)   # 发光尾针
			for s in [-1, 1]:
				for k in 2:
					var w := Node3D.new()
					w.position = Vector3(0.05 - k * 0.14, 0.06, s * 0.06)
					body.add_child(w)
					var wm := LP.box(w, Vector3(0.22, 0.02, 0.5), Vector3(0, 0, s * 0.26), Color(0.8, 0.95, 1.0))
					var mat := StandardMaterial3D.new()
					mat.albedo_color = Color(0.75, 0.9, 1.0, 0.45)
					mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					wm.material_override = mat
					wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					wings.append({"n": w, "s": s})
		"tank":
			sc *= 1.8
			LP.ball(body, 0.34, Vector3(-0.05, 0.4, 0), c, Vector3(1.5, 0.9, 1.25), 0.0, 8)
			for k in 4:   # 一层层甲壳
				LP.box(body, Vector3(0.18, 0.1, 0.7), Vector3(0.2 - k * 0.18, 0.66 - absf(k - 1.5) * 0.04, 0), c.lightened(0.15), Vector3(0, 0, 0.15))
			LP.box(body, Vector3(0.3, 0.3, 0.42), Vector3(0.42, 0.38, 0), c.darkened(0.35))
			for z in [-0.12, 0.12]:   # 大角
				LP.box(body, Vector3(0.36, 0.08, 0.08), Vector3(0.68, 0.5, z), bone, Vector3(0, z * 2.0, 0.35))
			LP.box(body, Vector3(0.06, 0.06, 0.06), Vector3(0.58, 0.48, 0), g, Vector3.ZERO, gl)
			_legs(c, [-0.3, -0.05, 0.2], 0.3, 0.36)
		_:   # warrior
			LP.ball(body, 0.26, Vector3(-0.05, 0.32, 0), c, Vector3(1.4, 0.8, 1.0), 0.0, 8)
			LP.ball(body, 0.16, Vector3(-0.38, 0.36, 0), g, Vector3(1.0, 0.8, 1.0), gl, 6)   # 发光的尾囊
			LP.box(body, Vector3(0.2, 0.16, 0.22), Vector3(0.28, 0.32, 0), c.darkened(0.3))
			for z in [-0.06, 0.06]:
				LP.box(body, Vector3(0.16, 0.03, 0.03), Vector3(0.42, 0.28, z * 1.6), bone, Vector3(0, z * 5.0, 0))   # 颚
				LP.box(body, Vector3(0.04, 0.04, 0.04), Vector3(0.38, 0.38, z), g, Vector3.ZERO, 4.0)
			_legs(c, [-0.15, 0.05, 0.22], 0.18, 0.32)
	if kind != "flyer":
		var top := 0.52 if kind != "tank" else 0.78
		for k in evo - 1:   # 背刺：进化一级多一根
			LP.box(body, Vector3(0.04, 0.12 + k * 0.02, 0.04), Vector3(0.1 - k * 0.09, top, 0), bone, Vector3(0, 0, -0.4))
	elif evo >= 3:
		for k in evo - 2:
			LP.box(body, Vector3(0.03, 0.08, 0.03), Vector3(0.1 - k * 0.08, 0.12, 0), bone, Vector3(0, 0, -0.5))
	body.scale = Vector3.ONE * sc

func _legs(c: Color, xs: Array, zw: float, ln: float) -> void:
	for x in xs:
		for z in [-zw, zw]:
			var l := LP.limb(body, Vector3(x, 0.3, z), Vector3(0.04, ln, 0.04), c.darkened(0.4))
			l.rotation.x = 0.7 * sign(z)
			legs.append(l)

func set_evo(lv: int) -> void:
	var frac := hp / Brood.max_hp(kind, evo)
	evo = lv
	hp = Brood.max_hp(kind, evo) * frac
	_build()

func _die() -> void:
	LP.burst(main.fx, global_position + Vector3(0, 0.3, 0), Color("9be05a"), 10, 3.0, 0.08)
	if persistent and main.car:
		main.car.on_bug_dead(self)
	queue_free()

func hurt(d: float) -> void:
	if not persistent:
		return
	hp -= d
	hurt_t = 0.15
	if hp <= 0.0:
		_die()

# ---------------- 工虫：去搜一栋建筑 ----------------
func start_job(b: Dictionary) -> void:
	job = b
	job_phase = "go"
	var info: Dictionary = D.BUILDINGS[b.type]
	job_total = float(info.time) * 1.3 * (1.0 - 0.06 * (evo - 1))
	job_t = 0.0

func _job_tick(dt: float, car: Node3D) -> bool:
	match job_phase:
		"go":
			if _walk_to(job.door, Brood.speed(evo) * 1.1, dt):
				job_phase = "search"
				job_t = 0.0
		"search":
			job_t += dt
			if int(t * 3.0) % 2 == 0:
				LP.burst(main.fx, job.door + Vector3(randf_range(-0.8, 0.8), 0.6, randf_range(-0.8, 0.8)), Color("c8a86a"), 2, 1.5, 0.04)
			# 附近有怪：被咬
			for m in main.monsters.get_children():
				if not m.dead and not m.is_flying() and m.global_position.distance_to(global_position) < 1.6:
					hurt(float(m.info().get("dmg", 3.0)) * dt)
			if not is_instance_valid(self) or hp <= 0.0:
				return true
			if job_t >= job_total:
				main.finish_search(job, "工虫")
				main.car.bug_busy.erase(str(job.key))
				job_phase = "back"
				sack.visible = true
		"back":
			if _walk_to(car.global_position + car.global_transform.basis * off, maxf(car.speed + 8.0, 14.0), dt):
				job = {}
				job_phase = ""
				sack.visible = false
	return true

func _walk_to(p: Vector3, spd: float, dt: float) -> bool:
	var to := p - global_position
	to.y = 0.0
	if to.length() < 0.6:
		return true
	var step := to.normalized() * spd * dt
	global_position += step if step.length() < to.length() else to
	rotation.y = lerp_angle(rotation.y, atan2(-to.z, to.x), 1.0 - exp(-12.0 * dt))
	return false

# ---------------- 每帧 ----------------
func _physics_process(dt: float) -> void:
	t += dt
	bite_cd -= dt
	hurt_t = maxf(0.0, hurt_t - dt)
	var car: Node3D = main.car
	if car == null:
		queue_free()
		return
	if not persistent:
		life -= dt
		if life <= 0.0:
			LP.burst(main.fx, global_position + Vector3(0, 0.3, 0), Color("9be05a"), 10, 3.0, 0.08)
			queue_free()
			return
	var home: Vector3 = car.global_position + car.global_transform.basis * off
	# 离车太远（车传送进副本、瞬移）：直接跟过去（工虫在搜东西时不算）
	if not on_job() and global_position.distance_to(car.global_position) > 40.0:
		global_position = home
		reset_physics_interpolation()
	var moving := true
	match kind:
		"worker":
			if on_job():
				_job_tick(dt, car)
			else:
				moving = not _walk_to(home, maxf(car.speed + 6.0, 10.0), dt)
				_regen(dt)
		"acid":
			# 趴在车顶上：跟着车身走，转头对准目标吐酸
			global_position = car.global_position + car.global_transform.basis * Vector3(car.V.cx + off.x, car.V.fy + car.V.H + 0.05, off.z)
			moving = false
			var tg := _nearest(14.0, true, false)
			if tg and bite_cd <= 0.0:
				bite_cd = maxf(0.6, 1.3 - evo * 0.1)
				var d := tg.global_position - global_position
				rotation.y = atan2(-d.z, d.x)
				var hit: Vector3 = tg.global_position
				car._tracer(global_position + Vector3(0, 0.7, 0), hit + Vector3(0, 0.5, 0), Color("9be05a"), 0.08)
				for m in main.monsters.get_children():
					if not m.dead and m.global_position.distance_to(hit) < 1.5 + evo * 0.1:
						m.hurt(Brood.dmg(kind, evo))
				LP.burst(main.fx, hit + Vector3(0, 0.4, 0), Color("9be05a"), 10, 3.0, 0.08)
			global_position.y = car.global_position.y + car.V.fy + car.V.H + 0.05
			_anim(false)
			return
		"flyer":
			# 在车上空盘旋；有飞行怪就扑过去咬
			var tg := _nearest(16.0, false, true)
			var goal: Vector3 = home + Vector3(0, 2.4 + sin(t * 2.0 + off.x) * 0.3, 0) if tg == null else tg.global_position + Vector3(0, 0.6, 0)
			var to := goal - global_position
			var step := to.normalized() * (maxf(car.speed + 8.0, 12.0) if tg == null else 18.0) * dt
			global_position += step if step.length() < to.length() else to
			if to.length() > 0.2:
				rotation.y = lerp_angle(rotation.y, atan2(-to.z, to.x), 1.0 - exp(-10.0 * dt))
			if tg and global_position.distance_to(tg.global_position + Vector3(0, 0.6, 0)) < 1.4 and bite_cd <= 0.0:
				bite_cd = 0.5
				tg.hurt(6.0 * (1.0 + 0.25 * (evo - 1)))
				LP.burst(main.fx, tg.global_position + Vector3(0, 0.6, 0), Color("9be05a"), 4, 2.0, 0.05)
			if tg == null:
				_regen(dt)
			for w in wings:
				w.n.rotation.x = sin(t * 40.0) * 0.6 * w.s
			body.visible = hurt_t <= 0.0 or int(t * 30.0) % 2 == 0
			return
		_:   # warrior / tank
			var tank := kind == "tank"
			var best := _nearest(14.0 if not tank else 12.0, false, false, tank)
			if best == null:
				_regen(dt)
			var goal: Vector3 = home if best == null else best.global_position
			var to := goal - global_position
			to.y = 0.0
			moving = to.length() > 0.5
			if moving:
				var spd := maxf(car.speed + 6.0, 10.0) if best == null else Brood.speed(evo) * (0.8 if tank else 1.0)
				var step := to.normalized() * spd * dt
				global_position += step if step.length() < to.length() else to
				rotation.y = lerp_angle(rotation.y, atan2(-to.z, to.x), 1.0 - exp(-12.0 * dt))
			var reach := 1.1 if not tank else 1.8
			if best != null and global_position.distance_to(best.global_position) < reach and bite_cd <= 0.0:
				bite_cd = 0.5 if not tank else 0.8
				best.hurt(Brood.dmg(kind, evo) * (1.0 if persistent else 0.8))
				LP.burst(main.fx, best.global_position + Vector3(0, 0.5, 0), Color("9be05a"), 4, 2.0, 0.05)
				if tank and not best.dead and not best.info().get("block", false):   # 巨甲虫把怪顶开
					var dv: Vector3 = best.global_position - global_position
					dv.y = 0.0
					best.position += dv.normalized() * 1.2
				if persistent and not best.dead:   # 被反咬一口
					hurt(float(best.info().get("dmg", 3.0)) * (0.5 if not tank else 0.35))
					if hp <= 0.0:
						return
	global_position.y = 0.0
	_anim(moving)

func _regen(dt: float) -> void:
	if persistent:
		hp = minf(Brood.max_hp(kind, evo), hp + (2.0 if kind != "tank" else 5.0) * dt)

func _anim(moving: bool) -> void:
	for i in legs.size():
		legs[i].rotation.z = sin(t * 22.0 + i * 1.3) * 0.6 if moving else 0.0
	body.position.y = absf(sin(t * 11.0)) * 0.05 if moving else 0.0
	body.visible = hurt_t <= 0.0 or int(t * 30.0) % 2 == 0

# 找车附近最近的怪（ranged = 从自己算距离；air = 只找飞行怪；heavy = 大怪优先）
func _nearest(r: float, ranged: bool, air: bool, heavy := false) -> Node3D:
	var car: Node3D = main.car
	var best: Node3D = null
	var bd := r
	for m in main.monsters.get_children():
		if m.dead or m.info().get("block", false):
			continue
		if m.is_flying() != air and not (ranged and m.is_flying()):
			continue
		if m.global_position.distance_to(car.global_position) > 26.0:
			continue
		var d: float = m.global_position.distance_to(global_position)
		if heavy and m.is_heavy():
			d *= 0.4
		if d < bd:
			bd = d
			best = m
	return best
