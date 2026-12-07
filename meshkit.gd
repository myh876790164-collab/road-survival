# 精细造型工具：把很多小零件合成一个网格（颜色写在顶点上），细节再多也只画几次，比 LP 一块一块拼省得多。
# 用法：MK.make(父节点, "缓存名字", func(m): m.box(…); m.tube(…), 底面离地多高) → 返回 [MeshInstance3D]（每种材质一个）
# 同一个缓存名字只算一次（别的车手、对战对手直接复用）。
# 材质：p 旧油漆（有锈斑）、c 干净的漆、m 金属、r 橡胶 / 布 / 木头（不反光）、g 车窗玻璃（半透明）、e1~e4 发光（数字 = 多亮）
extends RefCounted

static var _cache := {}
static var _mats := {}
static var _noise: FastNoiseLite

var buf := {}          # 材质 -> [顶点, 法线, 颜色]
var oy := 0.0          # 这一组零件的原点离地多高（算泥灰用）
var dirt := 1.0        # 泥灰浓度
var xf := Transform3D.IDENTITY   # 后面画的东西都经过它（画一整组歪着的东西时用）

static func make(parent: Node, key: String, fn: Callable, y0 := 0.0, dirty := 1.0) -> Array:
	if not _cache.has(key):
		var k = load("res://scripts/meshkit.gd").new()
		k.oy = y0
		k.dirt = dirty
		fn.call(k)
		_cache[key] = k.commit()
	var out: Array = []
	for e in _cache[key]:
		var mi := MeshInstance3D.new()
		mi.mesh = e[1]
		mi.material_override = mat(e[0])
		if e[0] == "g" or String(e[0]).begins_with("e"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("noshadow", true)
		parent.add_child(mi)
		out.append(mi)
	return out

func commit() -> Array:
	var out: Array = []
	for k in buf:
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = buf[k][0]
		a[Mesh.ARRAY_NORMAL] = buf[k][1]
		a[Mesh.ARRAY_COLOR] = buf[k][2]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.append([k, am])
	return out

# 把 LP 拼的一堆小方块 / 圆柱 / 球合成一个网格：自动磨圆棱角、加锈斑和灰，还省绘制。发光的、半透明的、有脚本的不动
static func bake(n: Node, key: String, paint := "p", y0 := 1.6) -> void:
	var ms: Array = []
	for c in n.get_children():
		if c is MeshInstance3D and c.get_child_count() == 0 and c.get_script() == null:
			var sm := c.material_override as StandardMaterial3D
			if sm and not sm.emission_enabled and sm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and (c.mesh is BoxMesh or c.mesh is CylinderMesh or c.mesh is SphereMesh):
				ms.append(c)
		else:
			bake(c, key + "/%d" % c.get_index(), paint, y0)
	if ms.is_empty():
		return
	make(n, key, func(m):
		for c in ms:
			m.xf = c.transform
			var cc: Color = c.material_override.albedo_color
			var k := paint
			if paint == "p" and cc.v < 0.28:
				k = "m"   # 黑铁
			if c.mesh is BoxMesh:
				var sz: Vector3 = c.mesh.size
				m.box(sz, Vector3.ZERO, cc, k, Vector3.ZERO, minf(0.03, minf(sz.x, minf(sz.y, sz.z)) * 0.22))
			elif c.mesh is CylinderMesh:
				m.cyl(c.mesh.bottom_radius, c.mesh.height, Vector3.ZERO, cc, k, Vector3.ZERO, maxi(10, c.mesh.radial_segments) if c.mesh.radial_segments > 5 else c.mesh.radial_segments, c.mesh.top_radius)
			else:
				m.ball(c.mesh.radius, Vector3.ZERO, cc, k, Vector3.ONE, maxi(10, c.mesh.radial_segments))
		m.xf = Transform3D.IDENTITY
		, y0, 0.6)
	for c in ms:
		n.remove_child(c)
		c.free()

# ================= 材质 =================
static func mat(k: String) -> StandardMaterial3D:
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	match k:
		"p":
			m.roughness = 0.78
			m.metallic = 0.12
			m.detail_enabled = true
			m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX
			m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
			m.detail_albedo = _rust_tex()
			m.uv2_triplanar = true
			m.uv2_scale = Vector3.ONE * 0.42
			m.uv2_triplanar_sharpness = 4.0
		"c":
			m.roughness = 0.45
			m.metallic = 0.3
		"m":
			m.roughness = 0.6
			m.metallic = 0.4
		"g":
			m.albedo_color.a = 0.5
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.12
			m.metallic = 0.5
		"r":
			m.roughness = 1.0
		_:
			m.roughness = 0.6
			m.emission_enabled = true
			m.emission = Color.WHITE
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color.WHITE * (0.8 + 0.6 * float(k.substr(1)))
			m.albedo_color.a = 1.0
	_mats[k] = m
	return m

# 锈斑贴图（透明底）：一块块掉漆露出的锈，外圈深、里面橙；加一点竖着流下来的锈水和浅色划痕
static func _rust_tex() -> ImageTexture:
	var n := 512
	var mk := func(sd: int, f: float, oct: int) -> Image:
		var q := FastNoiseLite.new()
		q.seed = sd
		q.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		q.frequency = f
		q.fractal_octaves = oct
		return q.get_seamless_image(n, n)
	var big: Image = mk.call(7, 0.006, 2)     # 哪一片爱生锈
	var det: Image = mk.call(33, 0.028, 5)    # 锈的碎边
	var run: Image = mk.call(21, 0.03, 2)     # 锈水
	var img := Image.create(n, n, true, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var m := big.get_pixel(x, y).r
			var d := det.get_pixel(x, y).r
			var v := m * 0.62 + d * 0.5
			var s := run.get_pixel(x, int(y * 0.09)).r   # 拉长 = 竖条
			var c := Color(0.36, 0.26, 0.19, 0.0)
			if v > 0.84:
				c = Color(0.36, 0.22, 0.14, 0.92).lerp(Color(0.46, 0.29, 0.17, 0.92), clampf((v - 0.84) * 9.0, 0.0, 1.0))
			elif v > 0.815:
				c = Color(0.27, 0.19, 0.14, 0.8)
			else:
				c.a = clampf((v - 0.66) * 1.5, 0.0, 0.22) + clampf((s - 0.62) * 0.9, 0.0, 0.24)
			if d < 0.16 and c.a < 0.2:
				c = Color(0.82, 0.79, 0.72, 0.2)   # 磨白
			img.set_pixel(x, y, c)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 46:   # 划痕
		var p := Vector2(rng.randf() * n, rng.randf() * n)
		var d := Vector2(1, rng.randf_range(-0.35, 0.35)) * 0.8
		for i in rng.randi_range(10, 34):
			p += d
			img.set_pixel(posmod(int(p.x), n), posmod(int(p.y), n), Color(0.8, 0.76, 0.68, 0.4))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

# ================= 基础 =================
static func col(c) -> Color:
	return c if c is Color else Color(c)

# 顶点颜色：越靠近地面泥灰越厚，边缘不整齐
func _tint(p: Vector3, c: Color, mk: String) -> Color:
	if dirt <= 0.0 or mk.begins_with("e"):
		return c
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.frequency = 0.9
	var y := p.y + oy
	var f := clampf((1.3 - y + _noise.get_noise_2d(p.x * 1.6, p.z + p.y * 0.4) * 0.9) / 1.0, 0.0, 1.0) * 0.72 * dirt
	if mk == "g":
		f *= 0.5
	var k := 1.0 + _noise.get_noise_3d(p.x * 1.3, p.y * 1.3, p.z * 1.3 + 40.0) * 0.14   # 颜色略有深浅
	if mk == "p":   # 太阳晒了很多年：褪色
		var g := c.get_luminance()
		c = c.lerp(Color(g * 1.04, g, g * 0.94), 0.2)
	return Color(c.r * k, c.g * k, c.b * k).lerp(Color("8f7150"), f)

func _b(mk: String) -> Array:
	if not buf.has(mk):
		buf[mk] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray()]
	return buf[mk]

# 一个凸多边形面，法线朝着离开 ctr 的方向
func face(pts: Array, ctr: Vector3, c: Color, mk: String) -> void:
	var b := _b(mk)
	var a: Vector3 = xf * pts[0]
	var ct := xf * ctr
	var q: Array = []
	for p in pts:
		q.append(xf * p)
	var nrm: Vector3 = (q[2] - a).cross(q[1] - a)
	if nrm.length_squared() < 1e-12 and q.size() > 3:
		nrm = (q[3] - a).cross(q[2] - a)
	if nrm.length_squared() < 1e-12:
		return
	nrm = nrm.normalized()
	var mid := Vector3.ZERO
	for p in q:
		mid += p
	mid /= q.size()
	if nrm.dot(mid - ct) < 0.0:
		nrm = -nrm
		q.reverse()
	var cs: Array = []
	for p in q:
		cs.append(_tint(p, c, mk))
	for i in range(1, q.size() - 1):
		for j in [0, i, i + 1]:
			b[0].append(q[j])
			b[1].append(nrm)
			b[2].append(cs[j])

# 一块平的四边形，切成小格（泥灰才有过渡）
func _grid(o: Vector3, u: Vector3, v: Vector3, ctr: Vector3, c: Color, mk: String) -> void:
	var nu := 1
	var nv := 1
	if mk == "p" and dirt > 0.0:
		nu = clampi(ceili(u.length() / 0.5), 1, 10)
		nv = clampi(ceili(v.length() / 0.4), 1, 6)
	for i in nu:
		for j in nv:
			var p := o + u * (float(i) / nu) + v * (float(j) / nv)
			face([p, p + u / nu, p + u / nu + v / nv, p + v / nv], ctr, c, mk)

# ================= 形状 =================
# 方块；bev = 倒角（棱角磨掉一点，受光更好看）
func box(size: Vector3, pos: Vector3, c, mk := "p", rot := Vector3.ZERO, bev := 0.0) -> void:
	var cc := col(c)
	var old := xf
	xf = xf * Transform3D(Basis.from_euler(rot), pos)
	var h := size / 2.0
	var ax := [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]
	var b := minf(bev, minf(h.x, minf(h.y, h.z)) * 0.9)
	for i in 3:
		var u: Vector3 = ax[(i + 1) % 3]
		var v: Vector3 = ax[(i + 2) % 3]
		var hu: float = h[(i + 1) % 3] - b
		var hv: float = h[(i + 2) % 3] - b
		for s in [-1.0, 1.0]:
			_grid(ax[i] * h[i] * s - u * hu - v * hv, u * hu * 2.0, v * hv * 2.0, Vector3.ZERO, cc, mk)
		if b > 0.0:
			for su in [-1.0, 1.0]:   # 沿着第 i 轴的四条棱
				for sv in [-1.0, 1.0]:
					var p1: Vector3 = u * su * (hu + b) + v * sv * hv
					var p2: Vector3 = u * su * hu + v * sv * (hv + b)
					var l: Vector3 = ax[i] * (h[i] - b)
					face([p1 - l, p1 + l, p2 + l, p2 - l], Vector3.ZERO, cc, mk)
	if b > 0.0:
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					face([Vector3(sx * h.x, sy * (h.y - b), sz * (h.z - b)), Vector3(sx * (h.x - b), sy * h.y, sz * (h.z - b)), Vector3(sx * (h.x - b), sy * (h.y - b), sz * h.z)], Vector3.ZERO, cc, mk)
	xf = old

# 把一个凸的侧面轮廓（x, y）沿 z 拉出厚度；bev = 两侧边缘往里收一点
func prism(pts: Array, z0: float, z1: float, c, mk := "p", bev := 0.0) -> void:
	var cc := col(c)
	var mid := Vector2.ZERO
	for p in pts:
		mid += p
	mid /= pts.size()
	var ctr := Vector3(mid.x, mid.y, (z0 + z1) / 2.0)
	var rings: Array = [[z0, bev], [z0 + bev, 0.0], [z1 - bev, 0.0], [z1, bev]] if bev > 0.0 else [[z0, 0.0], [z1, 0.0]]
	var rp: Array = []
	for r in rings:
		var a: Array = []
		for p in pts:
			var q: Vector2 = p
			if r[1] > 0.0:
				q = q + (mid - q).normalized() * float(r[1]) * 1.3
			a.append(Vector3(q.x, q.y, r[0]))
		rp.append(a)
	for k in rp.size() - 1:
		for i in pts.size():
			var j := (i + 1) % pts.size()
			face([rp[k][i], rp[k][j], rp[k + 1][j], rp[k + 1][i]], ctr, cc, mk)
	face(rp[0], ctr, cc, mk)
	face(rp[-1], ctr, cc, mk)

# 圆柱 / 圆台（默认竖着；rot 转方向）
func cyl(r: float, h: float, pos: Vector3, c, mk := "m", rot := Vector3.ZERO, segs := 10, top := -1.0) -> void:
	var cc := col(c)
	var old := xf
	xf = xf * Transform3D(Basis.from_euler(rot), pos)
	var r2 := r if top < 0.0 else top
	var lo: Array = []
	var hi: Array = []
	for i in segs:
		var a := i * TAU / segs
		lo.append(Vector3(cos(a) * r, -h / 2.0, sin(a) * r))
		hi.append(Vector3(cos(a) * r2, h / 2.0, sin(a) * r2))
	for i in segs:
		var j := (i + 1) % segs
		if r2 > 0.001 and r > 0.001:
			face([lo[i], lo[j], hi[j], hi[i]], Vector3.ZERO, cc, mk)
		elif r > 0.001:
			face([lo[i], lo[j], hi[i]], Vector3(0, -h * 0.4, 0), cc, mk)
		else:
			face([lo[i], hi[j], hi[i]], Vector3(0, h * 0.4, 0), cc, mk)
	if r > 0.001:
		face(lo, Vector3.ZERO, cc, mk)
	if r2 > 0.001:
		face(hi, Vector3.ZERO, cc, mk)
	xf = old

func ball(r: float, pos: Vector3, c, mk := "m", scl := Vector3.ONE, segs := 8) -> void:
	var cc := col(c)
	var rows := maxi(3, segs / 2)
	var pt := func(i: int, j: int) -> Vector3:
		var a := PI * i / rows
		var b := TAU * j / segs
		return pos + Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b)) * r * scl
	for i in rows:
		for j in segs:
			if i == 0:
				face([pt.call(0, 0), pt.call(1, j), pt.call(1, j + 1)], pos, cc, mk)
			elif i == rows - 1:
				face([pt.call(i, j), pt.call(i, j + 1), pt.call(rows, 0)], pos, cc, mk)
			else:
				face([pt.call(i, j), pt.call(i, j + 1), pt.call(i + 1, j + 1), pt.call(i + 1, j)], pos, cc, mk)

# 钢管 / 软管 / 绳子：沿着一串点走
func tube(pts: Array, r: float, c, mk := "m", segs := 6) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := b - a
		if d.length() < 0.001:
			continue
		var y := d.normalized()
		var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
		var old := xf
		xf = xf * Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0)
		cyl(r, d.length() + r * 0.8, Vector3.ZERO, c, mk, Vector3.ZERO, segs)
		xf = old

# 喷漆的字：贴在竖直的面上。face_z = 1 朝 +z、-1 朝 -z
func text(s: String, font: Font, h: float, pos: Vector3, c, face_z := 1.0, tilt := 0.0) -> void:
	if font == null:
		return
	var tm := TextMesh.new()
	tm.text = s
	tm.font = font
	tm.font_size = 32
	tm.pixel_size = h / 32.0
	tm.depth = 0.0
	tm.curve_step = 4.0
	var arr := tm.get_mesh_arrays()
	if arr.is_empty() or arr[Mesh.ARRAY_VERTEX] == null:
		return
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var bs := Basis.from_euler(Vector3(0, 0.0 if face_z > 0.0 else PI, 0)) * Basis.from_euler(Vector3(0, 0, tilt))
	var n := ix.size() if not ix.is_empty() else vs.size()
	for i in range(0, n - 2, 3):
		var t: Array = []
		for j in 3:
			t.append(bs * vs[ix[i + j] if not ix.is_empty() else i + j] + pos)
		face(t, t[0] - Vector3(0, 0, face_z), col(c), "r")
