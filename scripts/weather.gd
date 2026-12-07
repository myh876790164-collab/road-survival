# 天气：晴天 → 隔一阵来一场沙尘暴 / 暴雨 / 辐射风暴，慢慢变浓再慢慢散去
# 沙尘暴：看不远，武器射程 -40%
# 暴雨：路滑，车速 -20%；接雨水，水慢慢变多；会打雷
# 辐射风暴：怪物更多；主角在车外会被辐射掉血；绿色闪电
extends Node3D

const LP = preload("res://scripts/lp.gd")
const Regions = preload("res://scripts/regions.gd")

const KINDS := {
	"sand": {"name": "沙尘暴", "tip": "看不远，武器射程 -40%", "fog": 0.022, "fogc": Color("c8945a"), "light": 0.55, "sky": Color("c8945a")},
	"rain": {"name": "暴雨", "tip": "路滑车速 -20%，正在接雨水", "fog": 0.02, "fogc": Color("5a6470"), "light": 0.45, "sky": Color("4a525c")},
	"snow": {"name": "暴风雪", "tip": "看不远、路滑车速 -25%，主角在车外会冻伤", "fog": 0.013, "fogc": Color("dce6f0"), "light": 0.6, "sky": Color("c8d4e0")},
	"rad": {"name": "辐射风暴", "tip": "怪物变多，主角别下车！", "fog": 0.016, "fogc": Color("7a9a5a"), "light": 0.6, "sky": Color("4a7a30")},
}

var main: Node
var kind := ""          # 现在的天气（空 = 晴天）
var amount := 0.0       # 浓度 0~1（渐入渐出）
var wait := 90.0        # 晴天还剩多久
var dur := 0.0          # 这场天气还剩多久
var flash := 0.0        # 闪电亮度
var flash_cd := 2.9
var parts := {}         # 每种天气一套粒子

func _ready() -> void:
	parts.sand = [_sand_dust(), _sand_clumps()]
	parts.rain = [_rain(), _splash()]
	parts.rad = [_rad_dust(), _rad_mist()]
	parts.snow = [_snow(), _snow_mist()]
	wait = randf_range(50.0, 100.0)

# ---------------- 粒子 ----------------
func _mesh_mat(c: Color, unshaded := true, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = Color(c.r, c.g, c.b)
		m.emission_energy_multiplier = emit
	return m

func _emitter(amount_n: int, life: float, box: Vector3, mesh: Mesh) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount_n
	p.lifetime = life
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.mesh = mesh
	p.emitting = false
	add_child(p)
	return p

# 边缘柔和的圆形贴片（永远朝着镜头），做烟尘、雪花、光点
func _soft(size: float, c: Color, add := false) -> QuadMesh:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 64
	t.height = 64
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.albedo_color = c
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = m
	return q

func _fade(p: CPUParticles3D) -> void:   # 淡入淡出
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.75, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	p.color_ramp = g

func _sand_dust() -> CPUParticles3D:
	var bm := BoxMesh.new()
	bm.size = Vector3(0.45, 0.018, 0.018)
	bm.material = _mesh_mat(Color(0.98, 0.84, 0.6, 0.6))
	var p := _emitter(900, 1.6, Vector3(40, 6, 30), bm)
	p.direction = Vector3(-1, 0.05, 0.25)   # 风从车头方向往后吹
	p.spread = 5.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 26.0
	p.initial_velocity_max = 40.0
	return p

func _sand_clumps() -> CPUParticles3D:
	var p := _emitter(70, 3.2, Vector3(42, 2.5, 30), _soft(7.0, Color(0.85, 0.64, 0.4, 0.3)))
	p.direction = Vector3(-1, 0.06, 0.2)
	p.spread = 8.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 12.0
	p.initial_velocity_max = 20.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 2.0
	_fade(p)
	return p

func _rain() -> CPUParticles3D:
	var bm := BoxMesh.new()
	bm.size = Vector3(0.016, 0.8, 0.016)
	bm.material = _mesh_mat(Color(0.8, 0.87, 0.96, 0.4))
	var p := _emitter(2200, 0.7, Vector3(34, 1, 24), bm)
	p.direction = Vector3(-0.25, -1, 0.1)
	p.spread = 2.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 26.0
	p.initial_velocity_max = 32.0
	p.particle_flag_align_y = true
	return p

# 雨点打在地上溅起的小水花
func _splash() -> CPUParticles3D:
	var tm := TorusMesh.new()
	tm.inner_radius = 0.1
	tm.outer_radius = 0.125
	tm.rings = 10
	tm.ring_segments = 3
	tm.material = _mesh_mat(Color(0.85, 0.92, 1.0, 0.5))
	tm.material.vertex_color_use_as_albedo = true
	var p := _emitter(420, 0.35, Vector3(26, 0.0, 14), tm)
	p.direction = Vector3.UP
	p.spread = 0.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.0
	var c := Curve.new()
	c.add_point(Vector2(0, 0.15))
	c.add_point(Vector2(1, 1))
	p.scale_amount_curve = c
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.6
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = g
	return p

func _snow() -> CPUParticles3D:
	var p := _emitter(2000, 1.6, Vector3(36, 1, 26), _soft(0.2, Color(1, 1, 1, 1.0)))
	p.direction = Vector3(-0.8, -1, 0.3)   # 斜着横吹的雪
	p.spread = 12.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 18.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.7
	return p

func _snow_mist() -> CPUParticles3D:   # 贴着地面跑的雪雾
	var p := _emitter(50, 3.0, Vector3(42, 0.6, 28), _soft(6.0, Color(0.94, 0.97, 1.0, 0.3)))
	p.direction = Vector3(-1, 0.02, 0.25)
	p.spread = 6.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 17.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	_fade(p)
	return p

func _rad_dust() -> CPUParticles3D:
	var p := _emitter(600, 3.0, Vector3(40, 6, 30), _soft(0.34, Color(0.75, 1.0, 0.4, 1.0), true))
	p.direction = Vector3(-1, 0.3, 0.3)
	p.spread = 40.0
	p.gravity = Vector3(0, 0.3, 0)
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 8.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.6
	_fade(p)
	return p

func _rad_mist() -> CPUParticles3D:
	var p := _emitter(45, 4.0, Vector3(42, 1.5, 28), _soft(7.0, Color(0.5, 0.75, 0.25, 0.26)))
	p.direction = Vector3(-1, 0.05, 0.3)
	p.spread = 14.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 8.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.8
	_fade(p)
	return p

# 一道从天上劈到路边的闪电，0.25 秒后消失
func _bolt() -> void:
	get_tree().create_timer(0.35).timeout.connect(func(): main.snd.play("thunder"))
	var b := Node3D.new()
	add_child(b)
	b.global_position = main.car.global_position * Vector3(1, 0, 1) + Vector3(randf_range(-8, 30), 0, randf_range(-34, -16))
	var c := Color("d0ffa0") if kind == "rad" else Color("dceaff")
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 6.0
	var p := Vector3.ZERO
	while p.y < 34.0:
		var q := p + Vector3(randf_range(-1.6, 1.6), randf_range(1.6, 3.2), randf_range(-1.0, 1.0))
		_bolt_seg(b, p, q, 0.11, m)
		if randf() < 0.3:
			var f := q + Vector3(randf_range(-3, 3), -randf_range(1.0, 2.5), randf_range(-1, 1))
			_bolt_seg(b, q, f, 0.05, m)
			_bolt_seg(b, f, f + Vector3(randf_range(-1.5, 1.5), -1.5, 0), 0.03, m)
		p = q
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 8.0
	l.omni_range = 26.0
	l.position.y = 3.0
	b.add_child(l)
	LP.burst(main.fx, b.global_position + Vector3(0, 0.3, 0), Color("6a5a48"), 18, 7.0, 0.18)
	var tw := create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.25)
	tw.tween_callback(b.queue_free)

func _bolt_seg(b: Node3D, p: Vector3, q: Vector3, r: float, m: Material) -> void:
	var s := LP.cyl(b, r, p.distance_to(q), Vector3.ZERO, Color.WHITE, Vector3.ZERO, 5)
	s.material_override = m
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.transform = Transform3D(Basis(Quaternion(Vector3.UP, (q - p).normalized())), (p + q) / 2.0)

# ---------------- 外部查询 ----------------
func info() -> Dictionary:
	return KINDS.get(kind, {})

func range_mul() -> float:
	if kind == "snow":
		return 1.0 - 0.3 * amount
	return 1.0 - 0.4 * amount if kind == "sand" else 1.0

func speed_mul() -> float:
	if kind == "snow":
		return 1.0 - 0.25 * amount
	return 1.0 - 0.2 * amount if kind == "rain" else 1.0

func spawn_mul() -> float:
	return 1.0 + 0.8 * amount if kind == "rad" else 1.0

func status_text() -> String:
	if kind == "" or amount < 0.05:
		return "晴"
	return "%s（%s）" % [info().name, info().tip]

func start(k: String, instant := false) -> void:
	kind = k
	if main.chat:
		main.chat.on_weather(k)
	dur = randf_range(45.0, 90.0)
	if instant:
		amount = 1.0
	main.say("天气变了：" + KINDS[k].name + "！" + KINDS[k].tip)

# ---------------- 每帧 ----------------
func _process(dt: float) -> void:
	if kind == "":
		wait -= dt
		if wait <= 0.0:
			# 每个地区会来的天气不一样（冰封高原只有暴风雪）
			var reg: Dictionary = Regions.at(main.car.position.x / 1000.0)
			start(reg.weather.pick_random())
	else:
		dur -= dt
		if dur <= 0.0:
			amount = move_toward(amount, 0.0, dt / 6.0)
			if amount <= 0.0:
				main.say(KINDS[kind].name + "过去了")
				kind = ""
				wait = randf_range(70.0, 150.0)
		else:
			amount = move_toward(amount, 1.0, dt / 6.0)
	# 粒子跟着车走（发射区在车前方一点，风把它们往后吹）
	var car: Node3D = main.car
	for k in parts:
		for p in parts[k]:
			var on: bool = k == kind and amount > 0.25
			p.emitting = on
			var first: bool = p == parts[k][0]
			var y := 14.0 if first and (k == "rain" or k == "snow") else 3.0
			if k == "rain" and not first:
				y = 0.07 - car.global_position.y
			p.global_position = car.global_position + Vector3(14.0 if y != 0.07 else 6.0, y, 0)
	# 天气对资源 / 主角的影响
	if kind == "rain" and amount > 0.5:
		main.res.water += 0.06 * dt * amount
	if kind == "snow" and amount > 0.5 and car.hero.outside:
		car.hero.env_damage(1.0 * dt)   # 冻伤
	if kind == "rad" and amount > 0.5 and car.hero.outside:
		car.hero.env_damage(2.0 * dt)
	# 闪电（暴雨、辐射风暴）
	flash = maxf(0.0, flash - dt * 5.0)
	if (kind == "rain" or kind == "rad") and amount > 0.6:
		flash_cd -= dt
		if flash_cd <= 0.0:
			flash_cd = randf_range(3.0, 9.0)
			flash = 1.0
			_bolt()

# 给 main 的昼夜计算用：把天气叠到雾、光、天空上
func apply(env: Environment, sun: DirectionalLight3D, sky_mat: ProceduralSkyMaterial) -> void:
	if kind == "" or amount <= 0.0:
		return
	var w := info()
	var a := amount
	env.fog_density = lerpf(env.fog_density, w.fog, a)
	env.fog_light_color = env.fog_light_color.lerp(w.fogc, a * 0.8)
	sun.light_energy *= lerpf(1.0, w.light, a)
	sky_mat.sky_top_color = sky_mat.sky_top_color.lerp(w.sky.darkened(0.3), a * 0.7)
	sky_mat.sky_horizon_color = sky_mat.sky_horizon_color.lerp(w.sky, a * 0.7)
	env.ambient_light_energy *= lerpf(1.0, 0.8, a)
	if flash > 0.0:
		var fc := Color("d8ffb0") if kind == "rad" else Color("e8f0ff")
		env.ambient_light_color = env.ambient_light_color.lerp(fc, flash)
		env.ambient_light_energy += flash * 2.5
