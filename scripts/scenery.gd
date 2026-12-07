# 地面和小植被（让公路两边不空）：
# ground() 一段低多边形地形：路边是平的（怪和建筑站在上面），离路越远起伏越大，每个小三角颜色都差一点点；
# cover()  一大片草丛 / 碎石 / 小花（用 MultiMesh，一次画几百个也不卡）。
extends RefCounted

const LP = preload("res://scripts/lp.gd")
const FLAT := 25.0        # 离路中心这么远以内是平的
const FAR := 130.0

static var _noise: FastNoiseLite
static var _mat: StandardMaterial3D
static var _mesh := {}

# 每个地区：地形起伏高度、草 / 碎石的颜色和数量
const LOOK := {
	"desert": {"amp": 5.0, "grass": ["b89a52", "9a8a4a", "c8ac62"], "n": 70, "h": 0.5, "stone": ["b07a52", "c8946a"], "sn": 50},
	"ruins": {"amp": 3.0, "grass": ["7a8258", "8e8a60", "66704c"], "n": 110, "h": 0.5, "stone": ["9a948a", "7a766e"], "sn": 90},
	"forest": {"amp": 8.0, "grass": ["6a7440", "57632f", "8a7a42"], "n": 260, "h": 0.6, "stone": ["6a6658", "57544a"], "sn": 40, "dot": "d87a3a"},
	"rad": {"amp": 5.0, "grass": ["7c8a34", "96a03c", "5c6a2c"], "n": 150, "h": 0.55, "stone": ["6a6a52", "54543e"], "sn": 40, "dot": "d0ff60"},
	"ice": {"amp": 9.0, "grass": ["a8b8b0", "c8d4d0", "8a9c98"], "n": 50, "h": 0.4, "stone": ["b0c4d4", "8ea4b8"], "sn": 45},
	"alien": {"amp": 7.0, "grass": ["7a4a9a", "4a7a9a", "9a5ac0"], "n": 160, "h": 0.65, "stone": ["5a4a70", "463a5a"], "sn": 50, "dot": "73eff7"},
	# 副本
	"d_mine": {"amp": 0.0, "grass": ["8a6a48", "70563c", "a08058"], "n": 20, "h": 0.25, "stone": ["8a7660", "6a5846"], "sn": 170},
	"d_ghost": {"amp": 0.0, "grass": ["4a6a5c", "5c7a6a", "3e564e"], "n": 190, "h": 0.6, "stone": ["6a6e7c", "545866"], "sn": 90, "dot": "90ffc0"},
	"d_fort": {"amp": 0.0, "grass": ["a88a50", "8a7244", "b89a5c"], "n": 70, "h": 0.4, "stone": ["9a7a5a", "7a6048"], "sn": 110},
	"d_abase": {"amp": 0.0, "grass": ["8a4ac0", "4a7ac0", "b05ad8"], "n": 110, "h": 0.6, "stone": ["5c5480", "484068"], "sn": 60, "dot": "f070ff"},
}

static func noise() -> FastNoiseLite:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 77
		_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_noise.frequency = 0.022
		_noise.fractal_octaves = 2
	return _noise

# 世界坐标 (x, z) 的地面高度
static func height(x: float, z: float, amp: float) -> float:
	var f := clampf((absf(z) - FLAT) / 45.0, 0.0, 1.0)
	if f <= 0.0:
		return 0.0
	var v := noise().get_noise_2d(x, z) * 0.5 + 0.5
	return f * f * (3.0 - 2.0 * f) * v * v * amp * 1.8

static func vmat() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 1.0
	return _mat

# 一段地形（两边一起），x0 = 这一段在世界里的起点；amp 按世界位置算好传进来（两端各一个，接缝才对得上）
static func ground(n: Node3D, x0: float, ln: float, a0: float, a1: float, g1: Color, g2: Color, g3: Color) -> void:
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var nz := noise()
	var zs: Array = [5.4, 8.0, 11.0, 14.0, 18.0, 22.0, 26.0, 31.0, 36.0, 42.0, 49.0, 57.0, 67.0, 80.0, 100.0, FAR]
	var cols := 10
	var dx := ln / cols
	for s in [-1.0, 1.0]:
		for j in zs.size() - 1:
			for i in cols:
				var q: Array = []
				for c in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
					var lx: float = c[0] * dx
					var z: float = zs[c[1]] * s
					var wx := x0 + lx
					# 中间的点左右挪一点，三角形就不那么整齐（段两头的点不动，才接得上）
					var jx := 0.0
					var jz := 0.0
					if c[0] > 0 and c[0] < cols:
						jx = nz.get_noise_2d(wx * 37.0, z * 31.0) * dx * 0.5
					if c[1] > 0 and c[1] < zs.size() - 1:
						jz = nz.get_noise_2d(wx * 29.0 + 900.0, z * 41.0) * 1.6
					var pz := z + jz
					q.append(Vector3(lx + jx, height(wx + jx, pz, lerpf(a0, a1, lx / ln)) - 0.02, pz))
				for t in ([[0, 1, 2], [0, 2, 3]] if (i + j) % 2 == 0 else [[0, 1, 3], [1, 2, 3]]):
					var a: Vector3 = q[t[0]]
					var b: Vector3 = q[t[1]]
					var c2: Vector3 = q[t[2]]
					var nm := (c2 - a).cross(b - a).normalized()
					if nm.y < 0.0:
						nm = -nm
						var tmp := b
						b = c2
						c2 = tmp
					var m := (a + b + c2) / 3.0
					# 大色块（哪里偏深、哪里偏浅）+ 每个三角形自己一点点随机
					var v1 := nz.get_noise_2d((x0 + m.x) * 1.6 + 300.0, m.z * 1.6)
					var v2 := nz.get_noise_2d((x0 + m.x) * 60.0, m.z * 60.0)
					var col := g1.lerp(g2, clampf(v1 * 2.2, 0.0, 1.0)).lerp(g3, clampf(-v1 * 2.2, 0.0, 1.0))
					col = col.lightened(v2 * 0.07) if v2 > 0.0 else col.darkened(-v2 * 0.09)
					for p in [a, b, c2]:
						vs.append(p)
						ns.append(nm)
						cs.append(col)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = cs
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = vmat()
	n.add_child(mi)

# 一条铺面：一块块颜色略有深浅的方砖（gap = 砖缝宽）；z = 中线，w = 宽
static func paving(n: Node3D, rng: RandomNumberGenerator, ln: float, z: float, w: float, size: float, gap: float, c: Color, y: float) -> void:
	var nx := maxi(1, roundi(ln / size))
	var nz := maxi(1, roundi(w / size))
	var dx := ln / nx
	var dz := w / nz
	var tr: Array = []
	var dark := c.darkened(0.35)
	var b0 := Vector3(0, y - 0.015, z - w / 2)
	tr.append([b0, b0 + Vector3(ln, 0, 0), b0 + Vector3(ln, 0, w), dark])
	tr.append([b0, b0 + Vector3(ln, 0, w), b0 + Vector3(0, 0, w), dark])
	for i in nx:
		for j in nz:
			var v := rng.randf_range(-1.0, 1.0)
			if gap <= 0.0:
				v *= 0.45   # 没有砖缝 = 泥土地，深浅差别小一点
			var cc := c.lightened(v * 0.1) if v > 0.0 else c.darkened(-v * 0.14)
			var p := Vector3(i * dx + gap, y, z - w / 2 + j * dz + gap)
			var ex := Vector3(dx - gap * 2, 0, 0)
			var ez := Vector3(0, 0, dz - gap * 2)
			tr.append([p, p + ex, p + ex + ez, cc])
			tr.append([p, p + ex + ez, p + ez, cc.darkened(0.03)])
	var mi := MeshInstance3D.new()
	mi.mesh = _tri_mesh(tr)
	mi.material_override = vmat()
	n.add_child(mi)

# ---------------- 草丛、碎石、小花 ----------------
static func _tri_mesh(tris: Array) -> ArrayMesh:
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	for t in tris:
		for k in 3:
			vs.append(t[k])
			ns.append(Vector3.UP if t.size() < 5 else t[4])
			cs.append(t[3][k] if t[3] is Array else t[3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = cs
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am

# 一丛草：7 片往外倒的叶子，根部深、尖上浅
static func tuft() -> ArrayMesh:
	if not _mesh.has("tuft"):
		var tr: Array = []
		for k in 7:
			var a := k * TAU / 7.0 + (k % 3) * 0.3
			var d := Vector3(cos(a), 0, sin(a))
			var w := Vector3(-d.z, 0, d.x) * 0.07
			var h := 0.7 + (k * 37 % 10) * 0.04
			var r := d * 0.08
			var tip := d * (0.3 + (k % 2) * 0.15) + Vector3(0, h, 0)
			var dk := Color(0.72, 0.72, 0.72)
			tr.append([r - w, r + w, tip, [dk, dk, Color.WHITE]])   # 正反两面各一片（法线都朝上，背面才不会发黑）
			tr.append([r + w, r - w, tip, [dk, dk, Color.WHITE]])
		_mesh["tuft"] = _tri_mesh(tr)
	return _mesh["tuft"]

# 一块碎石：压扁的八面体
static func stone() -> ArrayMesh:
	if not _mesh.has("stone"):
		var top := Vector3(0.1, 0.55, 0)
		var ring: Array = []
		for k in 5:
			var a := k * TAU / 5.0
			ring.append(Vector3(cos(a) * (0.5 + (k % 2) * 0.15), 0.0 if k % 2 == 0 else 0.1, sin(a) * 0.5))
		var tr: Array = []
		for k in 5:
			var p: Vector3 = ring[k]
			var q: Vector3 = ring[(k + 1) % 5]
			var nm := (p - top).cross(q - top).normalized()
			if nm.y < 0.0:
				nm = -nm
			tr.append([top, p, q, Color.WHITE, nm])
			tr.append([top, q, p, Color.WHITE, nm])
		_mesh["stone"] = _tri_mesh(tr)
	return _mesh["stone"]

static func _cover_mat(emit: bool) -> StandardMaterial3D:
	var k := "cm%s" % emit
	if not _mesh.has(k):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 1.0
		if emit:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mesh[k] = m
	return _mesh[k]

static func _multi(n: Node3D, mesh: Mesh, xf: Array, cols: Array, emit := false, shadow := false) -> void:
	if xf.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for k in xf.size():
		mm.set_instance_transform(k, xf[k])
		mm.set_instance_color(k, cols[k])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _cover_mat(emit)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)

# clear = 不长草的方块 [x 中心, z 中心, 半宽, 半深]（建筑底下）
static func cover(n: Node3D, rng: RandomNumberGenerator, x0: float, ln: float, key: String, a0: float, a1: float, clear: Array) -> void:
	var L: Dictionary = LOOK[key]
	var gx: Array = []
	var gc: Array = []
	var sx: Array = []
	var sc: Array = []
	var dx: Array = []
	var dc: Array = []
	# 草一簇一簇地长，不是均匀撒
	var left: int = L.n
	while left > 0:
		var c := _spot(rng, ln, clear)
		for k in rng.randi_range(3, 9):
			left -= 1
			var p := c + Vector3(rng.randfn(0.0, 0.9), 0, rng.randfn(0.0, 0.9))
			if absf(p.z) < 7.8:
				continue
			p.x = clampf(p.x, 0.0, ln)
			p.y = height(x0 + p.x, p.z, lerpf(a0, a1, p.x / ln))
			var s := rng.randf_range(0.6, 1.3) * float(L.h)
			gx.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.2, s, s * 1.2)), p))
			gc.append(Color(L.grass[rng.randi() % 3]).lightened(rng.randf() * 0.12))
			if L.has("dot") and rng.randf() < 0.12:
				dx.append(Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.1, 0.18)), p + Vector3(0, s * 0.85, 0)))
				dc.append(Color(L.dot))
	for k in int(L.sn):
		var p := _spot(rng, ln, clear)
		p.y = height(x0 + p.x, p.z, lerpf(a0, a1, p.x / ln)) - 0.03
		var s := rng.randf_range(0.12, 0.45) * (1.8 if rng.randf() < 0.08 else 1.0)
		sx.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * rng.randf_range(0.9, 1.5), s, s)), p))
		sc.append(Color(L.stone[rng.randi() % 2]).darkened(rng.randf() * 0.15))
	_multi(n, tuft(), gx, gc, false, true)
	_multi(n, stone(), sx, sc, false, true)
	_multi(n, stone(), dx, dc, true)

static func _spot(rng: RandomNumberGenerator, ln: float, clear: Array) -> Vector3:
	for t in 6:
		var z := 8.0 + absf(rng.randfn(0.0, 11.0))
		var p := Vector3(rng.randf() * ln, 0, z if rng.randf() < 0.5 else -z)
		var ok := true
		for c in clear:
			if absf(p.x - c[0]) < c[2] and absf(p.z - c[1]) < c[3]:
				ok = false
		if ok:
			return p
	return Vector3(rng.randf() * ln, 0, 40.0)
