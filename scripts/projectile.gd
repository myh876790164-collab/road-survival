# 怪物的远程攻击：酸液蠕虫吐的酸液球（抛物线）、外星守卫的发光弹（直线）
extends Node3D

const LP = preload("res://scripts/lp.gd")

var main: Node
var vel := Vector3.ZERO
var dmg := 5.0
var col := Color.GREEN
var plasma := false
var life := 4.0
var grav := 0.0

func setup(m: Node, from: Vector3, to: Vector3, spd: float, d: float, c: Color, is_plasma: bool) -> void:
	main = m
	position = from
	dmg = d
	col = c
	plasma = is_plasma
	var dir := to - from
	var t := dir.length() / spd
	if plasma:
		vel = dir / maxf(t, 0.01)
	else:
		# 酸液：算一条抛物线，正好落在目标点
		grav = 12.0
		vel = dir / maxf(t, 0.01)
		vel.y += 0.5 * grav * t

func _ready() -> void:
	var b := LP.ball(self, 0.28 if plasma else 0.22, Vector3.ZERO, col, Vector3.ONE, 4.0, 6)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := OmniLight3D.new()
	l.light_color = col
	l.omni_range = 3.0
	l.light_energy = 1.5
	add_child(l)

func _physics_process(dt: float) -> void:
	life -= dt
	vel.y -= grav * dt
	position += vel * dt
	var car: Node3D = main.car
	var lp: Vector3 = car.to_local(global_position)
	if lp.x < car.V.front and lp.x > car.V.rear and absf(lp.z) < car.V.hw + 0.15 and lp.y < car.V.fy + car.V.H + 0.2 and lp.y > 0.0:
		car.take_damage(dmg)
		_pop()
		return
	var hero: Node3D = car.hero
	if hero.outside and hero.global_position.distance_to(global_position - Vector3(0, 0.8, 0)) < 0.8:
		hero.take_damage(dmg)
		_pop()
		return
	if position.y < 0.0 or life <= 0.0:
		_pop()

func _pop() -> void:
	LP.burst(main.fx, global_position, col, 12, 3.0, 0.1)
	queue_free()
