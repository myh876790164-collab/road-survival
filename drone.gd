# 外星科技路线 Lv10「舰桥」的无人机：在车上空盘旋，打附近的怪（青色激光），开车时隔一会儿飞出去捡点零件回来。
# 放在 main.fx 下面；由 car._tech_tick 保证数量（舰桥在就有 2 架）。不会被打下来。
extends Node3D

const LP = preload("res://scripts/lp.gd")

var main: Node
var idx := 0
var t := 0.0
var shot_cd := 0.0
var fetch_t := 20.0
var fetch := 0.0      # > 0 = 正飞出去捡零件
var fetch_to := Vector3.ZERO
var props: Array = []

func _ready() -> void:
	var c := Color("d8dce4")
	LP.box(self, Vector3(0.5, 0.1, 0.5), Vector3.ZERO, c)
	LP.ball(self, 0.14, Vector3(0, -0.06, 0), Color("2a3040"), Vector3(1, 0.7, 1), 0.0, 8)
	LP.box(self, Vector3(0.06, 0.06, 0.06), Vector3(0.12, -0.08, 0), Color("73eff7"), Vector3.ZERO, 4.0)
	for x in [-1, 1]:
		for z in [-1, 1]:
			LP.box(self, Vector3(0.04, 0.04, 0.3), Vector3(x * 0.2, 0.02, z * 0.2), c.darkened(0.3), Vector3(0, PI / 4 * x * z, 0))
			var p := LP.box(self, Vector3(0.32, 0.01, 0.05), Vector3(x * 0.3, 0.07, z * 0.3), Color(0.8, 0.9, 1.0))
			props.append(p)
	for mi in find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _physics_process(dt: float) -> void:
	t += dt
	shot_cd -= dt
	var car: Node3D = main.car
	if car == null:
		queue_free()
		return
	for p in props:
		p.rotation.y += dt * 40.0
	var a := t * 0.9 + idx * PI
	var home: Vector3 = car.global_position + Vector3(cos(a) * 2.6, 3.2 + sin(t * 2.0 + idx) * 0.25, sin(a) * 2.0)
	var goal := home
	# 捡零件：开车时每 25 秒飞到路边转一圈
	fetch_t -= dt
	if fetch <= 0.0 and fetch_t <= 0.0 and car.speed > 3.0 and not main.dun.active:
		fetch_t = 25.0
		fetch = 4.0
		fetch_to = car.global_position + Vector3(randf_range(6, 14), 0.6, (12.0 + randf() * 4.0) * (1.0 if idx == 0 else -1.0))
	if fetch > 0.0:
		fetch -= dt
		goal = fetch_to if fetch > 2.0 else home
		if fetch <= 2.0 and fetch + dt > 2.0:
			main.res.scrap += float(randi_range(1, 3))
			LP.burst(main.fx, fetch_to, Color("73eff7"), 10, 2.5, 0.05)
	if global_position.distance_to(goal) > 60.0:
		global_position = goal
		reset_physics_interpolation()
	global_position = global_position.lerp(goal, 1.0 - exp(-(4.0 if fetch > 0.0 else 6.0) * dt))
	rotation.y = sin(t) * 0.3
	# 打怪
	if shot_cd > 0.0 or main.dun.active and main.dun.phase in ["warp_in", "warp_out"]:
		return
	var best: Node3D = null
	var bd := 18.0
	for m in main.monsters.get_children():
		if m.dead or m.info().get("block", false):
			continue
		var d: float = m.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = m
	if best:
		shot_cd = 0.7
		best.hurt(10.0)
		car._tracer(global_position + Vector3(0, -0.1, 0), best.global_position + Vector3(0, 0.6, 0), Color("73eff7"), 0.05)
