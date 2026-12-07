# 路边建筑的低多边形外观（加油站、民居、汽修厂、警察局、超市在 road.gd 里，其余 11 种在这里）
# 所有建筑：正面（门）朝 +Z（朝着公路）。build() 返回门口的位置（建筑自己的坐标）。
extends RefCounted

const LP = preload("res://scripts/lp.gd")
const Spin = preload("res://scripts/spin.gd")

const WOOD := Color("7a5a3c")
const RUST := Color("8a5a3a")
const STEEL := Color("8a8a82")
const DARK := Color("2a2622")

static func build(t: String, g: Node3D, rng: RandomNumberGenerator) -> Vector3:
	match t:
		"pharmacy":
			return _pharmacy(g)
		"military":
			return _military(g)
		"electro":
			return _electro(g)
		"furnstore":
			return _furnstore(g)
		"factory":
			return _factory(g)
		"farm":
			return _farm(g, rng)
		"rv":
			return _rv(g)
		"junkyard":
			return _junkyard(g, rng)
		"lab":
			return _lab(g)
		"camp":
			return _camp(g)
		"pod":
			return _pod(g)
	return Vector3.ZERO

# ---------------- 小工具 ----------------
static func _smoke(g: Node3D, pos: Vector3, c: Color, big := 1.0) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = 14
	p.lifetime = 4.0
	p.direction = Vector3(-0.3, 1, 0)
	p.spread = 12
	p.gravity = Vector3(-0.6, 0.4, 0)
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 1.8
	p.scale_amount_min = 1.0 * big
	p.scale_amount_max = 2.6 * big
	var sm := SphereMesh.new()
	sm.radius = 0.4
	sm.height = 0.8
	sm.radial_segments = 6
	sm.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = m
	p.mesh = sm
	g.add_child(p)

static func _fire(g: Node3D, pos: Vector3) -> void:
	for k in 5:
		var a := k * TAU / 5.0
		LP.box(g, Vector3(0.5, 0.12, 0.12), pos + Vector3(cos(a) * 0.3, 0.06, sin(a) * 0.3), WOOD, Vector3(0, a, 0))
	LP.cyl(g, 0.25, 0.5, pos + Vector3(0, 0.3, 0), Color("ff8a30"), Vector3.ZERO, 6, 0.02, 3.0)
	var l := OmniLight3D.new()
	l.position = pos + Vector3(0, 1.0, 0)
	l.light_color = Color("ff9a50")
	l.omni_range = 7.0
	l.light_energy = 1.6
	g.add_child(l)
	_smoke(g, pos + Vector3(0, 0.8, 0), Color(0.3, 0.28, 0.26, 0.4), 0.5)

static func _person(g: Node3D, pos: Vector3, coat: Color, ry := 0.0) -> void:
	var p := Node3D.new()
	p.position = pos
	p.rotation.y = ry
	g.add_child(p)
	for z in [-0.09, 0.09]:
		LP.box(p, Vector3(0.14, 0.6, 0.14), Vector3(0, 0.3, z), Color("4a4a42"))
	LP.box(p, Vector3(0.24, 0.55, 0.4), Vector3(0, 0.88, 0), coat)
	LP.box(p, Vector3(0.26, 0.28, 0.26), Vector3(0, 1.32, 0), Color("d8a880"))
	LP.box(p, Vector3(0.28, 0.1, 0.28), Vector3(0, 1.5, 0), Color("3a2a1a"))

static func _bulbs(g: Node3D, a: Vector3, b: Vector3, n: int) -> void:
	var cols := [Color("ffd860"), Color("ef7d57"), Color("a7f070"), Color("73eff7")]
	for i in n:
		var k := float(i) / float(n - 1)
		var p := a.lerp(b, k) + Vector3(0, -sin(k * PI) * 0.4, 0)
		LP.ball(g, 0.07, p, cols[i % 4], Vector3.ONE, 3.0, 4)

# ---------------- 11 种建筑 ----------------
static func _pharmacy(g: Node3D) -> Vector3:
	var brick := Color("a8603a")
	LP.box(g, Vector3(8, 3.6, 6), Vector3(0, 1.8, 0), brick)
	for y in [0.6, 1.4, 2.2, 3.0]:
		LP.box(g, Vector3(8.02, 0.05, 6.02), Vector3(0, y, 0), brick.darkened(0.2))   # 砖缝
	LP.box(g, Vector3(8.3, 0.3, 6.3), Vector3(0, 3.75, 0), Color("e6dcc6"))
	LP.box(g, Vector3(1.4, 2.3, 0.08), Vector3(0, 1.15, 3.02), DARK)
	for x in [-2.6, 2.6]:
		LP.box(g, Vector3(1.8, 1.3, 0.06), Vector3(x, 1.8, 3.02), Color("3a4a52"))
		for k in 4:
			LP.box(g, Vector3(0.05, 1.3, 0.08), Vector3(x - 0.7 + k * 0.47, 1.8, 3.05), DARK)  # 铁栏
	# 遮阳棚（红白条）
	for k in 8:
		LP.box(g, Vector3(1.0, 0.08, 1.4), Vector3(-3.5 + k * 1.0, 2.75, 3.6), Color("c8433a") if k % 2 == 0 else Color("e6dcc6"), Vector3(0.35, 0, 0))
	# 绿十字灯箱
	LP.box(g, Vector3(1.2, 0.36, 0.2), Vector3(0, 4.4, 2.9), Color("5ac85a"), Vector3.ZERO, 2.5)
	LP.box(g, Vector3(0.36, 1.2, 0.2), Vector3(0, 4.4, 2.9), Color("5ac85a"), Vector3.ZERO, 2.5)
	return Vector3(0, 0, 3.6)

static func _military(g: Node3D) -> Vector3:
	var camo := [Color("5a6a4a"), Color("4a5a3a"), Color("7a7a5a")]
	for s in [-1, 1]:
		var c := Vector3(s * 4.2, 1.3, 0)
		LP.box(g, Vector3(6, 2.6, 2.6), c, camo[0], Vector3(0, s * 0.1, 0))
		for k in 5:
			LP.box(g, Vector3(1.2, 0.8, 2.62), c + Vector3(-2.2 + k * 1.1, -0.6 + (k % 2) * 1.0, 0), camo[1 + k % 2], Vector3(0, s * 0.1, 0))
		LP.box(g, Vector3(6.4, 0.1, 3.0), c + Vector3(0, 1.4, 0), Color("4a5a3a"), Vector3(0.05, s * 0.1, 0))  # 伪装网
	# 沙袋墙
	for k in 9:
		LP.box(g, Vector3(0.9, 0.4, 0.5), Vector3(-6.5 + k * 1.6 - (0.8 if k > 4 else 0.0), 0.2, 3.4), Color("b8a070"))
		LP.box(g, Vector3(0.9, 0.4, 0.5), Vector3(-6.0 + k * 1.6 - (0.8 if k > 4 else 0.0), 0.6, 3.4), Color("a89060"))
	# 拦车杆
	LP.box(g, Vector3(0.4, 1.1, 0.4), Vector3(-1.4, 0.55, 4.4), Color("e6dcc6"))
	for k in 6:
		LP.box(g, Vector3(0.5, 0.12, 0.12), Vector3(-1.0 + k * 0.5, 1.0, 4.4), Color("c8433a") if k % 2 == 0 else Color("e6dcc6"))
	# 瞭望塔 + 探照灯
	var tw := Vector3(6.5, 0, -3)
	for x in [-0.9, 0.9]:
		for z in [-0.9, 0.9]:
			LP.box(g, Vector3(0.16, 5, 0.16), tw + Vector3(x, 2.5, z), WOOD)
	LP.box(g, Vector3(2.4, 0.15, 2.4), tw + Vector3(0, 5, 0), WOOD)
	LP.box(g, Vector3(2.4, 0.7, 0.08), tw + Vector3(0, 5.4, 1.2), Color("b8a070"))
	LP.box(g, Vector3(2.8, 0.15, 2.8), tw + Vector3(0, 6.5, 0), Color("4a5a3a"))
	var sp := Spin.new()
	sp.position = tw + Vector3(0, 5.6, 0)
	sp.axis = Vector3.UP
	sp.speed = 0.8
	sp.swing = true
	g.add_child(sp)
	LP.box(sp, Vector3(0.5, 0.35, 0.35), Vector3(0, 0, 0.3), DARK)
	LP.box(sp, Vector3(0.36, 0.3, 0.04), Vector3(0, 0, 0.5), Color("fff6d0"), Vector3.ZERO, 4.0)
	# 铁丝网
	for x in [-8.0, 8.0]:
		LP.box(g, Vector3(0.05, 1.2, 6), Vector3(x, 0.6, 0), Color("6a625a"))
	return Vector3(0, 0, 2.2)

static func _electro(g: Node3D) -> Vector3:
	LP.box(g, Vector3(12, 5, 8), Vector3(0, 2.5, 0), Color("9a9a92"))
	LP.box(g, Vector3(12.3, 0.4, 8.3), Vector3(0, 5.1, 0), Color("4a4a52"))
	for k in 6:
		LP.box(g, Vector3(1.8, 3.6, 0.06), Vector3(-5 + k * 2.0, 2.0, 4.02), Color("3a5a6a"))   # 玻璃幕墙
		LP.box(g, Vector3(0.12, 3.6, 0.12), Vector3(-6 + k * 2.0, 2.0, 4.05), Color("6a6a72"))
	# 橱窗里的电视（亮着雪花）
	for x in [-4.0, -2.0, 0.0]:
		LP.box(g, Vector3(1.0, 0.7, 0.2), Vector3(x, 1.3, 3.8), DARK)
		LP.box(g, Vector3(0.86, 0.56, 0.02), Vector3(x, 1.3, 3.92), Color("a8c8d8"), Vector3.ZERO, 1.5)
	LP.box(g, Vector3(1.8, 2.8, 0.1), Vector3(3.5, 1.4, 4.05), DARK)
	LP.box(g, Vector3(5, 0.9, 0.2), Vector3(-2, 5.9, 3.8), Color("2a5a9a"))
	LP.box(g, Vector3(4.6, 0.5, 0.22), Vector3(-2, 5.9, 3.82), Color("ffd860"), Vector3.ZERO, 1.2)
	# 屋顶卫星锅
	var dish := LP.ball(g, 0.9, Vector3(4, 5.9, -1), Color("d8d8d0"), Vector3(1, 0.35, 1), 0.0, 10)
	dish.rotation = Vector3(0.8, 0.6, 0)
	LP.box(g, Vector3(0.15, 0.6, 0.15), Vector3(4, 5.5, -1), STEEL)
	return Vector3(3.5, 0, 4.6)

static func _furnstore(g: Node3D) -> Vector3:
	LP.box(g, Vector3(14, 5, 9), Vector3(0, 2.5, 0), Color("d8c8a8"))
	LP.box(g, Vector3(14.05, 0.6, 9.05), Vector3(0, 3.8, 0), Color("d0703a"))
	LP.box(g, Vector3(14.3, 0.3, 9.3), Vector3(0, 5.1, 0), Color("6e5a48"))
	LP.box(g, Vector3(3, 3, 0.1), Vector3(0, 1.5, 4.52), DARK)
	for x in [-4.5, 4.5]:
		LP.box(g, Vector3(3.6, 2, 0.06), Vector3(x, 1.6, 4.52), Color("3a4a52"))
	LP.box(g, Vector3(6, 1.1, 0.2), Vector3(0, 4.4, 4.6), Color("e6dcc6"))
	LP.box(g, Vector3(1.0, 0.7, 0.22), Vector3(-2, 4.4, 4.62), Color("d0703a"))   # 招牌上的小沙发图标
	# 门口扔着的沙发和床垫
	LP.box(g, Vector3(2.2, 0.45, 0.9), Vector3(-4, 0.35, 6.2), Color("6a8a5a"), Vector3(0, 0.2, 0))
	LP.box(g, Vector3(2.2, 0.6, 0.25), Vector3(-4.1, 0.7, 5.8), Color("5a7a4a"), Vector3(0, 0.2, 0))
	LP.box(g, Vector3(2.0, 0.3, 1.5), Vector3(4, 0.75, 5.6), Color("e6dcc6"), Vector3(-0.9, -0.3, 0))
	return Vector3(0, 0, 5.1)

static func _factory(g: Node3D) -> Vector3:
	var wall := Color("a89a88")
	LP.box(g, Vector3(16, 5, 10), Vector3(0, 2.5, 0), wall)
	# 锯齿屋顶
	for k in 5:
		LP.box(g, Vector3(3.3, 0.2, 10.2), Vector3(-6.4 + k * 3.2, 5.8, 0), Color("6a625a"), Vector3(0, 0, 0.45))
		LP.box(g, Vector3(0.1, 1.4, 10.1), Vector3(-5.0 + k * 3.2, 5.7, 0), Color("4a6a7a"))
	# 拱窗
	for x in [-5.0, -1.5, 5.0]:
		LP.box(g, Vector3(2.2, 2.0, 0.08), Vector3(x, 2.6, 5.02), Color("3a4a52"))
		LP.ball(g, 1.1, Vector3(x, 3.6, 5.0), Color("3a4a52"), Vector3(1, 0.5, 0.05), 0.0, 8)
	LP.box(g, Vector3(3, 3.4, 0.1), Vector3(-3, 1.7, 5.05), DARK)
	# 高烟囱 + 黑烟
	LP.cyl(g, 0.8, 14, Vector3(6, 7, -3), Color("8a4a3a"), Vector3.ZERO, 10, 0.6)
	for y in [5.0, 9.0, 12.0]:
		LP.cyl(g, 0.85 - y * 0.015, 0.3, Vector3(6, y, -3), Color("e6dcc6"), Vector3.ZERO, 10)
	_smoke(g, Vector3(6, 14.5, -3), Color(0.2, 0.18, 0.17, 0.5), 1.6)
	# 管道和水塔
	LP.cyl(g, 0.25, 9, Vector3(0, 6.6, -4.6), STEEL, Vector3(0, 0, PI / 2), 8)
	var wt := Vector3(-9.5, 0, -2)
	for x in [-0.8, 0.8]:
		for z in [-0.8, 0.8]:
			LP.box(g, Vector3(0.14, 6, 0.14), wt + Vector3(x, 3, z), RUST)
	LP.cyl(g, 1.4, 2.2, wt + Vector3(0, 7.1, 0), RUST, Vector3.ZERO, 10)
	LP.cyl(g, 1.5, 0.8, wt + Vector3(0, 8.6, 0), RUST.darkened(0.2), Vector3.ZERO, 10, 0.1)
	return Vector3(-3, 0, 5.6)

static func _farm(g: Node3D, rng: RandomNumberGenerator) -> Vector3:
	var red := Color("a83a2a")
	LP.box(g, Vector3(8, 4.5, 7), Vector3(0, 2.25, 0), red)
	LP.box(g, Vector3(5.1, 0.2, 7.5), Vector3(-2.1, 5.8, 0), Color("4a4440"), Vector3(0, 0, 0.55))
	LP.box(g, Vector3(5.1, 0.2, 7.5), Vector3(2.1, 5.8, 0), Color("4a4440"), Vector3(0, 0, -0.55))
	var gb := MeshInstance3D.new()   # 三角形的山墙
	var pm := PrismMesh.new()
	pm.size = Vector3(7.9, 2.35, 6.9)
	gb.mesh = pm
	gb.material_override = LP.mat(red)
	gb.position = Vector3(0, 5.65, 0)
	g.add_child(gb)
	for x in range(-3, 4):   # 木板缝
		LP.box(g, Vector3(0.05, 4.4, 7.04), Vector3(x * 1.1, 2.2, 0), red.darkened(0.18))
	LP.box(g, Vector3(1.2, 1.0, 0.1), Vector3(0, 5.4, 3.5), Color("5a241a"))   # 阁楼小窗
	LP.box(g, Vector3(1.4, 0.1, 0.16), Vector3(0, 5.95, 3.5), Color("e6dcc6"))
	LP.box(g, Vector3(1.4, 0.1, 0.16), Vector3(0, 4.88, 3.5), Color("e6dcc6"))
	LP.box(g, Vector3(3, 3.2, 0.1), Vector3(0, 1.6, 3.52), Color("6a2a1a"))
	for s in [-1, 1]:
		LP.box(g, Vector3(0.12, 3.4, 0.14), Vector3(s * 0.75, 1.6, 3.56), Color("e6dcc6"), Vector3(0, 0, s * 0.75))  # 门上的白色 X
	# 筒仓
	LP.cyl(g, 1.6, 8, Vector3(6.5, 4, -1), Color("a8a49a"), Vector3.ZERO, 12)
	LP.ball(g, 1.6, Vector3(6.5, 8, -1), Color("8a8a82"), Vector3(1, 0.6, 1), 0.0, 12)
	# 风车（叶片会转）
	var wm := Vector3(-7, 0, 2)
	for x in [-0.5, 0.5]:
		LP.box(g, Vector3(0.12, 7, 0.12), wm + Vector3(x, 3.5, 0), STEEL, Vector3(0, 0, -x * 0.1))
	var sp := Spin.new()
	sp.position = wm + Vector3(0, 7, 0.3)
	sp.axis = Vector3(0, 0, 1)
	sp.speed = 2.0
	g.add_child(sp)
	for k in 8:
		var bl := Node3D.new()
		bl.rotation.z = k * TAU / 8.0
		sp.add_child(bl)
		LP.box(bl, Vector3(0.3, 1.4, 0.04), Vector3(0, 0.9, 0), Color("d8d2c0"))
	# 草捆
	for k in 4:
		LP.cyl(g, 0.6, 1.0, Vector3(-3 + k * 1.4 + rng.randf() * 0.3, 0.6, 5.5 + rng.randf()), Color("d8b860"), Vector3(PI / 2, 0, rng.randf()), 10)
	return Vector3(0, 0, 4.2)

static func _rv(g: Node3D) -> Vector3:
	for k in 2:
		var r := Node3D.new()
		r.position = Vector3(-3.5 + k * 7.5, 0, -0.5 + k * 0.8)
		r.rotation.y = 0.15 - k * 0.3
		g.add_child(r)
		LP.box(r, Vector3(6, 2.6, 2.4), Vector3(0, 1.75, 0), Color("e6e2d6"))
		LP.box(r, Vector3(6.02, 0.3, 2.42), Vector3(0, 1.3, 0), Color("d0703a") if k == 0 else Color("4a8aa8"))
		LP.box(r, Vector3(1.4, 0.7, 2.45), Vector3(1.6, 2.2, 0), Color("6a8aa0"))
		LP.box(r, Vector3(0.7, 1.7, 0.05), Vector3(-1.0, 1.35, 1.22), Color("8a7a5a"))
		for x in [-2.0, 2.0]:
			for z in [-1.1, 1.1]:
				LP.cyl(r, 0.42, 0.3, Vector3(x, 0.42, z), DARK, Vector3(PI / 2, 0, 0), 10)
	# 遮阳篷 + 串灯 + 折叠椅 + 篝火
	LP.box(g, Vector3(4, 0.06, 2.4), Vector3(-3.0, 2.6, 2.2), Color("4a8a6a"), Vector3(-0.2, 0, 0))
	for x in [-4.8, -1.2]:
		LP.box(g, Vector3(0.06, 2.4, 0.06), Vector3(x, 1.2, 3.3), STEEL)
	_bulbs(g, Vector3(-4.8, 2.4, 3.3), Vector3(5, 2.6, 2.5), 12)
	for x in [0.5, 2.0]:
		LP.box(g, Vector3(0.5, 0.06, 0.5), Vector3(x, 0.45, 4.8), Color("3a6aa8"))
		LP.box(g, Vector3(0.5, 0.5, 0.06), Vector3(x, 0.7, 4.55), Color("3a6aa8"))
	_fire(g, Vector3(1.3, 0, 5.8))
	return Vector3(-1.0, 0, 3.4)

static func _junkyard(g: Node3D, rng: RandomNumberGenerator) -> Vector3:
	var fence := Color("8a8070")
	for k in 7:
		if k == 3:
			continue   # 门口
		LP.box(g, Vector3(2.0, 2.4, 0.08), Vector3(-6 + k * 2.0, 1.2, 4.6), fence.darkened(rng.randf() * 0.3), Vector3(0, 0, rng.randf_range(-0.05, 0.05)))
	for s in [-1, 1]:
		LP.box(g, Vector3(0.08, 2.4, 9), Vector3(s * 7, 1.2, 0), fence)
	# 压扁的车堆
	var cols := [Color("a8432e"), Color("3a6aa8"), Color("d8a23c"), Color("6a8a5a"), Color("8a8a82")]
	for st in [Vector3(-4, 0, -1), Vector3(-0.5, 0, -2.5), Vector3(3.5, 0, -0.5)]:
		for h in rng.randi_range(3, 5):
			var cc := Node3D.new()
			cc.position = st + Vector3(rng.randf_range(-0.2, 0.2), h * 0.62, 0)
			cc.rotation = Vector3(0, rng.randf_range(-0.2, 0.2), rng.randf_range(-0.04, 0.04))
			g.add_child(cc)
			var col: Color = cols[rng.randi() % 5].darkened(0.15)
			LP.box(cc, Vector3(3.4, 0.32, 1.6), Vector3(0, 0.25, 0), col)
			LP.box(cc, Vector3(1.7, 0.16, 1.45), Vector3(-0.2, 0.48, 0), Color("2a3036"))
			LP.box(cc, Vector3(1.6, 0.06, 1.5), Vector3(-0.2, 0.58, 0), col.lightened(0.08))
			LP.box(cc, Vector3(rng.randf_range(0.4, 1.0), 0.2, 1.62), Vector3(rng.randf_range(-1.2, 1.2), 0.25, 0), RUST)
			for x in [-1.1, 1.1]:
				LP.cyl(cc, 0.22, 1.64, Vector3(x, 0.16, 0), DARK, Vector3(PI / 2, 0, 0), 8)
			for z in [-0.5, 0.5]:
				LP.box(cc, Vector3(0.04, 0.12, 0.3), Vector3(1.71, 0.28, z), Color("e0d8b8"))
	# 吊车 + 磁盘
	var cr := Vector3(5, 0, 2.5)
	LP.box(g, Vector3(2.2, 1.2, 1.8), cr + Vector3(0, 0.6, 0), Color("c8a030"))
	LP.box(g, Vector3(0.3, 6.5, 0.3), cr + Vector3(0, 4.0, 0), Color("c8a030"), Vector3(0, 0, 0.5))
	var sp := Spin.new()
	sp.position = cr + Vector3(-3.1, 7.0, 0)
	sp.axis = Vector3(0, 0, 1)
	sp.speed = 1.2
	sp.swing = true
	g.add_child(sp)
	LP.box(sp, Vector3(0.04, 2.5, 0.04), Vector3(0, -1.25, 0), DARK)
	LP.cyl(sp, 0.7, 0.3, Vector3(0, -2.6, 0), Color("4a4440"), Vector3.ZERO, 10)
	return Vector3(0, 0, 5.2)

static func _lab(g: Node3D) -> Vector3:
	LP.box(g, Vector3(10, 4, 7), Vector3(0, 2, 0), Color("e6e2d6"))
	for k in 10:
		LP.box(g, Vector3(1.0, 0.4, 7.05), Vector3(-4.5 + k, 0.3, 0), Color("e8c030") if k % 2 == 0 else DARK)   # 警示条
	LP.box(g, Vector3(1.6, 2.6, 0.1), Vector3(0, 1.3, 3.52), Color("4a5a6a"))
	for x in [-3.2, 3.2]:
		LP.box(g, Vector3(2.0, 1.0, 0.06), Vector3(x, 2.4, 3.52), Color("3a6a7a"))
	# 观测圆顶
	LP.cyl(g, 2.0, 0.8, Vector3(-2, 4.4, -1), Color("c8c4b8"), Vector3.ZERO, 14)
	LP.ball(g, 2.0, Vector3(-2, 4.8, -1), Color("d8d8d0"), Vector3(1, 0.85, 1), 0.0, 14)
	LP.box(g, Vector3(0.6, 2.2, 0.1), Vector3(-2, 5.6, 0.5), DARK, Vector3(-0.6, 0, 0))
	# 天线 + 红灯
	LP.cyl(g, 0.06, 5, Vector3(3.5, 6.5, -2), STEEL, Vector3.ZERO, 6)
	LP.ball(g, 0.15, Vector3(3.5, 9.1, -2), Color("e04a3a"), Vector3.ONE, 5.0, 6)
	LP.box(g, Vector3(2.0, 0.5, 0.12), Vector3(0, 3.4, 3.55), Color("e8c030"))   # ☢ 牌子
	return Vector3(0, 0, 4.2)

static func _camp(g: Node3D) -> Vector3:
	# 铁皮 + 木桩围墙，门口敞开
	var mats := [Color("8a8070"), Color("7a5a3c"), Color("a87a52"), Color("6a7a7a")]
	for k in 12:
		var a := k * TAU / 12.0 + PI / 2.0
		if k == 0 or k == 11:
			continue   # 正面敞开的大门
		var p := Vector3(cos(a) * 7.5, 1.3, sin(a) * 5.5)
		LP.box(g, Vector3(3.8, 2.6, 0.12), p, mats[k % 4], Vector3(0, -a + PI / 2.0, 0))
	for x in [-1.9, 1.9]:
		LP.box(g, Vector3(0.3, 3.4, 0.3), Vector3(x, 1.7, 5.4), WOOD)
	# 帐篷
	for tp in [Vector3(-3.5, 0, -1.5), Vector3(3.0, 0, -2.0), Vector3(-0.5, 0, -3.5)]:
		LP.box(g, Vector3(2.2, 0.08, 2.0), tp + Vector3(0, 0.9, 0.55), Color("8a7a52"), Vector3(-0.75, 0, 0))
		LP.box(g, Vector3(2.2, 0.08, 2.0), tp + Vector3(0, 0.9, -0.55), Color("7a6a42"), Vector3(0.75, 0, 0))
	# 瞭望台 + 旗
	var tw := Vector3(5.5, 0, 2.5)
	for x in [-0.6, 0.6]:
		LP.box(g, Vector3(0.14, 4, 0.14), tw + Vector3(x, 2, 0), WOOD)
	LP.box(g, Vector3(1.8, 0.12, 1.6), tw + Vector3(0, 4, 0), WOOD)
	_person(g, tw + Vector3(0, 4.06, 0), Color("6a7a4a"), PI / 2)
	LP.cyl(g, 0.05, 4, Vector3(-5.5, 3, 0), STEEL, Vector3.ZERO, 6)
	LP.box(g, Vector3(1.4, 0.8, 0.04), Vector3(-4.8, 4.5, 0), Color("d8a23c"))
	# 篝火、走动的人、串灯
	_fire(g, Vector3(0, 0, 1.0))
	_person(g, Vector3(-1.4, 0, 1.6), Color("a0522d"), 0.4)
	_person(g, Vector3(1.3, 0, 0.3), Color("3a6aa8"), 2.4)
	_person(g, Vector3(0.6, 0, 3.4), Color("8a3a5a"), -1.3)
	_bulbs(g, Vector3(-1.9, 3.2, 5.4), Vector3(1.9, 3.2, 5.4), 8)
	return Vector3(0, 0, 4.5)

static func _pod(g: Node3D) -> Vector3:
	# 焦土 + 土堆
	LP.cyl(g, 7, 0.04, Vector3(0, 0.02, 0), Color("3a2a22"), Vector3.ZERO, 14)
	LP.ball(g, 3.6, Vector3(0, -1.4, -0.5), Color("8a6a4a"), Vector3(1.4, 0.7, 1.1), 0.0, 10)
	# 斜插在土里的发光金属舱
	var pod := Node3D.new()
	pod.position = Vector3(0, 1.6, -0.5)
	pod.rotation = Vector3(0.4, 0.3, -0.5)
	g.add_child(pod)
	LP.cyl(pod, 1.3, 3.6, Vector3.ZERO, Color("6a6a7a"), Vector3.ZERO, 10)
	LP.ball(pod, 1.3, Vector3(0, 1.8, 0), Color("7a7a8a"), Vector3.ONE, 0.0, 10)
	for y in [-0.8, 0.4, 1.4]:
		LP.cyl(pod, 1.33, 0.08, Vector3(0, y, 0), Color("73eff7"), Vector3.ZERO, 10, -1.0, 3.0)   # 发光接缝
	LP.box(pod, Vector3(1.0, 1.4, 0.2), Vector3(0, 0.3, 1.25), Color("1a1a2a"))   # 打开的舱门
	LP.box(pod, Vector3(0.8, 1.2, 0.05), Vector3(0, 0.3, 1.38), Color("c27bd6"), Vector3.ZERO, 2.0)
	# 水晶
	for k in 7:
		var a := k * 0.9
		var p := Vector3(cos(a) * (2.5 + k * 0.3), 0, sin(a) * (2.0 + k * 0.2) + 1.0)
		var h := 0.6 + (k % 3) * 0.5
		LP.cyl(g, 0.22, h, p + Vector3(0, h / 2.0, 0), Color("c27bd6") if k % 2 == 0 else Color("73eff7"), Vector3(0.2 * (k % 3 - 1), 0, 0.25 * (k % 2 * 2 - 1)), 5, 0.0, 2.5)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 2.5, 1.5)
	l.light_color = Color("a0c8ff")
	l.omni_range = 9.0
	l.light_energy = 1.5
	g.add_child(l)
	_smoke(g, Vector3(0.5, 2.5, 0), Color(0.85, 0.9, 1.0, 0.35), 0.8)   # 蒸汽
	return Vector3(0, 0, 3.2)
