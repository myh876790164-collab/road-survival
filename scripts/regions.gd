# 六个地区（照网页版 RD_BIOMES）：荒漠公路 → 废墟城郊 → 枯死森林 → 辐射荒原 → 冰封高原 → 外星坠落区，然后循环
# 每个地区：地面和路的颜色、护栏样式、路边小物件、远景、天空色调、会来的天气、怪物和建筑的比例
extends RefCounted

const LP = preload("res://scripts/lp.gd")
const Spin = preload("res://scripts/spin.gd")

const REGION_KM := 6.0       # 每个地区多长（公里）
const BLEND_KM := 0.8        # 地区交界处慢慢过渡的长度

const LIST := [
	{"key": "desert", "name": "荒漠公路",
		"g": ["c99c68", "b98a5a", "d6ad7a"], "road": ["4d4642", "3f3936"], "rail": "steel",
		"sky": ["5a8fc8", "e8cfa0"], "fog": "d8b890", "tint": "fff0d8",
		"weather": ["sand", "sand", "rain"], "mon": {}, "bld": {}},
	{"key": "ruins", "name": "废墟城郊",
		"g": ["8a847a", "6e6a62", "a09a8e"], "road": ["454548", "38383c"], "rail": "concrete",
		"sky": ["7a8a98", "c8c4bc"], "fog": "b0aca4", "tint": "f0ece4",
		"weather": ["rain", "rain", "sand"], "mon": {"ghoul": 2.0, "dog": 1.5, "vulture": 0.5},
		"bld": {"shack": 2.0, "market": 2.0, "pharmacy": 2.0, "police": 2.0, "electro": 2.0, "furnstore": 2.0, "farm": 0.2}},
	{"key": "forest", "name": "枯死森林",
		"g": ["5e5440", "4a4232", "6e6448"], "road": ["3e3c36", "32302c"], "rail": "wood",
		"sky": ["6a7468", "a8a48a"], "fog": "8a8c78", "tint": "e8ecd8",
		"weather": ["rain", "rain", "rad"], "mon": {"spider": 2.5, "dog": 1.5, "wraith": 1.5, "worm": 0.5},
		"bld": {"farm": 2.5, "camp": 2.0, "rv": 2.0, "shack": 1.5, "electro": 0.3, "market": 0.5}},
	{"key": "rad", "name": "辐射荒原",
		"g": ["5e6238", "4c5030", "6a6e40"], "road": ["3c3e36", "30322c"], "rail": "tape",
		"sky": ["5a7a50", "b8c890"], "fog": "8aa070", "tint": "e8f8d0",
		"weather": ["rad", "rad", "sand"], "mon": {"worm": 3.0, "ghoul": 1.5, "brute": 2.0, "roach": 1.5},
		"bld": {"factory": 3.0, "lab": 2.5, "military": 1.5, "junkyard": 2.0, "farm": 0.2, "furnstore": 0.3}},
	{"key": "ice", "name": "冰封高原",
		"g": ["bccad6", "a6b8c8", "d2dde6"], "road": ["58606a", "4a525c"], "rail": "ice",
		"sky": ["7aa0c8", "d8e6f0"], "fog": "d0dce8", "tint": "e0ecff",
		"weather": ["snow", "snow", "snow"], "mon": {"wraith": 3.0, "dog": 1.0, "vulture": 1.5, "roach": 0.2, "worm": 0.2},
		"bld": {"military": 2.5, "camp": 2.0, "rv": 1.5, "lab": 1.5, "farm": 0.2, "market": 0.5}},
	{"key": "alien", "name": "外星坠落区",
		"g": ["5a4a6e", "4a3a5e", "6a5a80"], "road": ["2e2a3a", "24202e"], "rail": "crystal",
		"sky": ["3a2a6a", "b48ad6"], "fog": "8a6ab0", "tint": "e8d8ff",
		"weather": ["rad", "rad", "sand"], "mon": {"crawler": 4.0, "sentinel": 3.0, "spider": 1.5, "dog": 0.3, "roach": 0.3},
		"bld": {"pod": 5.0, "lab": 3.0, "military": 1.5, "shack": 0.3, "market": 0.3, "farm": 0.1}},
]

static func index_at(km: float) -> int:
	return int(floor(maxf(km, 0.0) / REGION_KM)) % LIST.size()   # 起点后面那几段也算第一个地区

static func at(km: float) -> Dictionary:
	return LIST[index_at(km)]

# 交界处的过渡：返回 [这个地区, 下一个地区, 过渡进度 0~1]
static func blend(km: float) -> Array:
	var i := index_at(km)
	var into := fmod(km, REGION_KM)
	var t := clampf((into - (REGION_KM - BLEND_KM)) / BLEND_KM, 0.0, 1.0)
	return [LIST[i], LIST[(i + 1) % LIST.size()], t]

static func col(r: Dictionary, key: String, k: int) -> Color:
	var v = r[key]
	return Color(v) if v is String else Color(v[k])   # 有的是一个颜色，有的是一组颜色

static func mix(b: Array, key: String, k: int) -> Color:
	return col(b[0], key, k).lerp(col(b[1], key, k), b[2])

# ======================= 护栏 =======================
static func rail(n: Node3D, rng: RandomNumberGenerator, kind: String, door := false) -> void:   # door = 北边有建筑，门前留个口子
	for s in [-1, 1]:
		var gap := rng.randi_range(-3, 9)
		for p in 10:
			if p == gap or p == gap + 1 or (door and s < 0 and p in [3, 4, 5]):
				continue
			var px := p * 4.0 + 2.0
			var z: float = s * 7.3
			match kind:
				"concrete":   # 带红白条的水泥隔离墩，有的有涂鸦
					LP.box(n, Vector3(3.4, 0.8, 0.5), Vector3(px + 2.0, 0.4, z), Color("a8a49a"), Vector3(0, rng.randf_range(-0.08, 0.08), 0))
					LP.box(n, Vector3(3.42, 0.14, 0.52), Vector3(px + 2.0, 0.62, z), Color("c8433a") if p % 2 == 0 else Color("e6e2d6"))
					if rng.randf() < 0.3:
						LP.box(n, Vector3(1.2, 0.3, 0.53), Vector3(px + 1.6, 0.35, z), [Color("3a8aa8"), Color("a83a8a"), Color("d8a23c")][rng.randi() % 3])
				"wood":       # 长青苔的木护栏
					LP.box(n, Vector3(0.18, 0.9, 0.18), Vector3(px, 0.45, z), Color("5a4430"))
					LP.box(n, Vector3(4.0, 0.16, 0.1), Vector3(px + 2.0, 0.7, z), Color("6a5038"))
					LP.box(n, Vector3(4.0, 0.16, 0.1), Vector3(px + 2.0, 0.35, z), Color("6a5038"))
					if rng.randf() < 0.4:
						LP.box(n, Vector3(1.0, 0.06, 0.12), Vector3(px + 1.5, 0.79, z), Color("5a7a3a"))
				_:
					var post := Color("8a8a82")
					var plate := Color("a8a49a") if rng.randf() > 0.3 else Color("8a5a3a")
					if kind == "ice":
						plate = Color("b8c4cc")
					LP.box(n, Vector3(0.14, 0.9, 0.14), Vector3(px, 0.45, z + s * 0.1), post)
					LP.box(n, Vector3(4.0, 0.32, 0.08), Vector3(px + 2.0, 0.65, z), plate, Vector3(0, 0.1 if rng.randf() < 0.1 else 0.0, 0))
					match kind:
						"tape":   # 缠着黄色警示胶带
							LP.box(n, Vector3(4.0, 0.08, 0.1), Vector3(px + 2.0, 0.9, z), Color("e8c030"))
						"ice":    # 挂冰柱、柱脚积雪
							for k in 3:
								LP.cyl(n, 0.05, 0.3, Vector3(px + 0.8 + k * 1.2, 0.35, z), Color("e8f4ff"), Vector3.ZERO, 4, 0.0)
							LP.ball(n, 0.4, Vector3(px, 0.0, z), Color("eef4f8"), Vector3(1.4, 0.6, 1.0), 0.0, 6)
						"crystal":  # 小水晶
							if rng.randf() < 0.4:
								LP.cyl(n, 0.12, 0.6, Vector3(px + 1.0, 0.3, z + s * 0.3), Color("c27bd6"), Vector3(0.3, 0, 0.2), 5, 0.0, 2.0)

# ======================= 路边小物件 =======================
static func prop(n: Node3D, rng: RandomNumberGenerator, pos: Vector3, key: String) -> void:
	var t := rng.randf()
	match key:
		"ruins":
			if t < 0.3:   # 断砖墙
				var w := rng.randf_range(2, 5)
				var h := rng.randf_range(1, 3)
				LP.box(n, Vector3(w, h, 0.35), pos + Vector3(0, h / 2, 0), Color("9a6a52"), Vector3(0, rng.randf() * 3, 0))
				LP.box(n, Vector3(w * 0.4, h * 0.5, 0.37), pos + Vector3(w * 0.2, h * 0.8, 0), Color("8a5a42"))
			elif t < 0.55:   # 碎石堆
				for k in 4:
					LP.box(n, Vector3(0.8, 0.5, 0.7), pos + Vector3(rng.randf_range(-1, 1), 0.2 + k * 0.1, rng.randf_range(-1, 1)), Color("8a847a").darkened(rng.randf() * 0.2), Vector3(rng.randf(), rng.randf() * 3, rng.randf()))
			elif t < 0.75:   # 报废小轿车
				var c: Color = [Color("a8432e"), Color("3a6aa8"), Color("d8a23c"), Color("6a8a5a")][rng.randi() % 4].darkened(0.3)
				var car := Node3D.new()
				car.position = pos
				car.rotation.y = rng.randf() * TAU
				n.add_child(car)
				LP.box(car, Vector3(3.6, 0.7, 1.7), Vector3(0, 0.55, 0), c)
				LP.box(car, Vector3(1.8, 0.6, 1.6), Vector3(-0.2, 1.2, 0), c.darkened(0.2))
				LP.box(car, Vector3(0.05, 0.5, 1.4), Vector3(0.72, 1.2, 0), Color("2a2a2a"))
			elif t < 0.88:   # 歪掉的路灯
				LP.cyl(n, 0.08, 5.0, pos + Vector3(0, 2.5, 0), Color("6a6a6a"), Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2)), 6)
				LP.box(n, Vector3(1.2, 0.15, 0.3), pos + Vector3(0.5, 5.0, 0), Color("6a6a6a"))
			else:   # 消防栓
				LP.cyl(n, 0.18, 0.7, pos + Vector3(0, 0.35, 0), Color("c8433a"), Vector3.ZERO, 8)
				LP.ball(n, 0.18, pos + Vector3(0, 0.7, 0), Color("c8433a"), Vector3.ONE, 0.0, 6)
		"forest":
			if t < 0.45:   # 枯树
				_dead_tree(n, rng, pos, rng.randf_range(4, 8))
			elif t < 0.65:   # 树桩
				LP.cyl(n, 0.4, 0.6, pos + Vector3(0, 0.3, 0), Color("5a4430"), Vector3.ZERO, 8)
				LP.cyl(n, 0.36, 0.02, pos + Vector3(0, 0.61, 0), Color("a88a60"), Vector3.ZERO, 8)
			elif t < 0.82:   # 倒下的树干
				LP.cyl(n, 0.3, rng.randf_range(4, 7), pos + Vector3(0, 0.3, 0), Color("4a3a2a"), Vector3(0, rng.randf() * 3, PI / 2), 8)
			else:   # 发光蘑菇
				for k in rng.randi_range(3, 6):
					var p := pos + Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8))
					LP.cyl(n, 0.04, 0.25, p + Vector3(0, 0.12, 0), Color("e6dcc6"), Vector3.ZERO, 5)
					LP.ball(n, 0.13, p + Vector3(0, 0.27, 0), Color("73eff7") if k % 2 == 0 else Color("a7f070"), Vector3(1, 0.5, 1), 2.5, 6)
		"rad":
			if t < 0.3:   # 荧光毒水洼
				LP.cyl(n, rng.randf_range(1, 2.5), 0.03, pos + Vector3(0, 0.02, 0), Color("a7f070"), Vector3.ZERO, 10, -1.0, 1.5)
			elif t < 0.55:   # 警示油桶
				for k in rng.randi_range(1, 3):
					var p := pos + Vector3(k * 0.7, 0, rng.randf_range(-0.3, 0.3))
					LP.cyl(n, 0.32, 0.9, p + Vector3(0, 0.45, 0), Color("d8b030"), Vector3(0, 0, 0.3 if k == 2 else 0.0), 8)
					LP.cyl(n, 0.33, 0.12, p + Vector3(0, 0.5, 0), Color("2a2a2a"), Vector3.ZERO, 8)
					LP.ball(n, 0.12, p + Vector3(0.1, 0.92, 0), Color("a7f070"), Vector3(1, 0.4, 1), 2.0, 6)
			elif t < 0.75:   # 警示牌
				LP.box(n, Vector3(0.1, 1.6, 0.1), pos + Vector3(0, 0.8, 0), Color("6a6a6a"))
				LP.box(n, Vector3(1.0, 0.9, 0.06), pos + Vector3(0, 1.7, 0), Color("e8c030"), Vector3(0, 0, PI / 4))
				LP.box(n, Vector3(0.3, 0.3, 0.07), pos + Vector3(0, 1.7, 0), Color("2a2a2a"))
			else:   # 滴绿水的断管道
				LP.cyl(n, 0.35, 4, pos + Vector3(0, 1.4, 0), Color("6a5a4a"), Vector3(0, rng.randf() * 3, PI / 2), 8)
				LP.ball(n, 0.15, pos + Vector3(0, 0.05, 0), Color("a7f070"), Vector3(2, 0.2, 2), 2.0, 6)
		"ice":
			if t < 0.4:   # 压雪的松树
				var h := rng.randf_range(3, 6)
				LP.cyl(n, 0.2, h * 0.3, pos + Vector3(0, h * 0.15, 0), Color("4a3a2a"), Vector3.ZERO, 6)
				for k in 3:
					var y := h * (0.3 + k * 0.22)
					var r := h * (0.32 - k * 0.08)
					LP.cyl(n, r, h * 0.3, pos + Vector3(0, y, 0), Color("3a5a4a"), Vector3.ZERO, 7, 0.0)
					LP.cyl(n, r * 0.8, h * 0.12, pos + Vector3(0, y + h * 0.06, 0), Color("eef4f8"), Vector3.ZERO, 7, 0.0)
			elif t < 0.65:   # 雪堆
				LP.ball(n, rng.randf_range(0.8, 2), pos, Color("eef4f8"), Vector3(1.6, 0.6, 1.2), 0.0, 8)
			elif t < 0.85:   # 冰岩
				LP.box(n, Vector3(1.2, 1.0, 1.0), pos + Vector3(0, 0.4, 0), Color("a8c8e0"), Vector3(rng.randf(), rng.randf() * 3, 0.3))
			else:   # 雪地标杆
				LP.box(n, Vector3(0.08, 2.0, 0.08), pos + Vector3(0, 1.0, 0), Color("e8432e"))
				LP.box(n, Vector3(0.09, 0.3, 0.09), pos + Vector3(0, 1.6, 0), Color("f4f4f4"))
		"alien":
			if t < 0.45:   # 水晶簇
				for k in rng.randi_range(3, 6):
					var h := rng.randf_range(0.6, 2.2)
					LP.cyl(n, h * 0.18, h, pos + Vector3(rng.randf_range(-0.6, 0.6), h / 2, rng.randf_range(-0.6, 0.6)), Color("c27bd6") if k % 2 == 0 else Color("73eff7"), Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4)), 5, 0.0, 2.0)
			elif t < 0.7:   # 浮空岩（会转）
				var sp := Spin.new()
				sp.position = pos + Vector3(0, rng.randf_range(2, 5), 0)
				sp.axis = Vector3.UP
				sp.speed = rng.randf_range(0.2, 0.6)
				n.add_child(sp)
				LP.box(sp, Vector3(1.4, 0.9, 1.1), Vector3.ZERO, Color("4a3a5e"), Vector3(0.3, 0, 0.2))
				LP.cyl(sp, 0.4, 0.8, Vector3(0, -0.7, 0), Color("c27bd6"), Vector3(PI, 0, 0), 5, 0.0, 1.5)
			else:   # 发光触须
				for k in 3:
					LP.cyl(n, 0.1, 1.8, pos + Vector3(k * 0.4, 0.9, 0), Color("6a3a8a"), Vector3(0, 0, -0.3 + k * 0.3), 6, 0.03)
					LP.ball(n, 0.1, pos + Vector3(k * 0.4 + (k - 1) * 0.5, 1.8, 0), Color("73eff7"), Vector3.ONE, 3.0, 5)
		_:
			_desert_prop(n, rng, pos)

static func _dead_tree(n: Node3D, rng: RandomNumberGenerator, pos: Vector3, h: float) -> void:
	var c := Color("3e3226")
	LP.cyl(n, 0.22, h, pos + Vector3(0, h / 2, 0), c, Vector3(rng.randf_range(-0.1, 0.1), 0, rng.randf_range(-0.1, 0.1)), 6, 0.08)
	for k in rng.randi_range(2, 4):
		var y := h * rng.randf_range(0.45, 0.85)
		var a := rng.randf() * TAU
		LP.cyl(n, 0.07, h * 0.35, pos + Vector3(cos(a) * 0.5, y, sin(a) * 0.5), c, Vector3(sin(a) * 0.9, 0, -cos(a) * 0.9), 5, 0.02)
	if rng.randf() < 0.3:   # 停着一只乌鸦
		LP.box(n, Vector3(0.25, 0.15, 0.12), pos + Vector3(0, h + 0.05, 0), Color("1a1a22"))

static func _desert_prop(n: Node3D, rng: RandomNumberGenerator, pos: Vector3) -> void:
	var t := rng.randf()
	if t < 0.35:
		var s := rng.randf_range(0.4, 1.4)
		LP.box(n, Vector3(s * 1.3, s, s), pos + Vector3(0, s * 0.35, 0), Color("a86e4a") if rng.randf() < 0.5 else Color("8e5a3c"), Vector3(rng.randf(), rng.randf() * 3, rng.randf() * 0.4))
	elif t < 0.62:
		var h := rng.randf_range(1.4, 3.0)
		var cc := Color("6e8a4a")
		LP.cyl(n, 0.22, h, pos + Vector3(0, h / 2, 0), cc, Vector3.ZERO, 6)
		LP.ball(n, 0.22, pos + Vector3(0, h, 0), cc, Vector3.ONE, 0.0, 6)
		if rng.randf() < 0.7:
			LP.box(n, Vector3(0.5, 0.18, 0.18), pos + Vector3(0.3, h * 0.55, 0), cc)
			LP.cyl(n, 0.15, 0.7, pos + Vector3(0.5, h * 0.55 + 0.35, 0), cc, Vector3.ZERO, 6)
	elif t < 0.75:
		var bc := Color("8a5a3a") if rng.randf() < 0.5 else Color("a8432e")
		LP.cyl(n, 0.32, 0.9, pos + Vector3(0, 0.45, 0), bc, Vector3.ZERO, 8)
		LP.cyl(n, 0.33, 0.06, pos + Vector3(0, 0.7, 0), bc.darkened(0.3), Vector3.ZERO, 8)
	elif t < 0.87:
		LP.cyl(n, 0.45, 0.28, pos + Vector3(0, 0.14, 0), Color("2a2622"), Vector3.ZERO, 10, 0.45)
		LP.cyl(n, 0.22, 0.3, pos + Vector3(0, 0.15, 0), Color("b98a5a"), Vector3.ZERO, 8)
	else:
		var w := Color("7a5a3c")
		for k in 3:
			LP.box(n, Vector3(0.1, 1.2, 0.1), pos + Vector3(k * 1.4, 0.6, 0), w)
		LP.box(n, Vector3(2.9, 0.08, 0.06), pos + Vector3(1.4, 0.9, 0), w)
		LP.box(n, Vector3(0.35, 0.3, 0.25), pos + Vector3(1.4, 1.3, 0.05), Color("efe2c6"))

# ======================= 远景（离路 60~120 米） =======================
static func far(n: Node3D, rng: RandomNumberGenerator, key: String) -> void:
	var side := -1 if rng.randf() < 0.75 else 1
	var p := Vector3(rng.randf_range(5, 35), 0, side * rng.randf_range(75, 120))
	match key:
		"ruins":   # 残破的高楼（窗洞）
			var w := rng.randf_range(10, 18)
			var h := rng.randf_range(18, 40)
			var c := Color("7a7670").darkened(rng.randf() * 0.2)
			LP.box(n, Vector3(w, h, w * 0.7), p + Vector3(0, h / 2, 0), c)
			LP.box(n, Vector3(w * 0.5, h * 0.25, w * 0.72), p + Vector3(w * 0.3, h * 0.92, 0), c.lightened(0.1), Vector3(0, 0, 0.3))   # 缺角
			for y in range(3, int(h) - 2, 4):
				LP.box(n, Vector3(w * 0.9, 1.2, w * 0.72), p + Vector3(0, y, 0), Color("2a2a2e"))
			if rng.randf() < 0.3:   # 吊车
				LP.box(n, Vector3(1, h * 1.3, 1), p + Vector3(w, h * 0.65, 0), Color("c8a030"))
				LP.box(n, Vector3(h * 0.7, 0.8, 0.8), p + Vector3(w + h * 0.25, h * 1.3, 0), Color("c8a030"))
		"forest":   # 雾里的枯松山脊
			for k in 5:
				var h := rng.randf_range(10, 18)
				LP.cyl(n, h * 0.25, h, p + Vector3(k * 6 - 12, h / 2, rng.randf_range(-8, 8)), Color("3e4236"), Vector3.ZERO, 6, 0.0)
		"rad":   # 冷却塔（冒白汽）/ 闪红灯的烟囱 / 电线塔
			if rng.randf() < 0.5:
				LP.cyl(n, 14, 30, p + Vector3(0, 15, 0), Color("a8a49a"), Vector3.ZERO, 14, 9)
				LP.cyl(n, 9.2, 4, p + Vector3(0, 31, 0), Color("b8b4aa"), Vector3.ZERO, 14, 10)
				_steam(n, p + Vector3(0, 34, 0))
			else:
				LP.cyl(n, 1.6, 40, p + Vector3(0, 20, 0), Color("8a4a3a"), Vector3.ZERO, 10, 1.1)
				LP.ball(n, 0.8, p + Vector3(0, 40.5, 0), Color("ff3a2a"), Vector3.ONE, 5.0, 6)
				LP.box(n, Vector3(24, 14, 14), p + Vector3(14, 7, 0), Color("6a6458"))
		"ice":   # 锯齿雪山
			for k in 3:
				var h := rng.randf_range(30, 55)
				var q := p + Vector3(k * 26 - 26, 0, rng.randf_range(-10, 10))
				LP.cyl(n, h * 0.6, h, q + Vector3(0, h / 2, 0), Color("6a849c"), Vector3.ZERO, 6, 0.0)
				LP.cyl(n, h * 0.24, h * 0.4, q + Vector3(0, h * 0.8, 0), Color("eef4f8"), Vector3.ZERO, 6, 0.0)
		"alien":   # 半截巨型飞船残骸 / 发光环的尖塔
			if rng.randf() < 0.5:
				var s := Node3D.new()
				s.position = p
				s.rotation = Vector3(0.2, rng.randf() * 3, 0.5)
				n.add_child(s)
				LP.cyl(s, 10, 50, Vector3(0, 10, 0), Color("4a4a5a"), Vector3(PI / 2, 0, 0), 10)
				for k in 4:
					LP.cyl(s, 10.3, 1, Vector3(0, 10, -18 + k * 12), Color("73eff7"), Vector3(PI / 2, 0, 0), 10, -1.0, 2.0)
			else:
				var h := rng.randf_range(35, 55)
				LP.cyl(n, 3, h, p + Vector3(0, h / 2, 0), Color("3a2a5a"), Vector3.ZERO, 6, 0.3)
				var ring := Spin.new()
				ring.position = p + Vector3(0, h * 0.7, 0)
				ring.axis = Vector3.UP
				ring.speed = 0.5
				n.add_child(ring)
				LP.cyl(ring, 8, 0.6, Vector3.ZERO, Color("c27bd6"), Vector3(0.3, 0, 0), 16, -1.0, 2.5)
		_:   # 荒漠：台阶状平顶方山
			var w := rng.randf_range(18, 34)
			var h := rng.randf_range(14, 26)
			var mc := Color("a86e4a") if rng.randf() < 0.5 else Color("8e5a3c")
			LP.box(n, Vector3(w * 1.5, h * 0.35, w * 0.9), p + Vector3(0, h * 0.17, 0), mc.darkened(0.1))
			LP.box(n, Vector3(w, h, w * 0.6), p + Vector3(0, h * 0.5, 0), mc)
			LP.box(n, Vector3(w * 1.06, h * 0.08, w * 0.66), p + Vector3(0, h, 0), mc.lightened(0.12))

static func _steam(n: Node3D, pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = 10
	p.lifetime = 6.0
	p.direction = Vector3.UP
	p.spread = 15
	p.gravity = Vector3(-0.5, 0.6, 0)
	p.initial_velocity_min = 2
	p.initial_velocity_max = 3
	p.scale_amount_min = 4
	p.scale_amount_max = 8
	var sm := SphereMesh.new()
	sm.radius = 1
	sm.height = 2
	sm.radial_segments = 6
	sm.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 1, 1, 0.35)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = m
	p.mesh = sm
	n.add_child(p)
