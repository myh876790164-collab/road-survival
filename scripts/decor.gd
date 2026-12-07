# 给路边建筑加细节：门前铺地、墙脚、墙角柱、女儿墙、屋顶设备、窗框、污渍、招牌字、壁灯、门口杂物
# 建筑本体在 buildings.gd 和 road.gd；这里按 SPEC 表往上加东西，不改本体
extends RefCounted

const LP = preload("res://scripts/lp.gd")
const Scenery = preload("res://scripts/scenery.gd")

# body = [宽, 高, 深]（中心在原点）；roof = 屋顶多高（没有就是斜顶，不放设备）
# win = 窗户 [x, y, 宽, 高]；door = 门 [x, 宽, 高]；sign = [字, x, y, z, 大小, 颜色]；park = 门前画停车线
# junk = 门口和墙边扔什么；pad = 铺地颜色（没有就不铺）
const SPEC := {
	"pharmacy": {"body": [8.0, 3.6, 6.0], "roof": 3.9, "wall": "a8603a", "win": [[-2.6, 1.8, 1.8, 1.3], [2.6, 1.8, 1.8, 1.3]], "door": [0.0, 1.4, 2.3],
		"sign": ["药 店", 2.4, 4.55, 3.1, 0.66, "f4f0e0", "3a8a4a"], "pad": "a89a88", "junk": ["bags", "boxes", "bin", "gurney"]},
	"electro": {"body": [12.0, 5.0, 8.0], "roof": 5.3, "wall": "9a9a92", "win": [], "door": [3.5, 1.8, 2.8],
		"sign": ["家 电 城", -2.0, 5.9, 3.95, 0.72, "2a3a6a"], "pad": "8e8a84", "park": true, "junk": ["tvs", "boxes", "cart", "bags"]},
	"furnstore": {"body": [14.0, 5.0, 9.0], "roof": 5.25, "wall": "d8c8a8", "win": [[-4.5, 1.6, 3.6, 2.0], [4.5, 1.6, 3.6, 2.0]], "door": [0.0, 3.0, 3.0],
		"sign": ["家 具 卖 场", 0.7, 4.4, 4.74, 0.7, "7a4a2a"], "pad": "a89a88", "park": true, "junk": ["boxes", "pallet", "bags"]},
	"factory": {"body": [16.0, 5.0, 10.0], "wall": "a89a88", "win": [[5.0, 2.6, 2.2, 2.0]], "door": [-3.0, 3.0, 3.4],
		"sign": ["第 三 机 械 厂", 2.0, 4.55, 5.1, 0.6, "a8382a"], "pad": "8a827a", "junk": ["pallet", "drums", "pipes", "forklift"]},
	"farm": {"body": [8.0, 4.5, 7.0], "wall": "a83a2a", "win": [], "door": [0.0, 3.0, 3.2], "junk": ["fence", "trough", "tractor", "sacks"]},
	"lab": {"body": [10.0, 4.0, 7.0], "roof": 4.0, "wall": "e6e2d6", "win": [[-3.2, 2.4, 2.0, 1.0], [3.2, 2.4, 2.0, 1.0]], "door": [0.0, 1.6, 2.6],
		"sign": ["辐 射 研 究 所", 0.0, 3.4, 3.72, 0.42, "2a2622", "e8c030"], "pad": "9a9a94", "junk": ["drums_rad", "tape", "boxes", "gurney"]},
	"garage": {"body": [11.0, 5.0, 8.0], "roof": 5.25, "wall": "8a8a80", "win": [], "door": [0.0, 5.0, 3.6],
		"sign": ["修 车", 4.5, 5.6, 4.27, 0.5, "3a2a1a"], "pad": "7e766e", "junk": ["jacked", "drums", "pallet", "oil"]},
	"police": {"body": [10.0, 4.0, 6.0], "roof": 4.25, "wall": "d8d2c0", "win": [[-3.0, 2.4, 2.0, 1.2], [3.0, 2.4, 2.0, 1.2]], "door": [0.0, 1.6, 2.4],
		"sign": ["警 察 局", 0.0, 3.4, 3.14, 0.5, "f0f0f0"], "pad": "9a948a", "junk": ["cones", "boxes", "bags"]},
	"market": {"body": [14.0, 4.2, 8.0], "roof": 4.5, "wall": "c8b48e", "win": [], "door": [4.5, 1.8, 2.6],
		"sign": ["超 市", 0.0, 5.0, 4.14, 0.62, "f6ecd0"], "pad": "8e867c", "park": true, "junk": ["bags", "boxes", "bin", "pallet"]},
	"gas": {"body": [10.0, 3.6, 6.0], "at": [4.0, 3.0], "flip": true, "roof": 3.9, "wall": "c8b48e", "win": [[2.0, 1.6, 3.5, 1.6]], "door": [-2.0, 1.2, 2.2],
		"sign": ["加 油 站", 0.0, 5.2, 10.4, 0.7, "f6ecd0", "b8482e"], "pad": "8a8278", "junk": ["oil", "drums", "bin", "vend"]},
	"shack": {"body": [7.0, 3.0, 5.0], "wall": "b89a72", "win": [[1.8, 1.7, 1.4, 1.0]], "door": [-1.0, 1.1, 2.0], "junk": ["bags", "wash", "chair", "swing"]},
	"rv": {"junk": ["grill", "bags", "boxes"], "body": [13.0, 2.6, 4.0]},
	"junkyard": {"junk": ["drums", "engine", "pipes"], "body": [14.0, 2.4, 9.0], "sign": ["废 品 回 收", 3.0, 1.7, 4.68, 0.6, "f0e0b0"]},
	"military": {"junk": ["crates", "drums", "cones"], "body": [13.0, 2.6, 4.0], "sign": ["军 事 检 查 站", -4.3, 3.35, 1.5, 0.55, "f0e8c0", "3e4a2e"]},
	"camp": {"junk": ["wash", "sacks", "crates"], "body": [13.0, 2.6, 9.0], "sign": ["幸 存 者 营 地", 0.0, 3.5, 5.75, 0.55, "ffe0a0", "6a4a30"]},
}

static var font: Font

static func add(t: String, g: Node3D, seed_n: int, key := "desert", soil := Color("d6ad7a")) -> void:
	if not SPEC.has(t):
		return
	var sp: Dictionary = SPEC[t]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n * 131 + 7
	# 加油站本体是转了半圈的，这里再转回来，统一成「正面朝 +Z」
	var n := Node3D.new()
	g.add_child(n)
	if sp.has("at"):
		n.position = Vector3(sp.at[0], 0, sp.at[1])
	if sp.get("flip", false):
		n.rotation.y = PI
	var w: float = sp.body[0]
	var h: float = sp.body[1]
	var d: float = sp.body[2]
	var zf := d / 2.0
	if sp.has("pad"):
		_pad(n, rng, w, zf, Color(sp.pad), sp.get("park", false), 14.0 if t == "gas" else 10.0)
	if sp.has("wall"):
		_walls(n, rng, sp, w, h, zf, t)
	if sp.has("roof"):
		_roof(n, rng, w, sp.roof, d, Color(sp.wall), t)
	if sp.has("sign"):
		_sign(n, sp.sign)
	if sp.has("wall"):
		_climate(n, rng, sp, w, h, zf, t, key, soil)
	# 杂物：靠着正面墙根，躲开门
	var slots: Array = []
	if sp.has("door"):
		var dx: float = sp.door[0]
		var half: float = sp.door[1] / 2.0 + 1.0
		var x := -w / 2.0 + 0.9
		while x < w / 2.0 - 0.6:
			if absf(x - dx) > half:
				slots.append(Vector3(x, 0, zf + 1.1))
			x += 2.3
	else:
		for k in 5:
			slots.append(Vector3(-w / 2.0 + k * w / 4.0, 0, zf + 2.4) if k != 2 else Vector3(w / 2.0 + 1.6, 0, 0))
	slots.append(Vector3(w / 2.0 + 1.5, 0, zf - 1.5))
	slots.append(Vector3(-w / 2.0 - 1.5, 0, zf - 1.0))
	for i in range(slots.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var q: Vector3 = slots[i]
		slots[i] = slots[j]
		slots[j] = q
	for k in sp.junk.size():
		if k >= slots.size():
			break
		var p := Node3D.new()
		p.position = slots[k]
		p.rotation.y = rng.randf_range(-0.35, 0.35)
		n.add_child(p)
		_junk(p, rng, sp.junk[k])

# ---------------- 跟着地区变：积雪、爬藤、堆沙、水晶 ----------------
static func _climate(n: Node3D, rng: RandomNumberGenerator, sp: Dictionary, w: float, h: float, zf: float, t: String, key: String, soil: Color) -> void:
	var snow := Color("eef4fa")
	# 墙根堆起来的沙 / 土 / 雪（两侧和墙角）
	for s in [-1, 1]:
		for k in 2:
			var r := rng.randf_range(0.9, 1.5)
			LP.ball(n, r, Vector3(s * (w / 2.0 + 0.1), -r * 0.12, zf - 0.8 - k * rng.randf_range(1.6, 2.6)), snow if key == "ice" else soil, Vector3(0.75, 0.45, 1.3), 0.0, 9)
	match key:
		"ice":
			if sp.has("roof"):
				LP.box(n, Vector3(w - 0.1, 0.16, zf * 2.0 - 0.1), Vector3(0, float(sp.roof) + 0.09, 0), snow)
				for k in 4:
					LP.ball(n, 1.0, Vector3(rng.randf_range(-w * 0.4, w * 0.4), float(sp.roof) + 0.1, rng.randf_range(-zf * 0.7, zf * 0.7)), snow, Vector3(1.3, 0.35, 1.0), 0.0, 8)
			elif t == "shack":
				for s in [-1, 1]:
					LP.box(n, Vector3(7.7, 0.16, 2.9), Vector3(0, 3.76, s * 1.22), snow, Vector3(s * 0.45, 0, 0))
			elif t == "farm":
				for s in [-1, 1]:
					LP.box(n, Vector3(4.6, 0.16, 7.5), Vector3(s * 2.1, 5.98, 0), snow, Vector3(0, 0, -s * 0.55))
			for k in int((w - 0.5) / 0.6):   # 屋檐下的冰柱
				var ln := rng.randf_range(0.25, 0.75)
				LP.cyl(n, 0.0, ln, Vector3(-w / 2.0 + 0.3 + k * 0.6, h - ln / 2.0 + 0.05, zf + 0.2), Color("d4ecfa"), Vector3.ZERO, 5, 0.06)
		"forest", "rad":
			var g := Color("5a7a3a") if key == "forest" else Color("7aa040")
			for k in 4:   # 爬山虎：几条藤 + 叶子
				var x := (-1 if k % 2 == 0 else 1) * (w / 2.0 - 0.3 - rng.randf() * w * 0.16)
				var top := rng.randf_range(h * 0.55, h)
				var y := 0.1
				while y < top:
					x += rng.randf_range(-0.14, 0.14)
					LP.box(n, Vector3(0.05, 0.36, 0.03), Vector3(x, y + 0.15, zf + 0.04), Color("5a4a30"), Vector3(0, 0, rng.randf_range(-0.3, 0.3)))
					for q in 2:
						LP.ball(n, rng.randf_range(0.13, 0.24), Vector3(x + rng.randf_range(-0.25, 0.25), y + rng.randf() * 0.3, zf + 0.07), g.darkened(rng.randf() * 0.3), Vector3(1, 0.8, 0.35), 0.0, 5)
					y += 0.32
		"alien":
			for k in 5:
				var s := -1 if k % 2 == 0 else 1
				var ln := rng.randf_range(0.7, 1.9)
				LP.cyl(n, 0.22, ln, Vector3(s * (w / 2.0 + rng.randf_range(0.0, 0.6)), ln * 0.4, rng.randf_range(-zf, zf)), Color("c27bd6") if k % 3 != 0 else Color("73eff7"), Vector3(rng.randf_range(-0.4, 0.4), 0, -s * 0.4), 5, 0.0, 1.8)

# ---------------- 门前铺地 ----------------
static func _pad(n: Node3D, rng: RandomNumberGenerator, w: float, zf: float, c: Color, park: bool, far: float) -> void:
	var p := Node3D.new()
	p.position.x = -w / 2.0 - 1.0
	n.add_child(p)
	var ln := far - zf
	Scenery.paving(p, rng, w + 2.0, zf + ln / 2.0, ln, 1.9, 0.025, c, 0.05)
	for s in [-1, 1]:   # 路缘石
		LP.box(n, Vector3(0.22, 0.2, ln), Vector3(s * (w / 2.0 + 1.1), 0.08, zf + ln / 2.0), c.lightened(0.18))
	# 地上的油渍和裂缝里长出来的草
	for k in 3:
		_decal(n, Vector3(rng.randf_range(1.0, 2.2), 0.012, rng.randf_range(0.7, 1.6)), Vector3(rng.randf_range(-w / 2.0, w / 2.0), 0.06, zf + rng.randf_range(1.5, ln - 0.8)), c.darkened(0.3), rng.randf() * 3.0)
	for k in 6:
		_weed(n, rng, Vector3(rng.randf_range(-w / 2.0, w / 2.0), 0.05, zf + rng.randf_range(0.3, ln - 0.5)))
	if park:
		var x := -w / 2.0 + 0.6
		while x < w / 2.0:
			_decal(n, Vector3(0.1, 0.012, 2.6), Vector3(x, 0.065, far - 2.4), Color("e0d8c0"), 0.0)
			x += 2.7
		if rng.randf() < 0.7:
			var car := Node3D.new()
			car.position = Vector3(-w / 2.0 + 1.95 + 2.7 * (rng.randi() % 2), 0.05, far - 2.4)
			car.rotation.y = PI / 2 + rng.randf_range(-0.12, 0.12)
			n.add_child(car)
			old_car(car, rng)

static func _decal(n: Node3D, size: Vector3, pos: Vector3, c: Color, ry: float) -> void:
	var b := LP.box(n, size, pos, c, Vector3(0, ry, 0))
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _weed(n: Node3D, rng: RandomNumberGenerator, p: Vector3) -> void:
	var c := Color("8a8a4a").lerp(Color("b09a58"), rng.randf())
	for k in 3:
		LP.cyl(n, 0.035, rng.randf_range(0.25, 0.5), p + Vector3(k * 0.07 - 0.07, 0.15, 0), c, Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5)), 3, 0.0)

# 报废的小轿车（车头朝 +X）
static func old_car(n: Node3D, rng: RandomNumberGenerator) -> void:
	var c: Color = [Color("a8543a"), Color("5a7a8a"), Color("b89a5a"), Color("7a8a6a"), Color("a8a49a")][rng.randi() % 5]
	LP.box(n, Vector3(3.7, 0.5, 1.6), Vector3(0, 0.6, 0), c)
	LP.box(n, Vector3(1.0, 0.1, 1.5), Vector3(1.25, 0.89, 0), c.darkened(0.12), Vector3(0, 0, -0.05))
	LP.box(n, Vector3(1.8, 0.5, 1.4), Vector3(-0.25, 1.08, 0), Color("2a3036"))
	LP.box(n, Vector3(1.6, 0.08, 1.42), Vector3(-0.3, 1.36, 0), c)
	for x in [-1.15, -0.25, 0.62]:
		for z in [-0.7, 0.7]:
			LP.box(n, Vector3(0.08, 0.5, 0.05), Vector3(x, 1.1, z), c)
	for x in [-1.15, 1.15]:
		for z in [-0.78, 0.78]:
			var flat := rng.randf() < 0.4   # 有的轮胎瘪了
			LP.cyl(n, 0.32, 0.2, Vector3(x, 0.26 if flat else 0.32, z), Color("242020"), Vector3(PI / 2, 0, 0), 10)
			LP.cyl(n, 0.16, 0.22, Vector3(x, 0.26 if flat else 0.32, z), Color("8a8a84"), Vector3(PI / 2, 0, 0), 8)
	for z in [-0.55, 0.55]:
		LP.box(n, Vector3(0.05, 0.16, 0.3), Vector3(1.86, 0.66, z), Color("e8e0c0"))
		LP.box(n, Vector3(0.05, 0.14, 0.28), Vector3(-1.86, 0.68, z), Color("8a2a20"))
	LP.box(n, Vector3(0.1, 0.16, 1.66), Vector3(1.86, 0.42, 0), Color("5a5a56"))
	for k in 3:   # 锈斑
		LP.box(n, Vector3(rng.randf_range(0.3, 0.7), rng.randf_range(0.12, 0.3), 1.62), Vector3(rng.randf_range(-1.4, 1.4), rng.randf_range(0.45, 0.72), 0), Color("7a4a30"))

# ---------------- 墙面 ----------------
static func _walls(n: Node3D, rng: RandomNumberGenerator, sp: Dictionary, w: float, h: float, zf: float, t: String) -> void:
	var c := Color(sp.wall)
	var dk := c.darkened(0.28)
	var dx: float = sp.door[0]
	var dw: float = sp.door[1]
	var dh: float = sp.door[2]
	# 墙脚（门口断开）
	var a := -w / 2.0 - 0.06
	var b := w / 2.0 + 0.06
	var l1 := dx - dw / 2.0 - a
	var l2 := b - dx - dw / 2.0
	if t != "lab":
		if l1 > 0.1:
			LP.box(n, Vector3(l1, 0.42, 0.12), Vector3(a + l1 / 2.0, 0.21, zf + 0.04), dk)
		if l2 > 0.1:
			LP.box(n, Vector3(l2, 0.42, 0.12), Vector3(b - l2 / 2.0, 0.21, zf + 0.04), dk)
		for s in [-1, 1]:
			LP.box(n, Vector3(0.12, 0.42, zf * 2.0), Vector3(s * (w / 2.0 + 0.04), 0.21, 0), dk)
	for s in [-1, 1]:   # 墙角柱
		LP.box(n, Vector3(0.34, h, 0.34), Vector3(s * (w / 2.0 - 0.1), h / 2.0, zf - 0.1), c.lightened(0.12))
	# 门框、门槛
	var fr := Color("e0d4bc") if t != "factory" else Color("6a625a")
	for s in [-1, 1]:
		LP.box(n, Vector3(0.14, dh + 0.1, 0.16), Vector3(dx + s * (dw / 2.0 + 0.05), dh / 2.0, zf + 0.05), fr)
	LP.box(n, Vector3(dw + 0.3, 0.16, 0.18), Vector3(dx, dh + 0.05, zf + 0.05), fr)
	LP.box(n, Vector3(dw + 0.5, 0.1, 0.8), Vector3(dx, 0.06, zf + 0.4), dk.lightened(0.15))
	# 窗框 + 窗台，有的用木板钉死
	for q in sp.win:
		var p := Vector3(q[0], q[1], zf + 0.05)
		LP.box(n, Vector3(q[2] + 0.2, 0.1, 0.12), p + Vector3(0, q[3] / 2.0 + 0.04, 0), fr)
		LP.box(n, Vector3(q[2] + 0.36, 0.12, 0.26), p + Vector3(0, -q[3] / 2.0 - 0.05, 0.06), fr)
		for s in [-1, 1]:
			LP.box(n, Vector3(0.1, q[3], 0.12), p + Vector3(s * (q[2] / 2.0 + 0.04), 0, 0), fr)
		LP.box(n, Vector3(q[2] * 0.5, 0.06, 0.03), p + Vector3(-q[2] * 0.12, q[3] * 0.15, 0.02), Color("8aa8b4"), Vector3(0, 0, 0.7))   # 玻璃反光
		if rng.randf() < 0.45:
			for k in 2:
				LP.box(n, Vector3(q[2] + 0.5, 0.2, 0.06), p + Vector3(0, -0.2 + k * 0.4, 0.1), Color("9a7448").darkened(rng.randf() * 0.25), Vector3(0, 0, rng.randf_range(-0.3, 0.3)))
	# 屋檐下流下来的污渍、掉皮露出的砖
	for k in int(w * 0.8):
		var ln := rng.randf_range(0.3, 1.3)
		_decal(n, Vector3(rng.randf_range(0.12, 0.4), ln, 0.015), Vector3(rng.randf_range(-w / 2.0 + 0.4, w / 2.0 - 0.4), h - ln / 2.0, zf + 0.008), c.darkened(0.14), 0.0)
	if t != "pharmacy" and t != "farm":
		for k in 2:
			var bx := rng.randf_range(-w / 2.0 + 1.0, w / 2.0 - 1.0)
			if absf(bx - dx) < dw / 2.0 + 0.7:
				continue
			var by := rng.randf_range(0.8, h - 1.0)
			for r in 3:
				for q in 2 + (r % 2):
					_decal(n, Vector3(0.3, 0.12, 0.02), Vector3(bx + q * 0.34 - r * 0.1, by + r * 0.16, zf + 0.012), Color("a8603e").darkened(rng.randf() * 0.2), 0.0)
	# 墙根的草
	for k in 7:
		_weed(n, rng, Vector3(rng.randf_range(-w / 2.0, w / 2.0), 0, -zf - 0.2) if k % 3 == 0 else Vector3((1 if k % 2 == 0 else -1) * (w / 2.0 + 0.25), 0, rng.randf_range(-zf, zf)))
	# 侧墙：落水管、电表箱、外挂空调
	LP.cyl(n, 0.07, h, Vector3(w / 2.0 + 0.1, h / 2.0, zf - 0.6), Color("8a8a82"), Vector3.ZERO, 6)
	LP.box(n, Vector3(0.2, 0.7, 0.5), Vector3(w / 2.0 + 0.1, 1.5, zf - 1.5), Color("7a8a82"))
	LP.box(n, Vector3(0.4, 0.6, 0.9), Vector3(w / 2.0 + 0.22, h - 1.1, 0), Color("d0ccc0"))
	LP.cyl(n, 0.22, 0.06, Vector3(w / 2.0 + 0.43, h - 1.1, 0), Color("4a4a48"), Vector3(0, 0, PI / 2), 10)
	# 门上的壁灯（还亮着）
	var lx := dx + dw / 2.0 + 0.4
	LP.box(n, Vector3(0.1, 0.1, 0.35), Vector3(lx, dh + 0.1, zf + 0.15), Color("3a3632"))
	LP.cyl(n, 0.2, 0.16, Vector3(lx, dh + 0.02, zf + 0.34), Color("3a3632"), Vector3.ZERO, 8, 0.06)
	LP.ball(n, 0.1, Vector3(lx, dh - 0.07, zf + 0.34), Color("ffd890"), Vector3.ONE, 3.0, 6)
	var l := OmniLight3D.new()
	l.position = Vector3(lx, dh - 0.2, zf + 0.9)
	l.light_color = Color("ffc878")
	l.omni_range = 8.0
	l.light_energy = 1.3
	n.add_child(l)

# ---------------- 屋顶 ----------------
static func _roof(n: Node3D, rng: RandomNumberGenerator, w: float, y: float, d: float, c: Color, t: String) -> void:
	var wc := c.lightened(0.08)
	var e := 0.15
	for s in [-1, 1]:   # 女儿墙
		var ph := 0.4 if s < 0 else 0.14   # 正面矮一点，别挡招牌
		LP.box(n, Vector3(w + e * 2, ph, 0.22), Vector3(0, y + ph / 2.0, s * (d / 2.0 + e - 0.11)), wc)
		LP.box(n, Vector3(0.22, 0.4, d + e * 2), Vector3(s * (w / 2.0 + e - 0.11), y + 0.2, 0), wc)
	_decal(n, Vector3(w, 0.02, d), Vector3(0, y + 0.015, 0), Color("6e6860"), 0.0)   # 沥青屋面
	for k in 4:
		_decal(n, Vector3(rng.randf_range(0.8, 2.4), 0.02, rng.randf_range(0.6, 1.8)), Vector3(rng.randf_range(-w * 0.36, w * 0.36), y + 0.03, rng.randf_range(-d * 0.3, d * 0.3)), Color("5c5650") if k % 2 == 0 else Color("7e766c"), rng.randf())
	# 空调外机（风扇会转）、通风管、天窗、水箱
	var xs := [-w * 0.3, w * 0.02, w * 0.33]
	var zs := -d * 0.2
	for k in 3:
		if t == "lab" and k == 0:
			continue   # 圆顶占着
		var p := Vector3(xs[k], y, zs + rng.randf_range(-0.4, 0.4))
		match (k + rng.randi() % 2 * 3 + (w as int)) % 4:
			0:
				LP.box(n, Vector3(1.6, 0.9, 1.2), p + Vector3(0, 0.5, 0), Color("c8c4b8"))
				LP.cyl(n, 0.42, 0.06, p + Vector3(0, 0.97, 0), Color("4a4a48"), Vector3.ZERO, 12)
				for q in 3:
					LP.box(n, Vector3(1.62, 0.04, 1.22), p + Vector3(0, 0.25 + q * 0.2, 0), Color("a09c90"))
			1:
				LP.cyl(n, 0.28, 0.9, p + Vector3(0, 0.45, 0), Color("a8a49a"), Vector3.ZERO, 8)
				LP.ball(n, 0.42, p + Vector3(0, 1.0, 0), Color("b8b4aa"), Vector3(1, 0.7, 1), 0.0, 8)
				LP.cyl(n, 0.16, 1.4, p + Vector3(0.9, 0.2, 0), Color("a8a49a"), Vector3(0, 0, PI / 2), 6)
			2:
				LP.box(n, Vector3(1.8, 0.3, 1.2), p + Vector3(0, 0.15, 0), Color("8a8a82"))
				LP.box(n, Vector3(1.6, 0.06, 1.0), p + Vector3(0, 0.34, 0), Color("5a8296"))
				LP.box(n, Vector3(0.06, 0.08, 1.0), p + Vector3(0, 0.35, 0), Color("8a8a82"))
			3:
				for q in [-0.5, 0.5]:
					LP.box(n, Vector3(0.12, 0.5, 1.0), p + Vector3(q, 0.25, 0), Color("6a625a"))
				LP.cyl(n, 0.6, 1.1, p + Vector3(0, 1.05, 0), Color("7a98a4"), Vector3.ZERO, 10)
				LP.cyl(n, 0.64, 0.12, p + Vector3(0, 1.62, 0), Color("6a8894"), Vector3.ZERO, 10, 0.4)
	LP.box(n, Vector3(0.05, 1.8, 0.05), Vector3(w * 0.42, y + 0.9, -d * 0.4), Color("8a8a82"))   # 电视天线
	for q in 3:
		LP.box(n, Vector3(0.04, 0.04, 0.9 - q * 0.2), Vector3(w * 0.42, y + 1.2 + q * 0.25, -d * 0.4), Color("8a8a82"))

static func _sign(n: Node3D, s: Array) -> void:
	var l := Label3D.new()
	l.text = s[0]
	if font:
		l.font = font
	l.font_size = 96
	l.outline_size = 0
	l.pixel_size = s[4] / 96.0
	l.modulate = Color(s[5])
	l.position = Vector3(s[1], s[2], s[3])
	l.shaded = true
	l.double_sided = false
	n.add_child(l)
	if s.size() > 6:   # 自带一块牌子
		var bw: float = s[0].length() * s[4] * 0.72 + 0.4
		LP.box(n, Vector3(bw, s[4] * 1.45, 0.14), Vector3(s[1], s[2], s[3] - 0.09), Color(s[6]))
		LP.box(n, Vector3(bw + 0.12, 0.07, 0.18), Vector3(s[1], s[2] + s[4] * 0.74, s[3] - 0.09), Color("e6dcc6"))
		for x in [-0.35, 0.35]:
			LP.box(n, Vector3(0.08, 0.6, 0.08), Vector3(s[1] + x * bw, s[2] - s[4] * 0.9, s[3] - 0.12), Color("5a544c"))

# ---------------- 杂物 ----------------
static func _junk(n: Node3D, rng: RandomNumberGenerator, k: String) -> void:
	var wood := Color("a07c50")
	match k:
		"bags":
			for i in 4:
				LP.ball(n, 0.32, Vector3(i * 0.42 - 0.6, 0.24, (i % 2) * 0.35), Color("33363a") if i % 2 == 0 else Color("4a5a4a"), Vector3(1, 0.85, 1), 0.0, 7)
				LP.cyl(n, 0.05, 0.14, Vector3(i * 0.42 - 0.6, 0.55, (i % 2) * 0.35), Color("24262a"), Vector3.ZERO, 5)
		"boxes":
			for p in [Vector3(-0.4, 0.3, 0), Vector3(0.35, 0.25, 0.15), Vector3(-0.3, 0.82, 0.05)]:
				var c := Color("b89060").darkened(rng.randf() * 0.15)
				var sz := 0.6 if p.x < 0 and p.y < 0.5 else 0.45
				LP.box(n, Vector3(sz, sz, sz), p, c, Vector3(0, p.x, 0))
				LP.box(n, Vector3(sz + 0.01, sz + 0.01, 0.08), p, c.lightened(0.2), Vector3(0, p.x, 0))
		"bin":
			LP.box(n, Vector3(1.7, 1.0, 0.95), Vector3(0, 0.6, 0), Color("4a7a5a"))
			LP.box(n, Vector3(1.8, 0.1, 1.05), Vector3(0, 1.14, -0.02), Color("3a5a44"), Vector3(0.12, 0, 0))
			for x in [-0.5, 0.0, 0.5]:
				LP.box(n, Vector3(0.08, 0.9, 1.0), Vector3(x, 0.6, 0), Color("3e6a4c"))
			LP.box(n, Vector3(0.6, 0.15, 0.3), Vector3(0.4, 1.25, 0.2), Color("e0d8c8"), Vector3(0.2, 0.5, 0))
		"gurney":
			LP.box(n, Vector3(1.9, 0.12, 0.7), Vector3(0, 0.8, 0), Color("d8dcd8"))
			LP.box(n, Vector3(0.5, 0.14, 0.6), Vector3(-0.65, 0.92, 0), Color("a8c8c8"))
			for x in [-0.75, 0.75]:
				for z in [-0.28, 0.28]:
					LP.box(n, Vector3(0.05, 0.75, 0.05), Vector3(x, 0.4, z), Color("9a9a94"))
		"tvs":
			for i in 3:
				LP.box(n, Vector3(0.7, 0.55, 0.45), Vector3(-0.5 + i * 0.7 if i < 2 else -0.1, 0.28 if i < 2 else 0.83, 0), Color("3a3a3e"), Vector3(0, 0.15 * (i - 1), 0))
				LP.box(n, Vector3(0.55, 0.4, 0.02), Vector3(-0.5 + i * 0.7 if i < 2 else -0.1, 0.3 if i < 2 else 0.85, 0.24), Color("6a8490"), Vector3(0, 0.15 * (i - 1), 0))
		"cart":
			LP.box(n, Vector3(1.2, 0.08, 0.7), Vector3(0, 0.25, 0), Color("4a6a9a"))
			LP.box(n, Vector3(0.05, 0.9, 0.6), Vector3(-0.6, 0.7, 0), Color("8a8a84"), Vector3(0, 0, 0.15))
			LP.box(n, Vector3(0.8, 0.7, 0.6), Vector3(0.05, 0.65, 0), Color("d0ccc0"))
		"pallet":
			for i in 5:
				LP.box(n, Vector3(1.3, 0.05, 0.18), Vector3(0, 0.16, -0.5 + i * 0.25), wood)
			for x in [-0.55, 0.0, 0.55]:
				LP.box(n, Vector3(0.1, 0.12, 1.15), Vector3(x, 0.07, 0), wood.darkened(0.2))
			LP.box(n, Vector3(0.9, 0.6, 0.8), Vector3(0.1, 0.49, 0), Color("7a8a94"), Vector3(0, 0.1, 0))
		"drums", "drums_rad":
			var rad := k == "drums_rad"
			for i in 4:
				var c: Color = Color("d8b43a") if rad else [Color("3a6a8a"), Color("a8583a"), Color("6a7a4a"), Color("8a8a82")][i]
				var down := i == 3
				var p := Vector3(-0.8 + i * 0.66, 0.45 if not down else 0.3, 0.2 * (i % 2))
				LP.cyl(n, 0.3, 0.9, p, c, Vector3(PI / 2, 0.5, 0) if down else Vector3.ZERO, 10)
				if not down:
					LP.cyl(n, 0.32, 0.05, p + Vector3(0, 0.15, 0), c.darkened(0.2), Vector3.ZERO, 10)
					LP.cyl(n, 0.32, 0.05, p + Vector3(0, -0.15, 0), c.darkened(0.2), Vector3.ZERO, 10)
				elif rad:
					LP.ball(n, 0.6, p + Vector3(0.2, -0.28, 0.7), Color("9ae060"), Vector3(1.2, 0.06, 0.9), 1.5, 10)   # 漏出来的荧光液
		"pipes":
			for i in 6:
				LP.cyl(n, 0.16, 2.4, Vector3(0, 0.16 + (0.28 if i > 3 else 0.0), -0.5 + (i % 4) * 0.33 + (0.16 if i > 3 else 0.0)), Color("9a8a7a").darkened((i % 3) * 0.08), Vector3(0, 0, PI / 2), 8)
		"forklift":
			LP.box(n, Vector3(1.5, 0.6, 1.0), Vector3(0, 0.6, 0), Color("d8a030"))
			LP.box(n, Vector3(0.5, 0.35, 0.9), Vector3(-0.5, 1.05, 0), Color("4a4a48"))
			for x in [-0.6, 0.5]:
				for z in [-0.42, 0.42]:
					LP.box(n, Vector3(0.06, 1.2, 0.06), Vector3(x, 1.5, z), Color("3a3a38"))
			LP.box(n, Vector3(1.2, 0.06, 0.95), Vector3(-0.05, 2.1, 0), Color("3a3a38"))
			for z in [-0.3, 0.3]:
				LP.box(n, Vector3(0.1, 2.0, 0.1), Vector3(0.85, 1.1, z), Color("5a5a56"))
				LP.box(n, Vector3(1.0, 0.06, 0.14), Vector3(1.35, 0.25, z), Color("8a8a84"))
			for x in [-0.5, 0.55]:
				for z in [-0.5, 0.5]:
					LP.cyl(n, 0.26, 0.2, Vector3(x, 0.26, z), Color("242020"), Vector3(PI / 2, 0, 0), 10)
		"fence":
			for i in 5:
				LP.box(n, Vector3(0.14, 1.2, 0.14), Vector3(-2.0 + i, 0.6, 0), wood.darkened(0.1))
			for y in [0.45, 0.9]:
				LP.box(n, Vector3(4.1, 0.12, 0.06), Vector3(0, y, 0.08), wood)
		"trough":
			LP.box(n, Vector3(1.8, 0.1, 0.6), Vector3(0, 0.3, 0), wood)
			for z in [-0.3, 0.3]:
				LP.box(n, Vector3(1.8, 0.4, 0.08), Vector3(0, 0.45, z), wood.darkened(0.1))
			LP.box(n, Vector3(1.6, 0.06, 0.5), Vector3(0, 0.55, 0), Color("d8b860"))
		"tractor":
			LP.box(n, Vector3(1.6, 0.6, 0.7), Vector3(0.4, 0.95, 0), Color("4a8a4a"))
			LP.box(n, Vector3(0.05, 0.5, 0.6), Vector3(1.22, 0.95, 0), Color("e0d8a0"))
			LP.box(n, Vector3(0.6, 0.12, 0.6), Vector3(-0.6, 1.1, 0), Color("3a3430"))
			LP.cyl(n, 0.05, 0.7, Vector3(0.7, 1.6, 0.2), Color("3a3430"), Vector3.ZERO, 6)
			for z in [-0.55, 0.55]:
				LP.cyl(n, 0.7, 0.3, Vector3(-0.6, 0.7, z), Color("242020"), Vector3(PI / 2, 0, 0), 14)
				LP.cyl(n, 0.36, 0.32, Vector3(-0.6, 0.7, z), Color("d8b430"), Vector3(PI / 2, 0, 0), 10)
				LP.cyl(n, 0.38, 0.22, Vector3(0.95, 0.38, z), Color("242020"), Vector3(PI / 2, 0, 0), 12)
		"sacks":
			for i in 5:
				LP.ball(n, 0.38, Vector3(-0.6 + (i % 3) * 0.6, 0.2 + (0.3 if i > 2 else 0.0), 0), Color("c8b078").darkened((i % 2) * 0.1), Vector3(1.0, 0.55, 0.75), 0.0, 7)
		"tape":
			for x in [-1.2, 0.0, 1.2]:
				LP.box(n, Vector3(0.08, 1.0, 0.08), Vector3(x, 0.5, 0), Color("d8b43a"))
			for i in 8:
				LP.box(n, Vector3(0.3, 0.1, 0.03), Vector3(-1.05 + i * 0.3, 0.85, 0), Color("d8b43a") if i % 2 == 0 else Color("2a2622"))
		"jacked":
			var c := Node3D.new()
			c.position = Vector3(0, 0.25, 0.8)
			c.rotation.x = 0.05
			n.add_child(c)
			old_car(c, rng)
			for x in [-0.9, 0.9]:
				LP.box(n, Vector3(0.4, 0.5, 0.4), Vector3(x, 0.25, 0.8), Color("6a625a"))
		"oil":
			_decal(n, Vector3(1.6, 0.02, 1.1), Vector3(0, 0.07, 0.9), Color("2e2a28"), 0.4)
			for i in 4:
				LP.box(n, Vector3(0.28, 0.4, 0.18), Vector3(-0.5 + i * 0.34, 0.25, 0), [Color("a8432e"), Color("d8a23c"), Color("3a6a8a"), Color("6a7a4a")][i])
				LP.cyl(n, 0.05, 0.08, Vector3(-0.42 + i * 0.34, 0.48, 0), Color("2a2622"), Vector3.ZERO, 6)
		"vend":
			LP.box(n, Vector3(1.0, 1.9, 0.75), Vector3(0, 0.95, -0.2), Color("b83a34"))
			LP.box(n, Vector3(0.62, 1.1, 0.02), Vector3(-0.1, 1.2, 0.19), Color("8ac8d8"), Vector3.ZERO, 0.8)
			for r in 3:
				for q in 4:
					LP.box(n, Vector3(0.09, 0.2, 0.02), Vector3(-0.33 + q * 0.15, 0.85 + r * 0.34, 0.21), [Color("d8583a"), Color("5aa85a"), Color("e0b840")][(r + q) % 3])
			LP.box(n, Vector3(0.5, 0.16, 0.03), Vector3(-0.1, 0.35, 0.19), Color("2a2622"))
		"cones":
			for i in 3:
				LP.box(n, Vector3(0.4, 0.05, 0.4), Vector3(-0.8 + i * 0.8, 0.03, 0.3 * (i % 2)), Color("3a3632"))
				LP.cyl(n, 0.15, 0.6, Vector3(-0.8 + i * 0.8, 0.34, 0.3 * (i % 2)), Color("e8703a"), Vector3.ZERO, 8, 0.03)
				LP.cyl(n, 0.115, 0.12, Vector3(-0.8 + i * 0.8, 0.36, 0.3 * (i % 2)), Color("f0ece0"), Vector3.ZERO, 8, 0.09)
		"crates":
			for p in [Vector3(-0.6, 0.35, 0), Vector3(0.5, 0.35, 0.1), Vector3(-0.1, 1.05, 0)]:
				LP.box(n, Vector3(1.0, 0.65, 0.7), p, Color("66724a"))
				for x in [-0.35, 0.35]:
					LP.box(n, Vector3(0.08, 0.67, 0.72), p + Vector3(x, 0, 0), Color("4a5436"))
		"engine":
			LP.box(n, Vector3(0.9, 0.6, 0.6), Vector3(0, 0.5, 0), Color("6a6a66"))
			for i in 4:
				LP.cyl(n, 0.09, 0.3, Vector3(-0.3 + i * 0.2, 0.9, 0), Color("a8583a"), Vector3.ZERO, 6)
			LP.cyl(n, 0.25, 0.08, Vector3(0.5, 0.5, 0), Color("3a3632"), Vector3(0, 0, PI / 2), 10)
			LP.box(n, Vector3(1.2, 0.2, 0.9), Vector3(0, 0.1, 0), wood)
		"wash":   # 晾衣绳
			for x in [-1.6, 1.6]:
				LP.box(n, Vector3(0.1, 2.0, 0.1), Vector3(x, 1.0, 0.6), wood)
			LP.box(n, Vector3(3.2, 0.02, 0.02), Vector3(0, 1.9, 0.6), Color("e0d8c8"))
			for i in 4:
				LP.box(n, Vector3(0.55, 0.6 + (i % 2) * 0.25, 0.03), Vector3(-1.1 + i * 0.72, 1.58 - (i % 2) * 0.12, 0.6), [Color("c8584a"), Color("e8e0d0"), Color("5a8aa8"), Color("d8a848")][i], Vector3(0.1, 0, 0))
		"chair":
			LP.box(n, Vector3(0.6, 0.08, 0.6), Vector3(0, 0.45, 0), wood)
			LP.box(n, Vector3(0.6, 0.8, 0.07), Vector3(0, 0.85, -0.28), wood.darkened(0.1), Vector3(-0.15, 0, 0))
			for x in [-0.25, 0.25]:
				LP.box(n, Vector3(0.06, 0.06, 0.95), Vector3(x, 0.06, 0), wood.darkened(0.25))
				LP.box(n, Vector3(0.06, 0.4, 0.06), Vector3(x, 0.25, 0.2), wood)
				LP.box(n, Vector3(0.06, 0.4, 0.06), Vector3(x, 0.25, -0.2), wood)
		"swing":
			for x in [-1.0, 1.0]:
				for s in [-1, 1]:
					LP.box(n, Vector3(0.08, 2.2, 0.08), Vector3(x, 1.05, s * 0.45 + 0.4), Color("b8583a"), Vector3(-s * 0.4, 0, 0))
			LP.box(n, Vector3(2.1, 0.08, 0.08), Vector3(0, 2.05, 0.4), Color("b8583a"))
			for x in [-0.3, 0.3]:
				LP.box(n, Vector3(0.02, 1.5, 0.02), Vector3(x, 1.3, 0.4), Color("6a625a"))
			LP.box(n, Vector3(0.7, 0.05, 0.28), Vector3(0, 0.55, 0.4), Color("4a6a9a"))
		"grill":
			LP.ball(n, 0.38, Vector3(0, 0.85, 0), Color("b83a30"), Vector3(1, 0.7, 1), 0.0, 10)
			for a in 3:
				LP.box(n, Vector3(0.04, 0.8, 0.04), Vector3(cos(a * 2.1) * 0.22, 0.4, sin(a * 2.1) * 0.22), Color("3a3632"))
