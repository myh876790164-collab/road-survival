# 怪物的细致模型（怪物本体逻辑在 monster.gd）。车头方向 = +X
# m.low 是模型的根；腿放进 m.legs、胳膊放进 m.arms、翅膀放进 m.wings、蠕虫的节放进 m.segs，动画由 monster.gd 统一播
extends RefCounted

const LP = preload("res://scripts/lp.gd")
const BONE := Color("e8dcc0")
const DARK := Color("241c1a")

# 两节的腿：大腿 + 反向弯的小腿 + 脚。tilt = 往外撇多少（虫子腿用）
static func leg(m: Node3D, p: Vector3, up: float, dn: float, th: float, c: Color, bend := -0.5, tilt := 0.0, foot := true) -> Node3D:
	var j := Node3D.new()
	j.position = p
	j.rotation.x = tilt
	m.low.add_child(j)
	LP.cyl(j, th * 0.62, up, Vector3(0, -up / 2.0, 0), c, Vector3.ZERO, 6, th)
	var k := Node3D.new()
	k.position = Vector3(0, -up, 0)
	k.rotation = Vector3(-tilt * 0.85, 0, bend)
	j.add_child(k)
	LP.ball(k, th * 0.75, Vector3.ZERO, c.darkened(0.08), Vector3.ONE, 0.0, 6)
	LP.cyl(k, th * 0.38, dn, Vector3(0, -dn / 2.0, 0), c.darkened(0.12), Vector3.ZERO, 6, th * 0.62)
	if foot:
		LP.box(k, Vector3(th * 2.2, th * 0.6, th * 1.4), Vector3(th * 0.5, -dn, 0), c.darkened(0.25), Vector3(0, 0, -bend))
	m.legs.append(j)
	return k

static func eyes(n: Node3D, x: float, y: float, z: float, r: float, c: Color) -> void:
	for s in [-1, 1]:
		LP.ball(n, r, Vector3(x, y, s * z), c, Vector3(0.7, 1, 1), 4.0, 6)

static func spike(n: Node3D, p: Vector3, r: float, h: float, c, rot := Vector3.ZERO, emit := 0.0, seg := 5) -> void:
	LP.cyl(n, r, h, p, c, rot, seg, 0.0, emit)

static func tooth_row(n: Node3D, x: float, y: float, w: float, cnt: int, up: bool, h := 0.07) -> void:
	for i in cnt:
		spike(n, Vector3(x, y, -w / 2.0 + w * i / float(cnt - 1)), 0.02, h, BONE, Vector3(0, 0, 0.0 if up else PI), 0.0, 4)

static func build(m: Node3D, kind: String, c: Color, glow: Color) -> bool:
	var n: Node3D = m.low
	match kind:
		"dog":
			LP.ball(n, 0.3, Vector3(0.28, 0.72, 0), c, Vector3(1.15, 1.05, 0.85), 0.0, 8)    # 胸
			LP.ball(n, 0.24, Vector3(-0.36, 0.7, 0), c.darkened(0.06), Vector3(1.2, 1.0, 0.85), 0.0, 8)   # 臀
			LP.cyl(n, 0.19, 0.6, Vector3(-0.05, 0.7, 0), c.darkened(0.03), Vector3(0, 0, PI / 2), 8, 0.23)
			for i in 4:   # 露出来的肋骨
				LP.box(n, Vector3(0.035, 0.26, 0.42), Vector3(-0.16 + i * 0.1, 0.68, 0), Color("b88a78") if i % 2 == 0 else c.darkened(0.35), Vector3(0, 0, 0.15))
			for i in 6:   # 背上炸起来的毛刺
				spike(n, Vector3(0.4 - i * 0.17, 0.99 - absf(i - 1.0) * 0.015, 0), 0.06, 0.2, c.darkened(0.4), Vector3(0, 0, 0.6))
			LP.cyl(n, 0.14, 0.4, Vector3(0.52, 0.86, 0), c, Vector3(0, 0, -0.9), 7, 0.17)
			LP.box(n, Vector3(0.32, 0.28, 0.3), Vector3(0.72, 0.98, 0), c)
			LP.box(n, Vector3(0.3, 0.12, 0.2), Vector3(0.98, 0.96, 0), c.lightened(0.08))
			LP.box(n, Vector3(0.27, 0.06, 0.17), Vector3(0.95, 0.82, 0), c.darkened(0.2), Vector3(0, 0, -0.25))   # 张着的下巴
			LP.box(n, Vector3(0.2, 0.03, 0.12), Vector3(0.94, 0.87, 0), Color("a83a34"), Vector3(0, 0, -0.25))
			LP.box(n, Vector3(0.06, 0.07, 0.1), Vector3(1.13, 1.0, 0), DARK)
			for z in [-0.085, 0.085]:
				for i in 3:
					spike(n, Vector3(0.9 + i * 0.09, 0.88, z), 0.02, 0.08, BONE, Vector3(0, 0, PI), 0.0, 4)
				LP.box(n, Vector3(0.07, 0.22, 0.1), Vector3(0.6, 1.2, z * 1.3), c.darkened(0.25), Vector3(0, 0, 0.35))
			eyes(n, 0.88, 1.05, 0.1, 0.035, Color("ffd860"))
			LP.ball(n, 0.12, Vector3(0.1, 0.92, 0.17), glow, Vector3(1, 0.8, 0.7), 1.2, 7)
			LP.ball(n, 0.08, Vector3(-0.2, 0.86, -0.2), glow, Vector3.ONE, 1.2, 6)
			LP.cyl(n, 0.06, 0.5, Vector3(-0.72, 0.86, 0), c.darkened(0.2), Vector3(0, 0, 0.95), 6, 0.015)
			for p in [Vector3(0.36, 0.62, 0.16), Vector3(0.36, 0.62, -0.16), Vector3(-0.42, 0.64, 0.16), Vector3(-0.42, 0.64, -0.16)]:
				leg(m, p, 0.3, 0.34, 0.1, c.darkened(0.08), 0.35 if p.x > 0 else 0.45)
		"roach":
			LP.ball(n, 0.36, Vector3(-0.1, 0.28, 0), c.darkened(0.15), Vector3(1.35, 0.5, 0.75), 0.0, 10)
			for s in [-1, 1]:   # 两片翅壳
				var w := LP.ball(n, 0.34, Vector3(-0.16, 0.36, s * 0.12), c, Vector3(1.3, 0.35, 0.5), 0.0, 8)
				w.rotation = Vector3(s * 0.18, s * 0.06, 0)
				LP.cyl(n, 0.012, 0.62, Vector3(0.68, 0.46, s * 0.14), c.darkened(0.4), Vector3(s * 0.5, 0, -1.1), 4, 0.006)
			for i in 4:
				LP.box(n, Vector3(0.02, 0.02, 0.42 - i * 0.05), Vector3(-0.06 - i * 0.12, 0.485 - i * 0.012, 0), c.darkened(0.3))
			LP.ball(n, 0.2, Vector3(0.3, 0.32, 0), c.lightened(0.1), Vector3(0.9, 0.65, 1.2), 0.0, 8)
			LP.ball(n, 0.12, Vector3(0.48, 0.28, 0), c.darkened(0.4), Vector3.ONE, 0.0, 7)
			eyes(n, 0.56, 0.32, 0.07, 0.03, glow)
			for i in 3:
				LP.ball(n, 0.05, Vector3(-0.05 - i * 0.16, 0.46, 0.1 * (i % 2 * 2 - 1)), glow, Vector3.ONE, 2.0, 6)
			for x in [-0.25, 0.02, 0.28]:
				for s in [-1, 1]:
					leg(m, Vector3(x, 0.28, s * 0.2), 0.22, 0.26, 0.04, c.darkened(0.4), 0.2, -s * 1.1, false)
		"vulture":
			LP.ball(n, 0.34, Vector3(0, 0, 0), c, Vector3(1.6, 0.85, 0.9), 0.0, 9)
			LP.ball(n, 0.22, Vector3(0.4, 0.1, 0), Color("cfc4b8"), Vector3(0.8, 0.7, 1.1), 0.0, 8)   # 白领毛
			LP.cyl(n, 0.07, 0.36, Vector3(0.6, 0.22, 0), Color("d89a88"), Vector3(0, 0, -0.9), 7)
			LP.ball(n, 0.13, Vector3(0.78, 0.34, 0), Color("d88a78"), Vector3(1.1, 1, 0.9), 0.0, 8)
			LP.cyl(n, 0.065, 0.24, Vector3(0.95, 0.31, 0), Color("e0b850"), Vector3(0, 0, -1.85), 6, 0.01)
			eyes(n, 0.86, 0.38, 0.09, 0.03, glow)
			for i in 5:   # 扇形尾羽
				LP.box(n, Vector3(0.55, 0.03, 0.12), Vector3(-0.72, 0.0, (i - 2) * 0.1), c.darkened(0.2 + (i % 2) * 0.15), Vector3(0, (i - 2) * 0.2, 0.1))
			for s in [-1, 1]:
				for q in 3:   # 爪子
					spike(n, Vector3(0.12 + q * 0.06, -0.42, s * 0.12), 0.025, 0.14, BONE, Vector3(0, 0, PI + 0.4), 0.0, 4)
				LP.cyl(n, 0.035, 0.24, Vector3(0.08, -0.28, s * 0.12), Color("c8a060"), Vector3.ZERO, 5)
				var w := Node3D.new()
				w.position = Vector3(0.05, 0.1, s * 0.22)
				n.add_child(w)
				LP.box(w, Vector3(0.55, 0.07, 0.8), Vector3(0, 0, s * 0.4), c.darkened(0.05))
				LP.cyl(w, 0.06, 1.5, Vector3(0.24, 0.03, s * 0.75), c.lightened(0.08), Vector3(PI / 2, 0, 0), 6, 0.06)
				for i in 8:   # 一根根飞羽
					LP.box(w, Vector3(0.62 - absf(i - 4) * 0.02, 0.025, 0.17), Vector3(-0.2 + i * 0.015, 0.0, s * (0.3 + i * 0.2)), c.darkened(0.15 if i % 2 == 0 else 0.32), Vector3(0, s * (0.05 + i * 0.11), 0))
				w.set_meta("s", s)
				m.wings.append(w)
		"spider":
			LP.ball(n, 0.3, Vector3(0.2, 0.52, 0), c, Vector3(1.1, 0.75, 1.0), 0.0, 9)
			LP.ball(n, 0.5, Vector3(-0.5, 0.72, 0), c.darkened(0.1), Vector3(1.2, 0.9, 1.0), 0.0, 10)
			LP.ball(n, 0.26, Vector3(-0.62, 1.08, 0), glow, Vector3(1.2, 0.3, 0.5), 2.0, 8)
			for s in [-1, 1]:
				LP.ball(n, 0.12, Vector3(-0.4, 0.98, s * 0.3), glow, Vector3(1.6, 0.6, 0.5), 2.0, 6)
				LP.ball(n, 0.1, Vector3(-0.8, 0.9, s * 0.32), glow, Vector3(1.4, 0.6, 0.5), 2.0, 6)
				LP.cyl(n, 0.07, 0.24, Vector3(0.48, 0.42, s * 0.1), DARK, Vector3(0, 0, 0.3), 6, 0.05)
				spike(n, Vector3(0.55, 0.26, s * 0.1), 0.045, 0.2, BONE, Vector3(0, 0, PI + 0.2))
				for i in 3:
					LP.ball(n, 0.04 - i * 0.006, Vector3(0.48 - i * 0.07, 0.62 + i * 0.05, s * (0.06 + i * 0.07)), Color("f05a40"), Vector3.ONE, 4.0, 6)
			for i in 7:
				spike(n, Vector3(-0.2 - i * 0.12, 1.14 - absf(i - 3) * 0.035, 0.12 * (i % 2 * 2 - 1)), 0.02, 0.18, c.lightened(0.2), Vector3(0, 0, 0.4), 0.0, 4)
			for i in 4:
				for s in [-1, 1]:
					var k := leg(m, Vector3(0.4 - i * 0.16, 0.55, s * 0.22), 0.55, 0.85, 0.065, c.lightened(0.05), (1.5 - i) * 0.25, -s * 1.9, false)
					LP.cyl(k, 0.05, 0.08, Vector3(0, -0.25, 0), glow, Vector3.ZERO, 6, 0.05, 1.5)
		"worm":
			for i in 7:
				var r := 0.44 - i * 0.045
				var sg := LP.ball(n, r, Vector3(0.6 - i * 0.42, r, 0), c if i % 2 == 0 else c.darkened(0.14), Vector3.ONE, 0.0, 10)
				m.segs.append(sg)
				LP.ball(sg, r * 0.9, Vector3(0, -r * 0.18, 0), c.lightened(0.25), Vector3(0.9, 0.9, 0.95), 0.0, 8)   # 浅色肚皮
				LP.ball(sg, 0.065, Vector3(0, r * 0.94, r * 0.25), glow, Vector3.ONE, 2.0, 6)
				LP.ball(sg, 0.05, Vector3(0.05, r * 0.9, -r * 0.35), glow, Vector3.ONE, 2.0, 6)
				for s in [-1, 1]:
					spike(sg, Vector3(0, -r * 0.2, s * (r + 0.06)), 0.04, 0.2, c.darkened(0.4), Vector3(s * 1.7, 0, 0))
			var hd: Node3D = m.segs[0]   # 圆口器：一圈牙
			LP.cyl(hd, 0.32, 0.16, Vector3(0.36, 0.04, 0), c.darkened(0.3), Vector3(0, 0, -PI / 2), 12, 0.36)
			LP.cyl(hd, 0.27, 0.04, Vector3(0.43, 0.04, 0), Color("5a2a24"), Vector3(0, 0, -PI / 2), 12)
			LP.ball(hd, 0.13, Vector3(0.42, 0.04, 0), glow, Vector3(0.6, 1, 1), 3.0, 8)
			for i in 10:
				var a := i * TAU / 10.0
				var t := LP.cyl(hd, 0.04, 0.2, Vector3(0.5, 0.04 + cos(a) * 0.25, sin(a) * 0.25), BONE, Vector3.ZERO, 4, 0.0)
				t.rotation = Vector3(a, 0, -PI / 2 + 0.0)
		"ghoul":
			human(m, c, glow, 1.0, Color("4c4436"), Color("6e5e48"), "ghoul")
		"brute":
			human(m, c, glow, 1.9, c.darkened(0.35), c.darkened(0.08), "brute")
		"raider":
			human(m, c, glow, 1.0, Color("4e4234"), Color("8a5a3a"), "raider")
		"gunner":
			human(m, c, glow, 1.0, Color("424830"), Color("6a7048"), "gunner")
		"warlord":
			human(m, c, glow, 2.2, Color("4c4c56"), Color("6a6a74"), "warlord")
		"crawler":
			LP.ball(n, 0.42, Vector3(0.3, 0.78, 0), c, Vector3(1.2, 0.85, 1.0), 0.0, 9)
			LP.ball(n, 0.36, Vector3(-0.4, 0.74, 0), c.darkened(0.1), Vector3(1.3, 0.8, 0.95), 0.0, 9)
			for i in 5:   # 一节节的背甲 + 发光背刺
				LP.ball(n, 0.36 - i * 0.02, Vector3(0.5 - i * 0.28, 0.92 - i * 0.03, 0), c.darkened(0.25), Vector3(0.5, 0.55, 1.0), 0.0, 8)
				spike(n, Vector3(0.45 - i * 0.28, 1.28 - i * 0.05, 0), 0.07, 0.42 - i * 0.04, glow, Vector3(0, 0, 0.45), 1.8)
				for s in [-1, 1]:
					spike(n, Vector3(0.45 - i * 0.28, 1.08 - i * 0.05, s * 0.28), 0.045, 0.22, glow, Vector3(s * 0.7, 0, 0.4), 1.4)
			LP.ball(n, 0.28, Vector3(0.88, 0.86, 0), c.darkened(0.12), Vector3(1.3, 0.8, 0.9), 0.0, 9)
			LP.ball(n, 0.24, Vector3(0.78, 1.0, 0), c.lightened(0.08), Vector3(1.5, 0.6, 0.85), 0.0, 8)   # 长头骨
			for s in [-1, 1]:
				LP.cyl(n, 0.05, 0.3, Vector3(1.22, 0.74, s * 0.14), c.darkened(0.45), Vector3(0, s * 0.4, -1.9), 6, 0.0)   # 大颚
			tooth_row(n, 1.2, 0.76, 0.2, 4, false)
			eyes(n, 1.12, 0.96, 0.14, 0.045, Color("ffe070"))
			eyes(n, 1.02, 1.05, 0.16, 0.03, Color("ffe070"))
			for i in 4:
				LP.cyl(n, 0.14 - i * 0.03, 0.3, Vector3(-0.86 - i * 0.24, 0.8 + i * 0.07, 0), c.darkened(0.1 + (i % 2) * 0.15), Vector3(0, 0, PI / 2 - 0.3), 7)
			spike(n, Vector3(-1.82, 1.14, 0), 0.09, 0.4, glow, Vector3(0, 0, 1.2), 1.8)
			for p in [Vector3(0.45, 0.72, 0.34), Vector3(0.45, 0.72, -0.34), Vector3(-0.4, 0.7, 0.32), Vector3(-0.4, 0.7, -0.32)]:
				leg(m, p, 0.42, 0.5, 0.11, c.darkened(0.15), 0.5 if p.x < 0 else -0.5, -signf(p.z) * 0.5)
		"sentinel":
			for s in [1, -1]:
				var k := leg(m, Vector3(0, 1.6, s * 0.28), 0.8, 0.85, 0.2, c.lightened(0.06), 0.0)
				LP.box(k, Vector3(0.32, 0.6, 0.34), Vector3(0.04, -0.4, 0), c.lightened(0.14))
				LP.box(k, Vector3(0.05, 0.4, 0.08), Vector3(0.21, -0.4, 0), glow, Vector3.ZERO, 2.5)
			LP.cyl(n, 0.3, 0.4, Vector3(0, 1.7, 0), c.darkened(0.2), Vector3.ZERO, 8, 0.36)
			LP.cyl(n, 0.38, 0.8, Vector3(0, 2.25, 0), c.lightened(0.08), Vector3.ZERO, 8, 0.62)
			LP.box(n, Vector3(0.3, 0.6, 0.7), Vector3(0.36, 2.35, 0), c.lightened(0.18), Vector3(0, 0, 0.15))
			LP.ball(n, 0.2, Vector3(0.52, 2.35, 0), glow, Vector3(0.5, 1, 1), 3.5, 10)   # 胸口能量核
			for i in 3:
				LP.box(n, Vector3(0.34, 0.04, 0.72 - i * 0.12), Vector3(0.37, 2.02 + i * 0.07, 0), glow, Vector3.ZERO, 1.5)
			LP.cyl(n, 0.0, 0.5, Vector3(0.05, 3.0, 0), glow, Vector3.ZERO, 6, 0.26, 2.0)   # 悬浮的水晶头
			LP.cyl(n, 0.26, 0.6, Vector3(0.05, 3.55, 0), glow, Vector3.ZERO, 6, 0.0, 2.0)
			for i in 4:   # 绕着头的碎片
				var a := i * TAU / 4.0 + 0.4
				spike(n, Vector3(0.05 + cos(a) * 0.5, 3.2, sin(a) * 0.5), 0.07, 0.3, c.lightened(0.3), Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5))
			for s in [-1, 1]:
				LP.ball(n, 0.34, Vector3(0, 2.72, s * 0.72), c.lightened(0.16), Vector3(1, 0.8, 1), 0.0, 8)   # 肩甲
				spike(n, Vector3(-0.05, 3.1, s * 0.82), 0.1, 0.5, c.lightened(0.3), Vector3(s * 0.4, 0, 0.2))
				var a := LP.limb(n, Vector3(0, 2.6, s * 0.76), Vector3(0.2, 0.7, 0.2), c.darkened(0.05))
				LP.box(a, Vector3(0.28, 0.6, 0.3), Vector3(0, -0.9, 0), c.lightened(0.12))
				for q in 3:
					spike(a, Vector3(0.05, -1.32, (q - 1) * 0.1), 0.045, 0.3, glow, Vector3(0, 0, PI), 1.5)
				m.arms.append(a)
			LP.box(n, Vector3(0.9, 0.28, 0.28), Vector3(0.3, 3.1, 0.75), Color("56506c"))   # 肩炮
			LP.cyl(n, 0.16, 0.2, Vector3(0.78, 3.1, 0.75), Color("3a3450"), Vector3(0, 0, PI / 2), 8)
			LP.cyl(n, 0.1, 0.24, Vector3(0.82, 3.1, 0.75), glow, Vector3(0, 0, PI / 2), 8, -1.0, 3.0)
		_:
			return false
	return true

# 人形：食尸鬼、巨人、铁颅帮的人。s = 放大倍数
static func human(m: Node3D, c: Color, glow: Color, s: float, leg_c: Color, body_c: Color, k: String) -> void:
	var n := Node3D.new()
	n.scale = Vector3.ONE * s
	m.low.add_child(n)
	var gang := k in ["raider", "gunner", "warlord"]
	for z in [0.12, -0.12]:
		var j := Node3D.new()
		j.position = Vector3(0, 0.84, z)
		n.add_child(j)
		LP.cyl(j, 0.075, 0.42, Vector3(0, -0.2, 0), leg_c, Vector3.ZERO, 7, 0.1)
		var kn := Node3D.new()
		kn.position = Vector3(0, -0.4, 0)
		kn.rotation.z = -0.15
		j.add_child(kn)
		LP.cyl(kn, 0.055, 0.4, Vector3(0, -0.2, 0), leg_c.darkened(0.1) if gang else c.darkened(0.08), Vector3.ZERO, 7, 0.075)
		LP.box(kn, Vector3(0.25, 0.1, 0.13), Vector3(0.05, -0.4, 0), Color("2c2622") if gang else c.darkened(0.2), Vector3(0, 0, 0.15))
		if gang:
			LP.box(kn, Vector3(0.06, 0.14, 0.15), Vector3(0.07, -0.02, 0), Color("6a625a"))   # 护膝
		m.legs.append(j)
	var hunch := -0.3 if not gang else -0.08
	var t := Node3D.new()   # 上半身（往前驼）
	t.position = Vector3(0, 0.84, 0)
	t.rotation.z = hunch
	n.add_child(t)
	LP.box(t, Vector3(0.24, 0.16, 0.36), Vector3(0, 0.02, 0), leg_c)
	LP.cyl(t, 0.15, 0.3, Vector3(0, 0.22, 0), body_c if gang else c.darkened(0.12), Vector3.ZERO, 8, 0.2)
	LP.box(t, Vector3(0.28, 0.32, 0.46), Vector3(0.01, 0.48, 0), body_c)
	if k == "ghoul":
		for i in 3:   # 破衣服下露出的肋骨
			LP.box(t, Vector3(0.02, 0.03, 0.26), Vector3(0.155, 0.4 + i * 0.07, 0), Color("c8b898"))
		for i in 4:   # 撕烂的衣摆
			LP.box(t, Vector3(0.02, 0.22 + (i % 2) * 0.1, 0.1), Vector3(0.15 if i < 2 else -0.15, 0.1, -0.12 + (i % 2) * 0.22), body_c.darkened(0.2), Vector3(0, 0, 0.1))
		for i in 4:
			spike(t, Vector3(-0.17, 0.3 + i * 0.1, 0), 0.03, 0.1, Color("c8b898"), Vector3(0, 0, 1.3), 0.0, 4)
		LP.ball(t, 0.09, Vector3(-0.08, 0.62, 0.17), glow, Vector3.ONE, 1.5, 7)
		LP.ball(t, 0.06, Vector3(0.1, 0.3, -0.18), glow, Vector3.ONE, 1.5, 6)
	elif k == "brute":
		LP.ball(t, 0.3, Vector3(0.02, 0.5, 0), c, Vector3(0.75, 0.75, 1.1), 0.0, 9)   # 宽厚的胸背
		LP.ball(t, 0.2, Vector3(0.06, 0.16, 0), c.lightened(0.06), Vector3(1, 0.9, 1.1), 0.0, 8)
		for z in [-0.3, 0.3]:
			LP.ball(t, 0.16, Vector3(0, 0.62, z), c.lightened(0.05), Vector3.ONE, 0.0, 8)
		for q in [Vector3(-0.1, 0.76, 0.2), Vector3(-0.2, 0.6, 0.02), Vector3(0.1, 0.36, -0.2), Vector3(-0.16, 0.42, -0.16)]:
			LP.ball(t, 0.12, q, glow, Vector3.ONE, 0.7, 7)
		for i in 4:   # 身上发光的裂纹
			LP.box(t, Vector3(0.02, 0.15, 0.025), Vector3(0.235, 0.36 + i * 0.07, -0.12 + i * 0.07), glow, Vector3(0.6 * (i % 2 * 2 - 1), 0, 0), 2.0)
		for i in 3:
			spike(t, Vector3(-0.2, 0.46 + i * 0.12, 0.0), 0.06, 0.22, BONE, Vector3(0, 0, 1.0))
		LP.box(t, Vector3(0.36, 0.1, 0.44), Vector3(0, 0.0, 0), Color("5a4630"))
	else:
		LP.box(t, Vector3(0.3, 0.06, 0.48), Vector3(0, 0.1, 0), Color("2c2622"))   # 腰带
		LP.box(t, Vector3(0.31, 0.06, 0.1), Vector3(0.01, 0.1, 0), Color("c8a850"))
		for z in [-0.14, 0.02]:
			LP.box(t, Vector3(0.1, 0.12, 0.12), Vector3(0.18, 0.2, z), Color("4a4234"))
		LP.box(t, Vector3(0.31, 0.5, 0.07), Vector3(0.01, 0.38, 0.0), Color("3a302a"), Vector3(0.7, 0, 0))   # 斜挎弹带
	# 头
	var h := Node3D.new()
	h.position = Vector3(0.06, 0.78, 0)
	h.rotation.z = -hunch
	t.add_child(h)
	var hs := 0.8 if k == "brute" else 1.0
	h.scale = Vector3.ONE * hs
	LP.cyl(h, 0.07, 0.12, Vector3(-0.02, -0.06, 0), c.darkened(0.1), Vector3.ZERO, 6)
	LP.box(h, Vector3(0.27, 0.24, 0.26), Vector3(0.03, 0.14, 0), c)
	LP.box(h, Vector3(0.2, 0.1, 0.2), Vector3(0.06, -0.02, 0), c.darkened(0.12), Vector3(0, 0, -0.1 if gang else -0.35))
	if not gang:
		LP.box(h, Vector3(0.04, 0.05, 0.16), Vector3(0.165, 0.035, 0), DARK)
		tooth_row(h, 0.175, 0.045, 0.14, 4, false, 0.05)
		eyes(h, 0.165, 0.17, 0.065, 0.032, glow)
		LP.box(h, Vector3(0.06, 0.05, 0.25), Vector3(0.15, 0.225, 0), c.darkened(0.2))   # 眉骨
		if k == "ghoul":
			for i in 4:   # 剩下的几缕头发
				LP.box(h, Vector3(0.03, 0.2, 0.04), Vector3(-0.11, 0.16, -0.1 + i * 0.065), Color("3a352a"), Vector3(0, 0, 0.2))
	else:
		LP.box(h, Vector3(0.03, 0.06, 0.2), Vector3(0.165, 0.17, 0), DARK)   # 护目镜
		eyes(h, 0.18, 0.17, 0.055, 0.03, glow)
		LP.box(h, Vector3(0.08, 0.11, 0.2), Vector3(0.15, 0.04, 0), Color("8a2a24") if k != "gunner" else Color("3e4430"))   # 蒙面巾
	if k == "raider":
		for i in 5:
			LP.box(h, Vector3(0.08, 0.16 - absf(i - 2) * 0.02, 0.05), Vector3(0.13 - i * 0.065, 0.32, 0), Color("e0503a"), Vector3(0, 0, i * 0.12))
		for z in [-0.29, 0.29]:
			LP.box(t, Vector3(0.28, 0.1, 0.22), Vector3(0, 0.66, z), Color("8a8a82"), Vector3(signf(z) * 0.3, 0, 0))
			spike(t, Vector3(0, 0.8, z * 1.1), 0.045, 0.2, BONE, Vector3(signf(z) * 0.4, 0, 0))
	elif k == "gunner":
		LP.ball(h, 0.2, Vector3(0.02, 0.22, 0), Color("50563a"), Vector3(1, 0.75, 1), 0.0, 9)
		LP.cyl(h, 0.23, 0.03, Vector3(0.02, 0.2, 0), Color("464c32"), Vector3.ZERO, 10)
		LP.box(t, Vector3(0.18, 0.4, 0.34), Vector3(-0.22, 0.42, 0), Color("5a5a3e"))   # 背包
	elif k == "warlord":
		LP.ball(h, 0.2, Vector3(0.02, 0.2, 0), Color("74747e"), Vector3(1, 0.9, 1), 0.0, 9)
		for z in [-1, 1]:   # 牛角盔
			LP.cyl(h, 0.05, 0.2, Vector3(0.0, 0.3, z * 0.22), BONE, Vector3(z * 1.0, 0, 0), 6, 0.035)
			LP.cyl(h, 0.035, 0.18, Vector3(0.0, 0.42, z * 0.31), BONE, Vector3(z * 0.2, 0, 0), 6, 0.0)
		for i in 4:   # 破披风
			LP.box(t, Vector3(0.04, 1.0 - (i % 2) * 0.12, 0.15), Vector3(-0.22, 0.18, -0.22 + i * 0.15), Color("8a2a20").darkened((i % 2) * 0.12), Vector3(0, 0, -0.18))
		LP.box(t, Vector3(0.33, 0.3, 0.42), Vector3(0.03, 0.5, 0), Color("80808a"))
		LP.box(t, Vector3(0.02, 0.14, 0.14), Vector3(0.2, 0.52, 0), BONE)   # 胸甲上的骷髅
		for z in [-0.032, 0.032]:
			LP.box(t, Vector3(0.02, 0.04, 0.035), Vector3(0.206, 0.54, z), DARK)
		LP.box(t, Vector3(0.02, 0.05, 0.08), Vector3(0.2, 0.44, 0), BONE)
		for z in [-0.33, 0.33]:
			LP.ball(t, 0.16, Vector3(0, 0.66, z), Color("74747e"), Vector3(1, 0.75, 1), 0.0, 8)
			for i in 3:
				spike(t, Vector3(-0.08 + i * 0.08, 0.82, z * 1.05), 0.03, 0.16, BONE, Vector3(signf(z) * 0.3, 0, 0))
		LP.cyl(t, 0.1, 0.85, Vector3(0.12, 0.94, 0.33), Color("4c4c56"), Vector3(0, 0, -PI / 2), 10)   # 火箭筒
		LP.cyl(t, 0.13, 0.12, Vector3(0.52, 0.94, 0.33), Color("3a3a42"), Vector3(0, 0, -PI / 2), 10)
		LP.ball(t, 0.08, Vector3(0.56, 0.94, 0.33), glow, Vector3.ONE, 4.0, 7)
	# 胳膊（关节挂在上半身；动画只转 z）
	var th := 0.085 if k == "brute" or k == "warlord" else 0.06
	var ln := 0.36 if k == "brute" else 0.3
	for z in [-0.29, 0.29]:
		var a := Node3D.new()
		a.position = Vector3(0.02, 0.6, z * (1.12 if k == "brute" else 1.0))
		a.rotation.z = 1.2
		t.add_child(a)
		LP.cyl(a, th * 0.85, ln, Vector3(0, -ln / 2.0, 0), body_c if gang else c, Vector3.ZERO, 7, th * 1.1)
		var f := Node3D.new()
		f.position = Vector3(0, -ln, 0)
		f.rotation.z = 0.35
		a.add_child(f)
		LP.cyl(f, th * (1.25 if k == "brute" else 0.8), ln, Vector3(0, -ln / 2.0, 0), c.darkened(0.05), Vector3.ZERO, 7, th * 0.9)
		LP.box(f, Vector3(0.1, 0.1, 0.1) * (1.6 if k == "brute" else 1.0), Vector3(0, -ln - 0.03, 0), c.darkened(0.12) if not gang else Color("2c2622"))
		if not gang:
			for q in 3:
				spike(f, Vector3(0.0, -ln - (0.16 if k == "brute" else 0.12), (q - 1) * 0.04), 0.018, 0.13, BONE, Vector3(0, 0, PI), 0.0, 4)
		elif k == "raider" and z > 0.0:   # 钉头棒
			LP.cyl(f, 0.035, 0.7, Vector3(0.25, -ln - 0.05, 0), Color("7a5a3a"), Vector3(0, 0, -1.4), 6, 0.06)
			for q in 4:
				spike(f, Vector3(0.45 + q * 0.04, -ln - 0.01 + (q % 2) * 0.1 - 0.05, 0), 0.015, 0.16, Color("b8b4aa"), Vector3(q * 0.8, 0, 0.2), 0.0, 4)
		elif k == "gunner" and z > 0.0:
			var g := Node3D.new()
			g.position = Vector3(0.0, -ln - 0.04, -0.1)
			g.rotation.z = -1.5
			f.add_child(g)
			LP.box(g, Vector3(0.5, 0.08, 0.05), Vector3(0.1, 0, 0), Color("33302c"))
			LP.cyl(g, 0.018, 0.35, Vector3(0.5, 0.01, 0), Color("4a4642"), Vector3(0, 0, PI / 2), 6)
			LP.box(g, Vector3(0.05, 0.18, 0.04), Vector3(0.12, -0.11, 0), Color("33302c"), Vector3(0, 0, 0.2))
			LP.box(g, Vector3(0.22, 0.09, 0.04), Vector3(-0.24, -0.03, 0), Color("7a5a3a"))
		m.arms.append(a)

# 铁颅帮战车：用细节多一点的皮卡
static func gang_truck(n: Node3D) -> void:
	var rust := Color("9a4630")
	var dk := Color("2a2622")
	LP.box(n, Vector3(4.3, 0.26, 1.5), Vector3(0, 0.6, 0), dk)
	LP.box(n, Vector3(1.4, 0.55, 1.8), Vector3(0.75, 1.0, 0), rust)                 # 驾驶室下半
	LP.box(n, Vector3(1.05, 0.5, 1.56), Vector3(0.65, 1.52, 0), Color("22282c"))    # 车窗
	LP.box(n, Vector3(1.1, 0.09, 1.64), Vector3(0.62, 1.81, 0), rust.darkened(0.1))
	for x in [0.12, 1.16]:
		for z in [-0.77, 0.77]:
			LP.box(n, Vector3(0.1, 0.55, 0.08), Vector3(x, 1.52, z), rust)
	for k in 4:   # 挡风玻璃上焊的铁条
		LP.box(n, Vector3(0.04, 0.5, 0.05), Vector3(1.2, 1.52, -0.55 + k * 0.37), Color("6a625a"))
	LP.box(n, Vector3(1.0, 0.45, 1.66), Vector3(1.75, 0.95, 0), rust.darkened(0.06))
	LP.box(n, Vector3(0.5, 0.14, 0.6), Vector3(1.75, 1.24, 0), Color("5a5650"))      # 外露的进气口
	for k in 3:
		LP.cyl(n, 0.05, 0.35, Vector3(1.55 + k * 0.18, 1.35, 0.7), Color("8a8a82"), Vector3(0.5, 0, 0.3), 6)   # 排气管
	LP.box(n, Vector3(0.12, 0.6, 1.9), Vector3(2.3, 0.75, 0), Color("6a625a"))       # 撞角板
	for z in [-0.75, -0.25, 0.25, 0.75]:
		LP.cyl(n, 0.09, 0.6, Vector3(2.62, 0.72, z), Color("c8c4b8"), Vector3(0, 0, -PI / 2), 6, 0.0)
	for z in [-0.6, 0.6]:
		LP.ball(n, 0.13, Vector3(2.28, 1.15, z), Color("ffe0a0"), Vector3(0.6, 1, 1), 2.5, 8)
	LP.box(n, Vector3(2.0, 0.1, 1.8), Vector3(-1.1, 0.78, 0), Color("4a3e32"))       # 后斗
	for z in [-0.86, 0.86]:
		LP.box(n, Vector3(2.0, 0.5, 0.08), Vector3(-1.1, 1.05, z), rust.darkened(0.15))
		for k in 3:
			LP.box(n, Vector3(0.5, 0.42, 0.04), Vector3(-1.75 + k * 0.65, 1.1, z * 1.06), [Color("7a7268"), Color("8a5a3a"), Color("5e6a66")][k], Vector3(0, 0, 0.08 * (k - 1)))   # 铆上去的钢板
		for k in 4:
			LP.cyl(n, 0.04, 0.3, Vector3(-1.9 + k * 0.52, 1.42, z), Color("b8b4aa"), Vector3(signf(z) * 0.3, 0, 0), 4, 0.0)
	LP.box(n, Vector3(0.08, 0.5, 1.8), Vector3(-2.1, 1.05, 0), rust.darkened(0.2))
	for x in [1.5, -1.35]:
		for z in [-0.9, 0.9]:
			LP.cyl(n, 0.48, 0.34, Vector3(x, 0.48, z), Color("1e1a1a"), Vector3(PI / 2, 0, 0), 14)
			LP.cyl(n, 0.24, 0.36, Vector3(x, 0.48, z), Color("7a7268"), Vector3(PI / 2, 0, 0), 8)
			LP.cyl(n, 0.07, 0.3, Vector3(x, 0.48, z * 1.3), Color("b8b4aa"), Vector3(signf(z) * PI / 2, 0, 0), 5, 0.0)   # 轮毂刺
	# 车门上的骷髅
	for s in [-1, 1]:
		LP.box(n, Vector3(0.34, 0.28, 0.03), Vector3(0.72, 1.06, s * 0.91), BONE)
		LP.box(n, Vector3(0.2, 0.12, 0.03), Vector3(0.72, 0.87, s * 0.91), BONE)
		for x in [-0.08, 0.08]:
			LP.box(n, Vector3(0.08, 0.09, 0.04), Vector3(0.72 + x, 1.06, s * 0.912), dk)
	LP.cyl(n, 0.03, 1.8, Vector3(-1.95, 2.0, -0.75), Color("3a3a3a"), Vector3.ZERO, 5)
	LP.box(n, Vector3(0.75, 0.5, 0.02), Vector3(-2.3, 2.6, -0.75), Color("1e1a1a"), Vector3(0, 0.2, 0))
	LP.box(n, Vector3(0.2, 0.2, 0.03), Vector3(-2.3, 2.62, -0.75), BONE, Vector3(0, 0.2, 0))
	# 架在后斗上的机枪和机枪手
	LP.cyl(n, 0.08, 0.7, Vector3(-0.7, 1.15, 0), Color("4a4642"), Vector3.ZERO, 6)
	LP.box(n, Vector3(0.6, 0.16, 0.16), Vector3(-0.6, 1.62, 0), Color("33302c"))
	LP.cyl(n, 0.04, 0.7, Vector3(0.0, 1.64, 0), Color("4a4642"), Vector3(0, 0, PI / 2), 6)
	LP.box(n, Vector3(0.05, 0.5, 0.7), Vector3(-0.4, 1.66, 0), Color("6a625a"))
	LP.box(n, Vector3(0.28, 0.6, 0.42), Vector3(-1.25, 1.25, 0), Color("4a4a3a"))
	LP.box(n, Vector3(0.3, 0.36, 0.46), Vector3(-1.25, 1.62, 0), Color("6a4a34"))
	LP.box(n, Vector3(0.26, 0.26, 0.26), Vector3(-1.22, 1.96, 0), Color("d8a880"))
	LP.box(n, Vector3(0.3, 0.1, 0.3), Vector3(-1.23, 2.1, 0), Color("8a2a24"))
	for z in [-0.2, 0.2]:
		LP.box(n, Vector3(0.5, 0.1, 0.1), Vector3(-1.0, 1.65, z), Color("d8a880"), Vector3(0, -signf(z) * 0.25, 0))
