# 车辆外观（末日风）：底盘、轮子、驾驶室、车厢、绑在车上的家当。数据（尺寸、数值、挂点）在 vehicles.gd
# 规矩：
#  - 墙 / 顶都用 car._fade_part 登记（看车内时变透明）
#  - 车厢墙外面的细节凸出不超过 0.05（升级路线的外壳盖在 +0.06 上）；车顶细节不超过 0.1
#  - 「家当」（油桶、备胎、行李……）用 _gear 登记：它占着一个挂点，那里装了改装件就自动收起来
extends RefCounted

const MK = preload("res://scripts/meshkit.gd")

static var font: Font

const DARK := Color("2b2622")
const STEEL := Color("77736b")
const STEEL2 := Color("565049")
const RUST := Color("8a4f2c")
const RUBBER := Color("24211e")
const CANVAS := Color("8d7c58")
const WOOD := Color("7d5c3a")
const GLASS := Color("3f5560")
const LAMP := Color("ffe9b8")
const AMBER := Color("ff9a30")
const RED := Color("e0402c")
const HAZ := Color("d9a52e")

static func _v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)

# 登记成「驾驶室」（火车头路线收起来）或「外皮」（包上外壳以后收起来）
static func _tag(car: Node3D, slot: String, nodes: Array) -> Array:
	car.deco.append({"slot": slot, "nodes": nodes})
	return nodes

static func _gear(car: Node3D, slot: String, parent: Node3D, key: String, fn: Callable, y0: float, n: Vector3, roof := false) -> void:
	var nodes: Array = MK.make(parent, key, fn, y0)
	car._fade_part(nodes, n, roof)
	car.deco.append({"slot": slot, "nodes": nodes})

# ======================= 小零件 =======================
# 轮子（轴沿 z）。kind: truck 卡车钢圈、off 越野胎、bike 辐条轮
static func wheel(car: Node3D, x: float, z: float, r: float, w := 0.34, kind := "truck") -> void:
	var n := Node3D.new()
	n.position = Vector3(x, r, z)
	car.low.add_child(n)
	MK.make(n, "wheel|%s|%.2f|%.2f" % [kind, r, w], func(m): _wheel_mesh(m, r, w, kind), 0.0, 0.0)
	car.wheels.append(n)

static func _wheel_mesh(m, r: float, w: float, kind: String) -> void:
	var q := Vector3(PI / 2, 0, 0)
	var mud := Color("5a4a3a")
	var bike := kind == "bike"
	var ri := r * (0.74 if bike else 0.56)   # 钢圈半径
	m.cyl(r * 0.95, w * 0.66, Vector3.ZERO, RUBBER, "r", q, 20)
	for s in [-1.0, 1.0]:   # 胎肩、胎侧
		m.cyl(r * (0.95 if s > 0 else 0.84), w * 0.17, _v(0, 0, s * w * 0.415), Color("2c2824"), "r", q, 20, r * (0.84 if s > 0 else 0.95))
	var n := 10 if bike else 14
	for k in n:   # 胎牙：左右交错，沾着泥
		for s in [-1.0, 1.0]:
			var a: float = (k + (0.5 if s > 0 else 0.0)) * TAU / n
			var c: Color = RUBBER.lerp(mud, 0.25 + 0.35 * float((k * 7) % 5) / 4.0)
			m.box(_v(r * 0.12, r * (0.14 if bike else 0.17), w * 0.46), _v(cos(a) * r * 0.96, sin(a) * r * 0.96, s * w * 0.24), c, "r", Vector3(0, s * 0.0, a))
			if not bike:
				m.box(_v(r * 0.16, r * 0.1, w * 0.08), _v(cos(a) * r * 0.88, sin(a) * r * 0.88, s * w * 0.48), c.darkened(0.1), "r", Vector3(0, 0, a))
	var rim := Color("9a9280") if kind == "truck" else (Color("6e5a44") if kind == "off" else Color("8a8a86"))
	for s in [-1.0, 1.0]:
		var zf: float = s * w * 0.5
		m.cyl(ri, 0.03, _v(0, 0, zf), rim, "m", q, 16)
		m.cyl(ri * 0.86, 0.034, _v(0, 0, zf), Color("211e1b"), "r", q, 16)   # 凹进去的黑影
		if bike:
			for k in 8:
				var a := k * TAU / 8.0
				m.box(_v(ri * 0.9, 0.014, 0.012), _v(cos(a) * ri * 0.45, sin(a) * ri * 0.45, zf + s * 0.02), Color("b0aca2"), "m", Vector3(0, 0, a))
			m.cyl(ri * 0.5, 0.012, _v(0, 0, zf + s * 0.024), Color("5c5a56"), "m", q, 12)   # 碟刹
		else:
			for k in 6:
				var a := k * TAU / 6.0
				m.box(_v(ri * 0.5, ri * 0.28, 0.03), _v(cos(a) * ri * 0.62, sin(a) * ri * 0.62, zf + s * 0.012), rim.darkened(0.12 + 0.1 * (k % 2)), "m", Vector3(0, 0, a))
			m.cyl(ri * 0.46, 0.04, _v(0, 0, zf + s * 0.02), rim.darkened(0.1), "m", q, 12)
			for k in 6:
				var a := (k + 0.5) * TAU / 6.0
				m.cyl(0.018, 0.03, _v(cos(a) * ri * 0.34, sin(a) * ri * 0.34, zf + s * 0.045), Color("cfc6b0"), "m", q, 6)
		m.cyl(ri * 0.2, 0.08, _v(0, 0, zf + s * 0.035), Color("5e3d29") if kind != "bike" else STEEL, "m", q, 8)

# 宽轮眉：外面一圈钢板 + 螺丝
static func _arch(m, x: float, y: float, z: float, r: float, c: Color, wd := 0.2) -> void:
	var s := signf(z)
	var n := 7
	for k in n:
		var a := PI * (0.06 + 0.88 * (k + 0.5) / n)
		m.box(_v(0.035, r * PI * 0.88 / n + 0.03, wd), _v(x + cos(a) * r, y + sin(a) * r, z - s * (wd / 2 - 0.07)), c, "p", Vector3(0, 0, a))
		m.box(_v(0.09, r * PI * 0.88 / n + 0.02, 0.02), _v(x + cos(a) * (r + 0.03), y + sin(a) * (r + 0.03), z + s * 0.065), c.lightened(0.08), "p", Vector3(0, 0, a))
		m.box(_v(0.025, 0.025, 0.02), _v(x + cos(a) * (r + 0.035), y + sin(a) * (r + 0.035), z + s * 0.08), STEEL, "m")

static func _jerry(m, p: Vector3, c: Color, yaw := 0.0) -> void:
	var old: Transform3D = m.xf
	m.xf = old * Transform3D(Basis(Vector3.UP, yaw), p)
	m.box(_v(0.3, 0.36, 0.14), _v(0, 0.18, 0), c, "p", Vector3.ZERO, 0.03)
	for s in [-1.0, 1.0]:
		for a in [0.85, -0.85]:
			m.box(_v(0.32, 0.022, 0.012), _v(0, 0.18, s * 0.072), c.darkened(0.25), "p", Vector3(0, 0, a))
	m.box(_v(0.17, 0.025, 0.04), _v(-0.02, 0.41, 0), c.darkened(0.15), "p")
	for x in [-0.09, 0.05]:
		m.box(_v(0.025, 0.05, 0.04), _v(x, 0.38, 0), c.darkened(0.15), "p")
	m.cyl(0.032, 0.06, _v(0.11, 0.385, 0), STEEL2, "m", Vector3(0, 0, -0.5), 8)
	m.xf = old

# 备胎（竖着，轴沿 axis：x 或 z）
static func _spare(m, p: Vector3, r: float, along_x: bool) -> void:
	var old: Transform3D = m.xf
	m.xf = old * Transform3D(Basis(Vector3.UP, PI / 2 if along_x else 0.0), p)
	_wheel_mesh(m, r, 0.2, "off")
	m.box(_v(r * 2.04, 0.05, 0.23), Vector3.ZERO, Color("8a6f45"), "r", Vector3(0, 0, 0.8))   # 绑带
	m.xf = old

static func _crate(m, p: Vector3, s: Vector3, c: Color, yaw := 0.0) -> void:
	var old: Transform3D = m.xf
	m.xf = old * Transform3D(Basis(Vector3.UP, yaw), p + _v(0, s.y / 2, 0))
	m.box(s * 0.94, Vector3.ZERO, c.darkened(0.3), "r")
	for y in 3:
		for z in [-1.0, 1.0]:
			m.box(_v(s.x, s.y / 3 - 0.02, 0.02), _v(0, (y - 1) * s.y / 3, z * s.z / 2), c.darkened(0.06 * y), "r")
			m.box(_v(0.02, s.y / 3 - 0.02, s.z), _v(z * s.x / 2, (y - 1) * s.y / 3, 0), c.darkened(0.1), "r")
	for x in 3:
		m.box(_v(s.x / 3 - 0.02, 0.02, s.z), _v((x - 1) * s.x / 3, s.y / 2, 0), c.lightened(0.04 * x), "r")
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			m.box(_v(0.05, s.y + 0.02, 0.05), _v(x * s.x / 2, 0, z * s.z / 2), c.darkened(0.2), "r")
	m.xf = old

# 卷起来的帆布 / 睡袋，绑两道绳子
static func _roll(m, a: Vector3, b: Vector3, r: float, c: Color) -> void:
	m.tube([a, b], r, c, "r", 9)
	m.tube([a - (b - a).normalized() * 0.015, b + (b - a).normalized() * 0.015], r * 0.55, c.darkened(0.3), "r", 8)
	for t in [0.22, 0.78]:
		var p := a.lerp(b, t)
		var d := (b - a).normalized() * 0.025
		m.tube([p - d, p + d], r * 1.09, Color("5c4630"), "r", 9)

static func _bag(m, p: Vector3, s: Vector3, c: Color) -> void:
	m.ball(1.0, p + _v(0, s.y * 0.45, 0), c, "r", s * 0.55, 8)
	m.cyl(0.05, 0.1, p + _v(0, s.y * 0.98, 0), c.darkened(0.25), "r", Vector3.ZERO, 6, 0.08)

static func _sandbags(m, p: Vector3, len_x: float, rows: int, c: Color) -> void:
	var n := int(len_x / 0.36)
	for y in rows:
		for k in n - (y % 2):
			m.box(_v(0.35, 0.13, 0.2), p + _v(-len_x / 2 + 0.18 + k * 0.36 + (y % 2) * 0.18, 0.065 + y * 0.12, 0), c.darkened(0.05 * ((k + y) % 3)), "r", Vector3(0, ((k * 3 + y) % 3 - 1) * 0.08, 0), 0.045)

# 圆灯（朝 +x）：灯碗、灯芯、铁丝护网
static func _lamp(m, p: Vector3, r: float, lv := "e2", guard := true, d := 1.0) -> void:
	var q := Vector3(0, 0, PI / 2)
	m.cyl(r * 1.16, 0.08, p, STEEL2, "m", q, 12)
	m.cyl(r, 0.02, p + _v(d * 0.04, 0, 0), LAMP, lv, q, 12)
	if guard:
		for k in [-0.5, 0.5]:
			m.box(_v(0.015, 0.016, r * 2.2), p + _v(d * 0.065, k * r, 0), DARK, "m")
			m.box(_v(0.015, r * 2.2, 0.016), p + _v(d * 0.065, 0, k * r), DARK, "m")

# 一块焊上去的补丁：贴在 z = zs 的面上（s 朝外的方向）
static func _patch(m, s: float, zs: float, x: float, y: float, w: float, h: float, c: Color, tilt := 0.0) -> void:
	var old: Transform3D = m.xf
	m.xf = old * Transform3D(Basis(Vector3(0, 0, 1), tilt), _v(x, y, s * (zs + 0.008)))
	m.box(_v(w, h, 0.018), Vector3.ZERO, c, "p", Vector3.ZERO, 0.006)
	for ex in [-1.0, 1.0]:
		m.box(_v(0.018, h + 0.015, 0.014), _v(ex * w / 2, 0, 0), c.darkened(0.4), "m")   # 焊缝
		var ny := maxi(2, int(h / 0.2))
		for k in ny:
			m.box(_v(0.028, 0.028, 0.016), _v(ex * (w / 2 - 0.045), -h / 2 + 0.05 + k * (h - 0.1) / (ny - 1), s * 0.012), Color("b4ab98"), "m")
	m.xf = old

static func _hazard(m, p: Vector3, w: float, h: float, on_x: bool, n: int) -> void:   # 黄黑斜纹条（on_x：贴在朝 ±x 的面上）
	for k in n:
		var t := -w / 2 + (k + 0.5) * w / n
		var c := HAZ if k % 2 == 0 else Color("26221f")
		if on_x:
			m.box(_v(0.02, h, w / n), p + _v(0, 0, t), c, "p")
		else:
			m.box(_v(w / n, h, 0.02), p + _v(t, 0, 0), c, "p")

static func _spikes_row(m, a: Vector3, b: Vector3, n: int, dir: Vector3, ln: float) -> void:
	for k in n:
		var p := a.lerp(b, (k + 0.5) / n)
		var old: Transform3D = m.xf
		var y := dir.normalized()
		var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
		m.xf = old * Transform3D(Basis(x, y, x.cross(y)), p + y * ln / 2)
		m.cyl(0.04, ln, Vector3.ZERO, Color("a39a88"), "m", Vector3.ZERO, 5, 0.0)
		m.xf = old

static func _skull(m, p: Vector3, k: float) -> void:   # 牛头骨，朝 +x
	var bone := Color("d9cdb0")
	m.box(_v(0.12, 0.2, 0.22) * k, p, bone, "r", Vector3.ZERO, 0.04)
	m.box(_v(0.1, 0.22, 0.12) * k, p + _v(0.02, -0.18, 0) * k, bone.darkened(0.06), "r", Vector3(0, 0, 0.12), 0.03)
	for s in [-1.0, 1.0]:
		m.box(_v(0.03, 0.06, 0.06) * k, p + _v(0.055, -0.01, s * 0.07) * k, DARK, "r")
		m.box(_v(0.03, 0.05, 0.025) * k, p + _v(0.065, -0.24, s * 0.03) * k, DARK, "r")
		m.tube([p + _v(0, 0.06, s * 0.1) * k, p + _v(0, 0.09, s * 0.27) * k], 0.038 * k, bone.darkened(0.15), "r")
		m.tube([p + _v(0, 0.09, s * 0.27) * k, p + _v(0.02, 0.24, s * 0.36) * k], 0.024 * k, bone.darkened(0.3), "r")

static func _shovel(m, a: Vector3, b: Vector3) -> void:
	m.tube([a, b], 0.018, WOOD, "r", 5)
	var d := (b - a).normalized()
	m.tube([a - d * 0.02, a + d * 0.2], 0.018, STEEL2, "m", 5)
	m.box(_v(0.24, 0.17, 0.02), a - d * 0.1, STEEL, "m", Vector3.ZERO, 0.008)

static func _ladder(m, a: Vector3, b: Vector3, side: Vector3, n: int) -> void:
	m.tube([a - side, b - side], 0.018, STEEL, "m", 5)
	m.tube([a + side, b + side], 0.018, STEEL, "m", 5)
	for k in n:
		var p := a.lerp(b, (k + 0.5) / n)
		m.tube([p - side, p + side], 0.014, STEEL, "m", 5)

static func _antenna(m, p: Vector3, h: float, flag: Color) -> void:
	m.cyl(0.035, 0.08, p + _v(0, 0.04, 0), DARK, "m", Vector3.ZERO, 6)
	m.tube([p, p + _v(-0.04, h * 0.6, 0), p + _v(-0.14, h, 0)], 0.009, DARK, "m", 4)
	m.prism([Vector2(p.x - 0.07, p.y + h * 0.72), Vector2(p.x - 0.14, p.y + h), Vector2(p.x - 0.42, p.y + h * 0.8)], p.z - 0.005, p.z + 0.005, flag, "r")

# ======================= 底盘 =======================
static func _chassis(m, x0: float, x1: float, hw: float, y: float, axles: Array, r: float) -> void:
	for s in [-1.0, 1.0]:
		m.box(_v(x1 - x0, 0.2, 0.1), _v((x0 + x1) / 2, y, s * 0.42), Color("332d28"), "p")   # 大梁
		m.box(_v(x1 - x0 - 0.1, 0.1, 0.05), _v((x0 + x1) / 2, y + 0.12, s * (hw - 0.07)), Color("3a322b"), "p")   # 边梁
	m.box(_v(x1 - x0 - 0.2, 0.06, hw * 2 - 0.2), _v((x0 + x1) / 2, y + 0.11, 0), DARK, "r")
	for k in 6:
		m.box(_v(0.08, 0.12, hw * 2 - 0.12), _v(x0 + 0.15 + k * (x1 - x0 - 0.3) / 5.0, y + 0.04, 0), Color("3a332d"), "p")
	for x in axles:
		m.cyl(0.055, hw * 2 - 0.3, _v(x, r, 0), STEEL2, "m", Vector3(PI / 2, 0, 0), 8)
		m.ball(0.16, _v(x, r, 0), STEEL2, "m", _v(1, 1, 0.9), 8)
		for s in [-1.0, 1.0]:   # 钢板弹簧
			for k in 3:
				m.box(_v(0.8 - k * 0.2, 0.025, 0.08), _v(x, r + 0.12 - k * 0.03, s * 0.55), STEEL2.darkened(0.1 * k), "m")
	m.tube([_v(axles[0], r, 0), _v(axles[-1], r, 0)], 0.04, STEEL, "m")

static func _side_tank(m, x: float, y: float, z: float, ln: float, r: float, c: Color) -> void:
	var q := Vector3(0, 0, PI / 2)
	m.cyl(r, ln, _v(x, y, z), c, "p", q, 12)
	for e in [-1.0, 1.0]:
		m.cyl(r * 1.06, 0.04, _v(x + e * ln * 0.3, y, z), STEEL2, "m", q, 12)
	m.cyl(0.045, 0.06, _v(x + ln * 0.15, y + r, z + signf(z) * 0.03), RUST, "m", Vector3.ZERO, 8)

static func _toolbox(m, p: Vector3, s: Vector3, c: Color) -> void:
	m.box(s, p, c, "p", Vector3.ZERO, 0.02)
	var f := signf(p.z)
	m.box(_v(s.x * 0.92, 0.015, 0.012), p + _v(0, s.y * 0.2, f * s.z / 2), c.darkened(0.5), "r")
	for x in [-0.3, 0.3]:
		m.box(_v(0.05, 0.08, 0.025), p + _v(x * s.x, s.y * 0.2, f * s.z / 2), Color("b4ab98"), "m")

static func _flap(m, x: float, y: float, z: float, w: float, h: float) -> void:   # 挡泥皮
	m.box(_v(0.02, h, w), _v(x, y - h / 2, z), Color("1f1c1a"), "r", Vector3(0, 0, -0.08))
	m.box(_v(0.026, 0.035, w * 0.9), _v(x, y - 0.03, z), STEEL, "m")

# 钢梁保险杠：槽钢、拖车钩、绞盘、黄黑条
static func _bumper(m, x: float, y: float, w: float, winch := true, c := Color("4a443d")) -> void:
	m.box(_v(0.13, 0.26, w), _v(x - 0.065, y, 0), c, "p", Vector3.ZERO, 0.03)
	for s in [-1.0, 1.0]:
		m.box(_v(0.24, 0.22, 0.1), _v(x - 0.18, y, s * (w / 2 - 0.02)), c, "p", Vector3(0, s * 0.35, 0), 0.02)
		m.box(_v(0.1, 0.07, 0.05), _v(x + 0.02, y - 0.08, s * w * 0.27), RED.darkened(0.25), "p")
		_hazard(m, _v(x + 0.004, y + 0.04, s * w * 0.38), w * 0.2, 0.13, true, 5)
	if winch:
		m.box(_v(0.05, 0.16, 0.5), _v(x - 0.0, y + 0.02, 0), DARK, "m")
		m.cyl(0.055, 0.34, _v(x + 0.015, y + 0.02, 0), Color("a08a5c"), "m", Vector3(PI / 2, 0, 0), 8)
		m.box(_v(0.04, 0.09, 0.06), _v(x + 0.04, y - 0.1, 0.02), RUST, "m")

# ======================= 驾驶室 =======================
# o: x 中心、ln 长、h 高、w 宽、base 底、col 漆色、stripe 腰线、slope 挡风玻璃往后倒多少、door_l / door_r 换过的门、
#    num 门上的字、guard 挡风玻璃护栏（bars / mesh / none）、nose 车头灯和格栅直接装在前脸上
static func _cab(car: Node3D, key: String, o: Dictionary) -> void:
	var b: Node3D = car.body
	var x: float = o.x
	var ln: float = o.ln
	var h: float = o.h
	var w: float = o.w
	var base: float = o.get("base", 0.75)
	var c: Color = o.col
	var stripe: Color = o.stripe
	var sl: float = o.get("slope", 0.2)
	var x0 := x - ln / 2
	var x1 := x + ln / 2
	var belt := base + h * 0.52
	var top := base + h
	var fx := func(y: float) -> float: return x1 - sl * clampf((y - belt) / (top - belt), 0.0, 1.0)
	# 里面：地板、后墙、座椅、仪表台
	MK.make(b, key + "in", func(m):
		m.box(_v(ln, 0.06, w - 0.02), _v(x, base + 0.03, 0), DARK, "r")
		m.box(_v(0.06, h, w), _v(x0 + 0.03, base + h / 2, 0), c, "p")
		var sx := x - ln * 0.12
		for s in [-1.0, 1.0]:
			var sz: float = s * w * 0.24
			var sc := Color("5a4433") if s < 0 else Color("4c4a3c")
			m.box(_v(0.46, 0.13, 0.5), _v(sx, base + 0.385, sz), sc, "r", Vector3.ZERO, 0.04)
			m.box(_v(0.12, 0.62, 0.48), _v(sx - 0.24, base + 0.72, sz), sc, "r", Vector3(0, 0, 0.12), 0.04)
			m.box(_v(0.1, 0.16, 0.26), _v(sx - 0.3, base + 1.08, sz), sc.darkened(0.15), "r", Vector3(0, 0, 0.12), 0.03)
			m.box(_v(0.3, 0.33, 0.3), _v(sx, base + 0.2, sz), DARK, "r")
			m.box(_v(0.475, 0.02, 0.1), _v(sx, base + 0.452, sz + 0.08), Color("a8a08a"), "r")   # 胶带补的坐垫
		m.box(_v(0.26, 0.22, w - 0.14), _v(x1 - 0.17, base + h * 0.49, 0), Color("38302a"), "r", Vector3.ZERO, 0.04)
		m.box(_v(0.03, 0.11, 0.34), _v(x1 - 0.31, base + h * 0.5, -w * 0.24), Color("1b1916"), "r")
		for k in 3:
			m.cyl(0.035, 0.02, _v(x1 - 0.325, base + h * 0.5, -w * 0.24 + (k - 1) * 0.1), Color("ffcf80"), "e1", Vector3(0, 0, PI / 2), 8)
		m.box(_v(0.04, 0.1, 0.24), _v(x1 - 0.31, base + h * 0.5, 0.08), STEEL2, "m")   # 电台
		m.box(_v(0.02, 0.03, 0.1), _v(x1 - 0.335, base + h * 0.52, 0.05), Color("8fe0a0"), "e1")
		m.cyl(0.175, 0.03, _v(x1 - 0.36, base + h * 0.5 + 0.1, -w * 0.24), Color("1d1a17"), "r", Vector3(0, 0, 1.0), 12)
		m.cyl(0.14, 0.034, _v(x1 - 0.36, base + h * 0.5 + 0.1, -w * 0.24), Color("3c352e"), "r", Vector3(0, 0, 1.0), 12)
		m.tube([_v(x0 + 0.35, base, 0.0), _v(x0 + 0.5, base + 0.4, 0.0)], 0.018, STEEL, "m", 5)   # 挡把
		m.ball(0.04, _v(x0 + 0.5, base + 0.42, 0), Color("b8432e"), "c")
		, 0.0, 0.3)
	car.set_meta("seat", Vector3(x - ln * 0.12 + 0.02, base + 0.45 - 0.24, -w * 0.24))   # 主角坐下时站的位置（坐垫顶减去胯高）
	# 前脸 + 挡风玻璃
	var guard: String = o.get("guard", "bars")
	car._fade_part(_tag(car, "cab", MK.make(b, key + "f", func(m):
		m.box(_v(0.07, belt - base, w - 0.02), _v(x1 - 0.035, (base + belt) / 2, 0), c, "p", Vector3.ZERO, 0.025)
		m.box(_v(0.02, 0.1, w - 0.1), _v(x1 + 0.005, belt - 0.1, 0), c.darkened(0.15), "p")
		var t2 := top - 0.07
		var f2: float = fx.call(t2)
		for s in [-1.0, 1.0]:   # 左右两块玻璃，中间一根柱
			var za: float = 0.03 if s > 0 else -(w / 2 - 0.09)
			m.prism([Vector2(x1 - 0.05, belt), Vector2(x1 - 0.025, belt), Vector2(f2 - 0.025, t2), Vector2(f2 - 0.05, t2)], za, za + w / 2 - 0.12, GLASS, "g")
			var zb: float = s * (w / 2 - 0.045)
			m.prism([Vector2(x1 - 0.08, belt), Vector2(x1, belt), Vector2(fx.call(top), top), Vector2(fx.call(top) - 0.08, top)], zb - 0.045, zb + 0.045, c.darkened(0.06), "p")
			m.tube([_v(x1 + 0.0, belt + 0.02, s * 0.3 + 0.1), _v(lerpf(x1, f2, 0.45) + 0.0, lerpf(belt, t2, 0.45), s * 0.3 - 0.16)], 0.01, Color("151312"), "r", 4)   # 雨刷
		m.prism([Vector2(x1 - 0.06, belt), Vector2(x1 - 0.0, belt), Vector2(f2 - 0.0, t2), Vector2(f2 - 0.06, t2)], -0.03, 0.03, c.darkened(0.06), "p")
		m.box(_v(0.08, 0.08, w - 0.02), _v(f2 - 0.04, top - 0.035, 0), c, "p")
		# 裂纹
		for k in 4:
			var a := 0.4 + k * 1.5
			m.tube([_v(lerpf(x1, f2, 0.6) - 0.015, lerpf(belt, t2, 0.6), w * 0.27), _v(lerpf(x1, f2, 0.6 + 0.22 * sin(a)) - 0.015, lerpf(belt, t2, 0.6 + 0.22 * sin(a)), w * 0.27 + cos(a) * 0.2)], 0.005, Color("dfe8ea"), "c", 3)
		if guard == "bars":
			for k in 7:
				var z := -w / 2 + 0.2 + k * (w - 0.4) / 6.0
				m.tube([_v(x1 + 0.055, belt - 0.02, z), _v(f2 + 0.055, t2 + 0.02, z)], 0.014, STEEL2, "m", 5)
			for t in [0.02, 0.5, 0.98]:
				m.box(_v(0.02, 0.035, w - 0.24), _v(lerpf(x1, f2, t) + 0.05, lerpf(belt, t2, t), 0), STEEL2.darkened(0.15), "m", Vector3(0, 0, 0.1))
		elif guard == "slit":   # 副驾一侧焊死，只留一条缝
			for t in [0.24, 0.76]:
				var zc := w * 0.235
				m.box(_v(0.025, (t2 - belt) * 0.42, w * 0.42), _v(lerpf(x1, f2, t) + 0.02, lerpf(belt, t2, t), zc), STEEL.lerp(RUST, 0.25 if t < 0.5 else 0.05), "p", Vector3(0, 0, atan2(sl, top - belt)))
				for e in [-1.0, 1.0]:
					m.box(_v(0.03, 0.03, 0.03), _v(lerpf(x1, f2, t) + 0.035, lerpf(belt, t2, t), zc + e * w * 0.18), Color("b4ab98"), "m")
		)), Vector3(1, 0, 0))
	if o.get("nose", true):
		_tag(car, "cab", MK.make(b, key + "n", func(m): _face(m, x1, base, w, o.get("round", true), stripe)))
	# 两侧：车门
	for s in [-1.0, 1.0]:
		var door: Color = o.get("door_r" if s > 0 else "door_l", c)
		var nodes: Array = MK.make(b, key + "s%d" % int(s), func(m):
			var zi: float = s * (w / 2 - 0.06)
			var zo: float = s * w / 2
			var a := minf(zi, zo)
			var e := maxf(zi, zo)
			var t2 := top - 0.09
			m.box(_v(ln, belt - base, 0.06), _v(x, (base + belt) / 2, (zi + zo) / 2), c, "p")
			m.prism([Vector2(x0, belt), Vector2(x0 + 0.17, belt), Vector2(x0 + 0.17, top), Vector2(x0, top)], a, e, c, "p")
			m.prism([Vector2(x1 - 0.09, belt), Vector2(x1, belt), Vector2(fx.call(top), top), Vector2(fx.call(top) - 0.09, top)], a, e, c, "p")
			m.prism([Vector2(x0 + 0.17, t2), Vector2(fx.call(t2) - 0.09, t2), Vector2(fx.call(top) - 0.09, top), Vector2(x0 + 0.17, top)], a, e, c, "p")
			m.prism([Vector2(x0 + 0.17, belt), Vector2(x1 - 0.09, belt), Vector2(fx.call(t2) - 0.09, t2), Vector2(x0 + 0.17, t2)], s * (w / 2 - 0.035) - 0.008, s * (w / 2 - 0.035) + 0.008, GLASS, "g")
			# 车门板
			var d0 := x0 + 0.13
			var d1 := x1 - 0.09
			var zd := w / 2
			m.box(_v(d1 - d0, belt - base - 0.1, 0.022), _v((d0 + d1) / 2, (base + 0.08 + belt) / 2, s * (zd + 0.008)), door, "p", Vector3.ZERO, 0.008)
			m.box(_v(d1 - d0 - 0.16, 0.02, 0.02), _v((d0 + d1) / 2, belt - 0.24, s * (zd + 0.016)), door.darkened(0.2), "p")
			m.box(_v(d1 - d0, 0.13, 0.008), _v((d0 + d1) / 2, base + 0.28, s * (zd + 0.02)), stripe, "p")
			m.box(_v(0.13, 0.035, 0.04), _v(d0 + 0.12, belt - 0.1, s * (zd + 0.035)), Color("c8c0ac"), "m", Vector3.ZERO, 0.008)
			for y in [base + 0.2, belt - 0.12]:
				m.box(_v(0.05, 0.09, 0.03), _v(d1 + 0.005, y, s * (zd + 0.02)), STEEL2, "m")
			# 窗框胶条
			m.tube([_v(d0 + 0.05, belt + 0.005, s * zd), _v(d1 - 0.01, belt + 0.005, s * zd), _v(fx.call(t2) - 0.1, t2, s * zd), _v(d0 + 0.05, t2, s * zd), _v(d0 + 0.05, belt, s * zd)], 0.013, Color("1c1917"), "r", 4)
			if s > 0:   # 副驾的窗：三根横钢条
				for k in 3:
					var y := lerpf(belt, t2, 0.25 + 0.25 * k)
					m.box(_v(fx.call(y) - d0 - 0.04, 0.035, 0.02), _v((fx.call(y) + d0) / 2 - 0.02, y, s * (zd + 0.02)), STEEL.lerp(RUST, 0.15 * k), "p")
			else:   # 驾驶座的窗：焊一块带观察缝的钢板遮住后半边
				m.box(_v(0.2, t2 - belt + 0.06, 0.02), _v(d0 + 0.15, (belt + t2) / 2, s * (zd + 0.018)), STEEL.lerp(RUST, 0.2), "p", Vector3(0, 0, 0.03))
			for k in (2 if not o.get("nose", true) else 0):   # 踏板（平头车的轮子就在门下面，没地方装）
				m.box(_v(ln * 0.31, 0.035, 0.18), _v(x + (k - 0.5) * ln * 0.31, base - 0.16, s * (w / 2 + 0.0)), STEEL2, "m")
				m.box(_v(0.03, 0.2, 0.03), _v(x + (k - 0.5) * ln * 0.5, base - 0.07, s * (w / 2 - 0.02)), STEEL2, "m")
			if String(o.get("num", "")) != "":
				m.text(o.num, font, 0.26, _v((d0 + d1) / 2 + 0.06, belt - 0.22, s * (zd + 0.026)), Color("e8dcc0") if door.v < 0.6 else Color("3a3028"), s, -0.05 * s)
			)
		car._fade_part(_tag(car, "cab", nodes), Vector3(0, 0, s))
	_tag(car, "cab", MK.make(b, key + "mir", func(m):   # 后视镜
		for s in [-1.0, 1.0]:
			m.tube([_v(x1 - 0.06, belt + 0.02, s * w / 2), _v(x1 + 0.04, belt + 0.04, s * (w / 2 + 0.15)), _v(x1 + 0.04, belt + 0.36, s * (w / 2 + 0.15)), _v(fx.call(belt + 0.4) - 0.04, belt + 0.4, s * w / 2)], 0.013, DARK, "m", 5)
			m.box(_v(0.05, 0.26, 0.16), _v(x1 + 0.03, belt + 0.2, s * (w / 2 + 0.16)), Color("322c27"), "p", Vector3.ZERO, 0.02)
			m.box(_v(0.012, 0.2, 0.12), _v(x1 + 0.0, belt + 0.2, s * (w / 2 + 0.16)), Color("9fb4bb"), "c")))
	# 车顶 + 遮阳板
	car._fade_part(_tag(car, "cab", MK.make(b, key + "r", func(m):
		var f: float = fx.call(top)
		m.prism([Vector2(x0 - 0.02, top - 0.01), Vector2(f + 0.02, top - 0.01), Vector2(f - 0.04, top + 0.065), Vector2(x0 - 0.02, top + 0.065)], -w / 2 + 0.0, w / 2 - 0.0, c.darkened(0.08), "p", 0.05)
		for z in [-0.55, 0.0, 0.55]:
			m.box(_v(ln - sl - 0.2, 0.014, 0.07), _v((x0 + f) / 2, top + 0.066, z), c.darkened(0.2), "p")
		m.prism([Vector2(f - 0.05, top + 0.015), Vector2(x1 + 0.1, top - 0.11), Vector2(x1 + 0.1, top - 0.135), Vector2(f - 0.05, top - 0.01)], -w / 2 + 0.06, w / 2 - 0.06, c.darkened(0.35), "p")
		for z in [-0.32, -0.11, 0.11, 0.32]:
			m.box(_v(0.05, 0.035, 0.09), _v(f - 0.0, top + 0.075, z * w), AMBER, "e1")
		, 0.0)), Vector3.UP, true)

# 平头车的前脸：大灯、格栅、转向灯、徽章
static func _face(m, x: float, base: float, w: float, round_lamp: bool, stripe: Color) -> void:
	m.box(_v(0.03, 0.12, w - 0.04), _v(x + 0.005, base + 0.5, 0), stripe, "p")
	m.box(_v(0.03, 0.3, w * 0.46), _v(x + 0.005, base + 0.27, 0), Color("191715"), "r")
	for k in 9:   # 竖格栅：缺一根、歪一根
		if k == 6:
			continue
		m.box(_v(0.03, 0.3, 0.025), _v(x + 0.025, base + 0.27, -w * 0.2 + k * w * 0.05), STEEL, "m", Vector3(0.16 if k == 2 else 0.0, 0, 0))
	m.box(_v(0.04, 0.03, w * 0.48), _v(x + 0.025, base + 0.43, 0), STEEL, "m")
	m.box(_v(0.04, 0.03, w * 0.48), _v(x + 0.025, base + 0.12, 0), STEEL, "m")
	for s in [-1.0, 1.0]:
		var z: float = s * w * 0.355
		m.box(_v(0.03, 0.3, 0.36), _v(x + 0.008, base + 0.27, z), Color("3a342e"), "p", Vector3.ZERO, 0.012)
		if round_lamp:
			_lamp(m, _v(x + 0.03, base + 0.28, z), 0.115)
		else:
			for k in 2:
				_lamp(m, _v(x + 0.03, base + 0.28, z + (k - 0.5) * 0.17), 0.07, "e2", false)
			m.box(_v(0.02, 0.02, 0.36), _v(x + 0.085, base + 0.28, z), DARK, "m")
		m.box(_v(0.03, 0.06, 0.13), _v(x + 0.03, base + 0.5, z + s * 0.04), AMBER, "e1")

# ======================= 车厢 =======================
# o: wall / trim / roofc 颜色、style（panel 钢板 / rib 加强筋 / canvas 帆布 / tech 科技舱 / scrap 拼凑铁皮）、patches [[x,y,w,h,颜色,歪],…]、words [[字,x,y,高,颜色],…]、
#    win [x, y, w, h] 亮灯的小窗、stripe 腰线颜色、doors 尾门样式
static func _box(car: Node3D, key: String, v: Dictionary, o: Dictionary) -> void:
	var cargo := Node3D.new()
	cargo.position = Vector3(v.cx, v.fy, 0)
	car.body.add_child(cargo)
	car.cargo = cargo
	_shell(car, cargo, key, v, o, false)

static func _shell(car: Node3D, cargo: Node3D, key: String, v: Dictionary, o: Dictionary, is_trl: bool) -> void:
	var L: float = v.L
	var H: float = v.H
	var W: float = v.W
	var fy: float = v.fy
	var wall: Color = o.wall
	var trim: Color = o.trim
	var style: String = o.get("style", "panel")
	MK.make(cargo, key + "fl", func(m):
		m.box(_v(L - 0.1, 0.08, W - 0.08), Vector3.ZERO, Color("8a6a48"), "r")
		for k in 5:
			m.box(_v(0.07, 0.08, W - 0.02), _v(-L / 2 + 0.2 + k * (L - 0.4) / 4.0, -0.06, 0), Color("3a332d"), "p")
		, fy)
	for s in [-1.0, 1.0]:
		car._fade_part(MK.make(cargo, key + "w%d" % int(s), func(m): _wall(m, s, L, H, W, o, wall, trim, style), fy), Vector3(0, 0, s), false, is_trl)
	car._fade_part(MK.make(cargo, key + "b", func(m): _back(m, L, H, W, o, wall, trim, style), fy), Vector3(-1, 0, 0), false, is_trl)
	MK.make(cargo, key + "tl", func(m):
		for s in [-1.0, 1.0]:   # 尾灯
			m.box(_v(0.06, 0.13, 0.26), _v(-L / 2 - 0.045, 0.12, s * (W / 2 - 0.18)), DARK, "m", Vector3.ZERO, 0.01)
			m.box(_v(0.02, 0.08, 0.11), _v(-L / 2 - 0.08, 0.12, s * (W / 2 - 0.13)), RED, "e1")
			m.box(_v(0.02, 0.08, 0.07), _v(-L / 2 - 0.08, 0.12, s * (W / 2 - 0.25)), AMBER, "e1")
		, fy)
	car._fade_part(MK.make(cargo, key + "fr", func(m):
		m.box(_v(0.07, H, W), _v(L / 2, H / 2, 0), wall, "p")
		_lining(m, L / 2 - 0.037, H, W, o, style, 9.0)
		for s in [-1.0, 1.0]:
			m.box(_v(0.02, H, 0.07), _v(L / 2 + 0.04, H / 2, s * (W / 2 - 0.02)), trim, "p")
		m.box(_v(0.02, 0.07, W), _v(L / 2 + 0.04, H - 0.03, 0), trim, "p")
		, fy), Vector3(1, 0, 0), false, is_trl)
	car._fade_part(MK.make(cargo, key + "r", func(m): _roof(m, L, H, W, o, trim, style), fy), Vector3.UP, true, is_trl)

static func _wall(m, s: float, L: float, H: float, W: float, o: Dictionary, wall: Color, trim: Color, style: String) -> void:
	var zo := W / 2 + 0.035   # 墙外表面
	if style != "canvas":   # 里面一层木板 / 内衬（只有从车里看得见，从外面看透进去不挡视线）
		var lin: Color = o.get("lining", Color("a98a62"))
		var np := int(L / 0.3)
		for k in np:
			var ox := -L / 2 + k * L / np
			m.face([_v(ox, 0, s * (W / 2 - 0.037)), _v(ox + L / np, 0, s * (W / 2 - 0.037)), _v(ox + L / np, H, s * (W / 2 - 0.037)), _v(ox, H, s * (W / 2 - 0.037))], _v(ox, H / 2, s * 9.0), lin.darkened(0.07 * ((k * 2) % 3)), "r")
		for y in [0.04, H * 0.42]:
			m.face([_v(-L / 2, y, s * (W / 2 - 0.041)), _v(L / 2, y, s * (W / 2 - 0.041)), _v(L / 2, y + 0.06, s * (W / 2 - 0.041)), _v(-L / 2, y + 0.06, s * (W / 2 - 0.041))], _v(0, y, s * 9.0), lin.darkened(0.3), "r")
	var on := func(x: float, y: float, w: float, h: float, t: float, c: Color, mk := "p", bev := 0.0, tilt := 0.0) -> void:
		m.box(_v(w, h, t), _v(x, y, s * (zo + t / 2)), c, mk, Vector3(0, 0, tilt), bev)
	m.box(_v(L, H, 0.07), _v(0, H / 2, s * W / 2), wall, "p")
	match style:
		"panel":
			var n := maxi(2, int(L / 0.95))
			for k in n:   # 一块块略微不一样的钢板
				var px := -L / 2 + (k + 0.5) * L / n
				on.call(px, H / 2, L / n - 0.025, H - 0.12, 0.012, wall.darkened(0.035 * ((k * 2 + (1 if s > 0 else 0)) % 3)), "p", 0.005)
				if k > 0:
					var ex := -L / 2 + k * L / n
					on.call(ex, H / 2, 0.05, H - 0.1, 0.022, trim.lerp(wall, 0.35), "p", 0.006)
					for y in int(H / 0.3):
						on.call(ex, 0.2 + y * 0.3, 0.02, 0.02, 0.03, trim.lightened(0.25), "m")
		"plank":
			var n := int(L / 0.17)
			for k in n:
				on.call(-L / 2 + (k + 0.5) * L / n, H / 2, L / n - 0.015, H - 0.12, 0.014 + 0.006 * (k % 2), wall.darkened(0.05 * ((k * 3) % 4)), "r", 0.004)
		"rib":
			var n := int(L / 0.62)
			for k in n + 1:
				var px := -L / 2 + 0.06 + k * (L - 0.12) / n
				m.prism([Vector2(px - 0.07, 0.02), Vector2(px + 0.07, 0.02), Vector2(px + 0.05, H - 0.02), Vector2(px - 0.05, H - 0.02)], minf(s * zo, s * (zo + 0.045)), maxf(s * zo, s * (zo + 0.045)), wall.darkened(0.16), "p", 0.015)
			for y in [0.36, 0.7]:
				on.call(0.0, H * y, L, 0.07, 0.028, wall.darkened(0.12), "p")
		"corr":
			var n := int(L / 0.2)
			for k in n:
				var px := -L / 2 + 0.1 + (k + 0.5) * (L - 0.2) / n
				on.call(px, H / 2, (L - 0.2) / n * 0.55, H - 0.14, 0.032, wall.lightened(0.03), "p", 0.012)
		"canvas":
			var n := int(L / 0.55)
			for k in n:   # 帆布：两根篷杆之间往里塌一点，一道深一道浅
				var px := -L / 2 + (k + 0.5) * L / n
				on.call(px - L / n * 0.22, H * 0.64, L / n * 0.46, H * 0.72, 0.02, wall.lightened(0.05), "r", 0.012, 0.015)
				on.call(px + L / n * 0.24, H * 0.64, L / n * 0.4, H * 0.7, 0.008, wall.darkened(0.06), "r", 0.0, -0.02)
				on.call(px - L / n * 0.5, H * 0.64, 0.045, H * 0.74, 0.035, wall.darkened(0.2), "r", 0.014)
				m.tube([_v(px, H * 0.36, s * (zo + 0.02)), _v(px + 0.05, H * 0.26, s * (zo + 0.035)), _v(px + 0.1, H * 0.36, s * (zo + 0.02))], 0.009, Color("4e3c28"), "r", 4)   # 绑绳
			on.call(0.0, H * 0.33, L, 0.05, 0.03, wall.darkened(0.25), "r")
		"scrap":
			var pal := [wall, Color("8c8a82"), Color("9a7048"), Color("6f8790"), wall.darkened(0.15)]
			var n := maxi(3, int(L / 0.5))
			for k in n:
				for j in 2:
					var px := -L / 2 + (k + 0.5) * L / n
					on.call(px, H * (0.26 + 0.48 * j), L / n + 0.03, H * 0.5, 0.012 + 0.008 * ((k + j) % 2), pal[(k * 2 + j * 3 + (1 if s > 0 else 0)) % 5], "p", 0.004, ((k + j * 2) % 3 - 1) * 0.02)
					on.call(px - L / n * 0.4, H * (0.1 + 0.48 * j), 0.025, 0.025, 0.035, Color("bcb29c"), "m")
					on.call(px + L / n * 0.36, H * (0.42 + 0.48 * j), 0.025, 0.025, 0.035, Color("bcb29c"), "m")
		"tech":
			on.call(0.0, H * 0.52, L - 0.16, H * 0.8, 0.014, wall.lightened(0.08), "c", 0.01)
			for k in 3:
				on.call(-L / 2 + (k + 0.5) * L / 3.0, H * 0.45, L / 3.0 - 0.1, H * 0.5, 0.026, wall.darkened(0.04 * k), "c", 0.012)
				on.call(-L / 2 + (k + 0.5) * L / 3.0, H * 0.24, L / 3.0 - 0.24, 0.02, 0.032, Color("7df0f8"), "e2")
	if o.has("stripe"):
		on.call(0.0, H * 0.23, L - 0.1, 0.15, 0.019, o.stripe, "p")
		on.call(0.0, H * 0.31, L - 0.1, 0.03, 0.019, (o.stripe as Color).darkened(0.25), "p")
	# 包边：四角立柱、上下梁
	for e in [-1.0, 1.0]:
		on.call(e * (L / 2 - 0.035), H / 2, 0.09, H + 0.02, 0.03, trim, "p", 0.01)
		for y in [0.12, H - 0.14]:
			on.call(e * (L / 2 - 0.1), y, 0.2, 0.13, 0.036, trim.darkened(0.12), "p", 0.008)
	on.call(0.0, H - 0.035, L, 0.07, 0.03, trim, "p", 0.01)
	on.call(0.0, 0.03, L, 0.09, 0.035, trim.darkened(0.2), "p", 0.01)
	for k in int(L / 0.9) + 1:
		on.call(-L / 2 + 0.25 + k * 0.9, 0.04, 0.1, 0.035, 0.042, AMBER if k % 2 == 0 else RED, "e1")
	for p in o.get("patches", []):
		if int(p[6]) == 0 or int(p[6]) == int(s):
			_patch(m, s, zo + 0.018, p[0] * s, p[1], p[2], p[3], p[4], p[5])
	if o.has("win"):   # 亮着灯的小窗：窗帘 + 焊上去的铁条
		var q: Array = [o.win[0] * s, o.win[1], o.win[2], o.win[3]]
		on.call(q[0], q[1], q[2] + 0.12, q[3] + 0.12, 0.03, trim.darkened(0.15), "p", 0.01)
		on.call(q[0], q[1], q[2], q[3], 0.034, Color("e8a85a"), "e1")
		for e in [-1.0, 1.0]:
			on.call(q[0] + e * q[2] * 0.36, q[1], q[2] * 0.24, q[3], 0.037, Color("8c4a38"), "r")
		on.call(q[0], q[1], 0.025, q[3] + 0.06, 0.046, STEEL2, "m")
		on.call(q[0] - q[2] * 0.28, q[1], 0.02, q[3] + 0.1, 0.046, STEEL2, "m")
		on.call(q[0] + q[2] * 0.28, q[1], 0.02, q[3] + 0.1, 0.046, STEEL2, "m")
	if o.has("board"):   # 写字的大铁牌（加强筋上面钉一块）
		var q: Array = o.board
		_patch(m, s, zo + 0.032, q[0] * s, q[1], q[2], q[3], q[4], 0.0)
	for t in o.get("words", []):
		if int(t[6]) == 0 or int(t[6]) == int(s):
			m.text(t[0], font, t[3], _v(t[1] * s, t[2], s * (zo + (0.056 if o.has("board") else 0.03))), t[4], s, t[5])

static func _lining(m, x: float, H: float, W: float, o: Dictionary, style: String, out: float) -> void:
	if style == "canvas":
		return
	var lin: Color = o.get("lining", Color("a98a62")).darkened(0.08)
	var n := int(W / 0.3)
	for k in n:
		var z := -W / 2 + k * W / n
		m.face([_v(x, 0, z), _v(x, 0, z + W / n), _v(x, H, z + W / n), _v(x, H, z)], _v(out, H / 2, z), lin.darkened(0.07 * ((k * 2) % 3)), "r")

static func _back(m, L: float, H: float, W: float, o: Dictionary, wall: Color, trim: Color, style: String) -> void:
	var xo := -L / 2 - 0.035
	var on := func(y: float, z: float, h: float, w: float, t: float, c: Color, mk := "p", bev := 0.0, tilt := 0.0) -> void:
		m.box(_v(t, h, w), _v(xo - t / 2, y, z), c, mk, Vector3(tilt, 0, 0), bev)
	m.box(_v(0.07, H, W), _v(-L / 2, H / 2, 0), wall, "p")
	_lining(m, -L / 2 + 0.037, H, W, o, style, -9.0)
	if style == "tech":
		on.call(H / 2, 0.0, H * 0.8, W * 0.7, 0.02, wall.lightened(0.08), "c", 0.01)
		on.call(H / 2, 0.0, H * 0.7, 0.03, 0.03, Color("7df0f8"), "e2")
	elif style == "canvas":
		for k in 4:
			on.call(H * 0.64, -W * 0.36 + k * W * 0.24, H * 0.7, W * 0.2, 0.014 + 0.012 * (k % 2), wall.darkened(0.05 * (k % 2)), "r", 0.008)
		on.call(H * 0.18, 0.0, H * 0.34, W - 0.02, 0.04, o.get("gate", trim), "p", 0.012)
		on.call(H * 0.18, 0.0, 0.14, W * 0.5, 0.046, (o.get("gate", trim) as Color).darkened(0.18), "p", 0.01)
	else:
		for s in [-1.0, 1.0]:   # 双开尾门：门板、锁杆、把手、合页
			on.call(H / 2, s * W * 0.245, H - 0.16, W * 0.46, 0.02, wall.darkened(0.05 if s > 0 else 0.0), "p", 0.008)
			on.call(H * 0.5, s * 0.13, H - 0.1, 0.03, 0.045, STEEL, "m")
			on.call(H * 0.42, s * 0.2, 0.04, 0.2, 0.055, Color("b8b09c"), "m", 0.008)
			for y in [0.14, 0.5, 0.86]:
				on.call(H * y, s * (W / 2 - 0.09), 0.07, 0.17, 0.034, STEEL2, "m", 0.008)
		on.call(H / 2, 0.0, H - 0.1, 0.025, 0.03, DARK, "r")
	for e in [-1.0, 1.0]:
		on.call(H / 2, e * (W / 2 - 0.01), H, 0.08, 0.026, trim, "p", 0.01)
	on.call(H - 0.035, 0.0, 0.07, W, 0.03, trim, "p", 0.01)
	for k in 8:   # 反光条
		on.call(0.0, -W / 2 + (k + 0.5) * W / 8.0, 0.07, W / 8.0, 0.04, Color("b8382a") if k % 2 == 0 else Color("d8d0bc"), "p")
	for p in o.get("back_patches", []):
		on.call(p[1], p[0], p[3], p[2], 0.034, p[4], "p", 0.006, p[5])
		for ey in [-1.0, 1.0]:
			for ez in [-1.0, 1.0]:
				on.call(p[1] + ey * (p[3] / 2 - 0.05), p[0] + ez * (p[2] / 2 - 0.05), 0.025, 0.025, 0.044, Color("b4ab98"), "m")

static func _roof(m, L: float, H: float, W: float, o: Dictionary, trim: Color, style: String) -> void:
	var c: Color = o.roofc
	var mk := "r" if style == "canvas" else ("c" if style == "tech" else "p")
	m.box(_v(L + 0.1, 0.08, W + 0.08), _v(0, H + 0.04, 0), c, mk, Vector3.ZERO, 0.02)
	var n := int(L / 0.45)
	for k in n:
		m.box(_v(0.06, 0.018, W - 0.06), _v(-L / 2 + (k + 0.5) * L / n, H + 0.085, 0), c.darkened(0.1), mk)
	if style == "tech":
		for s in [-1.0, 1.0]:
			m.box(_v(L, 0.02, 0.03), _v(0, H + 0.09, s * (W / 2 - 0.06)), Color("7df0f8"), "e2")
		return
	for s in [-1.0, 1.0]:
		m.box(_v(L + 0.1, 0.05, 0.05), _v(0, H + 0.095, s * (W / 2 + 0.0)), trim.darkened(0.1), "p", Vector3.ZERO, 0.01)
	if style != "canvas":
		m.box(_v(0.6, 0.02, 0.5), _v(L * 0.17, H + 0.09, W * 0.22), STEEL.lerp(RUST, 0.35), "p", Vector3(0, 0.1, 0))   # 车顶补丁
		# 通风帽
		m.cyl(0.11, 0.08, _v(-L * 0.17, H + 0.12, -W * 0.33), STEEL2, "m", Vector3.ZERO, 10)
		m.cyl(0.16, 0.06, _v(-L * 0.17, H + 0.19, -W * 0.33), STEEL, "m", Vector3.ZERO, 10, 0.03)
	if o.get("chimney", false):   # 车里炉子的烟囱
		m.cyl(0.05, 0.42, _v(L * 0.17, H + 0.29, -W * 0.36), Color("3b3632"), "p", Vector3.ZERO, 8)
		m.cyl(0.07, 0.03, _v(L * 0.17, H + 0.4, -W * 0.36), RUST, "p", Vector3.ZERO, 8)
		m.cyl(0.11, 0.07, _v(L * 0.17, H + 0.56, -W * 0.36), Color("4a443e"), "p", Vector3.ZERO, 8, 0.01)

# 车顶的行李（空着的挂点上堆着，装了改装件就收起来）
static func _luggage(m, x: float, y: float, W: float, kind: int, sc := 1.0) -> void:
	match kind:
		0:   # 木箱 + 帆布卷 + 油桶
			_crate(m, _v(x + 0.1, y, -0.32 * sc), _v(0.5, 0.34, 0.5) * sc, WOOD, 0.12)
			_crate(m, _v(x + 0.12, y + 0.34 * sc, -0.3 * sc), _v(0.34, 0.2, 0.34) * sc, Color("5f6b46"), -0.2)
			_roll(m, _v(x - 0.32 * sc, y + 0.12 * sc, -W * 0.36), _v(x - 0.32 * sc, y + 0.12 * sc, W * 0.36), 0.12 * sc, CANVAS)
			_jerry(m, _v(x + 0.1, y, 0.24 * sc), Color("8a3c2a"), 0.1)
			_jerry(m, _v(x + 0.12, y, 0.42 * sc), Color("5f6b46"), 0.05)
		1:   # 备胎平放 + 包袱
			var old: Transform3D = m.xf
			m.xf = old * Transform3D(Basis(Vector3.RIGHT, PI / 2), _v(x, y + 0.11, -0.26 * sc))
			_wheel_mesh(m, 0.36 * sc, 0.2, "off")
			m.xf = old
			_bag(m, _v(x + 0.06, y, 0.4 * sc), _v(0.5, 0.36, 0.42) * sc, Color("7a6a4c"))
			_bag(m, _v(x - 0.28 * sc, y, 0.44 * sc), _v(0.34, 0.28, 0.36) * sc, Color("5b6a70"))
		2:   # 盖着油布的一大堆
			m.box(_v(0.8, 0.26, W * 0.62), _v(x, y + 0.13, 0), Color("6d7a55"), "r", Vector3(0, 0.05, 0), 0.1)
			m.box(_v(0.5, 0.2, W * 0.36), _v(x + 0.06, y + 0.3, -0.08), Color("66734f"), "r", Vector3(0, -0.15, 0), 0.08)
			for z in [-0.24, 0.04, 0.3]:
				m.tube([_v(x - 0.44, y + 0.01, z * W * 0.8), _v(x - 0.36, y + 0.27, z * W * 0.8), _v(x + 0.36, y + 0.27, z * W * 0.8), _v(x + 0.44, y + 0.01, z * W * 0.8)], 0.013, Color("b89c66"), "r", 4)
		3:   # 两个旧行李箱
			m.box(_v(0.42, 0.2, 0.62) * sc, _v(x, y + 0.1 * sc, -0.1), Color("7c4632"), "r", Vector3(0, 0.1, 0), 0.03)
			m.box(_v(0.34, 0.15, 0.5) * sc, _v(x, y + 0.275 * sc, -0.12), Color("4d6470"), "r", Vector3(0, -0.2, 0), 0.03)
			for z in [-0.2, 0.2]:
				m.box(_v(0.435, 0.206, 0.04) * sc, _v(x, y + 0.1 * sc, -0.1 + z * sc), Color("c0a070"), "r", Vector3(0, 0.1, 0))

# 车身侧面挂的架子：油桶 + 铲子 / 备胎 + 工具
static func _side_rack(m, s: float, z: float, y: float, kind: int, c1 := Color("8a3c2a"), c2 := Color("5f6b46")) -> void:
	var zz := s * (z + 0.1)
	if kind == 0:
		m.box(_v(0.78, 0.03, 0.2), _v(0, y - 0.015, zz), STEEL2, "m")
		for x in [-0.38, 0.38]:
			m.box(_v(0.03, 0.3, 0.03), _v(x, y + 0.13, s * (z + 0.185)), STEEL2, "m")
			m.box(_v(0.03, 0.03, 0.2), _v(x, y + 0.27, zz), STEEL2, "m")
		m.box(_v(0.78, 0.03, 0.02), _v(0, y + 0.2, s * (z + 0.19)), Color("8a6f45"), "r")
		_jerry(m, _v(-0.18, y, zz), c1)
		_jerry(m, _v(0.18, y, zz), c2)
		_shovel(m, _v(0.62, y - 0.1, s * (z + 0.05)), _v(0.62, y + 0.75, s * (z + 0.05)))
	else:
		_spare(m, _v(-0.1, y + 0.3, s * (z + 0.11)), 0.36, false)
		m.tube([_v(0.48, y, s * (z + 0.04)), _v(0.56, y + 0.62, s * (z + 0.04))], 0.02, WOOD, "r", 5)   # 斧头
		m.box(_v(0.2, 0.12, 0.03), _v(0.6, y + 0.6, s * (z + 0.04)), Color("a83a2a"), "p", Vector3(0, 0, -0.13), 0.01)
		m.box(_v(0.035, 0.13, 0.032), _v(0.7, y + 0.59, s * (z + 0.04)), Color("cfc8b8"), "m", Vector3(0, 0, -0.13))

# ======================= 各辆车 =======================
static func boxtruck(car: Node3D, v: Dictionary, ice: bool) -> void:
	var b: Node3D = car.body
	var key := "ice|" if ice else "cou|"
	var wall := Color("d9a3ae") if ice else Color("cbb68c")
	var trim := Color("a86f7c") if ice else Color("6f604a")
	var stripe := Color("5fae98") if ice else Color("b95f30")
	for x in [1.65, -1.6]:
		for z in [-0.9, 0.9]:
			wheel(car, x, z, 0.44, 0.36)
	MK.make(b, key + "ch", func(m):
		_chassis(m, -2.55, 2.35, 1.0, 0.64, [1.65, -1.6], 0.44)
		for x in [1.65, -1.6]:
			for z in [-1.0, 1.0]:
				_arch(m, x, 0.44, z, 0.54, trim.darkened(0.45) if x < 0 else trim.darkened(0.3))
				_flap(m, x - 0.6, 0.62, z * 0.9, 0.34, 0.34)
		_side_tank(m, 0.1, 0.52, 0.82, 0.9, 0.19, Color("7d7364"))
		_toolbox(m, _v(0.15, 0.52, -0.84), _v(0.8, 0.32, 0.3), Color("59604c"))
		_toolbox(m, _v(-0.6, 0.52, -0.84), _v(0.45, 0.28, 0.3), Color("6e4a34"))
		_bumper(m, 2.58, 0.74, 2.04)
		m.box(_v(0.1, 0.16, 1.96), _v(-2.6, 0.62, 0), Color("3c352f"), "p", Vector3.ZERO, 0.02)   # 后保险杠 + 踏板
		m.box(_v(0.16, 0.03, 0.9), _v(-2.64, 0.5, 0), STEEL2, "m")
		m.tube([_v(0.6, 0.5, 0.5), _v(-0.8, 0.46, 0.6), _v(-2.2, 0.48, 0.6), _v(-2.68, 0.44, 0.66)], 0.045, Color("6a5240"), "m", 7)   # 排气管
		m.cyl(0.1, 0.5, _v(-1.0, 0.44, 0.6), Color("5c4a3c"), "m", Vector3(0, 0, PI / 2), 9)
		)
	_cab(car, key + "c", {"x": 1.88, "ln": 1.15, "h": 1.5, "w": 2.04, "col": wall, "stripe": stripe, "slope": 0.2,
		"door_l": Color("c9b7a4") if ice else wall, "door_r": wall if ice else Color("6d7f86"), "guard": "slit" if ice else "bars", "num": "" if ice else "07"})
	# 进气管（从车头侧面伸上来）
	_tag(car, "cab", MK.make(b, key + "sn", func(m):
		m.tube([_v(1.36, 1.0, 1.06), _v(1.34, 2.3, 1.06), _v(1.34, 2.44, 1.04)], 0.045, DARK, "m", 7)
		m.box(_v(0.18, 0.12, 0.1), _v(1.4, 2.5, 1.04), DARK, "m", Vector3.ZERO, 0.02)
		for y in [1.4, 2.0]:
			m.box(_v(0.12, 0.03, 0.12), _v(1.35, y, 1.04), STEEL, "m")))
	_gear(car, "cab_roof", b, key + "gc", func(m):   # 驾驶室顶的灯排 + 卷着的帆布
		m.tube([_v(2.15, 2.33, -0.8), _v(2.15, 2.45, -0.8), _v(2.15, 2.45, 0.8), _v(2.15, 2.33, 0.8)], 0.022, STEEL2, "m", 6)
		for k in 4:
			_lamp(m, _v(2.17, 2.46, -0.6 + k * 0.4), 0.085, "e1")
		_roll(m, _v(1.62, 2.45, -0.75), _v(1.62, 2.45, 0.75), 0.11, CANVAS)
		, 0.0, Vector3.UP, true)
	var H: float = v.H
	var L: float = v.L
	var o := {"wall": wall, "trim": trim, "roofc": wall.darkened(0.12), "stripe": stripe, "chimney": true}
	if ice:
		o.lining = Color("d8c0a8")
		o.patches = [[-1.35, 0.5, 0.6, 0.42, Color("8f938c"), 0.04, 0], [1.5, 1.5, 0.42, 0.5, Color("b58a6a"), -0.05, -1]]
		o.words = [["冰淇淋", 0.55, 1.3, 0.42, Color("fff0e2"), 0.04, -1], ["末日也要甜", 0.55, 0.86, 0.2, Color("8c4456"), 0.04, -1]]
		o.back_patches = [[0.5, 1.45, 0.5, 0.36, Color("8f938c"), 0.06]]
	else:
		o.patches = [[-1.35, 0.42, 0.7, 0.5, Color("87857c"), 0.03, 0], [0.3, 1.62, 0.5, 0.34, Color("9a6a44"), -0.06, 1], [1.55, 0.95, 0.4, 0.62, Color("6d7f86"), 0.04, -1]]
		o.words = [["末日快递", 0.42, 1.24, 0.4, Color("8c4022"), 0.0, 0], ["风雨无阻 使命必达", 0.42, 0.86, 0.15, Color("5a4a38"), 0.0, 0]]
		o.win = [-1.3, 1.36, 0.5, 0.36]
		o.back_patches = [[-0.52, 1.5, 0.6, 0.4, Color("87857c"), -0.04]]
	_box(car, key + "b", v, o)
	var c: Node3D = car.cargo
	_gear(car, "roof_b", c, key + "gb", func(m): _luggage(m, -L * 0.33, H + 0.1, v.W, 1 if ice else 0), v.fy, Vector3.UP, true)
	_gear(car, "roof_f", c, key + "gf", func(m):
		_luggage(m, L * 0.33, H + 0.1, v.W, 3 if ice else 2)
		_antenna(m, _v(L * 0.46, H + 0.08, v.W * 0.42), 1.1, Color("5fae98") if ice else Color("b95f30")), v.fy, Vector3.UP, true)
	if not ice:
		_gear(car, "side_l", c, key + "gl", func(m): _side_rack(m, -1.0, v.W / 2 + 0.06, 0.1, 0), v.fy, Vector3(0, 0, -1))
		_gear(car, "side_r", c, key + "gr", func(m): _side_rack(m, 1.0, v.W / 2 + 0.06, 0.06, 1), v.fy, Vector3(0, 0, 1))
	else:
		_gear(car, "side_l", c, key + "gl", func(m): _side_rack(m, -1.0, v.W / 2 + 0.06, 0.1, 0, Color("5fae98"), Color("c8b48c")), v.fy, Vector3(0, 0, -1))
	_gear(car, "rear", c, key + "gk", func(m):
		_ladder(m, _v(-L / 2 - 0.12, -0.1, -v.W * 0.33), _v(-L / 2 - 0.12, H + 0.1, -v.W * 0.33), _v(0, 0, 0.16), 7)
		_spare(m, _v(-L / 2 - 0.19, H * 0.45, v.W * 0.23), 0.36, true)
		, v.fy, Vector3(-1, 0, 0))
	if ice:
		_ice_extra(car, v, c)

static func _ice_extra(car: Node3D, v: Dictionary, c: Node3D) -> void:
	var zo: float = v.W / 2 + 0.035
	var H: float = v.H
	var L: float = v.L
	car._fade_part(_tag(car, "skin", MK.make(c, "ice|win", func(m):   # 售货窗：半拉下来的卷帘、台面、破遮阳棚、菜单
		m.box(_v(1.7, 0.86, 0.04), _v(0.35, 1.2, zo + 0.02), Color("a86f7c"), "p", Vector3.ZERO, 0.012)
		m.box(_v(1.54, 0.7, 0.045), _v(0.35, 1.2, zo + 0.024), Color("e09a54"), "e1")
		for k in 5:
			m.box(_v(1.54, 0.065, 0.02), _v(0.35, 1.52 - k * 0.07, zo + 0.055), STEEL.lerp(RUST, 0.08 * k), "p", Vector3(-0.12, 0, 0))
		for k in 4:
			m.tube([_v(-0.2 + k * 0.36, 0.84, zo + 0.07), _v(-0.2 + k * 0.36, 1.56, zo + 0.07)], 0.014, STEEL2, "m", 5)
		m.box(_v(1.8, 0.04, 0.24), _v(0.35, 0.78, zo + 0.12), Color("b8b0a0"), "m", Vector3.ZERO, 0.01)
		for k in 3:
			m.cyl(0.0, 0.16, _v(0.0 + k * 0.13, 0.88, zo + 0.14), Color("c89058"), "r", Vector3.ZERO, 7, 0.045)
			m.ball(0.06, _v(0.0 + k * 0.13, 0.99, zo + 0.14), [Color("f0c8d4"), Color("8fd0b8"), Color("f0e0b0")][k], "r")
		for k in 8:   # 条纹遮阳棚，边上破了
			var ln := 0.5 - (0.16 if k == 2 else (0.08 if k == 5 else 0.0))
			m.box(_v(0.235, 0.025, ln), _v(0.35 - 0.83 + k * 0.237, 1.78 - sin(0.35) * ln / 2, zo + cos(0.35) * ln / 2), Color("5fae98") if k % 2 == 0 else Color("ead8c4"), "r", Vector3(0.35, 0, 0))
		for x in [-0.5, 1.2]:
			m.tube([_v(x, 1.4, zo + 0.02), _v(x, 1.62, zo + 0.42)], 0.013, STEEL2, "m", 5)
		m.box(_v(0.62, 0.8, 0.04), _v(-1.15, 1.18, zo + 0.02), WOOD, "r", Vector3(0, 0, 0.03))
		m.box(_v(0.54, 0.7, 0.045), _v(-1.15, 1.18, zo + 0.024), Color("2a2d2a"), "r", Vector3(0, 0, 0.03))
		m.text("菜单", font, 0.17, _v(-1.15, 1.4, zo + 0.054), Color("f0dca0"), 1.0, 0.03)
		m.text("香草  2 罐头", font, 0.085, _v(-1.15, 1.22, zo + 0.054), Color("e8e0d0"), 1.0, 0.03)
		m.text("草莓  3 子弹", font, 0.085, _v(-1.15, 1.09, zo + 0.054), Color("f0b0c0"), 1.0, 0.03)
		m.text("薄荷  卖完了", font, 0.085, _v(-1.15, 0.96, zo + 0.054), Color("8fd0b8"), 1.0, 0.03)
		, v.fy)), Vector3(0, 0, 1))
	for s in [-1.0, 1.0]:
		car._fade_part(_tag(car, "skin", MK.make(c, "ice|drip%d" % int(s), func(m):   # 车顶边往下淌的奶油
			for k in 13:
				var h := 0.12 + 0.13 * float((k * 5) % 7) / 6.0
				var x := -L / 2 + 0.16 + k * (L - 0.32) / 12.0
				var wd := 0.075 + 0.03 * float((k * 3) % 4) / 3.0
				var cr := Color("eadccb")
				m.box(_v(0.31, 0.1, 0.04), _v(x, H - 0.02, s * (zo + 0.02)), cr, "r", Vector3.ZERO, 0.015)
				m.cyl(wd * 0.8, h, _v(x, H - 0.05 - h / 2, s * (zo + 0.005)), cr, "r", Vector3.ZERO, 10, wd * 1.25)
				m.ball(wd, _v(x, H - 0.05 - h, s * (zo + 0.005)), cr, "r", _v(1, 1.1, 1), 10)
			for k in 12:
				var x := -L / 2 + 0.3 + k * (L - 0.6) / 11.0
				if k in [3, 8]:
					continue   # 坏掉的灯泡
				m.ball(0.04, _v(x, H + 0.0, s * (zo + 0.07)), [Color("ffd860"), Color("ff86ba"), Color("86ecf2")][k % 3], "e2", Vector3.ONE, 6)
			, v.fy, 0.5)), Vector3(0, 0, s))
	car._fade_part(MK.make(c, "ice|cone", func(m):   # 大甜筒：绳子绑着，缺了一口
		var p := _v(L * 0.43, H + 0.1, -0.58)
		m.box(_v(0.3, 0.05, 0.3), p + _v(0, 0.02, 0), STEEL2, "m")
		m.cyl(0.07, 0.66, p + _v(0, 0.36, 0), Color("c08a50"), "r", Vector3.ZERO, 10, 0.27)
		for k in 5:
			var a := k * TAU / 5.0
			m.tube([p + _v(cos(a) * 0.08, 0.05, sin(a) * 0.08), p + _v(cos(a + 0.9) * 0.265, 0.66, sin(a + 0.9) * 0.265)], 0.012, Color("8a5c30"), "r", 4)
			m.tube([p + _v(cos(a) * 0.08, 0.05, sin(a) * 0.08), p + _v(cos(a - 0.9) * 0.265, 0.66, sin(a - 0.9) * 0.265)], 0.012, Color("8a5c30"), "r", 4)
		m.ball(0.33, p + _v(0, 0.82, 0), Color("ecc0cc"), "r", _v(1, 0.75, 1), 12)
		m.ball(0.25, p + _v(0, 1.04, 0), Color("f0e2d2"), "r", _v(1, 0.75, 1), 12)
		m.ball(0.15, p + _v(0.02, 1.22, 0), Color("ecc0cc"), "r", _v(1, 0.8, 1), 10)
		m.ball(0.07, p + _v(0.03, 1.36, 0), Color("c83a2e"), "c", Vector3.ONE, 8)
		for k in 14:
			var a := k * 2.4
			m.box(_v(0.06, 0.02, 0.02), p + _v(cos(a) * 0.29, 0.8 + (k % 4) * 0.05, sin(a) * 0.29), [Color("5fae98"), Color("e8b040"), Color("a85a8a")][k % 3], "r", Vector3(0, a, 0.6))
		for s in [-1.0, 1.0]:
			m.tube([p + _v(0, 0.6, 0), p + _v(s * 0.2 - 0.1, 0.0, 0.5)], 0.009, Color("8a6f45"), "r", 4)
		, v.fy, 0.2), Vector3.UP, true)

static func garbage(car: Node3D, v: Dictionary) -> void:
	var b: Node3D = car.body
	var olive := Color("5c6b3a")
	var cream := Color("c9c0a4")
	for x in [1.95, -1.55, -2.55]:
		for z in [-0.98, 0.98]:
			wheel(car, x, z, 0.49, 0.4)
	MK.make(b, "gar|ch", func(m):
		_chassis(m, -3.2, 2.65, 1.06, 0.7, [1.95, -1.55, -2.55], 0.49)
		_arch(m, 1.95, 0.49, 1.1, 0.6, Color("3c3d2c"))
		_arch(m, 1.95, 0.49, -1.1, 0.6, Color("3c3d2c"))
		for s in [-1.0, 1.0]:   # 双后桥：一整条挡泥板
			m.box(_v(2.2, 0.04, 0.3), _v(-2.05, 1.07, s * 1.03), Color("3c3d2c"), "p")
			m.box(_v(0.04, 0.34, 0.3), _v(-0.94, 0.92, s * 1.03), Color("3c3d2c"), "p", Vector3(0, 0, 0.25))
			_flap(m, -3.16, 0.86, s * 1.0, 0.4, 0.5)
			_flap(m, 1.3, 0.7, s * 0.98, 0.38, 0.36)
			_spikes_row(m, _v(1.0, 0.62, s * 1.1), _v(-0.6, 0.62, s * 1.1), 6, _v(0, 0, s), 0.18)   # 侧面护栏带刺
			m.box(_v(1.7, 0.16, 0.06), _v(0.2, 0.62, s * 1.08), Color("4d4a40"), "p", Vector3.ZERO, 0.015)
		_side_tank(m, 0.2, 0.5, 0.84, 1.1, 0.2, Color("6a6a58"))
		_toolbox(m, _v(0.2, 0.52, -0.86), _v(1.1, 0.34, 0.32), Color("7a5a32"))
		_bumper(m, 2.84, 0.8, 2.24, true, Color("5a4f3c"))
		for k in 6:   # 铲齿
			m.prism([Vector2(2.78, 0.68), Vector2(2.86, 0.68), Vector2(2.9, 0.4)], -1.0 + k * 0.38, -0.9 + k * 0.38, STEEL, "m")
		m.box(_v(0.1, 0.18, 2.1), _v(-3.28, 0.7, 0), Color("3c352f"), "p", Vector3.ZERO, 0.02)
		)
	_cab(car, "gar|c", {"x": 2.15, "ln": 1.2, "h": 1.6, "w": 2.2, "base": 0.82, "col": cream, "stripe": olive, "slope": 0.14,
		"door_l": Color("a8843c"), "guard": "bars", "round": false, "num": "环卫"})
	_tag(car, "cab", MK.make(b, "gar|ex", func(m):   # 两根竖排气管 + 隔热网
		for z in [-0.98, 0.98]:
			m.tube([_v(1.44, 0.8, z * 0.8), _v(1.45, 1.1, z), _v(1.45, 2.95, z), _v(1.38, 3.1, z)], 0.055, Color("8c7f6e"), "m", 8)
			m.cyl(0.085, 0.8, _v(1.45, 1.9, z), STEEL2, "m", Vector3.ZERO, 9)
			for k in 5:
				m.cyl(0.092, 0.03, _v(1.45, 1.58 + k * 0.16, z), DARK, "m", Vector3.ZERO, 9)
		))
	_tag(car, "cab", MK.make(b, "gar|li", func(m):   # 警示灯
		for z in [-0.82, 0.82]:
			m.cyl(0.085, 0.03, _v(2.0, 2.51, z), DARK, "m", Vector3.ZERO, 10)
			m.cyl(0.07, 0.11, _v(2.0, 2.58, z), AMBER, "e2", Vector3.ZERO, 10, 0.05)))
	_gear(car, "cab_roof", b, "gar|gc", func(m):
		_sandbags(m, _v(2.16, 2.48, 0.0), 0.74, 2, Color("a8946a"))
		m.tube([_v(2.5, 2.49, -0.8), _v(2.5, 2.6, -0.8), _v(2.5, 2.6, 0.8), _v(2.5, 2.49, 0.8)], 0.022, STEEL2, "m", 6)
		for k in 2:
			_lamp(m, _v(2.52, 2.6, -0.5 + k * 1.0), 0.1, "e1")
		, 0.0, Vector3.UP, true)
	var H: float = v.H
	var L: float = v.L
	_box(car, "gar|b", v, {"wall": olive, "trim": Color("414a2a"), "roofc": olive.darkened(0.15), "style": "rib", "lining": Color("8c8a68"), "chimney": true,
		"patches": [[-1.55, 0.5, 0.9, 0.6, Color("7d7a70"), 0.03, 0], [1.72, 1.5, 0.5, 0.7, Color("8a5a36"), -0.04, 1], [1.5, 0.45, 0.7, 0.45, Color("a8843c"), 0.05, -1]],
		"board": [0.2, 1.24, 2.1, 0.92, Color("c2b894")],
		"words": [["回收一切", 0.2, 1.36, 0.5, Color("414a2a"), 0.0, 0], ["会动的除外", 0.2, 0.96, 0.2, Color("8a3c22"), 0.0, 0]],
		"win": [-1.55, 1.5, 0.46, 0.34]})
	var c: Node3D = car.cargo
	car._fade_part(MK.make(c, "gar|bk", func(m):   # 尾部压缩机：斜纹警示条、液压杆、料斗口
		var x := -L / 2 - 0.07
		m.box(_v(0.06, 0.62, v.W * 0.8), _v(x, 0.62, 0), Color("23211c"), "r")
		for k in 7:
			m.prism([Vector2(x - 0.06, 0.36), Vector2(x - 0.02, 0.36), Vector2(x - 0.03, 0.54)], -0.76 + k * 0.24, -0.66 + k * 0.24, STEEL, "m")
		_hazard(m, _v(x - 0.03, 1.0, 0), v.W * 0.86, 0.14, true, 12)
		_hazard(m, _v(x - 0.03, 0.26, 0), v.W * 0.86, 0.12, true, 12)
		for s in [-1.0, 1.0]:
			m.tube([_v(x - 0.06, 0.3, s * v.W * 0.44), _v(x - 0.06, 1.1, s * v.W * 0.44)], 0.05, Color("a8843c"), "p", 8)
			m.tube([_v(x - 0.06, 1.1, s * v.W * 0.44), _v(x - 0.05, 1.75, s * v.W * 0.44)], 0.028, Color("c8c4b8"), "m", 8)
		, v.fy), Vector3(-1, 0, 0))
	_gear(car, "roof_b", c, "gar|gb", func(m): _luggage(m, -L * 0.33, H + 0.1, v.W, 1, 1.1), v.fy, Vector3.UP, true)
	_gear(car, "roof_f", c, "gar|gf", func(m):
		_luggage(m, L * 0.33, H + 0.1, v.W, 0, 1.1)
		_antenna(m, _v(L * 0.46, H + 0.08, -v.W * 0.42), 1.2, Color("c8a03a")), v.fy, Vector3.UP, true)
	_gear(car, "side_l", c, "gar|gl", func(m): _side_rack(m, -1.0, v.W / 2 + 0.08, 0.08, 1), v.fy, Vector3(0, 0, -1))
	_gear(car, "side_r", c, "gar|gr", func(m): _side_rack(m, 1.0, v.W / 2 + 0.08, 0.1, 0), v.fy, Vector3(0, 0, 1))
	_gear(car, "rear", c, "gar|gk", func(m):   # 尾巴上绑的垃圾袋
		_bag(m, _v(-L / 2 - 0.26, 1.08, -0.42), _v(0.36, 0.5, 0.5), Color("2d2f33"))
		_bag(m, _v(-L / 2 - 0.26, 1.08, 0.12), _v(0.36, 0.42, 0.46), Color("3a3d36"))
		_bag(m, _v(-L / 2 - 0.24, 1.08, 0.58), _v(0.32, 0.5, 0.4), Color("2d2f33"))
		m.box(_v(0.4, 0.03, 1.7), _v(-L / 2 - 0.24, 1.08, 0), STEEL2, "m")
		m.tube([_v(-L / 2 - 0.1, 1.4, -0.8), _v(-L / 2 - 0.46, 1.36, -0.4), _v(-L / 2 - 0.46, 1.36, 0.5), _v(-L / 2 - 0.1, 1.4, 0.82)], 0.014, Color("8a6f45"), "r", 4)
		, v.fy, Vector3(-1, 0, 0))

static func pickup(car: Node3D, v: Dictionary) -> void:
	var b: Node3D = car.body
	var red := Color("8e3430")
	var prime := Color("75706a")
	for x in [1.75, -1.7]:
		for z in [-0.95, 0.95]:
			wheel(car, x, z, 0.48, 0.42, "off")
	MK.make(b, "pic|ch", func(m):
		_chassis(m, -2.55, 2.6, 0.98, 0.66, [1.75, -1.7], 0.48)
		for s in [-1.0, 1.0]:
			_arch(m, 1.75, 0.48, s * 1.06, 0.6, Color("38332f"), 0.26)
			_arch(m, -1.7, 0.48, s * 1.06, 0.6, Color("38332f"), 0.26)
			_flap(m, -2.36, 0.6, s * 0.95, 0.4, 0.34)
			# 侧排气管：三根弯管并成一根
			for k in 3:
				m.tube([_v(1.0 - k * 0.16, 0.92, s * 0.9), _v(0.92 - k * 0.16, 0.7, s * 1.06), _v(0.5, 0.6, s * 1.08)], 0.035, Color("9a8468"), "m", 6)
			m.tube([_v(0.55, 0.6, s * 1.08), _v(-0.75, 0.6, s * 1.08), _v(-0.95, 0.64, s * 1.16)], 0.06, Color("7c6a56"), "m", 8)
		m.box(_v(0.1, 0.16, 1.9), _v(-2.62, 0.66, 0), Color("3c352f"), "p", Vector3.ZERO, 0.02)
		m.box(_v(0.12, 0.1, 0.1), _v(-2.68, 0.6, 0), STEEL, "m")
		)
	_tag(car, "cab", MK.make(b, "pic|hood", func(m):   # 车头：斜引擎盖、露出来的增压器、格栅、灯
		var pts := [Vector2(1.5, 0.74), Vector2(2.62, 0.74), Vector2(2.66, 1.18), Vector2(2.56, 1.25), Vector2(1.5, 1.37)]
		m.prism(pts, -0.97, 0.97, red, "p", 0.06)
		m.prism([Vector2(1.58, 1.35), Vector2(2.5, 1.24), Vector2(2.48, 1.275), Vector2(1.58, 1.4)], -0.66, 0.66, prime, "p", 0.02)   # 换过的引擎盖
		for s in [-1.0, 1.0]:
			m.prism([Vector2(1.62, 1.39), Vector2(2.4, 1.27), Vector2(2.36, 1.31), Vector2(1.62, 1.43)], s * 0.5 - 0.03, s * 0.5 + 0.03, red.darkened(0.2), "p")
			for k in 4:   # 侧面散热缝
				m.box(_v(0.03, 0.2, 0.02), _v(1.2 + 0.36 + k * 0.07, 1.14, s * 0.975), DARK, "r", Vector3(0, 0, 0.25))
			_lamp(m, _v(2.66, 1.0, s * 0.7), 0.13)
			m.box(_v(0.03, 0.06, 0.16), _v(2.66, 1.2, s * 0.74), AMBER, "e1")
		m.box(_v(0.03, 0.32, 0.96), _v(2.655, 0.98, 0), Color("191715"), "r")
		for k in 5:
			m.box(_v(0.04, 0.03, 0.96), _v(2.67, 0.86 + k * 0.065, 0), STEEL, "m")
		# 增压器 + 两个进气口
		m.box(_v(0.42, 0.14, 0.34), _v(2.0, 1.42, 0), Color("8e887a"), "m", Vector3.ZERO, 0.02)
		for k in 4:
			m.box(_v(0.02, 0.15, 0.36), _v(1.86 + k * 0.09, 1.42, 0), STEEL2, "m")
		m.box(_v(0.34, 0.12, 0.3), _v(2.0, 1.54, 0), Color("b0552e"), "p", Vector3.ZERO, 0.03)
		for z in [-0.08, 0.08]:
			m.cyl(0.062, 0.03, _v(2.18, 1.545, z), DARK, "r", Vector3(0, 0, PI / 2), 9)
		m.cyl(0.1, 0.04, _v(2.24, 1.38, 0), STEEL2, "m", Vector3(0, 0, PI / 2), 10)
		))
	_cab(car, "pic|c", {"x": 0.85, "ln": 1.4, "h": 1.3, "w": 2.0, "base": 0.8, "col": red, "stripe": Color("2f3440"), "slope": 0.36,
		"door_r": prime, "guard": "slit", "nose": false, "num": "66"})
	_tag(car, "cab", MK.make(b, "pic|bar", func(m):   # 钢管防撞架 + 牛头骨
		for z in [-0.8, -0.3, 0.3, 0.8]:
			m.tube([_v(2.6, 0.6, z), _v(2.8, 0.7, z), _v(2.8, 1.24 if absf(z) > 0.5 else 1.34, z)], 0.035, STEEL2, "m", 7)
		m.tube([_v(2.62, 1.12, -0.98), _v(2.8, 1.24, -0.8), _v(2.8, 1.34, -0.3), _v(2.8, 1.34, 0.3), _v(2.8, 1.24, 0.8), _v(2.62, 1.12, 0.98)], 0.04, STEEL2, "m", 7)
		m.tube([_v(2.56, 0.74, -1.0), _v(2.8, 0.74, -0.8), _v(2.8, 0.74, 0.8), _v(2.56, 0.74, 1.0)], 0.04, STEEL2, "m", 7)
		m.box(_v(0.03, 0.2, 1.5), _v(2.74, 0.62, 0), Color("6e6a60"), "p", Vector3(0, 0, -0.25))
		_skull(m, _v(2.83, 1.14, 0), 0.95)
		))
	_gear(car, "cab_roof", b, "pic|gc", func(m):
		m.tube([_v(0.35, 2.2, -0.82), _v(0.35, 2.32, -0.82), _v(0.35, 2.32, 0.82), _v(0.35, 2.2, 0.82)], 0.022, STEEL2, "m", 6)
		for k in 4:
			_lamp(m, _v(1.05, 2.28, -0.55 + k * 0.366), 0.09, "e1")
		_luggage(m, 0.64, 2.18, 1.6, 3, 1.0)
		, 0.0, Vector3.UP, true)
	var H: float = v.H
	var L: float = v.L
	_box(car, "pic|b", v, {"wall": Color("a3936a"), "trim": Color("6a5c40"), "roofc": Color("96865e"), "style": "canvas", "gate": red,
		"patches": [], "words": [["荒野", 0.1, 0.92, 0.36, Color("5c3a2a"), 0.05, 0]]})
	var c: Node3D = car.cargo
	for s in [-1.0, 1.0]:
		car._fade_part(MK.make(c, "pic|sew%d" % int(s), func(m):   # 帆布上缝的补丁
			m.box(_v(0.4, 0.34, 0.012), _v(s * -0.82, 0.96, s * (v.W / 2 + 0.06)), Color("6f7a52"), "r", Vector3(0, 0, 0.1))
			m.box(_v(0.3, 0.26, 0.012), _v(s * 0.98, 0.78, s * (v.W / 2 + 0.06)), Color("8c5a42"), "r", Vector3(0, 0, -0.12))
			, v.fy), Vector3(0, 0, s))
		MK.make(c, "pic|bed%d" % int(s), func(m):   # 斗壁（不变透明）
			m.box(_v(L, 0.46, 0.09), _v(0, 0.2, s * (v.W / 2 + 0.01)), red, "p", Vector3.ZERO, 0.015)
			m.box(_v(L, 0.05, 0.13), _v(0, 0.44, s * (v.W / 2 + 0.01)), Color("38332f"), "p", Vector3.ZERO, 0.012)
			m.box(_v(L - 0.2, 0.1, 0.02), _v(0, 0.1, s * (v.W / 2 + 0.06)), Color("2f3440"), "p")
			_patch(m, s, v.W / 2 + 0.055, s * -0.75, 0.24, 0.6, 0.3, prime, 0.03)
			_patch(m, s, v.W / 2 + 0.055, s * 0.9, 0.2, 0.34, 0.28, Color("9a7048"), -0.05)
			, v.fy)
	_gear(car, "roof_b", c, "pic|gb", func(m): _luggage(m, -L * 0.33, H + 0.1, v.W, 2, 1.0), v.fy, Vector3.UP, true)
	_gear(car, "roof_f", c, "pic|gf", func(m):
		_roll(m, _v(L * 0.33, H + 0.2, -0.7), _v(L * 0.33, H + 0.2, 0.7), 0.12, Color("5f6b46"))
		_antenna(m, _v(L * 0.46, H + 0.08, v.W * 0.42), 1.2, Color("a83a2a")), v.fy, Vector3.UP, true)
	_gear(car, "side_l", c, "pic|gl", func(m): _side_rack(m, -1.0, v.W / 2 + 0.08, 0.1, 0), v.fy, Vector3(0, 0, -1))
	_gear(car, "side_r", c, "pic|gr", func(m):
		_jerry(m, _v(-0.2, 0.46, v.W / 2 + 0.14), Color("8a3c2a"))
		_jerry(m, _v(0.16, 0.46, v.W / 2 + 0.14), Color("c8a03a"))
		m.box(_v(0.8, 0.03, 0.2), _v(0, 0.45, v.W / 2 + 0.14), STEEL2, "m")
		m.box(_v(0.78, 0.035, 0.02), _v(0, 0.66, v.W / 2 + 0.22), Color("8a6f45"), "r")
		, v.fy, Vector3(0, 0, 1))
	_gear(car, "rear", c, "pic|gk", func(m): _spare(m, _v(-L / 2 - 0.2, H * 0.5, 0.2), 0.4, true), v.fy, Vector3(-1, 0, 0))

# 电单车 / 三轮车的车头部分：钢管车架、电池包、前叉弹簧、车把、护腿板
static func _bike_front(car: Node3D, key: String, paint: Color, trike: bool) -> void:
	var b: Node3D = car.body
	MK.make(b, key + "bk", func(m):
		var fr := Color("3b3733")
		for s in [-1.0, 1.0]:   # 车架
			m.tube([_v(1.2, 1.18, s * 0.06), _v(1.08, 0.62, s * 0.15), _v(0.5, 0.5, s * 0.16), _v(0.1, 0.62, s * 0.14), _v(0.1, 0.98, s * 0.13)], 0.028, fr, "p", 6)
			m.tube([_v(1.18, 1.1, s * 0.06), _v(0.72, 0.98, s * 0.13), _v(-0.05, 1.0, s * 0.13)], 0.026, fr, "p", 6)
			# 前叉 + 弹簧
			m.tube([_v(1.2, 1.28, s * 0.1), _v(1.45, 0.38, s * 0.1)], 0.026, Color("a8a090"), "m", 6)
			for k in 5:
				m.cyl(0.046, 0.022, _v(1.24 + k * 0.026, 1.12 - k * 0.09, s * 0.1), Color("b0552e"), "m", Vector3(0, 0, 0.28), 8)
			# 脚踏、护腿板
			m.box(_v(0.34, 0.03, 0.16), _v(0.72, 0.5, s * 0.22), STEEL2, "m")
			m.box(_v(0.03, 0.46, 0.2), _v(1.08, 0.76, s * 0.22), paint, "p", Vector3(0, s * -0.2, 0.22), 0.01)
			m.box(_v(0.035, 0.09, 0.2), _v(1.085, 0.86, s * 0.22), Color("d8cdb0"), "p", Vector3(0, s * -0.2, 0.22))
			# 车把：握把、护手、后视镜
			m.tube([_v(1.2, 1.36, 0), _v(1.18, 1.42, s * 0.12), _v(1.12, 1.44, s * 0.36)], 0.018, DARK, "m", 6)
			m.tube([_v(1.13, 1.44, s * 0.26), _v(1.1, 1.445, s * 0.38)], 0.028, Color("1c1a18"), "r", 7)
			m.tube([_v(1.1, 1.44, s * 0.38), _v(1.24, 1.42, s * 0.36), _v(1.26, 1.42, s * 0.18)], 0.014, STEEL2, "m", 5)
			m.tube([_v(1.16, 1.45, s * 0.22), _v(1.14, 1.64, s * 0.3)], 0.009, DARK, "m", 4)
			m.cyl(0.06, 0.02, _v(1.14, 1.68, s * 0.31), Color("38322d"), "m", Vector3(0, 0, PI / 2), 9)
		# 电池包：两块拼在一起，电线缠着
		m.box(_v(0.4, 0.3, 0.24), _v(0.74, 0.72, 0), paint, "p", Vector3.ZERO, 0.025)
		m.box(_v(0.26, 0.26, 0.26), _v(0.38, 0.72, 0), Color("55604a"), "p", Vector3.ZERO, 0.02)
		m.box(_v(0.42, 0.05, 0.25), _v(0.74, 0.76, 0), Color("8a6f45"), "r")
		for s in [-1.0, 1.0]:
			m.tube([_v(0.86, 0.8, s * 0.13), _v(0.66, 0.9, s * 0.17), _v(0.44, 0.82, s * 0.14)], 0.013, Color("c8582e") if s > 0 else Color("2a2a2a"), "r", 5)
			for k in 3:
				m.box(_v(0.025, 0.025, 0.01), _v(0.64 + k * 0.05, 0.64, s * 0.125), Color("8fe06a") if k < 2 else Color("ffcd50"), "e2")
		# 座垫（用胶带补过）
		m.box(_v(0.62, 0.11, 0.28), _v(0.42, 1.055, 0), Color("4c3a2c"), "r", Vector3.ZERO, 0.04)
		m.box(_v(0.08, 0.114, 0.284), _v(0.3, 1.056, 0), Color("a8a08a"), "r", Vector3.ZERO, 0.035)
		# 大灯 + 挡风板 + 前挡泥板
		_lamp(m, _v(1.38, 1.2, 0), 0.1)
		m.prism([Vector2(1.3, 1.34), Vector2(1.33, 1.34), Vector2(1.2, 1.66), Vector2(1.17, 1.66)], -0.16, 0.16, Color("6a7f86"), "g")
		for k in 5:
			var a := PI * (0.25 + 0.14 * k)
			m.box(_v(0.02, 0.17, 0.17), _v(1.45 + cos(a) * 0.45, 0.38 + sin(a) * 0.45, 0), paint, "p", Vector3(0, 0, a))
		m.box(_v(0.02, 0.14, 0.1), _v(1.2, 1.46, 0), Color("22302a"), "r", Vector3(0, 0, 0.4))   # 码表
		m.box(_v(0.012, 0.1, 0.07), _v(1.187, 1.462, 0), Color("8fe0a0"), "e1", Vector3(0, 0, 0.4))
		if trike:
			m.box(_v(0.6, 0.12, 0.34), _v(-0.02, 0.62, 0), Color("38332f"), "p", Vector3.ZERO, 0.02)
			m.box(_v(0.12, 0.1, 1.7), _v(-1.75, 0.38, 0), Color("38332f"), "p")
			m.tube([_v(0.1, 0.64, 0.12), _v(-1.75, 0.42, 0.4)], 0.03, STEEL2, "m", 6)
			m.tube([_v(0.1, 0.64, -0.12), _v(-1.75, 0.42, -0.4)], 0.03, STEEL2, "m", 6)
		else:
			m.tube([_v(0.16, 0.72, 0), _v(-0.12, 0.7, 0), _v(-0.3, 0.5, 0), _v(-1.6, 0.48, 0)], 0.035, fr, "p", 6)   # 拖杆
			m.cyl(0.03, 0.12, _v(0.1, 0.86, 0), Color("b0552e"), "m", Vector3(0, 0, 0.4), 8)
			m.box(_v(0.08, 0.06, 1.36), _v(-1.0, 0.3, 0), fr, "p")
		)
	_gear(car, "front", b, key + "bf", func(m):   # 前面的铁丝筐
		for s in [-1.0, 1.0]:
			m.box(_v(0.3, 0.02, 0.02), _v(1.66, 0.94, s * 0.18), STEEL, "m")
			m.box(_v(0.34, 0.02, 0.02), _v(1.66, 1.14, s * 0.2), STEEL, "m")
			for k in 4:
				m.box(_v(0.012, 0.2, 0.012), _v(1.52 + k * 0.1, 1.04, s * 0.19), STEEL, "m")
				m.box(_v(0.012, 0.2, 0.012), _v(1.59 + s * 0.22 + 0.07, 1.04, -0.15 + k * 0.1), STEEL, "m")
		for x in [1.49, 1.83]:
			m.box(_v(0.02, 0.02, 0.4), _v(x, 1.14, 0), STEEL, "m")
		m.box(_v(0.32, 0.015, 0.36), _v(1.66, 0.94, 0), STEEL2, "m")
		_roll(m, _v(1.66, 1.05, -0.16), _v(1.66, 1.05, 0.16), 0.1, Color("6f7a52"))
		, 0.0, Vector3(1, 0, 0))
	car.set_meta("seat", Vector3(0.42, 1.11 - 0.24, 0))
	car.set_meta("bike", true)

static func ebike(car: Node3D, v: Dictionary) -> void:
	var paint := Color("4b7684")
	wheel(car, 1.45, 0.0, 0.38, 0.14, "bike")
	wheel(car, 0.2, 0.0, 0.38, 0.17, "bike")
	for z in [-0.78, 0.78]:
		wheel(car, -1.0, z, 0.32, 0.15, "bike")
	_bike_front(car, "ebk|", paint, false)
	MK.make(car.body, "ebk|sol", func(m):   # 折叠太阳能板
		m.tube([_v(-0.02, 0.96, 0.1), _v(-0.02, 1.2, 0.48)], 0.016, STEEL2, "m", 5)
		m.box(_v(0.42, 0.025, 0.52), _v(0.05, 1.26, 0.52), STEEL, "m", Vector3(0.3, 0, 0))
		for i in 2:
			for j in 3:
				m.box(_v(0.18, 0.03, 0.15), _v(-0.045 + i * 0.19, 1.262 - (j - 1) * 0.05, 0.52 + (j - 1) * 0.16), Color("26385a"), "c", Vector3(0.3, 0, 0)))
	_box(car, "ebk|b", v, {"wall": Color("a3a596"), "trim": Color("5d5a50"), "roofc": Color("8f8d80"), "style": "scrap",
		"words": [["小家", 0.1, 0.78, 0.34, Color("2f4a54"), 0.06, 0]], "win": [-0.56, 0.86, 0.3, 0.24]})
	var c: Node3D = car.cargo
	_gear(car, "roof_b", c, "ebk|gb", func(m): _luggage(m, -v.L * 0.33, v.H + 0.1, v.W, 3, 0.9), v.fy, Vector3.UP, true)
	_gear(car, "roof_f", c, "ebk|gf", func(m):
		_roll(m, _v(v.L * 0.33, v.H + 0.2, -0.5), _v(v.L * 0.33, v.H + 0.2, 0.5), 0.11, CANVAS)
		_antenna(m, _v(v.L * 0.44, v.H + 0.08, v.W * 0.4), 1.0, Color("d8702e")), v.fy, Vector3.UP, true)
	_gear(car, "side_l", c, "ebk|gl", func(m):
		_jerry(m, _v(-0.2, 0.06, -(v.W / 2 + 0.14)), Color("4b7684"))
		_shovel(m, _v(0.3, 0.12, -(v.W / 2 + 0.09)), _v(0.42, 0.95, -(v.W / 2 + 0.09))), v.fy, Vector3(0, 0, -1))
	_gear(car, "side_r", c, "ebk|gr", func(m):
		_jerry(m, _v(0.2, 0.06, v.W / 2 + 0.14), Color("b0552e"))
		_jerry(m, _v(-0.16, 0.06, v.W / 2 + 0.14), Color("5f6b46")), v.fy, Vector3(0, 0, 1))
	_gear(car, "rear", c, "ebk|gk", func(m): _spare(m, _v(-v.L / 2 - 0.17, v.H * 0.5, 0.3), 0.27, true), v.fy, Vector3(-1, 0, 0))

static func trike(car: Node3D, v: Dictionary) -> void:
	wheel(car, 1.45, 0.0, 0.38, 0.14, "bike")
	for z in [-0.9, 0.9]:
		wheel(car, -1.75, z, 0.38, 0.22, "off")
	_bike_front(car, "trk|", Color("4b7684"), true)
	MK.make(car.body, "trk|ar", func(m):
		for s in [-1.0, 1.0]:
			_arch(m, -1.75, 0.38, s * 0.94, 0.47, Color("8f949c"), 0.22))
	_box(car, "trk|b", v, {"wall": Color("bcc2c8"), "trim": Color("6c737c"), "roofc": Color("a8aeb6"), "style": "tech", "lining": Color("9aa4ae"),
		"words": [["折叠舱 03", 0.35, v.H * 0.8, 0.14, Color("3c4650"), 0.0, 0]]})
	var c: Node3D = car.cargo
	_gear(car, "roof_b", c, "trk|gb", func(m): _luggage(m, -v.L * 0.33, v.H + 0.1, v.W, 3, 1.0), v.fy, Vector3.UP, true)
	_gear(car, "roof_f", c, "trk|gf", func(m):
		_roll(m, _v(v.L * 0.33, v.H + 0.2, -0.6), _v(v.L * 0.33, v.H + 0.2, 0.6), 0.11, CANVAS)
		_antenna(m, _v(v.L * 0.44, v.H + 0.08, v.W * 0.4), 1.0, Color("7df0f8")), v.fy, Vector3.UP, true)
	_gear(car, "side_l", c, "trk|gl", func(m): _side_rack(m, -1.0, v.W / 2 + 0.07, 0.08, 0, Color("4b7684"), Color("b0552e")), v.fy, Vector3(0, 0, -1))
	_gear(car, "rear", c, "trk|gk", func(m): _spare(m, _v(-v.L / 2 - 0.17, v.H * 0.5, 0.3), 0.3, true), v.fy, Vector3(-1, 0, 0))

# ======================= 挂车 =======================
static func trailer(car: Node3D, n: Node3D, cargo: Node3D, tid: String, t: Dictionary, hitch: float) -> void:
	var L: float = t.L
	var W: float = t.W
	var H: float = t.H
	var fy: float = t.fy
	var key := "trl|" + tid + "|"
	MK.make(n, key + "ch", func(m):   # A 形拖架、车架、安全链
		for s in [-1.0, 1.0]:
			m.tube([_v(L / 2 + hitch, 0.55, 0), _v(L / 2 - 0.1, fy - 0.1, s * W * 0.32)], 0.035, Color("3c352f"), "p", 6)
			m.box(_v(L - 0.1, 0.12, 0.08), _v(0, fy - 0.1, s * W * 0.36), Color("3c352f"), "p")
			if not t.get("hover", false):
				var xs: Array = [0.0] if L < 3.0 else [-0.4, 0.4]
				for x in xs:
					_arch(m, x, 0.38, s * (W / 2 + 0.02), 0.45, Color("3a342f"), 0.2)
		m.cyl(0.05, 0.12, _v(L / 2 + hitch, 0.56, 0), STEEL, "m", Vector3.ZERO, 8)
		m.tube([_v(L / 2 + hitch * 0.5, 0.5, 0), _v(L / 2 + hitch * 0.5, 0.2, 0)], 0.025, STEEL, "m", 6)   # 支腿
		)
	var tail := func() -> void: pass
	match tid:
		"cart":
			MK.make(cargo, key + "b", func(m):
				m.box(_v(L, 0.06, W), Vector3.ZERO, WOOD.darkened(0.2), "r")
				for s in [-1.0, 1.0]:
					for k in 3:
						m.box(_v(L, H / 3 - 0.03, 0.035), _v(0, 0.1 + k * H / 3, s * W / 2), WOOD.lightened(0.05 * ((k + int(s)) % 3)), "r", Vector3(0, 0, 0.015 * (k - 1)))
					for x in [-1.0, 0.0, 1.0]:
						m.box(_v(0.05, H + 0.12, 0.05), _v(x * (L / 2 - 0.04), H / 2, s * (W / 2 + 0.03)), STEEL2, "p")
				for k in 3:
					m.box(_v(0.035, H / 3 - 0.03, W), _v(-L / 2, 0.1 + k * H / 3, 0), WOOD.darkened(0.06 * k), "r")
				_crate(m, _v(-0.42, 0.03, -0.3), _v(0.6, 0.48, 0.55), WOOD, 0.1)
				_crate(m, _v(0.3, 0.03, 0.3), _v(0.5, 0.36, 0.45), Color("5f6b46"), -0.1)
				m.cyl(0.2, 0.55, _v(0.4, 0.3, -0.35), Color("8a3c2a"), "p", Vector3.ZERO, 12)
				for y in [0.18, 0.42]:
					m.cyl(0.21, 0.03, _v(0.4, y, -0.35), Color("5c2a20"), "p", Vector3.ZERO, 12)
				_spare(m, _v(-0.35, 0.36, 0.38), 0.3, false)
				_bag(m, _v(0.0, 0.03, 0.0), _v(0.4, 0.5, 0.4), Color("7a6a4c"))
				for x in [-0.4, 0.35]:
					m.tube([_v(x, H * 0.8, -W / 2 - 0.05), _v(x, 0.62, -0.3), _v(x, 0.62, 0.3), _v(x, H * 0.8, W / 2 + 0.05)], 0.012, Color("b89c66"), "r", 4)
				, fy)
		"teardrop":
			_shell(car, cargo, key + "b", t, {"wall": Color("b9b6a6"), "trim": Color("6a5a48"), "roofc": Color("a5a294"), "stripe": Color("a8643c"), "win": [0.4, 0.92, 0.46, 0.32],
				"patches": [[-0.5, 0.95, 0.4, 0.34, Color("7f8a86"), 0.05, 0]]}, true)
			car._fade_part(MK.make(cargo, key + "dome", func(m):
				m.cyl(H * 0.5, W - 0.1, _v(-L / 2 + 0.12, H * 0.5, 0), Color("b9b6a6"), "p", Vector3(PI / 2, 0, 0), 14)
				for s in [-1.0, 1.0]:
					m.cyl(H * 0.36, 0.03, _v(-L / 2 + 0.12, H * 0.5, s * (W / 2 - 0.04)), Color("8f7458"), "p", Vector3(PI / 2, 0, 0), 14)
				, fy), Vector3.UP, true, true)
			tail = func() -> void:
				car._fade_part(MK.make(cargo, key + "top", func(m): _luggage(m, 0.3, H + 0.1, W, 3), fy), Vector3.UP, true, true)
		"container":
			_shell(car, cargo, key + "b", t, {"wall": Color("8c4030"), "trim": Color("5e2c22"), "roofc": Color("7c382a"), "style": "corr",
				"words": [["避难所", 0.2, 1.36, 0.42, Color("e0d2b4"), 0.0, 0], ["内有恶犬", 0.2, 0.96, 0.18, Color("e0b050"), 0.0, 0]],
				"patches": [[-1.2, 0.5, 0.7, 0.5, Color("87857c"), 0.03, 0], [1.3, 1.5, 0.45, 0.5, Color("53707a"), -0.05, 1]], "chimney": true}, true)
			tail = func() -> void:
				car._fade_part(MK.make(cargo, key + "top", func(m):
					_luggage(m, -L * 0.3, H + 0.1, W, 0)
					_luggage(m, L * 0.25, H + 0.1, W, 2), fy), Vector3.UP, true, true)
		"rv2":
			_shell(car, cargo, key + "b", t, {"wall": Color("cfc6ae"), "trim": Color("7a6a50"), "roofc": Color("b5ab92"), "stripe": Color("4c7a86"), "chimney": true,
				"win": [-1.2, 0.62 * H, 0.6, 0.42], "patches": [[1.6, 0.6, 0.5, 0.6, Color("8a8d84"), 0.04, 0]]}, true)
			for s in [-1.0, 1.0]:
				car._fade_part(MK.make(cargo, key + "w%d" % int(s), func(m):   # 二层窗、花箱
					var zo := W / 2 + 0.05
					for k in 2:
						var x: float = (0.1 + k * 1.1) * s
						m.box(_v(0.74, 0.5, 0.03), _v(x, H * 0.74, s * zo), Color("6a4c34"), "r", Vector3.ZERO, 0.01)
						m.box(_v(0.62, 0.38, 0.035), _v(x, H * 0.74, s * (zo + 0.003)), Color("eeb262"), "e1")
						m.box(_v(0.025, 0.4, 0.04), _v(x, H * 0.74, s * (zo + 0.004)), Color("6a4c34"), "r")
						m.box(_v(0.12, 0.38, 0.04), _v(x - 0.25, H * 0.74, s * (zo + 0.002)), Color("5f7c78"), "r")
						m.box(_v(0.12, 0.38, 0.04), _v(x + 0.25, H * 0.74, s * (zo + 0.002)), Color("5f7c78"), "r")
						m.box(_v(0.66, 0.12, 0.14), _v(x, H * 0.74 - 0.33, s * (zo + 0.06)), WOOD, "r")
						for j in 5:
							m.ball(0.06, _v(x - 0.26 + j * 0.13, H * 0.74 - 0.24, s * (zo + 0.06)), [Color("6f8a48"), Color("c85a48"), Color("6f8a48"), Color("e0b050"), Color("5c7a40")][j], "r", Vector3.ONE, 6)
					, fy), Vector3(0, 0, s), false, true)
			tail = func() -> void:
				car._fade_part(MK.make(cargo, key + "top", func(m):
					_luggage(m, -L * 0.3, H + 0.1, W, 1)
					for s in [-1.0, 1.0]:   # 屋顶露台的栏杆 + 躺椅 + 小彩灯
						m.tube([_v(0.1, H + 0.5, s * (W / 2 - 0.05)), _v(L / 2 - 0.1, H + 0.5, s * (W / 2 - 0.05))], 0.018, STEEL2, "m", 5)
						for k in 5:
							m.box(_v(0.025, 0.44, 0.025), _v(0.1 + k * (L / 2 - 0.2) / 4.0, H + 0.29, s * (W / 2 - 0.05)), STEEL2, "m")
							m.ball(0.035, _v(0.25 + k * 0.4, H + 0.45, s * (W / 2 - 0.05)), LAMP, "e2", Vector3.ONE, 5)
					m.box(_v(0.5, 0.05, 0.5), _v(0.9, H + 0.3, 0.1), Color("b0552e"), "r")
					m.box(_v(0.5, 0.05, 0.5), _v(0.52, H + 0.48, 0.1), Color("d8cdb0"), "r", Vector3(0, 0, -1.0))
					for z in [-0.12, 0.32]:
						m.box(_v(0.6, 0.03, 0.03), _v(0.85, H + 0.2, z), WOOD, "r", Vector3(0, 0, 0.35))
						m.box(_v(0.6, 0.03, 0.03), _v(0.85, H + 0.2, z), WOOD, "r", Vector3(0, 0, -0.35))
					, fy), Vector3.UP, true, true)
		"apc":
			var ol := Color("565f3e")
			_shell(car, cargo, key + "b", t, {"wall": ol, "trim": Color("3c4430"), "roofc": ol.darkened(0.15), "style": "panel",
				"words": [["★ 12", 1.0, 1.15, 0.34, Color("cfc7a4"), 0.0, 0]], "patches": [[-0.95, 1.1, 0.8, 0.6, Color("6c6c58"), 0.02, 0]]}, true)
			for s in [-1.0, 1.0]:
				car._fade_part(MK.make(cargo, key + "w%d" % int(s), func(m):   # 斜挂的装甲裙板、射击孔、沙袋
					var zo := W / 2 + 0.06
					for k in 4:
						m.box(_v(L / 4 - 0.05, 0.6, 0.04), _v(-L / 2 + (k + 0.5) * L / 4, 0.26, s * (zo + 0.04)), ol.darkened(0.12 + 0.05 * (k % 2)), "p", Vector3(s * -0.14, 0, 0), 0.012)
						m.box(_v(0.24, 0.08, 0.03), _v(-L / 2 + (k + 0.5) * L / 4, 0.78, s * zo), Color("1c1b18"), "r")
						m.box(_v(0.3, 0.03, 0.06), _v(-L / 2 + (k + 0.5) * L / 4, 0.84, s * (zo + 0.01)), STEEL2, "m")
					, fy), Vector3(0, 0, s), false, true)
			tail = func() -> void:
				car._fade_part(MK.make(cargo, key + "top", func(m):
					for s in [-1.0, 1.0]:
						_sandbags(m, _v(0, H + 0.1, s * (W / 2 - 0.12)), L - 0.4, 2, Color("9c8a62"))
					, fy), Vector3.UP, true, true)
		"xpod":
			var pu := Color("4f4270")
			_shell(car, cargo, key + "b", t, {"wall": pu, "trim": Color("2f2848"), "roofc": pu.darkened(0.1), "style": "tech", "lining": Color("9aa4ae")}, true)
			for s in [-1.0, 1.0]:
				car._fade_part(MK.make(cargo, key + "w%d" % int(s), func(m):   # 弯曲的骨架 + 发光符文
					var zo := W / 2 + 0.05
					for k in 5:
						var x := -L / 2 + 0.3 + k * (L - 0.6) / 4.0
						m.tube([_v(x - 0.16, 0.02, s * (zo - 0.02)), _v(x + 0.04, H * 0.35, s * (zo + 0.07)), _v(x + 0.04, H * 0.7, s * (zo + 0.07)), _v(x - 0.12, H, s * (zo - 0.02))], 0.045, Color("2f2848"), "c", 7)
						m.box(_v(0.03, H * 0.34, 0.02), _v(x + 0.04, H * 0.52, s * (zo + 0.115)), Color("d08ae8"), "e2")
					, fy, 0.0), Vector3(0, 0, s), false, true)
			MK.make(n, key + "hov", func(m):
				for x in [-L / 3, L / 3]:
					m.cyl(0.46, 0.12, _v(x, 0.6, 0), Color("2f2848"), "c", Vector3.ZERO, 16, 0.6)
					m.cyl(0.4, 0.03, _v(x, 0.53, 0), Color("d08ae8"), "e2", Vector3.ZERO, 16)
					m.cyl(0.05, 0.3, _v(x, 0.34, 0), Color("a868c8"), "e1", Vector3.ZERO, 12, 0.3)
				, 0.0, 0.0)
	tail.call()
