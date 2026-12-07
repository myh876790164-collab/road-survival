# 低多边形小工具：用方块、圆柱快速拼 3D 模型（所有模型都用代码拼，不需要外部模型文件）
extends RefCounted

static var _mats := {}

static func col(c) -> Color:
	return c if c is Color else Color(c)

# 共用材质（同一种颜色只建一次，省内存）
static func mat(c, emit := 0.0) -> StandardMaterial3D:
	var cc := col(c)
	var key := cc.to_html() + "|" + str(emit)
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = cc
	m.roughness = 0.95
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = cc
		m.emission_energy_multiplier = emit
	_mats[key] = m
	return m

# 独立材质（需要单独变透明的部件用，比如车顶、车墙）
static func own_mat(c) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col(c)
	m.roughness = 0.95
	return m

static func box(parent: Node, size: Vector3, pos: Vector3, c, rot := Vector3.ZERO, emit := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat(c, emit)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

static func cyl(parent: Node, r: float, h: float, pos: Vector3, c, rot := Vector3.ZERO, segs := 8, top_r := -1.0, emit := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r
	cm.top_radius = r if top_r < 0.0 else top_r
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat(c, emit)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

static func ball(parent: Node, r: float, pos: Vector3, c, scl := Vector3.ONE, emit := 0.0, segs := 8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = segs
	sm.rings = maxi(3, segs / 2)
	mi.mesh = sm
	mi.material_override = mat(c, emit)
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi

# 可以摆动的关节（腿、胳膊）：返回关节节点，下面挂一根方块
static func limb(parent: Node, pivot: Vector3, size: Vector3, c, down := true) -> Node3D:
	var j := Node3D.new()
	j.position = pivot
	parent.add_child(j)
	box(j, size, Vector3(0, -size.y / 2.0 if down else size.y / 2.0, 0), c)
	return j

# 一次性的碎块爆散特效
static func burst(parent: Node, pos: Vector3, c, amount := 24, spd := 5.0, size := 0.14) -> void:
	var p := CPUParticles3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * size
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	bm.material = m
	p.mesh = bm
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.9
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = spd * 0.5
	p.initial_velocity_max = spd
	p.gravity = Vector3(0, -14, 0)
	p.angular_velocity_min = -400
	p.angular_velocity_max = 400
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	p.color = col(c)
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	parent.get_tree().create_timer(1.2).timeout.connect(p.queue_free)
