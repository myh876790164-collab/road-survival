# 看得见的炮弹 / 火箭弹：从炮口飞到目标（走抛物线），拖着烟，落地爆炸伤一圈。放在 main.fx 下面。
extends Node3D

const LP = preload("res://scripts/lp.gd")

var main: Node
var by: Node3D              # 谁打的（对手打的炮弹炸你，你打的炸怪）
var from := Vector3.ZERO
var to := Vector3.ZERO
var target: Node3D          # 目标还活着就跟着它修正落点
var off := Vector3.ZERO     # 落点散布
var dmg := 10.0
var splash := 2.5
var noair := false
var kind := "rocket"        # rocket 火箭弹 / shell 炮弹 / big 巨型炮弹
var delay := 0.0            # 齐射时一发一发出去
var arc := 2.0
var dur := 0.5
var t := 0.0
var puff := 0.0
var body: Node3D

func _ready() -> void:
	position = from
	body = Node3D.new()
	add_child(body)
	match kind:
		"rocket":
			LP.cyl(body, 0.07, 0.5, Vector3.ZERO, Color("c8c4b8"), Vector3(PI / 2, 0, 0), 6)
			LP.cyl(body, 0.07, 0.16, Vector3(0, 0, -0.33), Color("c8433a"), Vector3(-PI / 2, 0, 0), 6, 0.0)
			LP.ball(body, 0.11, Vector3(0, 0, 0.3), Color("ffb050"), Vector3(1, 1, 2), 4.0, 6)
		"big":
			LP.cyl(body, 0.16, 0.6, Vector3.ZERO, Color("3a3a32"), Vector3(PI / 2, 0, 0), 8)
			LP.cyl(body, 0.16, 0.3, Vector3(0, 0, -0.45), Color("c8a040"), Vector3(-PI / 2, 0, 0), 8, 0.02)
		_:
			LP.ball(body, 0.1, Vector3.ZERO, Color("ffd080"), Vector3(1, 1, 1.8), 3.0, 6)
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.visible = delay <= 0.0

func _physics_process(dt: float) -> void:
	if delay > 0.0:
		delay -= dt
		if delay <= 0.0:
			body.visible = true
			LP.burst(main.fx, from, Color("d8d0c0"), 5, 2.0, 0.14)
		return
	if is_instance_valid(target) and not target.dead:
		to = target.global_position + off + Vector3(0, 0.6 if target.is_flying() else 0.0, 0)
	t += dt
	var f := minf(1.0, t / dur)
	var p := from.lerp(to, f) + Vector3(0, sin(f * PI) * arc, 0)
	if p.distance_to(global_position) > 0.01:
		look_at(p, Vector3.UP if absf((p - global_position).normalized().y) < 0.98 else Vector3.RIGHT)
	global_position = p
	puff -= dt
	if puff <= 0.0 and kind != "shell":
		puff = 0.05
		_smoke(p)
	if f >= 1.0:
		_boom()

# 一小团烟：慢慢变大、变淡
func _smoke(p: Vector3) -> void:
	var m := LP.ball(main.fx, 0.1, Vector3.ZERO, Color("b8b4ac"), Vector3.ONE, 0.0, 6)
	m.global_position = p
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3.ONE * 2.2, 0.25)
	tw.tween_property(m, "scale", Vector3.ONE * 0.05, 0.35)
	tw.tween_callback(m.queue_free)

func _boom() -> void:
	for m in (by.foes() if is_instance_valid(by) else main.monsters.get_children()):
		if not m.dead and not (noair and m.is_flying()) and m.global_position.distance_to(to) < splash:
			m.hurt(dmg)
	boom_fx(main, to, splash)
	main.car.shake = maxf(main.car.shake, 0.25 if kind == "big" else 0.05)
	queue_free()

# 爆炸画面：闪光火球 + 一圈冲击波 + 碎块 + 黑烟（大炸弹再留一个焦坑）
static func boom_fx(main_n: Node, p: Vector3, r: float, c := Color("ff8a30")) -> void:
	var fx: Node3D = main_n.fx
	main_n.snd.play("boom", p, clampf(r - 4.0, -4.0, 4.0))
	var ball := LP.ball(fx, 1.0, Vector3.ZERO, c.lightened(0.4), Vector3.ONE * 0.2, 4.0, 8)
	ball.global_position = p + Vector3(0, 0.4, 0)
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tw := ball.create_tween()
	tw.tween_property(ball, "scale", Vector3.ONE * r * 0.38, 0.09)
	tw.tween_property(ball, "scale", Vector3.ONE * 0.02, 0.16)
	tw.tween_callback(ball.queue_free)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.86
	tm.outer_radius = 1.0
	tm.rings = 20
	tm.ring_segments = 4
	ring.mesh = tm
	ring.material_override = LP.mat(c.lightened(0.2), 2.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(ring)
	ring.global_position = p + Vector3(0, 0.15, 0)
	ring.scale = Vector3(0.2, 0.2, 0.2)
	var tw2 := ring.create_tween()
	tw2.tween_property(ring, "scale", Vector3(r, 0.15, r), 0.22)
	tw2.tween_callback(ring.queue_free)
	LP.burst(fx, p + Vector3(0, 0.4, 0), c, int(8 + r * 4), 4.0 + r, 0.1 + r * 0.02)
	LP.burst(fx, p + Vector3(0, 0.6, 0), Color("4a4038"), int(4 + r * 2), 2.5 + r * 0.5, 0.16 + r * 0.03)
	if r >= 5.0 and p.y < 1.0:
		var pit := LP.cyl(fx, r * 0.4, 0.03, Vector3.ZERO, Color("2a2420"), Vector3.ZERO, 10)
		pit.global_position = Vector3(p.x, 0.04, p.z)
		pit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tw3 := pit.create_tween()
		tw3.tween_interval(5.0)
		tw3.tween_property(pit, "scale", Vector3(0.01, 1, 0.01), 0.6)
		tw3.tween_callback(pit.queue_free)
