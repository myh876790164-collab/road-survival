# 假装手指操作：一根推摇杆、另一根点「改装」；再单指转镜头、两指缩放
# Godot…console.exe --path . --resolution 1560x720 -s tools/touchtest.gd -- fresh testsave phone nopick shot=shots/tt.png at=30
extends SceneTree

func _initialize() -> void:
	change_scene_to_file("res://main.tscn")
	_run()

func _t(i: int, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = on
	Input.parse_input_event(e)

func _d(i: int, p: Vector2, r: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p
	e.relative = r
	Input.parse_input_event(e)

func _w(s := 0.2) -> void:
	await create_timer(s).timeout

func _btn(n: Node, s: String) -> Button:
	for b in n.find_children("*", "Button", true, false):
		if b.text.contains(s) and b.is_visible_in_tree():
			return b
	return null

func _run() -> void:
	await _w(3.0)
	var m = current_scene
	var b: Vector2 = m.joy.get_global_transform_with_canvas() * m.joy._base()
	_t(0, b, true)
	await _w()
	_d(0, b + Vector2(50, -60), Vector2(50, -60))
	await _w()
	print("TT 摇杆=", m.joy.value)
	var g: Button = _btn(m.hud_root, "改装")
	var gp: Vector2 = g.get_global_rect().get_center()
	_t(1, gp, true)
	await _w(0.1)
	_d(0, b + Vector2(60, -60), Vector2(10, 0))
	await _w(0.1)
	_t(1, gp, false)
	await _w()
	print("TT 同时点改装=", m.garage.visible)
	_t(0, b, false)
	await _w()
	print("TT 松手=", m.joy.value)
	var c: Button = _btn(m.garage, "关闭")
	_t(0, c.get_global_rect().get_center(), true)
	await _w(0.1)
	_t(0, c.get_global_rect().get_center(), false)
	await _w()
	print("TT 点关闭后=", m.garage.visible)
	var rig = m.get_viewport().get_camera_3d().get_parent().get_parent()
	var y0: float = rig.yaw
	var p := Vector2(800, 330)
	_t(0, p, true)
	await _w(0.1)
	_d(0, p + Vector2(80, 0), Vector2(80, 0))
	await _w(0.1)
	print("TT 转镜头=", rig.yaw - y0)
	var z0: float = rig.want_dist
	_t(1, p + Vector2(200, 0), true)
	await _w(0.1)
	_d(1, p + Vector2(300, 0), Vector2(100, 0))
	await _w(0.1)
	print("TT 缩放=", rig.want_dist / z0)
	_t(0, p, false)
	_t(1, p, false)
	await _w()
	print("TT 剩余手指=", rig.fingers.size())
	quit()
