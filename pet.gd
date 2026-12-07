# 宠物（猫或狗）在车里自己过日子（照网页版 roadpet.js）：
# 饿了去食盆吃（盆空了就去找主人讨）、晚上 / 困了睡窝（没窝就趴在主人床脚，再没有就趴地上）、白天打个盹、
# 晴天趴在车窗边晒太阳、猫爬上猫爬架、自己玩玩具（没玩具：狗追尾巴、猫舔毛）、主人做饭时凑过去讨吃的、
# 主人坐着时跳上腿依偎（猫会打呼噜睡着）、跟在主人身边、主人下车回来时跑去迎接；刚收养时从车门跑进来
extends Node3D

const LP = preload("res://scripts/lp.gd")
const F = preload("res://scripts/furniture.gd")

var main: Node
var car: Node3D
var kind := "dog"        # dog / cat
var pet_name := "旺财"
var hunger := 70.0        # 100 = 吃饱
var energy := 80.0
var act := "idle"
var act_t := 0.0
var walk_to := Vector3.ZERO
var walk_next := ""
var use_e: Dictionary = {}
var t := 0.0
var greet_cd := 0.0
var react_cd := 0.0      # 主人开始做饭 / 坐下时，过多久才会再被吸引过去

var body: Node3D
var legs: Array = []
var tail: Node3D
var head: Node3D
var bubble: Label3D

func setup(m: Node, c: Node3D, k: String, n: String) -> void:
	main = m
	car = c
	kind = k
	pet_name = n

func _ready() -> void:
	body = Node3D.new()
	add_child(body)
	if kind == "dog":
		_build_dog()
	else:
		_build_cat()
	bubble = Label3D.new()
	bubble.position = Vector3(0, 0.75, 0)
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.no_depth_test = true
	bubble.font = main.ui_font
	bubble.font_size = 34
	bubble.outline_size = 8
	bubble.pixel_size = 0.005
	bubble.modulate = Color("fff4d8")
	bubble.outline_modulate = Color("3a2a20")
	add_child(bubble)

# ---------------- 外观（朝 +X） ----------------
func _build_dog() -> void:
	var fur := Color("c8945a")
	var dark := Color("8a5a32")
	LP.box(body, Vector3(0.5, 0.22, 0.22), Vector3(0, 0.3, 0), fur)
	LP.box(body, Vector3(0.3, 0.06, 0.23), Vector3(0.02, 0.2, 0), Color("f0dcb8"))   # 白肚皮
	head = Node3D.new()
	head.position = Vector3(0.3, 0.42, 0)
	body.add_child(head)
	LP.box(head, Vector3(0.2, 0.18, 0.18), Vector3(0, 0, 0), fur)
	LP.box(head, Vector3(0.1, 0.08, 0.1), Vector3(0.13, -0.04, 0), Color("f0dcb8"))
	LP.box(head, Vector3(0.04, 0.04, 0.05), Vector3(0.19, -0.02, 0), Color("2a1a10"))   # 鼻子
	for z in [-0.1, 0.1]:
		LP.box(head, Vector3(0.06, 0.14, 0.04), Vector3(-0.02, 0.0, z * 1.05), dark, Vector3(0, 0, 0.2))   # 耷拉的耳朵
		LP.box(head, Vector3(0.03, 0.035, 0.03), Vector3(0.1, 0.04, z * 0.5), Color("1a1010"))
	LP.box(body, Vector3(0.24, 0.035, 0.235), Vector3(0.2, 0.37, 0), Color("c8433a"))   # 红项圈
	for p in [Vector3(0.17, 0.2, 0.07), Vector3(0.17, 0.2, -0.07), Vector3(-0.17, 0.2, 0.07), Vector3(-0.17, 0.2, -0.07)]:
		legs.append(LP.limb(body, p, Vector3(0.07, 0.2, 0.07), fur.darkened(0.1)))
	tail = Node3D.new()
	tail.position = Vector3(-0.25, 0.36, 0)
	body.add_child(tail)
	LP.box(tail, Vector3(0.05, 0.18, 0.05), Vector3(0, 0.08, 0), fur, Vector3(0, 0, 0.6))

func _build_cat() -> void:
	var fur := Color("e0904a")
	var stripe := Color("b86a2a")
	LP.box(body, Vector3(0.38, 0.16, 0.16), Vector3(0, 0.22, 0), fur)
	for x in [-0.1, 0.0, 0.1]:
		LP.box(body, Vector3(0.04, 0.165, 0.165), Vector3(x, 0.225, 0), stripe)   # 虎斑条纹
	head = Node3D.new()
	head.position = Vector3(0.22, 0.32, 0)
	body.add_child(head)
	LP.box(head, Vector3(0.16, 0.14, 0.16), Vector3.ZERO, fur)
	for z in [-0.05, 0.05]:
		LP.cyl(head, 0.035, 0.08, Vector3(-0.01, 0.1, z), fur, Vector3.ZERO, 4, 0.0)   # 尖耳朵
		LP.box(head, Vector3(0.02, 0.035, 0.025), Vector3(0.08, 0.02, z * 0.9), Color("6ac83a"), Vector3.ZERO, 1.0)  # 绿眼睛
	LP.box(head, Vector3(0.03, 0.02, 0.03), Vector3(0.085, -0.02, 0), Color("e88a8a"))
	for p in [Vector3(0.13, 0.15, 0.05), Vector3(0.13, 0.15, -0.05), Vector3(-0.13, 0.15, 0.05), Vector3(-0.13, 0.15, -0.05)]:
		legs.append(LP.limb(body, p, Vector3(0.05, 0.15, 0.05), fur))
	tail = Node3D.new()
	tail.position = Vector3(-0.19, 0.26, 0)
	body.add_child(tail)
	LP.box(tail, Vector3(0.04, 0.3, 0.04), Vector3(-0.03, 0.14, 0), stripe, Vector3(0, 0, 0.25))   # 竖起来的尾巴

# ---------------- 每帧 ----------------
func _physics_process(dt: float) -> void:
	t += dt
	greet_cd -= dt
	hunger = maxf(0.0, hunger - 0.25 * dt)
	if act != "sleep":
		energy = maxf(0.0, energy - 0.15 * dt)
	var walking := false
	var hh: Node3D = car.hero
	if hh.act in ["pat", "playpet"] and not hh.outside and not hh.seated:
		if act != "with":
			_end("")
			act = "with"
		walking = _with(dt)
		_animate(walking)
		bubble.visible = car.is_roof_open() and bubble.text != ""
		return
	elif act == "with":
		_end("")
	_react(dt)
	match act:
		"idle":
			_pick()
		"walk":
			var to: Vector3 = car.portal_goal(self, walk_to) - position   # 空间门
			to.y = 0.0
			var spd := (1.3 if kind == "dog" else 1.5) * (1.8 if walk_next in ["greet", "beg"] else 1.0)
			if to.length() < 0.06:
				_start(walk_next)
			else:
				var step := to.normalized() * spd * dt
				position += step if step.length() < to.length() else to
				position.y = car.floor_y_at(position.x)
				rotation.y = lerp_angle(rotation.y, atan2(-to.z, to.x), 1.0 - exp(-12.0 * dt))
				walking = true
		"eat":
			act_t -= dt
			hunger = minf(100.0, hunger + 18.0 * dt)
			bubble.text = "吧唧吧唧"
			if act_t <= 0.0:
				_end("饱了~")
		"sleep":
			act_t -= dt
			energy = minf(100.0, energy + 10.0 * dt)
			bubble.text = "z" + "z".repeat(int(t) % 3)
			if act_t <= 0.0 or energy >= 100.0:
				_end("伸懒腰~")
		"nap", "sun":
			act_t -= dt
			energy = minf(100.0, energy + (5.0 if act == "nap" else 3.0) * dt)
			bubble.text = "z" if act == "nap" else "（晒太阳，暖洋洋）"
			if act_t <= 0.0:
				_end("伸懒腰~")
		"beg":
			act_t -= dt
			var h: Node3D = car.hero
			_face_to(h.position)
			if h.act == "cook" and act_t <= 1.5 and hunger < 90.0:
				hunger = minf(100.0, hunger + 15.0)
				_end("主人分了一口！")
			elif act_t <= 0.0:
				_end("")
		"lap":
			act_t -= dt
			var h: Node3D = car.hero
			if not (h.act in ["guitar", "tv", "leis"] and (h.act != "leis" or h.sitting) or (h.act == "work" and h.at_pc)):
				act_t = 0.0   # 主人站起来了
			bubble.text = ("呼噜呼噜" if kind == "cat" else "♥")
			if act_t <= 0.0:
				_end("")
		"self":
			act_t -= dt
			if kind == "dog":
				rotation.y += 9.0 * dt   # 追自己的尾巴
			if act_t <= 0.0:
				_end("")
		"play", "climb", "sit", "cuddle", "greet":
			act_t -= dt
			if act_t <= 0.0:
				_end("")
	_animate(walking)
	bubble.visible = car.is_roof_open() and bubble.text != ""

func _pick() -> void:
	bubble.text = ""
	var hero: Node3D = car.hero
	var home: bool = not hero.outside and not hero.seated   # 主人在车厢里
	# 主人刚回车：跑去迎接
	if hero.just_boarded > 0.0 and greet_cd <= 0.0:
		greet_cd = 20.0
		_go(hero.position + Vector3(0.3, 0, 0), "greet")
		bubble.text = "汪汪！" if kind == "dog" else "喵~"
		return
	# 饿了：食盆里有粮就去吃
	if hunger < 45.0:
		var bowl: Dictionary = car.find_furn("petbowl")
		if not bowl.is_empty() and car.bowl >= 1.0:
			use_e = bowl
			_go(car.use_spot(bowl), "eat")
			return
		bubble.text = "（饿……）" if bowl.is_empty() else "（食盆空了）"
		if home:   # 去找主人讨吃的
			_go(hero.position + Vector3(0.35, 0, 0.2), "beg")
			return
	# 困了 / 夜里：睡觉
	if energy < 30.0 or (main.night > 0.7 and energy < 80.0):
		var nest: Dictionary = car.find_furn("petbed")
		if nest.is_empty() and kind == "cat":
			nest = car.find_furn("cattree")
		if nest.is_empty():
			# 没窝：趴在主人睡的那张床的床脚（主人没在睡就找一张床）
			nest = hero.use_e if (hero.act == "sleep" and not hero.use_e.is_empty() and hero.use_e in car.furn) else car.find_use("sleep")
		use_e = nest
		var tgt: Vector3 = car.free_floor_spot()
		if not nest.is_empty():
			tgt = _bed_foot(nest) if F.FURN[nest.id].get("use", "") == "sleep" else car.use_spot(nest)
		_go(tgt, "sleep")
		return
	var r := randf()
	# 主人在做饭：凑过去讨吃的
	if home and hero.act == "cook" and r < 0.6:
		_go(hero.position + Vector3(0.3, 0, 0.25), "beg")
		return
	# 主人坐着（弹吉他 / 看电视 / 在电脑前）：跳上腿依偎（狗趴在脚边）
	if home and (hero.act in ["guitar", "tv", "leis"] and (hero.act != "leis" or hero.sitting) or (hero.act == "work" and hero.at_pc)) and r < 0.45:
		_go(hero.position + Vector3(0.2, 0, 0.15), "lap")
		return
	r = randf()
	# 白天、不下雨：趴在窗边软垫上晒太阳（没有软垫就趴车窗边地上）
	var ws: Dictionary = car.find_furn("windowseat")
	if main.night < 0.3 and main.weather.kind != "rain" and not ws.is_empty() and r < 0.22 and not (hero.act == "sip" and hero.use_e == ws):
		use_e = ws
		_go(car.use_spot(ws), "sun")
		return
	if main.night < 0.3 and main.weather.kind != "rain" and r < 0.12:
		var zn: Dictionary = car.zones[0]
		var side := 1.0 if randf() < 0.5 else -1.0
		_go(Vector3(randf_range(zn.x0 + 0.3, -zn.x0 - 0.3), 0, side * (-zn.z0 - 0.12)), "sun")
		return
	if r < 0.45 and kind == "cat":
		var tree: Dictionary = car.find_furn("cattree")
		if not tree.is_empty():
			use_e = tree
			_go(car.furn_pos(tree), "climb")
			return
	if r < 0.6:
		var toy: Dictionary = car.find_furn("pettoy")
		if not toy.is_empty():
			use_e = toy
			_go(car.use_spot(toy), "play")
			return
	# 白天打个盹：宠物窝、没人在睡的床、或者随便找块地
	if r < 0.68 and energy < 85.0:
		var spot: Dictionary = car.find_furn("petbed")
		if spot.is_empty():
			var bed: Dictionary = car.find_use("sleep")
			if not bed.is_empty() and not (hero.act == "sleep" and hero.use_e == bed):
				spot = bed
		use_e = spot
		_go(car.free_floor_spot() if spot.is_empty() else (_bed_foot(spot) if F.FURN[spot.id].get("use", "") == "sleep" else car.use_spot(spot)), "nap")
		return
	# 自己玩（没玩具也会玩：狗追尾巴、猫舔毛）
	if r < 0.78:
		act = "self"
		act_t = randf_range(2.5, 4.0)
		bubble.text = "（追尾巴！）" if kind == "dog" else "（舔舔毛）"
		return
	if r < 0.9 and home:
		_go(hero.position + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.3, 0.3)), "sit")   # 跟在主人身边
		return
	_go(car.free_floor_spot(), "sit")

# 主人叫它：摸摸时凑到主人跟前摇尾巴；扔球时追球、叼回来；逗猫棒前面扑来扑去。返回这一帧在不在跑
func _with(dt: float) -> bool:
	var h: Node3D = car.hero
	var fwd := Vector3(cos(h.rotation.y), 0, -sin(h.rotation.y))
	var tgt: Vector3 = h.position + fwd * 0.4
	var jump := false
	if h.act == "playpet":
		if kind == "dog" and h.ball and is_instance_valid(h.ball):
			if h.ball_fly < 9.0 and not h.ball_carried:
				tgt = h.ball_to   # 追球
				if h.ball_fly >= 0.7 and Vector2(position.x - h.ball_to.x, position.z - h.ball_to.z).length() < 0.25:
					h.ball_carried = true   # 叼住了
			bubble.text = "（叼回来！）" if h.ball_carried else "汪！"
		else:
			jump = true
			bubble.text = "（扑！）"
	else:
		bubble.text = "♥"
	tgt = car.clamp_floor(tgt)
	var to := tgt - position
	to.y = 0.0
	var moving := to.length() > 0.08
	if moving:
		var step := to.normalized() * 2.4 * dt
		position += step if step.length() < to.length() else to
		position.y = car.floor_y_at(position.x)
		rotation.y = lerp_angle(rotation.y, atan2(-to.z, to.x), 1.0 - exp(-12.0 * dt))
	else:
		_face_to(h.position)
	body.position.y = absf(sin(t * 7.0)) * 0.3 if jump else 0.0
	return moving

# 主人开始做饭 / 坐下：放下手上不要紧的事（晒太阳、发呆、自己玩……）凑过去讨吃的 / 依偎
func _react(dt: float) -> void:
	react_cd -= dt
	if react_cd > 0.0 or not (act in ["sun", "self", "sit", "play", "climb", "nap"]):
		return
	var h: Node3D = car.hero
	if h.outside or h.seated:
		return
	if h.act == "cook":
		react_cd = 20.0
		_end("")
		_go(h.position + Vector3(0.3, 0, 0.25), "beg")
	elif (h.act in ["guitar", "tv", "leis"] and (h.act != "leis" or h.sitting) or (h.act == "work" and h.at_pc)) and randf() < 0.6:
		react_cd = 25.0
		_end("")
		_go(h.position + Vector3(0.2, 0, 0.15), "lap")
	else:
		react_cd = 1.0

# 床脚（床尾那头的床面上方；主角睡觉时脚在家具的 +X 那头）
func _bed_foot(bed: Dictionary) -> Vector3:
	var f: Dictionary = F.FURN[bed.id]
	return car.furn_pos(bed) + Vector3(f.w * F.CELL / 2.0 - 0.22, 0, 0.18).rotated(Vector3.UP, bed.r * PI / 2.0)

func _face_to(p: Vector3) -> void:
	var d := p - position
	rotation.y = atan2(-d.z, d.x)

# 刚收养：从车厢后门跑进来，冲到主人身边
func run_in() -> void:
	var zn: Dictionary = car.zones[0]
	position = car.clamp_floor(Vector3(zn.x0 + 0.2, 0, 0))
	greet_cd = 20.0
	_go(car.hero.position + Vector3(0.3, 0, 0), "greet")
	bubble.text = "汪！" if kind == "dog" else "喵？"

func _go(p: Vector3, next: String) -> void:
	p = car.clamp_floor(p)
	walk_to = p
	walk_next = next
	act = "walk"
	body.position = Vector3.ZERO
	body.rotation = Vector3.ZERO

func _start(a: String) -> void:
	act = a
	match a:
		"eat":
			if use_e.is_empty() or not (use_e in car.furn) or car.bowl < 1.0:
				act = "idle"
				return
			car.bowl = maxf(0.0, car.bowl - 1.0)
			act_t = 4.0
		"sleep", "nap":
			act_t = 14.0 if a == "sleep" else randf_range(6.0, 10.0)
			if not use_e.is_empty() and use_e in car.furn:
				var f: Dictionary = F.FURN[use_e.id]
				if f.get("use", "") == "sleep":
					position = _bed_foot(use_e)   # 趴在床脚
					body.position.y = f.get("top", 0.3) + 0.05
				elif use_e.id == "petbed" or use_e.id == "cattree":
					position = car.furn_pos(use_e)
					body.position.y = 0.95 if use_e.id == "cattree" else 0.08
			body.rotation.z = 0.0
		"sun":
			act_t = randf_range(6.0, 9.0)
			if not use_e.is_empty() and use_e in car.furn and use_e.id == "windowseat":
				position = car.furn_pos(use_e)
				body.position.y = 0.42   # 趴在软垫上
			rotation.y = randf() * TAU
		"beg":
			act_t = randf_range(4.0, 6.0)
			bubble.text = "（眼巴巴地看着）" if kind == "dog" else "喵~（蹭腿）"
		"lap":
			act_t = randf_range(8.0, 12.0)
			var h: Node3D = car.hero
			if kind == "cat":
				position = car.clamp_floor(h.position)
				body.position.y = 0.42   # 跳到腿上
			_face_to(h.position)
		"climb":
			act_t = randf_range(6.0, 10.0)
			body.position.y = 0.95
			bubble.text = "（在高处巡视）"
		"play":
			act_t = 5.0
			bubble.text = "（扑球！）" if kind == "dog" else "（玩逗猫棒）"
		"cuddle":
			act_t = 8.0
			bubble.text = "♥"
		"greet":
			act_t = 2.5
		"sit":
			act_t = randf_range(3.0, 7.0)

func _end(say: String) -> void:
	body.position = Vector3.ZERO
	body.rotation = Vector3.ZERO
	bubble.text = say
	act = "idle"

func _animate(walking: bool) -> void:
	for i in legs.size():
		legs[i].rotation.z = sin(t * 16.0 + (i % 2) * PI + (i / 2) * PI * 0.5) * 0.6 if walking else 0.0
	var wag := 6.0 if kind == "dog" else 1.5
	var amp := 0.6 if (act in ["greet", "play", "cuddle", "with"] or walking) else 0.2
	tail.rotation.x = sin(t * wag * (2.0 if act in ["greet", "with"] else 1.0)) * amp
	# 睡觉：缩成一团，身体压扁一点，跟着呼吸起伏
	if act in ["sleep", "nap", "sun"] or (act == "lap" and kind == "cat"):
		body.scale = Vector3(0.85, 0.65 + sin(t * 2.0) * 0.03, 1.15)
		head.rotation.z = -0.4
	else:
		body.scale = Vector3.ONE
		head.rotation.z = 0.0
	# 吃东西：低头；讨吃的：抬头；猫舔毛：低头一下一下地舔
	if act == "eat":
		head.rotation.z = -0.5 + sin(t * 10.0) * 0.1
	elif act == "beg":
		head.rotation.z = 0.35
	elif act == "self" and kind == "cat":
		head.rotation.z = -0.6 + sin(t * 9.0) * 0.25
	# 玩：上下蹦
	if act == "play" or act == "greet":
		body.position.y = absf(sin(t * 8.0)) * 0.12

# ---------------- 存档 ----------------
func to_dict() -> Dictionary:
	return {"kind": kind, "name": pet_name, "hunger": hunger, "energy": energy}
