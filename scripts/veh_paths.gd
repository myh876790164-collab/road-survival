# 三条升级路线的车身外观（外星生物 / 超级科技 / 火车头）、火车车厢、悬浮盘和履带。零件画法见 meshkit.gd、veh_art.gd
# car._path_fade 登记的东西换外观时会自动清掉；car.bio_legs / bio_pulse / tech_spin / shield_bubble / smoke 由 car.gd 负责动起来
extends RefCounted

const LP = preload("res://scripts/lp.gd")
const MK = preload("res://scripts/meshkit.gd")
const Art = preload("res://scripts/veh_art.gd")

const CHIT := [Color("4e4152"), Color("5e4c5c"), Color("40363f")]
const BONE := Color("dccfae")
const FLESH := Color("8a4a5c")
const GLOW := Color("9be05a")

static func _v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)

# a 到 b 的一根锥形棒
static func _cone(m, a: Vector3, b: Vector3, ra: float, rb: float, c: Color, mk := "c", segs := 8) -> void:
	var d := b - a
	var y := d.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	var old: Transform3D = m.xf
	m.xf = old * Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0)
	m.cyl(ra, d.length(), Vector3.ZERO, c, mk, Vector3.ZERO, segs, rb)
	m.xf = old

# 一圈细环（绕 axis 轴）
static func _ring(m, p: Vector3, rx: float, ry: float, u: Vector3, v: Vector3, th: float, c: Color, mk: String, n := 24) -> void:
	for k in n:
		var a := k * TAU / n
		var b := (k + 1) * TAU / n
		m.tube([p + u * cos(a) * rx + v * sin(a) * ry, p + u * cos(b) * rx + v * sin(b) * ry], th, c, mk, 5)

# ======================= 外星生物 =======================
static func bio(car: Node3D, pv: Node3D, vlv: int) -> void:
	var V: Dictionary = car.V
	var top: float = V.fy + V.H
	var L: float = V.L
	var W: float = V.W
	var x0: float = V.cx - L / 2.0
	var stage := 1 if vlv < 4 else (2 if vlv < 7 else (3 if vlv < 10 else 4))
	var key := "bio|%s|%d|" % [car.veh_id, stage]
	var n := maxi(4, int(L / 0.5))
	# ① 车顶一节节甲壳 + 弯曲的背刺
	car._path_fade(MK.make(pv, key + "top", func(m):
		for i in n:
			var x := x0 + 0.2 + i * (L - 0.4) / (n - 1.0)
			m.ball(1.0, _v(x, top + 0.02, 0), CHIT[i % 3], "c", _v(0.4, 0.15, W * 0.54), 14)
			for s in [-1.0, 1.0]:
				if stage >= 3 or i % 2 == 0:
					var h := 0.3 if stage < 3 else 0.5
					_cone(m, _v(x, top + 0.08, s * W * 0.34), _v(x - h * 0.35, top + h, s * W * 0.46), 0.07, 0.035, BONE)
					_cone(m, _v(x - h * 0.35, top + h, s * W * 0.46), _v(x - h * 0.8, top + h * 1.35, s * W * 0.46), 0.035, 0.0, BONE.lightened(0.1))
		, 0.0, 0.0), Vector3.UP, true)
	# 车身两侧：鳞甲、血管、往下爬的触须
	for s in [-1.0, 1.0]:
		var zo: float = W / 2 + 0.05
		car._path_fade(MK.make(pv, key + "s%d" % int(s), func(m):
			var rows := 2 if stage < 3 else 4
			var deep: float = V.H * (0.42 if stage < 3 else 0.98)
			m.box(_v(L + 0.04, deep, 0.05), _v(V.cx, top - deep / 2, s * (zo + 0.015)), FLESH.darkened(0.45), "c", Vector3.ZERO, 0.02)   # 底下一层肉膜
			var pw := L / n
			for k in n:   # 肉膜不整齐的下边
				m.ball(1.0, _v(x0 + (k + 0.5) * pw, top - deep, s * (zo + 0.012)), FLESH.darkened(0.45), "c", _v(pw * 0.5, 0.1 + 0.08 * ((k * 3) % 4), 0.03), 8)
			m.tube([_v(x0, top + 0.02, s * (zo + 0.03)), _v(x0 + L, top + 0.02, s * (zo + 0.03))], 0.075, CHIT[2], "c", 8)
			for jj in rows:   # 一排压一排的鳞甲（从下往上铺）
				var j := rows - 1 - jj
				for i in n + (j % 2):
					var x := x0 + (i + (0.0 if j % 2 == 1 else 0.5)) * pw
					if stage < 3 and j == 1 and (i * 5) % 3 == 1:
						continue   # 还没长全
					var h: float = V.H * 0.3
					var y: float = top - 0.02 - j * V.H * 0.21 - h * 0.45
					var w := pw * (0.54 if x > x0 + 0.05 and x < x0 + L - 0.05 else 0.3)
					var old: Transform3D = m.xf
					m.xf = Transform3D(Basis.from_euler(_v(-s * 0.16, 0, 0)), _v(x, y, s * (zo + 0.065)))
					var c: Color = CHIT[(i * 2 + j) % 3]
					m.prism([Vector2(-w, h * 0.5), Vector2(w, h * 0.5), Vector2(w, -h * 0.12), Vector2(0, -h * 0.6), Vector2(-w, -h * 0.12)], -0.022, 0.022, c, "c", 0.012)
					m.prism([Vector2(-w * 0.16, h * 0.45), Vector2(w * 0.16, h * 0.45), Vector2(0, -h * 0.56)], minf(0.0, s * 0.045), maxf(0.0, s * 0.045), c.lightened(0.14), "c", 0.01)   # 中脊
					m.xf = old
			for i in (n if stage < 3 else 0):   # 触须
				var x := x0 + 0.35 + i * (L - 0.6) / (n - 1.0)
				var a := _v(x, top - deep + 0.05, s * (zo + 0.02))
				var k := sin(i * 2.3)
				var b := a + _v(k * 0.12, -V.H * 0.2, s * 0.02)
				var e := b + _v(-k * 0.16, -V.H * (0.16 + 0.08 * (i % 2)), 0)
				m.tube([a, b, e], 0.03, FLESH, "c", 6)
				_cone(m, e, e + _v(k * 0.1, -0.16, s * 0.01), 0.03, 0.0, FLESH.darkened(0.15))
			, V.fy, 0.0), Vector3(0, 0, s))
		for i in range(1, n, 2):   # 一鼓一鼓的发光肉囊
			var x := x0 + 0.25 + i * (L - 0.5) / (n - 1.0)
			var pu := LP.ball(pv, 0.085 if stage < 3 else 0.13, _v(x, V.fy + V.H * 0.36, s * (zo + (0.05 if stage < 3 else 0.13))), GLOW, Vector3.ONE, 1.3, 8)
			car._path_fade([pu], Vector3(0, 0, s))
			car.bio_pulse.append(pu)
	# ② 节肢步足代替轮子
	if stage >= 2:
		for w in car.wheels:
			w.visible = false
		var xs := [V.rear + 0.55, (V.rear + V.front) / 2.0, V.front - 0.6]
		if stage >= 4:
			xs = [V.rear + 0.45, V.rear + (V.front - V.rear) * 0.33, V.rear + (V.front - V.rear) * 0.66, V.front - 0.5]
		var k := 0
		for x in xs:
			for s in [-1, 1]:
				var hip := Node3D.new()
				hip.position = Vector3(x, V.fy + 0.1, s * (V.hw - 0.05))
				pv.add_child(hip)
				MK.make(hip, "bioleg|%s|%d" % [car.veh_id, s], func(m):
					var knee := _v(0.06, 0.62, s * 0.62)
					var ank := _v(0.14, -V.fy * 0.35, s * 0.98)
					var foot := _v(0.3, -V.fy - 0.08, s * 1.06)
					m.ball(0.19, Vector3.ZERO, FLESH, "c", _v(1, 0.9, 1), 10)
					_cone(m, Vector3.ZERO, knee, 0.13, 0.085, CHIT[0])
					m.ball(1.0, knee * 0.5 + _v(0, 0.06, 0), CHIT[1], "c", _v(0.14, 0.12, 0.2), 9)
					m.ball(0.12, knee, CHIT[2], "c", Vector3.ONE, 9)
					_cone(m, knee, knee + _v(-0.06, 0.28, s * 0.06), 0.06, 0.0, BONE)
					_cone(m, knee, ank, 0.1, 0.065, CHIT[1])
					for q in 3:
						var p := knee.lerp(ank, 0.25 + q * 0.25)
						_cone(m, p, p + _v(-0.02, 0.05, s * 0.16), 0.03, 0.0, BONE)
					m.ball(0.075, ank, CHIT[2], "c", Vector3.ONE, 8)
					_cone(m, ank, foot, 0.065, 0.012, BONE.darkened(0.12))
					, 0.0, 0.0)
				car.bio_legs.append({"node": hip, "ph": k * 1.7 + (PI if s > 0 else 0.0)})
				k += 1
	# ③ 驾驶室长出头甲、大颚、须子
	if stage >= 3:
		var cab0: float = V.cx + L / 2.0
		if not car.has_meta("bike"):
			car._path_fade(MK.make(pv, key + "head", func(m):
				var ct: float = car.slot_pos.get("cab_roof", Vector3(0, top, 0)).y
				for q in 3:
					m.ball(1.0, _v(lerpf(cab0 + 0.25, V.front - 0.25 if car.veh_id != "pickup" else 1.3, q / 2.0), ct - 0.05 - q * 0.015, 0), CHIT[q], "c", _v(0.42, 0.13, W * 0.53), 14)
				for s in [-1.0, 1.0]:
					_cone(m, _v(cab0 + 0.7, ct, s * W * 0.42), _v(cab0 + 0.35, ct + 0.42, s * W * 0.56), 0.1, 0.05, BONE)
					_cone(m, _v(cab0 + 0.35, ct + 0.42, s * W * 0.56), _v(cab0 + 0.45, ct + 0.72, s * W * 0.5), 0.05, 0.0, BONE.lightened(0.1))
				, 0.0, 0.0), Vector3.UP, true)
		MK.make(pv, key + "jaw", func(m):
			for s in [-1.0, 1.0]:
				var a := _v(V.front - 0.05, 0.7, s * 0.6)
				var b := _v(V.front + 0.45, 0.62, s * 0.72)
				var c := _v(V.front + 0.85, 0.52, s * 0.38)
				var d := _v(V.front + 1.0, 0.48, s * 0.06)
				m.ball(0.19, a, FLESH, "c", Vector3.ONE, 10)
				_cone(m, a, b, 0.15, 0.12, CHIT[0])
				m.ball(0.125, b, CHIT[2], "c", Vector3.ONE, 9)
				_cone(m, b, c, 0.11, 0.07, BONE.darkened(0.1))
				_cone(m, c, d, 0.07, 0.0, BONE)
				for q in 3:
					var p := b.lerp(c, 0.2 + q * 0.3)
					_cone(m, p, p + _v(0.06, 0, -s * 0.16), 0.03, 0.0, BONE)
				m.tube([_v(V.front, 1.2, s * 0.3), _v(V.front + 0.4, 1.5, s * 0.5), _v(V.front + 0.9, 1.45, s * 0.75)], 0.018, FLESH, "c", 5)
			for q in 7:   # 牙
				_cone(m, _v(V.front + 0.02, 0.62, -0.42 + q * 0.14), _v(V.front + 0.1, 0.42, -0.42 + q * 0.14), 0.04, 0.0, BONE)
			, 0.0, 0.0)
		for s in [-1, 1]:
			var sac := LP.ball(pv, 0.2, Vector3(V.cx - L * 0.45, top + 0.14, s * W * 0.22), GLOW, Vector3(1, 0.8, 1), 1.0, 10)
			car._path_fade([sac], Vector3.UP, true)
			car.bio_pulse.append(sac)
	# ④ 巨型异巢母体：高高的背脊、一排眼睛、毒刺尾巴
	if stage >= 4:
		car._path_fade(MK.make(pv, key + "ridge", func(m):
			for i in n:
				var t := i / (n - 1.0)
				var x := x0 + 0.1 + t * (L - 0.2)
				var h := 0.5 + 0.55 * sin(t * PI)
				for s in [-1.0, 1.0]:
					m.prism([Vector2(x - 0.34, top + 0.04), Vector2(x + 0.3, top + 0.04), Vector2(x - 0.1, top + 0.34), Vector2(x - 0.42, top + 0.42)], s * W * 0.4 - 0.12, s * W * 0.4 + 0.12, CHIT[i % 3], "c", 0.05)
				_cone(m, _v(x, top + 0.1, -W * 0.44), _v(x - 0.3, top + h, -W * 0.5), 0.12, 0.0, BONE)
				_cone(m, _v(x, top + 0.1, W * 0.44), _v(x - 0.3, top + h, W * 0.5), 0.12, 0.0, BONE)
			, 0.0, 0.0), Vector3.UP, true)
		MK.make(pv, key + "eyes", func(m):
			for q in 8:
				var p := _v(V.front + 0.04, V.fy + 0.42 + (q % 2) * 0.16, (q - 3.5) * 0.17)
				m.ball(0.085, p, CHIT[2], "c", Vector3.ONE, 8)
				m.ball(0.06, p + _v(0.045, 0, 0), Color("ffc436"), "e2", Vector3.ONE, 8)
			var prev := _v(V.rear + 0.1, V.fy + V.H * 0.5, 0)
			for q in 7:   # 蝎子一样卷起来的尾巴
				var a := q * 0.36
				var p := _v(V.rear - 0.15 - sin(a) * 0.95, V.fy + V.H * 0.5 + q * 0.24, 0)
				_cone(m, prev, p, 0.2 - q * 0.02, 0.18 - q * 0.02, FLESH.darkened(0.2))
				m.ball(0.23 - q * 0.02, p, CHIT[q % 3], "c", _v(1, 0.8, 1.1), 10)
				_cone(m, p, p + _v(-0.22, 0.06, 0), 0.06, 0.0, BONE)
				prev = p
			_cone(m, prev, prev + _v(0.35, 0.2, 0), 0.13, 0.08, FLESH)
			_cone(m, prev + _v(0.35, 0.2, 0), prev + _v(0.75, 0.0, 0), 0.08, 0.0, Color("d8703c"))
			, 0.0, 0.0)

# ======================= 超级科技 =======================
const SILV := Color("c9ced6")
const SILV2 := Color("979ea9")
const NAVY := Color("2c3442")
const CY := Color("6fe6f2")

static func bubble_mat() -> ShaderMaterial:   # 护盾：正中间几乎看不见，边缘亮，有一圈圈能量纹
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
uniform float power = 1.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	float w = smoothstep(0.92, 1.0, sin(lp.y * 26.0 - TIME * 2.2));
	ALBEDO = vec3(0.45, 0.94, 1.0);
	ALPHA = (f * 0.34 + w * (0.04 + f * 0.2) + 0.01) * power * smoothstep(-0.75, 0.15, lp.y);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

static func tech(car: Node3D, pv: Node3D, vlv: int) -> void:
	var V: Dictionary = car.V
	var top: float = V.fy + V.H
	var L: float = V.L
	var W: float = V.W
	var stage := 1 if vlv < 4 else (2 if vlv < 7 else (3 if vlv < 10 else 4))
	var len_all: float = V.front - V.rear
	var mid: float = (V.front + V.rear) / 2.0
	var bike: bool = car.has_meta("bike")
	var key := "tech|%s|%d|" % [car.veh_id, stage]
	car.shield_bubble = LP.ball(pv, 1.0, Vector3(mid, V.fy + V.H * 0.5, 0), CY, Vector3(len_all * 0.62, V.H * 0.85 + 0.4, W * 0.85), 0.0, 32)
	car.shield_bubble.mesh.rings = 16
	car.shield_bubble.material_override = bubble_mat()
	car.shield_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# ① 灯带、底部能量导轨、车顶天线阵
	for s in [-1.0, 1.0]:
		car._path_fade(MK.make(pv, key + "ln%d" % int(s), func(m):
			var zz: float = s * (maxf(V.hw, W / 2) + 0.05)
			var xa: float = V.cx - L / 2
			var xb: float = V.cx + L / 2
			m.box(_v(L, 0.12, 0.05), _v(V.cx, V.fy + 0.06, zz), NAVY, "c", Vector3.ZERO, 0.015)
			m.box(_v(L - 0.1, 0.028, 0.02), _v(V.cx, V.fy + 0.07, zz + s * 0.026), CY, "e1")
			for x in [xa + 0.3, xb - 0.3]:
				m.box(_v(0.34, 0.2, 0.07), _v(x, V.fy + 0.07, zz), SILV2, "c", Vector3.ZERO, 0.02)
				m.box(_v(0.12, 0.05, 0.02), _v(x, V.fy + 0.1, zz + s * 0.036), CY, "e2")
			, 0.0, 0.0), Vector3(0, 0, s))
	MK.make(pv, key + "under", func(m):
		for s in [-1.0, 1.0]:
			m.box(_v(len_all - 1.0, 0.08, 0.16), _v(mid, 0.34, s * (W * 0.32)), NAVY, "c", Vector3.ZERO, 0.02)
			m.box(_v(len_all - 1.2, 0.02, 0.07), _v(mid, 0.295, s * (W * 0.32)), CY, "e2")
		, 0.0, 0.0)
	car._path_fade(MK.make(pv, key + "ant", func(m):
		var p := _v(V.cx - L * 0.44, top + 0.08, W * 0.36)
		m.cyl(0.09, 0.08, p + _v(0, 0.04, 0), NAVY, "c", Vector3.ZERO, 12)
		m.cyl(0.018, 0.62, p + _v(0, 0.36, 0), SILV2, "c", Vector3.ZERO, 8)
		for q in 3:
			m.cyl(0.07 - q * 0.015, 0.018, p + _v(0, 0.3 + q * 0.12, 0), SILV, "c", Vector3.ZERO, 12)
		m.ball(0.045, p + _v(0, 0.7, 0), CY, "e2", Vector3.ONE, 8)
		, 0.0, 0.0), Vector3.UP, true)
	# ② 银白外壳 + 推进器
	if stage >= 2:
		car._path_fade(MK.make(pv, key + "roof", func(m):
			m.box(_v(L + 0.1, 0.05, W + 0.16), _v(V.cx, top + 0.075, 0), SILV, "c", Vector3.ZERO, 0.02)
			var n := maxi(2, int(L / 0.8))
			for i in n:
				m.box(_v(L / n - 0.06, 0.02, W * 0.86), _v(V.cx - L / 2 + (i + 0.5) * L / n, top + 0.1, 0), SILV.darkened(0.04 + 0.05 * (i % 2)), "c", Vector3.ZERO, 0.006)
			for s in [-1.0, 1.0]:
				m.box(_v(L * 0.92, 0.022, 0.03), _v(V.cx, top + 0.11, s * W * 0.47), CY, "e1")
			, 0.0, 0.0), Vector3.UP, true)
		for s in [-1.0, 1.0]:
			car._path_fade(MK.make(pv, key + "sh%d" % int(s), func(m):
				var zo: float = W / 2 + 0.105
				var yc: float = V.fy + V.H * 0.56
				m.box(_v(L + 0.06, V.H * 0.9, 0.05), _v(V.cx, V.fy + V.H * 0.53, s * zo), SILV, "c", Vector3.ZERO, 0.02)
				var n := maxi(2, int(L / 1.1))
				for i in n:   # 切角的外壳板
					var a: float = V.cx - L / 2 + i * L / n + 0.04
					var b: float = V.cx - L / 2 + (i + 1) * L / n - 0.04
					var h0: float = V.fy + V.H * 0.2
					var h1: float = V.fy + V.H * 0.9
					m.prism([Vector2(a + 0.12, h0), Vector2(b, h0), Vector2(b, h1 - 0.16), Vector2(b - 0.16, h1), Vector2(a, h1), Vector2(a, h0 + 0.12)], minf(s * (zo + 0.02), s * (zo + 0.05)), maxf(s * (zo + 0.02), s * (zo + 0.05)), SILV.lerp(SILV2, 0.12 + 0.2 * (i % 2)), "c", 0.008)
					m.box(_v(0.2, 0.035, 0.02), _v(a + 0.2, h1 - 0.08, s * (zo + 0.052)), NAVY, "c")
				m.box(_v(L * 0.96, 0.03, 0.02), _v(V.cx, V.fy + V.H * 0.14, s * (zo + 0.03)), CY, "e1")
				m.prism([Vector2(V.cx - 0.5, yc - 0.1), Vector2(V.cx + 0.1, yc - 0.1), Vector2(V.cx + 0.4, yc + 0.1), Vector2(V.cx - 0.2, yc + 0.1)], s * (zo + 0.055) - 0.004, s * (zo + 0.055) + 0.004, Color("d87a34"), "c")   # 橙色识别条
				, 0.0, 0.0), Vector3(0, 0, s))
		MK.make(pv, key + "jet", func(m):
			var q := Vector3(0, 0, PI / 2)
			for s in [-1.0, 1.0]:
				var p := _v(V.rear - 0.12, V.fy + 0.36, s * W * 0.31)
				m.cyl(0.17, 0.4, p, SILV2, "c", q, 16, 0.22)
				m.cyl(0.235, 0.06, p + _v(-0.1, 0, 0), NAVY, "c", q, 16)
				m.cyl(0.2, 0.18, p + _v(-0.28, 0, 0), NAVY, "c", q, 16, 0.16)
				m.cyl(0.14, 0.02, p + _v(-0.375, 0, 0), CY, "e2", q, 16)
				for k in 6:
					var a := k * TAU / 6.0
					m.box(_v(0.3, 0.03, 0.05), p + _v(0, cos(a) * 0.21, sin(a) * 0.21), SILV, "c", Vector3(a, 0, 0))
			, 0.0, 0.0)
		if not bike:
			for s in [-1.0, 1.0]:
				car._path_fade(MK.make(pv, key + "door%d" % int(s), func(m):   # 驾驶室的银色车门板、前脸护板
					var xa: float = V.cx + L / 2 + 0.06
					var xe: float = (V.front - 0.1) if car.veh_id != "pickup" else 1.5
					var yb: float = V.fy + 0.02
					var yt: float = car.slot_pos.cab_roof.y - 0.82
					var zz: float = V.hw + 0.035
					m.prism([Vector2(xa, yb), Vector2(xe, yb), Vector2(xe + 0.02, yt - 0.12), Vector2(xe - 0.12, yt), Vector2(xa, yt)], minf(s * zz, s * (zz + 0.035)), maxf(s * zz, s * (zz + 0.035)), SILV, "c", 0.01)
					m.box(_v(xe - xa - 0.2, 0.026, 0.02), _v((xa + xe) / 2, yb + 0.12, s * (zz + 0.036)), CY, "e1")
					m.box(_v(0.2, 0.04, 0.02), _v(xa + 0.2, yt - 0.08, s * (zz + 0.036)), NAVY, "c")
					, 0.0, 0.0), Vector3(0, 0, s))
			MK.make(pv, key + "chin", func(m):
				var w: float = V.hw * 2.0
				m.prism([Vector2(V.front - 0.02, 0.56), Vector2(V.front + 0.1, 0.62), Vector2(V.front + 0.06, 0.94), Vector2(V.front - 0.02, 0.94)], -w / 2, w / 2, SILV2, "c", 0.02)
				m.box(_v(0.02, 0.04, w * 0.8), _v(V.front + 0.09, 0.78, 0), CY, "e2")
				, 0.0, 0.0)
	# ③ 后掠翼、驾驶舱罩、转动的感应环
	if stage >= 3:
		for s in [-1.0, 1.0]:
			car._path_fade(MK.make(pv, key + "wing%d" % int(s), func(m):
				var y: float = V.fy + V.H * 0.42
				var xr: float = V.cx + L * 0.12
				var z0: float = s * (W / 2 + 0.1)
				var z1: float = s * (W / 2 + (1.15 if stage < 4 else 1.45))
				var top4 := [_v(xr, y + 0.06, z0), _v(xr - 0.75, y + 0.03, z1), _v(xr - 1.15, y + 0.03, z1), _v(xr - 1.3, y + 0.06, z0)]
				var bot4 := [_v(xr, y - 0.06, z0), _v(xr - 0.75, y - 0.01, z1), _v(xr - 1.15, y - 0.01, z1), _v(xr - 1.3, y - 0.06, z0)]
				var ctr := _v(xr - 0.8, y, (z0 + z1) / 2)
				m.face(top4, ctr, SILV, "c")
				m.face(bot4, ctr, SILV2, "c")
				for k in 4:
					m.face([top4[k], top4[(k + 1) % 4], bot4[(k + 1) % 4], bot4[k]], ctr, SILV2, "c")
				m.tube([_v(xr, y, z0), _v(xr - 0.75, y + 0.01, z1)], 0.022, CY, "e1", 6)
				m.box(_v(0.62, 0.3, 0.035), _v(xr - 0.98, y + 0.13, z1), SILV, "c", Vector3(0, 0, -0.25), 0.012)   # 翼尖小翼
				m.box(_v(0.3, 0.03, 0.04), _v(xr - 1.0, y + 0.18, z1 + s * 0.004), Color("d87a34"), "c", Vector3(0, 0, -0.25))
				m.cyl(0.07, 0.5, _v(xr - 0.7, y - 0.12, (z0 + z1) / 2), NAVY, "c", Vector3(0, 0, PI / 2), 10)
				m.cyl(0.05, 0.02, _v(xr - 0.96, y - 0.12, (z0 + z1) / 2), CY, "e2", Vector3(0, 0, PI / 2), 10)
				, 0.0, 0.0), Vector3(0, 0, s))
		var halo := Node3D.new()
		halo.position = Vector3(V.cx - L * 0.1, top + 0.42, 0)
		pv.add_child(halo)
		car._path_fade(MK.make(halo, key + "halo", func(m):
			_ring(m, Vector3.ZERO, minf(W * 0.46, 0.95), minf(W * 0.46, 0.95), Vector3.RIGHT, Vector3(0, 0, 1), 0.016, CY, "e2", 32)
			for k in 4:
				var a := k * PI / 2
				m.box(_v(0.16, 0.07, 0.09), _v(cos(a), 0, sin(a)) * minf(W * 0.46, 0.95), SILV, "c", Vector3(0, -a, 0), 0.015)
			, 0.0, 0.0), Vector3.UP, true)
		car.tech_spin.append(halo)
		if not bike:
			var cab0: float = V.cx + L / 2.0
			var sl: Vector3 = car.slot_pos.get("cab_roof", Vector3(cab0 + 0.5, top, 0))
			car._path_fade(MK.make(pv, key + "cab", func(m):   # 驾驶室：银色肩甲 + 发光眉灯
				var xe: float = V.front if car.veh_id != "pickup" else 1.45
				m.box(_v(xe - cab0 - 0.3, 0.05, W * 0.98), _v((cab0 + xe) / 2 - 0.12, sl.y - 0.03, 0), SILV, "c", Vector3.ZERO, 0.02)
				m.box(_v(0.06, 0.05, W * 0.8), _v(xe - 0.22, sl.y + 0.0, 0), CY, "e2")
				for s in [-1.0, 1.0]:
					m.prism([Vector2(cab0 + 0.02, sl.y - 0.02), Vector2(xe - 0.2, sl.y - 0.02), Vector2(xe - 0.42, sl.y + 0.1), Vector2(cab0 + 0.02, sl.y + 0.18)], minf(s * (W / 2 - 0.04), s * (W / 2 + 0.05)), maxf(s * (W / 2 - 0.04), s * (W / 2 + 0.05)), SILV2, "c", 0.015)
				, 0.0, 0.0), Vector3.UP, true)
	# ④ 星舰：尖锐的舰首、两侧引擎舱、背鳍
	if stage >= 4:
		car._path_fade(MK.make(pv, key + "nose", func(m):
			var xb: float = (V.front if car.veh_id != "pickup" else V.front - 0.1) - (0.05 if not bike else 0.3)
			var tip: float = V.front + 1.5
			var y0 := 0.5
			var y1: float = V.fy + V.H * (0.42 if not bike else 0.5)
			var hw: float = W * 0.5
			var A := [_v(xb, y0, -hw), _v(xb, y0, hw), _v(xb, y1, hw), _v(xb, y1, -hw)]
			var ym := lerpf(y0, y1, 0.42)
			var B := [_v(tip, ym - 0.06, -0.2), _v(tip, ym - 0.06, 0.2), _v(tip, ym + 0.05, 0.2), _v(tip, ym + 0.05, -0.2)]
			var ctr := _v((xb + tip) / 2, ym, 0)
			for k in 4:
				m.face([A[k], A[(k + 1) % 4], B[(k + 1) % 4], B[k]], ctr, SILV if k % 2 == 0 else SILV2, "c")
			m.face(B, ctr, NAVY, "c")
			m.face(A, ctr, NAVY, "c")
			m.box(_v(0.03, 0.05, 0.36), _v(tip + 0.01, ym, 0), CY, "e2")
			for s in [-1.0, 1.0]:
				m.tube([_v(xb + 0.1, y1 + 0.0, s * hw * 0.86), _v(tip - 0.1, ym + 0.07, s * 0.17)], 0.018, CY, "e1", 6)
				m.box(_v(0.5, 0.08, 0.05), _v(xb + 0.45, ym, s * (hw - 0.1)), Color("d87a34"), "c", Vector3(0, s * 0.42, 0))
			, 0.0, 0.0), Vector3(1, 0, 0))
		for s in [-1.0, 1.0]:
			car._path_fade(MK.make(pv, key + "nac%d" % int(s), func(m):
				var q := Vector3(0, 0, PI / 2)
				var ln := len_all * 0.5
				var p := _v(mid - 0.5, V.fy + V.H * 0.2, s * (W / 2 + 0.5))
				m.cyl(0.26, ln, p, SILV, "c", q, 16)
				m.cyl(0.26, 0.5, p + _v(ln / 2 + 0.25, 0, 0), SILV2, "c", q, 16, 0.0 + 0.26)
				m.ball(0.26, p + _v(ln / 2 + 0.5, 0, 0), NAVY, "c", _v(1.3, 1, 1), 16)
				for k in 3:
					m.cyl(0.275, 0.05, p + _v(-ln * 0.3 + k * ln * 0.3, 0, 0), NAVY, "c", q, 16)
					m.cyl(0.28, 0.016, p + _v(-ln * 0.3 + k * ln * 0.3, 0, 0), CY, "e1", q, 16)
				m.cyl(0.28, 0.2, p + _v(-ln / 2 - 0.08, 0, 0), NAVY, "c", q, 16, 0.22)
				m.cyl(0.19, 0.02, p + _v(-ln / 2 - 0.19, 0, 0), Color("8ff4ff"), "e3", q, 16)
				m.cyl(0.0, 0.8, p + _v(-ln / 2 - 0.6, 0, 0), Color("4aa8f0"), "e2", Vector3(0, 0, -PI / 2), 12, 0.15)
				m.box(_v(0.7, 0.07, 0.4), p + _v(0.1, 0.1, -s * 0.28), SILV2, "c", Vector3(s * 0.4, 0, 0), 0.015)
				, 0.0, 0.0), Vector3(0, 0, s))
		car._path_fade(MK.make(pv, key + "fin", func(m):
			for s in [-1.0, 1.0]:
				var z: float = s * W * 0.46
				var xr: float = V.cx - L / 2
				m.prism([Vector2(xr + 0.9, top + 0.08), Vector2(xr - 0.05, top + 0.08), Vector2(xr - 0.45, top + 0.85), Vector2(xr - 0.15, top + 0.85)], z - 0.03, z + 0.03, SILV, "c", 0.01)
				m.tube([_v(xr + 0.9, top + 0.09, z), _v(xr - 0.15, top + 0.86, z)], 0.018, CY, "e1", 6)
			, 0.0, 0.0), Vector3.UP, true)
		var halo2 := Node3D.new()
		halo2.position = Vector3(V.rear - 0.9, V.fy + V.H * 0.5, 0)
		pv.add_child(halo2)
		MK.make(halo2, key + "halo2", func(m):
			_ring(m, Vector3.ZERO, V.H * 0.55, V.H * 0.55, Vector3.UP, Vector3(0, 0, 1), 0.02, Color("d6a8f4"), "e2", 32), 0.0, 0.0)
		car.tech_spin.append(halo2)

# 车底悬浮盘（悬浮底盘 / 科技路线）
static func hover_pad(p: Node3D, x: float, z: float) -> void:
	var n := Node3D.new()
	n.position = Vector3(x, 0.3, z)
	p.add_child(n)
	MK.make(n, "hoverpad", func(m):
		m.cyl(0.3, 0.14, _v(0, 0.06, 0), NAVY, "c", Vector3.ZERO, 16, 0.22)
		m.cyl(0.32, 0.04, _v(0, 0, 0), SILV2, "c", Vector3.ZERO, 16)
		m.cyl(0.23, 0.02, _v(0, -0.025, 0), Color("b48ae0"), "e2", Vector3.ZERO, 16)
		_ring(m, _v(0, -0.12, 0), 0.22, 0.22, Vector3.RIGHT, Vector3(0, 0, 1), 0.012, Color("b48ae0"), "e1", 16)
		_ring(m, _v(0, -0.2, 0), 0.15, 0.15, Vector3.RIGHT, Vector3(0, 0, 1), 0.009, Color("b48ae0"), "e1", 14)
		, 0.0, 0.0)

# 履带：链板、负重轮、主动轮
static func tracks(p: Node3D, V: Dictionary, key: String) -> void:
	for s in [-1.0, 1.0]:
		MK.make(p, "tracks|%s|%d" % [key, int(s)], func(m):
			var z: float = s * (V.hw - 0.1)
			var xa: float = V.rear + 0.55
			var xb: float = V.front - 0.6
			var r := 0.34
			var cy := 0.4
			var per := (xb - xa) * 2 + TAU * r
			var n := int(per / 0.15)
			for k in n:   # 沿着跑道形走一圈
				var d := k * per / n
				var pos: Vector2
				var a := 0.0
				if d < xb - xa:
					pos = Vector2(xa + d, cy + r)
				elif d < xb - xa + PI * r:
					a = -(d - (xb - xa)) / r
					pos = Vector2(xb + sin(-a) * r, cy + cos(a) * r)
				elif d < (xb - xa) * 2 + PI * r:
					a = PI
					pos = Vector2(xb - (d - (xb - xa) - PI * r), cy - r)
				else:
					a = PI - (d - (xb - xa) * 2 - PI * r) / r
					pos = Vector2(xa - sin(a) * r, cy + cos(a) * r)
				m.box(_v(0.12, 0.05, 0.38), _v(pos.x, pos.y, z), Color("3a342e"), "m", Vector3(0, 0, a), 0.01)
				m.box(_v(0.035, 0.05, 0.36), _v(pos.x, pos.y, z) + _v(-sin(a), cos(a), 0) * 0.04, Color("57493a"), "m", Vector3(0, 0, a))
			var q := Vector3(PI / 2, 0, 0)
			for x in [xa, xb]:
				m.cyl(0.26, 0.3, _v(x, cy, z), Color("5d574c"), "p", q, 14)
				m.cyl(0.12, 0.36, _v(x, cy, z), Art.STEEL, "m", q, 10)
			var c := int((xb - xa) / 0.55)
			for k in range(1, c):
				var x := xa + k * (xb - xa) / c
				m.cyl(0.2, 0.28, _v(x, cy - 0.1, z), Color("6a5f4c"), "p", q, 14)
				m.cyl(0.08, 0.34, _v(x, cy - 0.1, z), Art.STEEL, "m", q, 8)
			m.box(_v(xb - xa + 0.3, 0.24, 0.1), _v((xa + xb) / 2, cy + 0.05, z - s * 0.06), Color("4a443b"), "p", Vector3.ZERO, 0.02)
			, 0.0, 0.8)

# ======================= 火车头 =======================
const IRON := Color("2c2b2d")
const RED := Color("94382a")
const BRASS := Color("b98f3e")
const GREEN := Color("30513a")

# 沿车身方向拉长的横截面（z, y 一圈点）
static func _along_x(m, pts: Array, xa: float, xb: float, c: Color, mk: String, bev := 0.0) -> void:
	var old: Transform3D = m.xf
	m.xf = old * Transform3D(Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0)), Vector3.ZERO)
	m.prism(pts, -xb, -xa, c, mk, bev)
	m.xf = old

static func _arch_roof(m, xa: float, xb: float, W: float, y: float, c: Color) -> void:   # 低低的弧顶（上面还要放挂点，不能太高）
	_along_x(m, [Vector2(-W / 2 - 0.13, y - 0.03), Vector2(W / 2 + 0.13, y - 0.03), Vector2(W / 2 + 0.1, y + 0.04), Vector2(W * 0.3, y + 0.1), Vector2(-W * 0.3, y + 0.1), Vector2(-W / 2 - 0.1, y + 0.04)], xa, xb, c, "p", 0.02)
	var n := int((xb - xa) / 0.6)
	for k in n + 1:
		m.box(_v(0.05, 0.02, W * 0.62), _v(xa + 0.06 + k * (xb - xa - 0.12) / n, y + 0.105, 0), c.lightened(0.08), "p")

# 一面客车墙：墨绿、金线、铆钉、亮灯的窗
static func _coach_side(m, s: float, zo: float, xa: float, xb: float, fy: float, H: float, words: String, armor: bool) -> void:
	var L := xb - xa
	var xc := (xa + xb) / 2
	m.box(_v(L + 0.04, H - 0.02, 0.03), _v(xc, fy + H / 2, s * zo), GREEN, "p", Vector3.ZERO, 0.01)
	var z := zo + 0.015
	m.box(_v(L, H * 0.36, 0.012), _v(xc, fy + H * 0.2, s * z), GREEN.darkened(0.14), "p")
	for y in [0.4, 0.88, 0.03]:
		m.box(_v(L + 0.04, 0.035, 0.02), _v(xc, fy + H * y, s * z), BRASS, "m")
	var n := maxi(2, int(L / 0.95))
	for k in n:
		var x := xa + (k + 0.5) * L / n
		m.box(_v(0.62, H * 0.34 + 0.1, 0.025), _v(x, fy + H * 0.64, s * z), Color("6e4a2c"), "r", Vector3.ZERO, 0.01)
		m.box(_v(0.5, H * 0.34 - 0.02, 0.03), _v(x, fy + H * 0.64, s * z), Color("e0a458"), "e1")
		m.box(_v(0.5, 0.1, 0.034), _v(x, fy + H * 0.64 + H * 0.12, s * z), Color("7c342c"), "r")
		for e in [-1.0, 1.0]:
			m.box(_v(0.1, H * 0.34 - 0.02, 0.034), _v(x + e * 0.2, fy + H * 0.64, s * z), Color("7c342c"), "r")
		m.box(_v(0.025, H * 0.34, 0.04), _v(x, fy + H * 0.64, s * z), Color("6e4a2c"), "r")
	for k in int(L / 0.16):
		m.box(_v(0.022, 0.022, 0.014), _v(xa + 0.08 + k * 0.16, fy + H * 0.94, s * (z + 0.004)), BRASS, "m")
	if armor:
		var q := int(L / 0.7)
		for k in q:
			m.box(_v(L / q - 0.05, H * 0.38, 0.035), _v(xa + (k + 0.5) * L / q, fy + H * 0.2, s * (z + 0.015)), Color("6b6a66").darkened(0.06 * (k % 2)), "p", Vector3.ZERO, 0.01)
			for ey in [-1.0, 1.0]:
				for ex in [-1.0, 1.0]:
					m.box(_v(0.035, 0.035, 0.02), _v(xa + (k + 0.5) * L / q + ex * (L / q / 2 - 0.08), fy + H * 0.2 + ey * H * 0.14, s * (z + 0.036)), Color("b4ab98"), "m")
	elif words != "":
		m.text(words, Art.font, H * 0.13, _v(xc, fy + H * 0.2, s * (z + 0.014)), BRASS.lightened(0.15), s)

static func train(car: Node3D, pv: Node3D, vlv: int) -> void:
	var V: Dictionary = car.V
	var stage := 1 if vlv < 4 else (2 if vlv < 7 else (3 if vlv < 10 else 4))
	var bike: bool = car.has_meta("bike")
	var arm := vlv >= 9
	var cab0: float = V.cx + V.L / 2.0
	var nose: float = V.front + 0.85
	var key := "loco|%s|%d%s|" % [car.veh_id, stage, "a" if arm else ""]
	var br := 0.66 if not bike else 0.36
	var by: float = V.fy + (0.62 if not bike else 0.55)
	var seat: Vector3 = car.get_meta("seat")
	var xc: float = seat.x + 0.5 if not bike else 1.15   # 驾驶舱前面，锅炉从这里开始
	var blen := nose - xc
	var q := Vector3(0, 0, PI / 2)
	# 锅炉
	car._path_fade(MK.make(pv, key + "boil", func(m):
		m.cyl(br, blen, _v((xc + nose) / 2, by, 0), IRON, "p", q, 20)
		for k in 4:
			var x := xc + 0.1 + k * (blen - 0.2) / 3.0
			m.cyl(br + 0.018, 0.06, _v(x, by, 0), BRASS if k % 3 != 0 or not arm else Art.STEEL, "m", q, 20)
			for j in 10:
				var a := j * TAU / 10.0
				m.box(_v(0.03, 0.03, 0.03), _v(x + 0.07, by + cos(a) * br, sin(a) * br), Art.STEEL, "m", Vector3(a, 0, 0))
		if arm:
			for s in [-1.0, 1.0]:
				for k in 2:
					m.box(_v(blen / 2 - 0.08, br * 0.9, 0.05), _v(xc + (k + 0.5) * blen / 2, by + 0.05, s * (br + 0.02)), Color("6b6a66"), "p", Vector3.ZERO, 0.014)
		, 0.0, 0.5), Vector3.UP, true)
	# 车头脸：烟箱门、大灯、编号牌
	MK.make(pv, key + "face", func(m):
		m.cyl(br + 0.03, 0.08, _v(nose, by, 0), Color("3a393a"), "p", q, 20)
		m.cyl(br * 0.78, 0.06, _v(nose + 0.05, by, 0), IRON, "p", q, 20, br * 0.7)
		for k in 12:
			var a := k * TAU / 12.0
			m.cyl(0.025, 0.05, _v(nose + 0.05, by + cos(a) * br * 0.9, sin(a) * br * 0.9), Color("b4ab98"), "m", q, 6)
		for e in [-1.0, 1.0]:
			m.box(_v(0.04, 0.04, br * 1.1), _v(nose + 0.09, by + e * br * 0.3, -br * 0.1), Art.STEEL, "m")
		m.cyl(0.06, 0.08, _v(nose + 0.1, by, 0), BRASS, "m", q, 10)
		var ly := by + br + (0.06 if not bike else 0.02)
		m.box(_v(0.2, 0.06, 0.2), _v(nose - 0.02, ly - 0.06, 0), IRON, "m")
		m.cyl(0.155, 0.2, _v(nose + 0.02, ly + 0.1, 0), BRASS, "m", q, 14)
		m.cyl(0.125, 0.02, _v(nose + 0.125, ly + 0.1, 0), Color("ffe9b8"), "e3", q, 14)
		if stage >= 4:
			m.ball(0.2, _v(nose + 0.14, by - 0.02, 0), Color("d9cdb0"), "r", _v(0.7, 1, 0.95), 12)   # 骷髅徽章
			m.box(_v(0.12, 0.12, 0.2), _v(nose + 0.16, by - 0.2, 0), Color("cbbf9f"), "r", Vector3.ZERO, 0.02)
			for s in [-1.0, 1.0]:
				m.ball(0.05, _v(nose + 0.26, by - 0.0, s * 0.075), Color("ff4a2a"), "e2", Vector3.ONE, 8)
				m.ball(0.07, _v(nose + 0.06, by + br * 0.72, s * br * 0.72), Color("ff4a2a"), "e2", Vector3.ONE, 8)
		else:
			m.box(_v(0.03, 0.14, 0.34), _v(nose + 0.12, by - br * 0.52, 0), RED, "p")
		# 保险杠梁 + 排障器
		var bw: float = V.hw * 2.0
		m.box(_v(0.14, 0.2, bw), _v(nose - 0.02, 0.62, 0), RED, "p", Vector3.ZERO, 0.02)
		for s in [-1.0, 1.0]:
			m.cyl(0.07, 0.16, _v(nose + 0.1, 0.62, s * bw * 0.36), Art.STEEL, "m", q, 10)
			m.cyl(0.12, 0.03, _v(nose + 0.18, 0.62, s * bw * 0.36), Art.STEEL2, "m", q, 12)
		var nb := 9 if not bike else 5
		for k in nb:
			var t := (k - (nb - 1) / 2.0) / ((nb - 1) / 2.0)
			var foot := _v(nose + 0.75 - absf(t) * 0.5, 0.12, t * bw * 0.46)
			m.tube([_v(nose + 0.04, 0.55, t * bw * 0.4), foot], 0.03, RED if stage < 4 else Art.STEEL, "p", 6)
			if stage >= 4:
				_cone(m, foot, foot + _v(0.35, 0.06, t * 0.1), 0.05, 0.0, Color("c0b8a4"), "m", 6)
		for s in [-1.0, 1.0]:
			m.tube([_v(nose + 0.76, 0.12, 0), _v(nose + 0.24, 0.12, s * bw * 0.47)], 0.04, RED if stage < 4 else Art.STEEL, "p", 6)
		)
	# 烟囱、汽包、汽笛、管子
	var sx := nose - 0.28
	var sh := (0.6 if stage < 3 else 0.8) * (1.0 if not bike else 0.7)
	MK.make(pv, key + "stack", func(m):
		var y := by + br - 0.04
		m.cyl(0.17, 0.1, _v(sx, y + 0.04, 0), IRON, "p", Vector3.ZERO, 14, 0.13)
		m.cyl(0.12, sh, _v(sx, y + sh / 2, 0), IRON, "p", Vector3.ZERO, 14, 0.15)
		m.cyl(0.15, 0.14, _v(sx, y + sh, 0), IRON, "p", Vector3.ZERO, 14, 0.24)
		m.cyl(0.25, 0.04, _v(sx, y + sh + 0.08, 0), BRASS, "m", Vector3.ZERO, 14)
		m.cyl(0.18, 0.01, _v(sx, y + sh + 0.102, 0), Color("ff8a3a"), "e1", Vector3.ZERO, 14)
		if blen > 1.0 and not bike:
			m.cyl(0.2, 0.14, _v(xc + blen * 0.42, y + 0.05, 0), BRASS, "m", Vector3.ZERO, 14)
			m.ball(0.2, _v(xc + blen * 0.42, y + 0.12, 0), BRASS, "m", _v(1, 0.75, 1), 14)
		if stage >= 2:
			for k in 2:
				m.cyl(0.025, 0.2 + k * 0.07, _v(xc + 0.16, y + 0.12, 0.12 + k * 0.09), BRASS, "m", Vector3.ZERO, 8)
				m.cyl(0.04, 0.1, _v(xc + 0.16, y + 0.24 + k * 0.07, 0.12 + k * 0.09), BRASS, "m", Vector3.ZERO, 8)
		for s in [-1.0, 1.0]:   # 扶手、蒸汽管、走台、汽缸、连杆
			m.tube([_v(xc + 0.05, by + br * 0.6, s * (br * 0.86 + 0.04)), _v(nose - 0.06, by + br * 0.6, s * (br * 0.86 + 0.04))], 0.016, BRASS, "m", 6)
			m.tube([_v(sx, by + br * 0.7, s * br * 0.6), _v(sx, by, s * (br + 0.06)), _v(sx, 0.75, s * (br + 0.12))], 0.06 if not bike else 0.035, BRASS if stage >= 2 else IRON, "m", 8)
			if not bike:
				m.box(_v(blen, 0.05, V.hw - br + 0.14), _v((xc + nose) / 2, V.fy + 0.08, s * (V.hw + br) / 2), Art.STEEL2, "p", Vector3.ZERO, 0.01)
				m.box(_v(blen, 0.06, 0.03), _v((xc + nose) / 2, V.fy + 0.08, s * (V.hw + 0.07)), RED, "p")
				m.cyl(0.17, 0.55, _v(nose - 0.36, 0.5, s * (V.hw - 0.04)), IRON, "p", q, 14)
				for e in [-1.0, 1.0]:
					m.cyl(0.185, 0.04, _v(nose - 0.36 + e * 0.27, 0.5, s * (V.hw - 0.04)), BRASS, "m", q, 14)
				m.tube([_v(nose - 0.6, 0.5, s * (V.hw + 0.02)), _v(V.front - 0.9, 0.46, s * (V.hw + 0.14))], 0.032, Color("a39d90"), "m", 7)
		)
	car.smoke = _smoke(pv, Vector3(sx, by + br + sh + 0.15, 0), stage)
	# 驾驶舱：木窗框 + 弧顶（原来的汽车驾驶室收起来了）
	if not bike:
		var rt: float = car.slot_pos.cab_roof.y - 0.1
		var hw: float = V.hw - 0.02
		for s in [-1.0, 1.0]:
			car._path_fade(MK.make(pv, key + "cs%d" % int(s), func(m):
				var z: float = s * hw
				var ln := xc - cab0
				var mx := (cab0 + xc) / 2
				var b0: float = V.fy - 0.12
				var wb := b0 + (rt - b0) * 0.5
				m.box(_v(ln, wb - b0, 0.06), _v(mx, (b0 + wb) / 2, z), GREEN, "p", Vector3.ZERO, 0.01)
				for x in [cab0 + 0.06, xc - 0.06]:
					m.box(_v(0.12, rt - wb, 0.06), _v(x, (rt + wb) / 2, z), GREEN, "p", Vector3.ZERO, 0.01)
				m.box(_v(ln, 0.12, 0.06), _v(mx, rt - 0.05, z), GREEN, "p")
				m.box(_v(ln, 0.05, 0.12), _v(mx, wb, z + s * 0.02), Color("6e4a2c"), "r", Vector3.ZERO, 0.012)
				m.box(_v(ln - 0.14, 0.03, 0.02), _v(mx, wb - 0.14, z + s * 0.035), BRASS, "m")
				m.box(_v(ln - 0.14, 0.03, 0.02), _v(mx, b0 + 0.12, z + s * 0.035), BRASS, "m")
				m.text("01", Art.font, (wb - b0) * 0.42, _v(mx, (b0 + wb) / 2 - 0.02, z + s * 0.036), BRASS.lightened(0.15), s)
				), Vector3(0, 0, s))
		car._path_fade(MK.make(pv, key + "cf", func(m):   # 前窗墙
			for s in [-1.0, 1.0]:
				m.box(_v(0.05, rt - V.fy, 0.1), _v(xc, (rt + V.fy) / 2, s * (hw - 0.04)), GREEN, "p")
				m.box(_v(0.02, 0.3, hw - 0.5), _v(xc, rt - 0.28, s * (hw * 0.5 + 0.12)), Color("3f5560"), "g")
			m.box(_v(0.05, 0.12, hw * 2), _v(xc, rt - 0.06, 0), GREEN, "p")
			), Vector3(1, 0, 0))
		car._path_fade(MK.make(pv, key + "cr", func(m): _arch_roof(m, cab0 - 0.05, xc + 0.16, hw * 2, rt, Color("3a393a"))), Vector3.UP, true)
	# 车厢刷成客车
	for s in [-1.0, 1.0]:
		car._path_fade(MK.make(pv, key + "co%d" % int(s), func(m):
			_coach_side(m, s, V.W / 2 + 0.115, V.cx - V.L / 2, V.cx + V.L / 2, V.fy, V.H, "末 日 列 车", arm)), Vector3(0, 0, s))
	car._path_fade(MK.make(pv, key + "cor", func(m): _arch_roof(m, V.cx - V.L / 2 - 0.06, V.cx + V.L / 2 + 0.06, V.W + 0.1, V.fy + V.H - 0.0, Color("3a393a"))), Vector3.UP, true)

static func _smoke(pv: Node3D, pos: Vector3, stage: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = 26
	p.lifetime = 1.8
	p.direction = Vector3(-0.4, 1, 0)
	p.spread = 18.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 2.5
	p.scale_amount_min = 0.8
	p.scale_amount_max = 2.0
	var cv := Curve.new()
	cv.max_value = 2.0
	cv.add_point(Vector2(0, 0.4))
	cv.add_point(Vector2(1, 2.0))
	p.scale_amount_curve = cv
	p.local_coords = false
	p.gravity = Vector3(0, 0.6, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.15
	sm.height = 0.3
	sm.radial_segments = 8
	sm.rings = 4
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mt
	p.mesh = sm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := Gradient.new()
	var c := Color(0.62, 0.6, 0.58) if stage < 4 else Color(0.2, 0.18, 0.18)
	g.set_color(0, Color(c, 0.5))
	g.set_color(1, Color(c, 0.0))
	p.color_ramp = g
	pv.add_child(p)
	return p

# ======================= 火车车厢 =======================
# n 在车厢中心、地板高度；外壳用 veh_art 的厢体，按类型换样子
static func carriage(car: Node3D, n: Node3D, type: String, L: float) -> void:
	var V: Dictionary = car.V
	var H: float = V.H
	var W: float = V.W
	var fy: float = V.fy
	var key := "wag|%s|%s|" % [car.veh_id, type]
	var v := {"L": L, "H": H, "W": W, "fy": fy}
	var coach := type in ["pass"]
	match type:
		"pass":
			Art._shell(car, n, key, v, {"wall": GREEN, "trim": GREEN.darkened(0.25), "roofc": Color("3a393a"), "style": "plain"}, false)
		"cargo":
			Art._shell(car, n, key, v, {"wall": Color("6e4730"), "trim": Color("3e332a"), "roofc": Color("3f3832"), "style": "plank",
				"words": [["货", -1.15, H * 0.68, H * 0.2, Color("d9cf9c"), 0.0, 0]]}, false)
		"armor":
			Art._shell(car, n, key, v, {"wall": Color("595c5e"), "trim": Color("3c3e40"), "roofc": Color("45474a"), "style": "rib", "lining": Color("6f7478"),
				"words": [], "patches": [[-0.9, H * 0.3, 0.9, H * 0.4, Color("6d675c"), 0.0, 0], [0.9, H * 0.3, 0.9, H * 0.4, Color("5d6468"), 0.0, 0]]}, false)
		"gun":
			Art._shell(car, n, key, v, {"wall": Color("4a4f38"), "trim": Color("32362a"), "roofc": Color("3c4030"), "style": "rib", "lining": Color("7a7a5c")}, false)
		_:
			Art._shell(car, n, key, v, {"wall": Color("8a6d42"), "trim": Color("4e3f2a"), "roofc": Color("6b6a62"), "style": "corr",
				"board": [0.0, H * 0.66, 1.3, H * 0.28, Color("c2b894")], "words": [["车间", 0.0, H * 0.66, H * 0.2, Color("5c3420"), 0.0, 0]]}, false)
	var zo := W / 2 + 0.035
	for s in [-1.0, 1.0]:
		car._fade_part(MK.make(n, key + "x%d" % int(s), func(m):
			match type:
				"pass":
					_coach_side(m, s, zo + 0.05, -L / 2, L / 2, 0.0, H, "", false)
				"cargo":   # 推拉门 + 滑轨 + 斜撑
					m.box(_v(1.05, H * 0.84, 0.04), _v(0.1, H * 0.46, s * (zo + 0.05)), Color("7d5236"), "r", Vector3.ZERO, 0.012)
					m.box(_v(1.2, 0.05, 0.03), _v(0.1, H * 0.46, s * (zo + 0.08)), Color("3e332a"), "p", Vector3(0, 0, 0.85))
					m.box(_v(2.1, 0.05, 0.06), _v(-0.3, H * 0.9, s * (zo + 0.07)), Art.STEEL2, "m")
					m.box(_v(0.05, 0.3, 0.05), _v(0.5, H * 0.45, s * (zo + 0.09)), Color("b8b09c"), "m")
				"armor":   # 射击缝
					for k in 3:
						m.box(_v(0.56, 0.09, 0.02), _v(-L / 3 + k * L / 3, H * 0.78, s * (zo + 0.05)), Color("141312"), "r")
						m.box(_v(0.66, 0.04, 0.09), _v(-L / 3 + k * L / 3, H * 0.85, s * (zo + 0.07)), Color("6d6f70"), "p", Vector3(s * 0.3, 0, 0))
				"gun":   # 沙袋、弹药箱、警示条
					m.box(_v(L - 0.3, 0.04, 0.26), _v(0, H * 0.1, s * (zo + 0.15)), Art.STEEL2, "p")
					Art._sandbags(m, _v(0, H * 0.1 + 0.02, s * (zo + 0.16)), L - 0.4, 2, Color("9c8a62"))
					Art._hazard(m, _v(0, H * 0.9, s * (zo + 0.055)), L - 0.2, 0.12, false, 16)
				_:
					m.box(_v(0.7, 0.4, 0.03), _v(-1.05, H * 0.3, s * (zo + 0.05)), Color("141312"), "r")   # 散热百叶
					for k in 5:
						m.box(_v(0.7, 0.05, 0.04), _v(-1.05, H * 0.3 - 0.16 + k * 0.08, s * (zo + 0.065)), Art.STEEL, "m", Vector3(s * 0.5, 0, 0))
					m.tube([_v(0.9, H * 0.1, s * (zo + 0.08)), _v(0.9, H * 0.45, s * (zo + 0.08)), _v(1.3, H * 0.45, s * (zo + 0.08)), _v(1.3, H * 0.98, s * (zo + 0.08))], 0.045, Color("8a5a36"), "p", 8)
			, fy), Vector3(0, 0, s))
	car._fade_part(MK.make(n, key + "top", func(m):
		match type:
			"pass":
				_arch_roof(m, -L / 2 - 0.08, L / 2 + 0.08, W + 0.1, H, Color("3a393a"))
				for k in 3:
					m.cyl(0.1, 0.1, _v(-1.0 + k, H + 0.15, 0), Art.STEEL2, "m", Vector3.ZERO, 10)
					m.cyl(0.16, 0.05, _v(-1.0 + k, H + 0.21, 0), Art.STEEL, "m", Vector3.ZERO, 10, 0.04)
			"cargo":
				m.box(_v(L - 0.3, 0.03, 0.4), _v(0, H + 0.12, 0), Art.WOOD, "r")
				Art._luggage(m, -0.9, H + 0.1, W, 2)
				Art._luggage(m, 0.8, H + 0.1, W, 1)
			"armor":
				for x in [-0.9, 0.9]:
					m.cyl(0.36, 0.22, _v(x, H + 0.19, 0), Color("595c5e"), "p", Vector3.ZERO, 14, 0.28)
					m.cyl(0.2, 0.06, _v(x, H + 0.33, 0), Color("6d6f70"), "p", Vector3.ZERO, 14)
					for a in 4:
						m.box(_v(0.16, 0.05, 0.02), _v(x + cos(a * PI / 2) * 0.325, H + 0.2, sin(a * PI / 2) * 0.325), Color("141312"), "r", Vector3(0, PI / 2 - a * PI / 2, 0))
			"gun":
				for x in [0.8, -0.8]:
					m.cyl(0.52, 0.04, _v(x, H + 0.1, 0), Art.STEEL2, "p", Vector3.ZERO, 18)
					for a in 12:
						m.cyl(0.02, 0.03, _v(x + cos(a * TAU / 12) * 0.47, H + 0.13, sin(a * TAU / 12) * 0.47), Color("b4ab98"), "m", Vector3.ZERO, 6)
			_:   # 锯齿厂房顶：斜面是亮着灯的天窗
				for k in 3:
					var x := -L / 2 + 0.1 + k * 1.0
					m.prism([Vector2(x, H + 0.08), Vector2(x + 0.95, H + 0.08), Vector2(x + 0.95, H + 0.46)], -W / 2, W / 2, Color("77756a"), "p", 0.01)
					m.box(_v(0.02, 0.24, W * 0.86), _v(x + 0.96, H + 0.26, 0), Color("e0a458"), "e1")
					for z in 4:
						m.box(_v(0.03, 0.28, 0.03), _v(x + 0.965, H + 0.26, -W * 0.36 + z * W * 0.24), Art.STEEL2, "m")
				m.cyl(0.1, 0.9, _v(L / 2 - 0.12, H + 0.5, W / 2 - 0.3), Color("4a443e"), "p", Vector3.ZERO, 12)
				m.cyl(0.13, 0.05, _v(L / 2 - 0.12, H + 0.9, W / 2 - 0.3), Color("8a4f2c"), "p", Vector3.ZERO, 12)
		, fy), Vector3.UP, true)
	MK.make(n, "wagch|%s" % car.veh_id, func(m):   # 转向架、车钩、风挡、踏板
		var qz := Vector3(PI / 2, 0, 0)
		for bx in [-L / 2 + 0.6, L / 2 - 0.6]:
			for s in [-1.0, 1.0]:
				var z: float = s * (W / 2 - 0.08)
				m.box(_v(1.05, 0.13, 0.08), _v(bx, -fy + 0.32, z + s * 0.08), Color("38332f"), "p", Vector3.ZERO, 0.02)
				for dx in [-0.3, 0.3]:
					m.cyl(0.25, 0.07, _v(bx + dx, -fy + 0.26, z), Color("6e655a"), "m", qz, 16)
					m.cyl(0.19, 0.09, _v(bx + dx, -fy + 0.26, z), RED.darkened(0.15), "p", qz, 14)
					m.cyl(0.06, 0.2, _v(bx + dx, -fy + 0.26, z + s * 0.04), Art.STEEL, "m", qz, 8)
				for k in 4:
					m.cyl(0.055, 0.02, _v(bx, -fy + 0.38 + k * 0.035, z + s * 0.08), Art.STEEL, "m", Vector3.ZERO, 8)
			m.cyl(0.05, W - 0.2, _v(bx, -fy + 0.26, 0), Art.STEEL2, "m", qz, 8)
			m.box(_v(0.5, 0.16, W * 0.6), _v(bx, -fy + 0.42, 0), Color("2d2926"), "p")
		for s in [-1.0, 1.0]:
			m.box(_v(L, 0.13, 0.07), _v(0, -0.09, s * (W / 2 - 0.05)), Color("38332f"), "p")
		m.box(_v(0.62, 0.1, 0.16), _v(L / 2 + 0.28, -0.12, 0), Art.STEEL2, "p", Vector3.ZERO, 0.02)
		m.box(_v(0.16, 0.2, 0.24), _v(L / 2 + 0.28, -0.12, 0), Color("8a4f2c"), "p", Vector3.ZERO, 0.03)
		for k in 4:   # 两节之间的折棚
			m.box(_v(0.07, H * 0.8, 0.9 - 0.06 * (k % 2)), _v(L / 2 + 0.1 + k * 0.12, H * 0.42, 0), Color("28241f").lightened(0.04 * (k % 2)), "r", Vector3.ZERO, 0.02)
		, fy)
