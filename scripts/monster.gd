# 怪物：10 种低多边形怪物。追车（主角下车时也会追主角）、被撞飞、被打死碎成小块
# 特殊类型：fly 会飞（撞不到）、ranged 远程吐酸 / 发光弹、heavy 巨型（撞不飞，撞它车会受重伤）、night 只在夜里出现
extends Node3D

const LP = preload("res://scripts/lp.gd")
const Looks = preload("res://scripts/monster_looks.gd")
const Projectile = preload("res://scripts/projectile.gd")

# 数值参照网页版 RD_MONSTERS（血量、伤害），速度换成 米/秒
# w = 出现权重，km = 多少公里以后才出现，n = 一群几只
const KINDS := {
	"roach": {"name": "辐射蟑螂", "hp": 8.0, "dmg": 1.0, "spd": 6.5, "col": "946640", "glow": "a7f070", "w": 3.0, "km": 0.0, "n": [3, 6]},
	"dog": {"name": "变异野狗", "hp": 24.0, "dmg": 2.0, "spd": 10.0, "col": "86603e", "glow": "ef7d57", "w": 4.0, "km": 0.0, "n": [2, 4]},
	"ghoul": {"name": "辐射食尸鬼", "hp": 45.0, "dmg": 3.5, "spd": 4.0, "col": "86925e", "glow": "a7f070", "w": 3.0, "km": 0.0, "n": [1, 3]},
	"vulture": {"name": "变异秃鹫", "hp": 28.0, "dmg": 2.5, "spd": 8.5, "col": "4e4054", "glow": "b13e53", "w": 2.0, "km": 0.2, "n": [1, 3], "fly": 4.0},
	"spider": {"name": "辐射蜘蛛", "hp": 60.0, "dmg": 4.0, "spd": 7.5, "col": "3e3a52", "glow": "73eff7", "w": 2.0, "km": 0.4, "n": [1, 3]},
	"worm": {"name": "酸液蠕虫", "hp": 80.0, "dmg": 5.0, "spd": 2.2, "col": "b8a654", "glow": "a7f070", "w": 1.5, "km": 0.7, "n": [1, 2], "ranged": 14.0, "shot": "acid"},
	"brute": {"name": "发光巨人", "hp": 280.0, "dmg": 10.0, "spd": 3.0, "col": "6a7a42", "glow": "a7f070", "w": 0.7, "km": 1.5, "n": [1, 1], "heavy": true},
	"wraith": {"name": "荒原游魂", "hp": 70.0, "dmg": 4.5, "spd": 7.0, "col": "cfe3f0", "glow": "73eff7", "w": 2.5, "km": 0.0, "n": [1, 3], "fly": 1.0, "night": true},
	"crawler": {"name": "外星爬行者", "hp": 130.0, "dmg": 6.0, "spd": 8.0, "col": "4b3378", "glow": "c27bd6", "w": 1.5, "km": 3.0, "n": [2, 4]},
	"sentinel": {"name": "外星守卫", "hp": 420.0, "dmg": 12.0, "spd": 2.5, "col": "2a2240", "glow": "73eff7", "w": 0.5, "km": 5.0, "n": [1, 1], "ranged": 20.0, "shot": "plasma", "heavy": true},
	# 铁颅帮战车：只在铁颅帮来找麻烦时出现，开在你旁边朝车开枪
	"gangcar": {"name": "铁颅帮战车", "hp": 260.0, "dmg": 4.0, "spd": 0.0, "col": "6a4a32", "glow": "ffd860", "w": 0.0, "km": 9999.0, "n": [1, 1], "ranged": 20.0, "shot": "bullet", "heavy": true, "gang": true},
	# 副本专用（dun）：只在副本里出现。block = 挡路的东西（大门、能量核心），boss = 首领
	"cavebug": {"name": "洞穴甲虫", "hp": 30.0, "dmg": 2.5, "spd": 9.0, "col": "8a7a5a", "glow": "ffd060", "w": 0.0, "km": 9999.0, "n": [2, 4], "dun": true},
	"digworm": {"name": "钻地虫", "hp": 70.0, "dmg": 4.5, "spd": 6.0, "col": "9a7a8a", "glow": "ff9a50", "w": 0.0, "km": 9999.0, "n": [1, 2], "dun": true},
	"ghost": {"name": "幽灵", "hp": 40.0, "dmg": 3.0, "spd": 8.0, "col": "e8f4ff", "glow": "a0ffd0", "w": 0.0, "km": 9999.0, "n": [2, 4], "fly": 1.0, "lit": true, "dun": true},
	"banshee": {"name": "尖啸女妖", "hp": 90.0, "dmg": 5.0, "spd": 9.5, "col": "d8c8f0", "glow": "c0a0ff", "w": 0.0, "km": 9999.0, "n": [1, 2], "fly": 1.2, "lit": true, "dun": true},
	"raider": {"name": "铁颅打手", "hp": 50.0, "dmg": 4.0, "spd": 8.5, "col": "c8906a", "glow": "ffcd75", "w": 0.0, "km": 9999.0, "n": [2, 3], "dun": true},
	"gunner": {"name": "铁颅枪手", "hp": 45.0, "dmg": 3.0, "spd": 6.0, "col": "c8906a", "glow": "fff0a0", "w": 0.0, "km": 9999.0, "n": [1, 2], "ranged": 18.0, "shot": "bullet", "dun": true},
	"gate": {"name": "堡垒大门", "hp": 900.0, "dmg": 0.0, "spd": 0.0, "col": "866040", "glow": "e04a3a", "w": 0.0, "km": 9999.0, "n": [1, 1], "heavy": true, "block": true, "dun": true},
	"warlord": {"name": "铁颅军阀", "hp": 1600.0, "dmg": 7.0, "spd": 7.0, "col": "8a8a94", "glow": "e04a3a", "w": 0.0, "km": 9999.0, "n": [1, 1], "heavy": true, "boss": true, "ranged": 26.0, "shot": "bullet", "dun": true},
	"core": {"name": "能量核心", "hp": 420.0, "dmg": 0.0, "spd": 0.0, "col": "6a6488", "glow": "73eff7", "w": 0.0, "km": 9999.0, "n": [1, 1], "heavy": true, "block": true, "dun": true},
	"adrone": {"name": "外星无人机", "hp": 40.0, "dmg": 3.0, "spd": 11.0, "col": "7a6a98", "glow": "73eff7", "w": 0.0, "km": 9999.0, "n": [2, 3], "fly": 3.2, "ranged": 13.0, "shot": "plasma", "dun": true},
}

var main: Node
var kind := "dog"
var hp := 10.0
var dead := false
var vel := Vector3.ZERO
var knocked := false
var spin := Vector3.ZERO
var anim_t := 0.0
var attack_cd := 0.0
var attack_show := 0.0
var flash := 0.0
var ram_cd := 0.0
var fly_h := 0.0
var gx := 8.0      # 铁颅帮战车：跟在车前 / 后多远
var gz := 3.5      # 开在哪条车道（相对你的车）
# 副本里用的
var hp_max := 10.0
var dmg_mul := 1.0     # 伤害倍数
var cd_mul := 1.0      # 攻击间隔倍数（狂暴时变小）
var shield_up := false # 能量核心开着护盾（几乎打不动）
var pace := false      # 首领：跑在你车前面 px 米处
var px := 16.0
var bubble: MeshInstance3D

var low: Node3D
var legs: Array = []
var arms: Array = []
var wings: Array = []
var segs: Array = []
var segs2: Array = []   # 幽灵的破布下摆
var flash_mat: StandardMaterial3D
var flash_parts: Array = []
var flash_on := false

func setup(m: Node, k: String) -> void:
	main = m
	kind = k
	hp = KINDS[k].hp
	hp_max = hp
	anim_t = randf() * 10.0
	fly_h = KINDS[k].get("fly", 0.0)

func _ready() -> void:
	_build()
	position.y = fly_h

func info() -> Dictionary:
	return KINDS[kind]

func is_heavy() -> bool:
	return info().get("heavy", false)

func is_flying() -> bool:
	return fly_h > 1.5

# ======================= 外观 =======================
func _build() -> void:
	low = Node3D.new()
	add_child(low)
	var c := Color(info().col)
	var glow := Color(info().glow)
	if not Looks.build(self, kind, c, glow) and kind == "wraith":
		_spectre(c, glow, 1.0)
	if kind == "gangcar":
		Looks.gang_truck(low)
	if info().get("dun", false):
		_build_dun(c, glow)
	# 受击时整只闪一下白：所有部件共用一层覆盖材质，不闪的时候拿掉
	flash_mat = StandardMaterial3D.new()
	flash_mat.albedo_color = Color(1, 1, 0.92, 0.0)
	flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for q in low.find_children("*", "MeshInstance3D", true, false):
		if not q.material_override or q.material_override.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			flash_parts.append(q)

func _show_flash(on: bool) -> void:
	if on != flash_on:
		flash_on = on
		for q in flash_parts:
			q.material_overlay = flash_mat if on else null
	if on:
		flash_mat.albedo_color.a = flash * 0.75

# 副本专用怪的样子
func _build_dun(c: Color, glow: Color) -> void:
	match kind:
		"cavebug":
			LP.ball(low, 0.42, Vector3(-0.05, 0.45, 0), c, Vector3(1.4, 0.75, 1.0), 0.0, 8)
			LP.ball(low, 0.3, Vector3(-0.6, 0.5, 0), glow, Vector3(1.0, 0.8, 1.0), 2.5, 6)   # 发光的屁股
			LP.box(low, Vector3(0.32, 0.26, 0.36), Vector3(0.5, 0.42, 0), c.darkened(0.3))
			for z in [-0.1, 0.1]:
				LP.box(low, Vector3(0.25, 0.05, 0.05), Vector3(0.72, 0.36, z * 1.5), Color("2a2018"), Vector3(0, z * 5.0, 0))
				LP.box(low, Vector3(0.05, 0.06, 0.06), Vector3(0.66, 0.5, z), glow, Vector3.ZERO, 4.0)
			_bug_legs(c.darkened(0.45), [-0.3, 0.0, 0.3], 0.3, 0.4, 0.4, 0.06)
		"digworm":
			for i in 5:
				var r := 0.4 - i * 0.04
				segs.append(LP.ball(low, r, Vector3(0.4 - i * 0.5, r, 0), c if i % 2 == 0 else c.darkened(0.15), Vector3.ONE, 0.0, 8))
			LP.cyl(low, 0.4, 0.8, Vector3(1.0, 0.42, 0), Color("c8c4bc"), Vector3(0, 0, -PI / 2), 6, 0.0)   # 钻头
			for z in [-0.18, 0.18]:
				LP.box(low, Vector3(0.06, 0.08, 0.08), Vector3(0.62, 0.62, z), glow, Vector3.ZERO, 4.0)
		"ghost", "banshee":
			var s := 0.85 if kind == "ghost" else 1.25
			_spectre(c, glow, s)
			if kind == "banshee":   # 披散的长发
				for k in 5:
					LP.box(low, Vector3(0.08, 0.9, 0.08), Vector3(-0.2 - k * 0.03, 1.55 * s - 0.3, -0.2 + k * 0.1), Color("6a5494"), Vector3(0, 0, 0.4))
		"gate":
			for k in 12:
				var h := 4.6 + randf() * 0.8
				LP.box(low, Vector3(0.7, h, 0.95), Vector3(0, h / 2.0, -5.5 + k), Color("8a8478") if k % 3 == 1 else Color("866040").darkened(randf() * 0.2))
				LP.cyl(low, 0.06, 0.5, Vector3(0, h + 0.2, -5.5 + k), Color("a8a49a"), Vector3.ZERO, 4, 0.0)
			for y in [1.2, 3.6]:
				LP.box(low, Vector3(0.8, 0.4, 12.2), Vector3(0, y, 0), Color("4a443e"))
			for s in [-1, 1]:
				LP.box(low, Vector3(0.8, 0.3, 6.0), Vector3(-0.05, 2.4, s * 3.0), Color("4a443e"), Vector3(s * 0.6, 0, 0))
				LP.box(low, Vector3(1.4, 6.5, 1.4), Vector3(0, 3.25, s * 6.6), Color("6a645e"))
			for r in [0.6, -0.6]:   # 红叉
				LP.box(low, Vector3(0.1, 2.6, 0.3), Vector3(-0.46, 2.4, 0), Color("e04a3a"), Vector3(r, 0, 0))
		"core":
			for s in [-1, 1]:
				LP.box(low, Vector3(0.7, 5.0, 0.7), Vector3(0, 2.5, s * 5.9), c)
				LP.ball(low, 0.4, Vector3(0, 5.2, s * 5.9), glow, Vector3.ONE, 3.0, 6)
			LP.cyl(low, 1.2, 0.6, Vector3(0, 0.3, 0), c.darkened(0.2), Vector3.ZERO, 8)
			LP.cyl(low, 0.65, 3.4, Vector3(0, 2.3, 0), glow, Vector3.ZERO, 8, -1.0, 3.0)
			LP.cyl(low, 0.9, 0.3, Vector3(0, 4.1, 0), c, Vector3.ZERO, 8)
			var wall := LP.box(low, Vector3(0.12, 3.0, 11.2), Vector3(0, 1.6, 0), glow)   # 拦路的能量墙
			wall.material_override = _glass(Color(0.45, 0.94, 0.97, 0.22))
			wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bubble = LP.ball(low, 2.6, Vector3(0, 2.2, 0), glow, Vector3(1, 1.1, 1), 0.0, 12)
			bubble.material_override = _glass(Color(0.66, 0.97, 1.0, 0.3))
			bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bubble.visible = false
		"adrone":
			LP.cyl(low, 0.75, 0.18, Vector3.ZERO, c, Vector3.ZERO, 10, 0.45)
			LP.ball(low, 0.3, Vector3(0, 0.15, 0), glow, Vector3.ONE, 2.5, 8)
			LP.ball(low, 0.15, Vector3(0, -0.12, 0), Color("ff6a6a"), Vector3.ONE, 3.0, 6)
			for z in [-0.6, 0.6]:
				LP.box(low, Vector3(0.4, 0.05, 0.2), Vector3(-0.3, 0.05, z), c.darkened(0.3))

func _glass(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

# 半透明的幽灵（游魂、幽灵、女妖）：s = 放大倍数
func _spectre(c: Color, glow: Color, s: float) -> void:
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(c.r, c.g, c.b, 0.55)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.emission_enabled = true
	gm.emission = glow
	gm.emission_energy_multiplier = 0.6
	var parts: Array = []
	parts.append(LP.cyl(low, 0.3 * s, 0.75 * s, Vector3(0, 1.05 * s, 0), c, Vector3.ZERO, 9, 0.2 * s))
	for i in 9:   # 一条条破布下摆，长短不一
		var an := i * TAU / 9.0
		var ln := (0.55 + (i * 5 % 4) * 0.13) * s
		var st := LP.cyl(low, 0.02 * s, ln, Vector3(cos(an) * 0.27, 0.0, sin(an) * 0.27) * s + Vector3(-0.08 * s, 0.72 * s - ln / 2.0, 0), c, Vector3(-sin(an) * 0.2, 0, cos(an) * 0.2 - 0.25), 4, 0.12 * s)
		parts.append(st)
		segs2.append(st)
	var hood := LP.ball(low, 0.27 * s, Vector3(0.0, 1.55 * s, 0), c, Vector3(1.05, 1.1, 1.0), 0.0, 9)   # 兜帽
	parts.append(hood)
	parts.append(LP.cyl(low, 0.16 * s, 0.35 * s, Vector3(-0.22, 1.66, 0) * s, c, Vector3(0, 0, 1.2), 7, 0.0))
	for z in [-0.28, 0.28]:
		var a := Node3D.new()
		a.position = Vector3(0.05, 1.32, z) * s
		a.rotation.z = 1.3
		low.add_child(a)
		arms.append(a)
		parts.append(LP.cyl(a, 0.14 * s, 0.55 * s, Vector3(0, -0.28, 0) * s, c, Vector3.ZERO, 7, 0.08 * s))   # 宽袖子
		for q in 3:
			LP.cyl(a, 0.02 * s, 0.26 * s, Vector3(0.02, -0.66, (q - 1) * 0.06) * s, Color("e8f0e8"), Vector3((q - 1) * -0.15, 0, PI), 4, 0.0, 0.6)   # 枯骨手指
	for p in parts:
		p.material_override = gm
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	LP.ball(low, 0.2 * s, Vector3(0.12, 1.53, 0) * s, Color("141a26"), Vector3(0.9, 1.05, 0.85), 0.0, 9)   # 兜帽里黑洞洞的脸
	for z in [-0.075, 0.075]:
		LP.ball(low, 0.042 * s, Vector3(0.29, 1.58, z) * s, glow, Vector3(0.6, 1.3, 1), 5.0, 6)
	LP.ball(low, 0.05 * s, Vector3(0.295, 1.44, 0) * s, glow, Vector3(0.5, 1.5, 0.9), 2.0, 6)   # 张着的嘴

# 虫子的腿：xs = 腿在身体上的前后位置，左右各一排
func _bug_legs(c: Color, xs: Array, zoff: float, y: float, ln: float, th: float) -> void:
	for x in xs:
		for z in [-zoff, zoff]:
			var l := LP.limb(low, Vector3(x, y, z), Vector3(th, ln, th), c)
			l.rotation.x = 0.7 * sign(z)
			legs.append(l)

# ======================= 每帧 =======================
func _physics_process(dt: float) -> void:
	if dead:
		return
	anim_t += dt
	attack_cd -= dt
	attack_show -= dt
	ram_cd -= dt
	flash = maxf(0.0, flash - dt * 6.0)
	_show_flash(flash > 0.0)
	if dmg_t > 0.0:
		dmg_t -= dt
		if dmg_t <= 0.0:
			_dmg_flush()
	if knocked:
		vel.y -= 22.0 * dt
		position += vel * dt
		low.rotation += spin * dt
		if position.y <= 0.0 and vel.y < 0.0:
			position.y = 0.0
			knocked = false
			vel = Vector3.ZERO
			low.rotation = Vector3(0, low.rotation.y, 0)
			if hp <= 0.0:
				die()
				return
	else:
		_chase(dt)
	_animate()

func _chase(dt: float) -> void:
	if kind == "gangcar":
		_gang_drive(dt)
		return
	if info().get("block", false):
		vel = Vector3.ZERO
		return
	if pace:
		_pace(dt)
		return
	# 追最近的目标：车，或者下了车的主角
	var car: Node3D = main.car
	var target: Node3D = car
	var reach := 2.8 + (1.0 if is_heavy() else 0.0)
	var hero: Node3D = car.hero
	if hero.outside and hero.global_position.distance_to(global_position) < car.global_position.distance_to(global_position):
		target = hero
		reach = 0.9 + (1.0 if is_heavy() else 0.0)
	var to := target.global_position - global_position
	to.y = 0.0
	var d := to.length()
	var spd: float = info().spd
	# 会飞的：平时在高处，靠近了俯冲下来（车顶高度）
	if fly_h > 0.0:
		var want_h := fly_h
		if kind == "vulture" and d < 7.0:
			want_h = 2.9 if target == car else 1.2
		position.y = move_toward(position.y, want_h + sin(anim_t * 2.0) * 0.15, 4.0 * dt)
	# 远程：在射程里就停下来吐
	var rng: float = info().get("ranged", 0.0)
	if rng > 0.0 and d < rng and d > 3.0:
		vel = to / d * 0.3
		if attack_cd <= 0.0:
			attack_cd = (2.4 if kind == "worm" else 1.6) * cd_mul
			attack_show = 0.4
			_shoot(target)
	elif d > reach:
		vel = to / d * spd
		position += vel * dt
	else:
		vel = to / maxf(d, 0.01) * 0.5
		if attack_cd <= 0.0:
			attack_cd = (1.0 if not is_heavy() else 1.6) * cd_mul
			attack_show = 0.3
			target.take_damage(info().dmg * dmg_mul)
			if target == car:
				car.on_monster_attack(self)
				if is_heavy():
					car.shake = maxf(car.shake, 0.4)
	if vel.length() > 0.1:
		low.rotation.y = lerp_angle(low.rotation.y, atan2(-vel.z, vel.x), 1.0 - exp(-10.0 * dt))

# 首领：跑在你车前面（面朝你），一边跑一边开火
func _pace(dt: float) -> void:
	var car: Node3D = main.car
	var want := Vector3(car.global_position.x + px, 0, clampf(car.global_position.z * 0.5, -3.5, 3.5))
	var to := want - global_position
	to.y = 0.0
	if to.length() > 0.3:
		vel = to.normalized() * minf(car.speed + 8.0, to.length() * 3.0)
		position += vel * dt
	else:
		vel = Vector3.ZERO
	low.rotation.y = lerp_angle(low.rotation.y, PI, 1.0 - exp(-6.0 * dt))
	if attack_cd <= 0.0 and global_position.distance_to(car.global_position) < info().get("ranged", 20.0) + px:
		attack_cd = 1.4 * cd_mul
		attack_show = 0.3
		_shoot(car)

# 铁颅帮战车：开在你车旁边（前面或后面一点、隔一条车道），一边开一边朝你开枪
func _gang_drive(dt: float) -> void:
	var car: Node3D = main.car
	var want := car.global_position + Vector3(gx, 0, gz)
	want.z = clampf(want.z, -4.4, 4.4)
	var to := want - global_position
	to.y = 0.0
	var spd: float = car.speed + 8.0
	if to.length() > 0.2:
		vel = to.normalized() * minf(spd, to.length() * 3.0)
		position += vel * dt
	low.rotation.y = lerp_angle(low.rotation.y, 0.0, 1.0 - exp(-4.0 * dt))
	if attack_cd <= 0.0 and global_position.distance_to(car.global_position) < info().ranged:
		attack_cd = 1.2
		attack_show = 0.3
		_shoot(car)

func _shoot(target: Node3D) -> void:
	var fy: float = {"sentinel": 2.8, "gangcar": 1.6, "warlord": 3.9, "gunner": 1.3}.get(kind, 0.5)
	var from := global_position + Vector3(0, fy, 0)
	var spd: float = {"sentinel": 16.0, "warlord": 20.0, "gunner": 22.0}.get(kind, 11.0)
	# 往车会开到的地方打（提前量）
	var tp: Vector3 = target.global_position + Vector3(0, 1.2, 0)
	if target == main.car:
		tp += main.car.velocity() * (from.distance_to(tp) / spd)
	var p := Projectile.new()
	p.setup(main, from, tp, 24.0 if kind == "gangcar" else spd, info().dmg * dmg_mul, Color(info().glow), info().shot != "acid")
	main.fx.add_child(p)

func _animate() -> void:
	var moving := vel.length() > 0.3 and not knocked
	var sp: float = info().spd * 1.6
	for i in legs.size():
		var l: Node3D = legs[i]
		l.rotation.z = sin(anim_t * sp + i * PI) * 0.6 if moving else 0.0
	for i in arms.size():
		var base := 1.2 if kind != "sentinel" else 0.2
		arms[i].rotation.z = base + sin(anim_t * 6.0 + i) * 0.25 + (0.6 if attack_show > 0.0 else 0.0)
	for w in wings:
		w.rotation.x = sin(anim_t * 9.0) * 0.5 * float(w.get_meta("s"))
	for i in segs.size():
		segs[i].position.y = 0.42 - i * 0.05 + sin(anim_t * 5.0 - i * 0.9) * 0.12
		segs[i].position.z = sin(anim_t * 3.0 - i * 0.8) * 0.15
	if kind in ["wraith", "ghost", "banshee", "adrone"]:
		low.position.y = sin(anim_t * 2.5) * 0.15
	for i in segs2.size():
		segs2[i].rotation.y = sin(anim_t * 3.0 + i * 1.3) * 0.25
		segs2[i].rotation.z = -0.25 + cos(i * TAU / 9.0) * 0.2 + sin(anim_t * 4.0 + i) * 0.12
	if bubble != null:
		bubble.visible = shield_up

# ======================= 受伤 =======================
# 伤害数字：机枪打得快，0.2 秒内的合成一个数字
var dmg_acc := 0.0
var dmg_t := 0.0
func _dmg_num(d: float) -> void:
	dmg_acc += d
	if dmg_t <= 0.0:
		dmg_t = 0.2

func _dmg_flush() -> void:
	if dmg_acc >= 1.0:
		var big := dmg_acc >= 60.0
		main.pop_text(global_position + Vector3(0, 3.6 if is_heavy() else 1.5, 0), str(roundi(dmg_acc)), Color("ff9a50") if big else Color("fff0c0"), 44 if big else 30)
	dmg_acc = 0.0

func hurt(dmg: float) -> void:
	if dead:
		return
	# 游魂只有被车灯照到才吃满伤害
	if (kind == "wraith" or info().get("lit", false)) and not main.car.is_lit(global_position):
		dmg *= 0.35
	if shield_up:   # 能量核心的护盾
		dmg *= 0.05
	hp -= dmg
	flash = 1.0
	_dmg_num(dmg)
	if hp <= 0.0 and not knocked:
		die()

func hit_by_car(dmg: float, push: Vector3) -> void:
	if dead or knocked or ram_cd > 0.0 or info().get("block", false):
		return
	ram_cd = 0.8
	flash = 1.0
	_dmg_num(dmg)
	main.snd.play("thud", global_position)
	if is_heavy():
		# 巨型怪撞不飞：吃一半伤害，车被顶住、受重伤
		hp -= dmg * 0.5
		main.car.take_damage(10.0)
		main.car.speed *= 0.3
		main.car.shake = 0.6
		position += Vector3(push.x, 0, push.z).normalized() * 0.6
		if hp <= 0.0:
			die()
		return
	hp -= dmg
	knocked = true
	vel = push
	spin = Vector3(randf_range(-8, 8), randf_range(-6, 6), randf_range(-10, 10))
	position.y = maxf(position.y, 0.05)

func die() -> void:
	if dead:
		return
	dead = true
	_dmg_flush()
	main.snd.play("boom" if kind in ["gangcar", "gate", "core"] else "splat", global_position)
	main.on_kill(self)
	var big := 2.0 if is_heavy() else 1.0
	LP.burst(main.fx, global_position + Vector3(0, 0.6 * big, 0), Color(info().col), int(26 * big), 6.0 * big, 0.14 * big)
	LP.burst(main.fx, global_position + Vector3(0, 0.6 * big, 0), Color(info().glow), int(10 * big), 4.0 * big, 0.1 * big)
	queue_free()
