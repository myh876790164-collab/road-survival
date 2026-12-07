# 镜头：斜上方跟着车；Q/E 或按住鼠标右键拖动转镜头，滚轮拉远拉近；拉得很近时自动看进车里
extends Node3D

var target: Node3D
var main: Node
var yaw := 0.0
var pitch := deg_to_rad(-41.0)
var dist := 19.0
var want_dist := 19.0
const MIN_DIST := 7.0
const MAX_DIST := 55.0
const ROOF_DIST := 11.0   # 比这个更近 = 自动打开车顶看车内
var arm: Node3D
var cam: Camera3D
var dragging := false
var fingers := {}   # 手机：按在空白处的手指 -> 位置
var shake_t := 0.0
var extra_h := 0.0   # 镜头往右挪（改装界面用）
var look_shift := Vector3.ZERO   # 镜头看的地方再挪一点（布置挂车时往后看）
var focus: Node3D                # 不看车、改看这个（外星科技的舱室）

func _ready() -> void:
	# 镜头每一帧都动（_process），不跟着物理插值；它看的是车「插值后」的位置，这样车在屏幕上不抖
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	arm = Node3D.new()
	add_child(arm)
	cam = Camera3D.new()
	cam.fov = 40.0
	cam.far = 600.0
	arm.add_child(cam)
	if target:
		global_position = target.global_position

# 车被传送（进出副本）后马上对准，不要慢慢飘过去
func snap() -> void:
	global_position = target.global_position + Vector3(0, 1.0, 0)

func zoom(f: float) -> void:
	want_dist = clampf(want_dist * f, MIN_DIST, MAX_DIST)

func turn(a: float) -> void:
	yaw += a

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		fingers.clear()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			zoom(0.88)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			zoom(1.14)
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			dragging = e.pressed
	elif e is InputEventMouseMotion and dragging:
		yaw -= e.relative.x * 0.006
		pitch = clampf(pitch - e.relative.y * 0.004, deg_to_rad(-80), deg_to_rad(-18))
	elif e is InputEventMagnifyGesture:
		zoom(1.0 / e.factor)
	elif e is InputEventScreenTouch:
		if e.pressed:
			fingers[e.index] = e.position
		else:
			fingers.erase(e.index)
	elif e is InputEventScreenDrag and fingers.has(e.index):
		if fingers.size() == 1 and not main.furnish.visible:   # 单指：转镜头
			yaw -= e.relative.x * 0.006
			pitch = clampf(pitch - e.relative.y * 0.004, deg_to_rad(-80), deg_to_rad(-18))
		elif fingers.size() == 2:   # 两指：拉近拉远
			var o: Vector2 = fingers[fingers.keys()[1] if fingers.keys()[0] == e.index else fingers.keys()[0]]
			zoom(clampf(fingers[e.index].distance_to(o) / maxf(e.position.distance_to(o), 20.0), 0.8, 1.25))
		fingers[e.index] = e.position

func _process(dt: float) -> void:
	if target == null:
		return
	if Input.is_action_pressed("cam_left"):
		yaw += 1.6 * dt
	if Input.is_action_pressed("cam_right"):
		yaw -= 1.6 * dt
	# 对战：看两辆车中间，离得远就自动拉远
	var foe: Node3D = null
	if main.dun != null and main.dun.dueling() and is_instance_valid(main.dun.boss):
		foe = main.dun.boss.g
	var wd := want_dist
	if foe:
		wd = maxf(want_dist, clampf(16.0 + absf(foe.position.x - target.position.x) * (1.5 if main.portrait else 0.8), 20.0, 42.0))
	dist = lerpf(dist, wd, 1.0 - exp(-(2.5 if foe else 8.0) * dt))
	# 镜头稍微看向车的前方，开快了往前多看一点
	var spd: float = target.speed
	var ahead := (2.0 + spd * 0.25) * clampf((dist - MIN_DIST) / 14.0, 0.0, 1.0)
	var tp: Vector3 = target.get_global_transform_interpolated().origin
	var look := tp + Vector3(ahead - 0.6, 1.0, 0) + target.global_transform.basis * look_shift
	# 主角下车时：镜头挪到车和主角中间偏主角，两边都看得到
	var hero: Node3D = target.hero
	if hero and hero.outside:
		look = tp.lerp(hero.get_global_transform_interpolated().origin, 0.65) + Vector3(0, 1.0, 0)
	if foe:
		look = tp.lerp(foe.get_global_transform_interpolated().origin, 0.45) + Vector3(0, 1.0, 0)
	if focus and is_instance_valid(focus):
		var fp := focus.get_global_transform_interpolated().origin + Vector3(0, 0.6, 0)
		if global_position.distance_to(fp) > 30.0:
			global_position = fp   # 一下子切过去（舱室离车很远）
		look = fp + target.global_transform.basis * look_shift
	global_position = global_position.lerp(look, 1.0 - exp(-6.0 * dt))
	rotation = Vector3(0, yaw, 0)
	arm.rotation = Vector3(pitch, 0, 0)
	cam.position = Vector3(0, 0, dist)
	# 撞怪 / 挨重击时镜头晃一下：平滑地晃（不是每帧乱跳），很快停下
	var sh: float = target.shake
	shake_t += dt
	# 竖屏：按宽度算视野（不然左右看不到多少）；开着面板时面板在下面，车往上挪
	var pt: bool = main.portrait
	cam.keep_aspect = Camera3D.KEEP_WIDTH if pt else Camera3D.KEEP_HEIGHT
	cam.fov = 46.0 if pt else 40.0
	cam.h_offset = (0.0 if pt else extra_h) + sin(shake_t * 31.0) * sh * 0.35
	cam.v_offset = (-dist * 0.42 if pt and extra_h != 0.0 else 0.0) + sin(shake_t * 23.0 + 1.3) * sh * 0.25
	target.shake = maxf(0.0, sh - dt * 2.5)
	target.auto_roof = dist < ROOF_DIST
