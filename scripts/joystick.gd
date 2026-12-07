# 手机虚拟摇杆（左下角）：value 的 x = 左右，y = 上下（往上推是负数）
extends Control

var value := Vector2.ZERO
var main: Node
var touch_id := -1
var own_mouse := false   # 摇杆这根手指是不是被系统当成鼠标的那根
var tap_id := -1         # 正在帮忙点按钮的手指
var down := {}           # 现在按着的手指
var center := Vector2.ZERO
const R := 90.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # 打开界面会暂停：暂停时松手也要收到，不然摇杆卡住
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _base() -> Vector2:
	return Vector2(120, size.y - 420) if main.portrait else Vector2(130, size.y - 140)

func _input(e: InputEvent) -> void:
	# 摇杆占着「第一根手指」时，系统只会把第一根手指当鼠标，别的手指点按钮没反应：这里帮它们点
	if e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION:
		if touch_id != -1 and own_mouse:
			get_viewport().set_input_as_handled()
		return
	if e is InputEventScreenTouch:
		var p := _local(e.position)
		if e.pressed:
			if touch_id == -1 and p.distance_to(_base()) < R * 1.6 and not main.ui_open():
				own_mouse = down.is_empty()
				touch_id = e.index
				center = _base()
				_move(p)
				get_viewport().set_input_as_handled()
			elif touch_id != -1 and own_mouse and tap_id == -1:
				tap_id = e.index
				_click(e.position, true)
			down[e.index] = true
		else:
			down.erase(e.index)
			if e.index == touch_id:
				touch_id = -1
				value = Vector2.ZERO
				get_viewport().set_input_as_handled()
			elif e.index == tap_id:
				tap_id = -1
				_click(e.position, false)
		queue_redraw()
	elif e is InputEventScreenDrag and e.index == touch_id:
		_move(_local(e.position))
		get_viewport().set_input_as_handled()
		queue_redraw()

func _local(p: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * p

func _click(p: Vector2, on: bool) -> void:
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.button_mask = MOUSE_BUTTON_MASK_LEFT if on else 0
	m.pressed = on
	m.position = p
	m.global_position = p
	get_viewport().push_input.call_deferred(m, true)

func _move(p: Vector2) -> void:
	var d := p - center
	value = d.limit_length(R) / R

func _draw() -> void:
	var b := _base()
	draw_circle(b, R, Color(0.1, 0.06, 0.04, 0.35))
	draw_arc(b, R, 0, TAU, 40, Color(1, 0.9, 0.7, 0.5), 3.0)
	draw_circle(b + value * R, 38, Color(1, 0.85, 0.6, 0.7))
