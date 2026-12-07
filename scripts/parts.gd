# 改装件的低多边形外观。build() 返回一个节点，放在挂载点的位置上。
# 武器会带两个标记：meta "yaw" = 会转向目标的炮身节点，meta "muzzle" = 炮口在炮身里的位置
extends RefCounted

const LP = preload("res://scripts/lp.gd")
const Parts2 = preload("res://scripts/parts2.gd")
const MK = preload("res://scripts/meshkit.gd")
const Art = preload("res://scripts/veh_art.gd")
const OLD := ["mg", "shotgun", "cannon", "flamer", "ram", "plow", "plate", "spikes", "light", "solar", "tank", "rack"]

const GUN := Color("2e2a26")
const OLIVE := Color("5e6a4a")
const STEEL := Color("807b70")
const STEEL2 := Color("565049")
const RUST := Color("8a5a3a")

static func build(id: String, kind: String, side: int) -> Node3D:
	var r := Node3D.new()
	# 车侧改装件：绕 y 转，让「往外」朝向车外（改装件都按「往外 = +Z」来画）
	if kind == "side" and side < 0:
		r.rotation.y = PI
	# 引擎、轮胎、底盘不在车外挂东西（效果和外观由车自己处理）
	if kind in ["engine", "tires", "chassis", "space"]:
		return r
	# 第 8 步新加的改装件在 parts2.gd 里画
	if kind == "heavy":
		kind = "roof"   # 炮车的重型挂点：和车顶一样的画法
	if not (id in OLD):
		Parts2.make(r, id, kind)
		var alien := r.find_children("*", "MeshInstance3D", true, false).any(func(q): return q.material_override is StandardMaterial3D and q.material_override.emission_enabled)
		MK.bake(r, "part|" + id + "|" + kind, "c" if alien else "p")   # 高科技的干净发亮，别的旧旧的
		return r
	match id:
		"mg":
			_base(r, kind)
			var y := _yaw(r, kind)
			_mk(y, id, func(m):
				_cradle(m, OLIVE)
				m.box(_v(0.52, 0.17, 0.2), _v(-0.04, 0.22, 0), GUN, "m", Vector3.ZERO, 0.02)   # 机匣
				m.box(_v(0.2, 0.05, 0.16), _v(-0.02, 0.325, 0), Color("3e3933"), "m", Vector3.ZERO, 0.012)
				for z in [-0.055, 0.055]:   # 双管：散热套 + 消焰器
					m.cyl(0.042, 0.46, _v(0.44, 0.23, z), Color("45403a"), "m", X, 8)
					for k in 5:
						m.cyl(0.046, 0.022, _v(0.28 + k * 0.08, 0.23, z), Color("1c1a18"), "m", X, 8)
					m.cyl(0.022, 0.4, _v(0.84, 0.23, z), GUN, "m", X, 7)
					m.cyl(0.024, 0.1, _v(1.06, 0.23, z), Color("6a5f50"), "m", X, 8, 0.04)
				_ammo(m, _v(-0.04, 0.12, 0.27))
				for k in 6:   # 弹链
					m.box(_v(0.075, 0.018, 0.026), _v(-0.02, 0.3 - absf(k - 2.5) * 0.012, 0.11 + k * 0.028), Color("c99a48"), "m", Vector3(0.2, 0, 0))
				_shield(m, 0.16, 0.6, 0.34)
				for s in [-1.0, 1.0]:   # 握把
					m.tube([_v(-0.3, 0.24, s * 0.06), _v(-0.4, 0.24, s * 0.09), _v(-0.4, 0.12, s * 0.09)], 0.016, Color("3a2c20"), "r", 6)
				)
			y.set_meta("muzzle", Vector3(1.1, 0.23, 0))
		"shotgun":
			_base(r, kind)
			var y := _yaw(r, kind)
			_mk(y, id, func(m):
				_cradle(m, Color("6a4a36"))
				m.box(_v(0.5, 0.24, 0.42), _v(-0.02, 0.22, 0), Color("5c4a3a"), "p", Vector3.ZERO, 0.03)
				for z in [-0.13, 0.0, 0.13]:
					m.cyl(0.062, 0.74, _v(0.55, 0.25, z), Color("4a443d"), "m", X, 9)
					m.cyl(0.046, 0.02, _v(0.925, 0.25, z), Color("0e0d0c"), "r", X, 9)
					m.cyl(0.074, 0.05, _v(0.88, 0.25, z), RUST, "m", X, 9)
				for x in [0.36, 0.66]:
					m.box(_v(0.045, 0.17, 0.44), _v(x, 0.25, 0), STEEL, "m", Vector3.ZERO, 0.01)
				for k in 5:   # 插着的红色霰弹
					m.cyl(0.026, 0.09, _v(-0.16 + k * 0.075, 0.385, 0.1), Color("b03a2a"), "r", Vector3.ZERO, 7)
					m.cyl(0.028, 0.025, _v(-0.16 + k * 0.075, 0.35, 0.1), Color("c99a48"), "m", Vector3.ZERO, 7)
				m.box(_v(0.26, 0.05, 0.3), _v(-0.36, 0.16, 0), Color("6e4a2c"), "r", Vector3(0, 0, 0.3), 0.015)
				_shield(m, 0.2, 0.66, 0.3)
				)
			y.set_meta("muzzle", Vector3(0.95, 0.25, 0))
		"cannon":
			_base(r, kind)
			var y := _yaw(r, kind)
			_mk(y, id, func(m):
				var c := OLIVE.darkened(0.1)
				m.prism([Vector2(-0.48, 0.04), Vector2(0.4, 0.04), Vector2(0.46, 0.2), Vector2(0.28, 0.5), Vector2(-0.4, 0.5), Vector2(-0.52, 0.3)], -0.36, 0.36, c, "p", 0.07)   # 炮塔
				m.box(_v(0.14, 0.34, 0.36), _v(0.42, 0.31, 0), c.darkened(0.25), "p", Vector3.ZERO, 0.04)   # 炮盾
				m.cyl(0.125, 0.5, _v(0.66, 0.32, 0), Color("4a4a3c"), "p", X, 12)
				m.cyl(0.09, 0.9, _v(1.1, 0.32, 0), Color("3a382f"), "m", X, 12)
				m.box(_v(0.24, 0.2, 0.28), _v(1.5, 0.32, 0), Color("35322c"), "m", Vector3.ZERO, 0.04)   # 制退器
				for z in [-0.145, 0.145]:
					m.box(_v(0.06, 0.1, 0.01), _v(1.5, 0.32, z), Color("0e0d0c"), "r")
				m.cyl(0.07, 0.02, _v(1.62, 0.32, 0), Color("0e0d0c"), "r", X, 10)
				m.cyl(0.14, 0.05, _v(-0.14, 0.525, -0.1), c.lightened(0.06), "p", Vector3.ZERO, 12)   # 舱盖
				m.box(_v(0.1, 0.03, 0.03), _v(-0.14, 0.565, -0.1), STEEL, "m")
				_ammo(m, _v(-0.3, 0.5, 0.2))
				for k in 3:   # 绑在侧面的炮弹
					m.cyl(0.045, 0.26, _v(-0.26 + k * 0.13, 0.28, 0.42), Color("c99a48"), "m", Vector3.ZERO, 9)
					m.cyl(0.045, 0.1, _v(-0.26 + k * 0.13, 0.46, 0.42), Color("6a5f50"), "m", Vector3.ZERO, 9, 0.0)
				m.box(_v(0.44, 0.04, 0.12), _v(-0.13, 0.3, 0.42), Color("6e5a3a"), "r")
				for k in 3:   # 战绩：刷的白道
					m.box(_v(0.02, 0.1, 0.012), _v(-0.05 + k * 0.05, 0.3, -0.362), Color("ddd3b8"), "r")
				)
			y.set_meta("muzzle", Vector3(1.6, 0.32, 0))
		"flamer":
			var y := _yaw(r, kind)
			var tz := 0.2 if kind != "side" else 0.0
			_mk(y, id + kind, func(m):
				for k in 2:
					var p := _v(-0.16 - 0.0 * k, 0.02, tz + (k - 0.5) * 0.24)
					m.cyl(0.11, 0.46, p, Color("96402c") if k == 0 else Color("7c6a4a"), "p", Vector3.ZERO, 12)
					m.ball(0.11, p + _v(0, 0.23, 0), Color("96402c") if k == 0 else Color("7c6a4a"), "p", _v(1, 0.5, 1), 12)
					m.cyl(0.03, 0.08, p + _v(0, 0.31, 0), STEEL, "m", Vector3.ZERO, 8)
					m.cyl(0.115, 0.03, p + _v(0, 0.1, 0), GUN, "m", Vector3.ZERO, 12)
				m.tube([_v(-0.16, 0.34, tz - 0.12), _v(0.02, 0.38, tz * 0.6), _v(0.12, 0.2, 0.0), _v(0.14, 0.08, 0)], 0.02, Color("1c1a18"), "r", 6)
				m.box(_v(0.3, 0.12, 0.12), _v(0.16, 0.05, 0), Color("4a443d"), "m", Vector3.ZERO, 0.02)
				m.cyl(0.035, 0.5, _v(0.5, 0.05, 0), GUN, "m", X, 8)
				m.cyl(0.05, 0.14, _v(0.72, 0.05, 0), Color("6a4a34"), "m", X, 10, 0.085)
				for k in 4:
					m.cyl(0.052, 0.02, _v(0.36 + k * 0.07, 0.05, 0), STEEL, "m", X, 8)
				m.tube([_v(0.3, 0.12, 0), _v(0.62, 0.15, 0), _v(0.8, 0.12, 0)], 0.01, Color("b08040"), "m", 5)
				)
			LP.ball(y, 0.045, Vector3(0.84, 0.1, 0), Color("ff9a30"), Vector3.ONE, 4.0, 6)  # 长明火
			y.set_meta("muzzle", Vector3(0.85, 0.05, 0))
		"ram":
			_mk(r, id, func(m):
				for z in [-0.75, 0.75]:
					m.tube([_v(0, -0.05, z), _v(0.6, 0.0, z)], 0.07, STEEL2, "m", 8)
					m.tube([_v(0, 0.25, z * 0.8), _v(0.62, 0.02, z)], 0.04, STEEL2, "m", 7)
				m.tube([_v(0.36, 0.0, -1.06), _v(0.68, 0.0, -0.86), _v(0.72, 0.0, 0.86), _v(0.36, 0.0, 1.06)], 0.085, STEEL, "p", 9)
				m.tube([_v(0.4, 0.36, -0.98), _v(0.66, 0.36, -0.76), _v(0.66, 0.36, 0.76), _v(0.4, 0.36, 0.98)], 0.06, STEEL, "p", 8)
				for z in [-0.6, -0.2, 0.2, 0.6]:
					m.tube([_v(0.7, 0.0, z), _v(0.66, 0.36, z)], 0.04, STEEL2, "m", 7)
				for k in 5:   # 尖刺：磨尖的钢筋
					m.cyl(0.05, 0.34, _v(0.92, 0.0, -0.7 + k * 0.35), Color("b0a894"), "m", Vector3(0, 0, -PI / 2), 6, 0.0)
				for z in [-0.84, 0.84]:
					m.box(_v(0.19, 0.19, 0.1), _v(0.7, 0.0, z), Color("c8982e"), "p", Vector3.ZERO, 0.02)
				)
		"plow":
			_mk(r, id, func(m):
				for z in [-0.6, 0.6]:
					m.box(_v(0.6, 0.12, 0.12), _v(0.25, -0.1, z), GUN, "m", Vector3.ZERO, 0.02)
					m.tube([_v(0, 0.25, z), _v(0.35, 0.12, z)], 0.055, Color("c8982e"), "p", 8)
					m.tube([_v(0.35, 0.12, z), _v(0.6, 0.02, z)], 0.032, Color("c8c4b8"), "m", 8)
				var c := Color("b88f30")
				for s in [-1.0, 1.0]:   # V 形推土铲：弯的铲面 + 加强筋 + 钢刃
					var old: Transform3D = m.xf
					m.xf = Transform3D(Basis(Vector3.UP, s * -0.28), _v(0.86, 0, 0))
					var za: float = 0.0 if s > 0 else -1.34
					for q in [[0.3, 0.5, 0.06, 0.02], [0.02, 0.32, -0.02, 0.06], [-0.3, 0.04, 0.02, -0.02], [-0.44, -0.28, 0.1, 0.02]]:
						m.prism([Vector2(q[3] - 0.04, q[0]), Vector2(q[3] + 0.02, q[0]), Vector2(q[2] + 0.02, q[1]), Vector2(q[2] - 0.04, q[1])], za, za + 1.34, c, "p")
					m.box(_v(0.07, 0.1, 1.34), _v(0.1, -0.42, za + 0.67), Color("8d877a"), "m", Vector3(0, 0, -0.5), 0.01)
					for k in 4:
						m.box(_v(0.05, 0.84, 0.04), _v(-0.06, 0.02, za + 0.2 + k * 0.32), c.darkened(0.35), "p")
					for k in 4:
						m.box(_v(0.016, 0.16, 0.13), _v(0.065, 0.4, za + 0.24 + k * 0.3), GUN, "p", Vector3(0.6, 0, -0.2))
					m.xf = old
				)
		"plate":
			_mk(r, id + kind, func(m):
				match kind:
					"side":
						_plates(m, [[-1.02, 0.96, -0.1, STEEL], [-0.06, 0.92, -0.06, Color("6f685c")], [0.95, 1.0, -0.12, STEEL.lerp(RUST, 0.4)]])
						m.box(_v(0.5, 0.1, 0.02), _v(0.95, 0.2, 0.07), Color("181614"), "r")
						m.box(_v(0.56, 0.03, 0.05), _v(0.95, 0.27, 0.085), STEEL2, "m")
					"front":
						m.box(_v(0.06, 0.5, 1.9), _v(0.02, 0.1, 0), STEEL, "p", Vector3(0, 0, 0.1), 0.015)
						m.box(_v(0.05, 0.34, 1.5), _v(0.06, 0.4, 0), STEEL.lerp(RUST, 0.35), "p", Vector3(0, 0, 0.35), 0.015)
						for k in 8:
							for yy in [-0.08, 0.28]:
								m.box(_v(0.03, 0.04, 0.04), _v(0.06, yy, -0.84 + k * 0.24), Color("b4ab98"), "m")
					_:
						m.box(_v(0.06, 1.2, 0.94), _v(-0.02, 0.1, -0.49), STEEL, "p", Vector3.ZERO, 0.015)
						m.box(_v(0.06, 1.1, 0.96), _v(-0.02, 0.12, 0.5), STEEL.lerp(RUST, 0.35), "p", Vector3(0.02, 0, 0), 0.015)
						m.box(_v(0.02, 0.1, 0.5), _v(-0.06, 0.42, 0.5), Color("181614"), "r")
						for k in 4:
							for z in [-0.9, -0.08, 0.1, 0.9]:
								m.box(_v(0.03, 0.04, 0.04), _v(-0.06, -0.34 + k * 0.3, z), Color("b4ab98"), "m")
				)
		"spikes":
			var n := Node3D.new()
			if kind == "rear":
				n.rotation.y = -PI / 2  # 车尾：往外 = -X
			r.add_child(n)
			_mk(n, id + kind, func(m):
				var w := 2.6 if kind == "side" else 1.9
				for yy in [-0.42, 0.02]:
					m.box(_v(w, 0.14, 0.07), _v(0, yy, 0.02), Color("5d554b"), "p", Vector3.ZERO, 0.015)
					var cnt := 9 if kind == "side" else 7
					for i in cnt:
						var x := -w / 2 + 0.14 + i * (w - 0.28) / (cnt - 1)
						m.cyl(0.055, 0.28 + 0.1 * ((i * 3) % 3) / 2.0, _v(x, yy, 0.2), Color("a8a08e"), "m", Vector3(PI / 2, 0, ((i % 3) - 1) * 0.12), 6, 0.0)
						m.cyl(0.07, 0.03, _v(x, yy, 0.06), RUST, "m", Vector3(PI / 2, 0, 0), 7)
				for x in [-0.4, 0.4]:
					m.box(_v(0.08, 0.66, 0.05), _v(x * w, -0.2, 0.0), STEEL2, "p")
				for k in int(w / 0.22):   # 缠着铁丝网
					m.cyl(0.11, 0.01, _v(-w / 2 + 0.12 + k * 0.22, -0.2, 0.08), STEEL2, "m", Vector3(0, 0.6, PI / 2), 8)
				)
		"light":
			_mk(r, id + "b", func(m):
				m.cyl(0.2, 0.06, _v(0, 0.03, 0), STEEL2, "m", Vector3.ZERO, 12)
				m.tube([_v(0, 0.06, -0.27), _v(0, 0.36, -0.27)], 0.02, STEEL2, "m", 6)
				m.tube([_v(0, 0.06, 0.27), _v(0, 0.36, 0.27)], 0.02, STEEL2, "m", 6)
				m.box(_v(0.06, 0.03, 0.58), _v(0, 0.07, 0), STEEL2, "m"))
			var head := Node3D.new()
			head.position.y = 0.35
			r.add_child(head)
			_mk(head, id + "h", func(m):
				m.cyl(0.12, 0.3, _v(-0.06, 0, 0), Color("4a4a3c"), "p", Vector3(0, 0, -PI / 2), 12, 0.23)
				m.cyl(0.24, 0.1, _v(0.14, 0, 0), Color("3c3a32"), "p", X, 14)
				m.cyl(0.2, 0.02, _v(0.2, 0, 0), Color("fff0c8"), "e3", X, 14)
				for k in [-0.08, 0.08]:
					m.box(_v(0.015, 0.018, 0.44), _v(0.225, k, 0), GUN, "m")
					m.box(_v(0.015, 0.44, 0.018), _v(0.225, 0, k), GUN, "m"))
			var sl := SpotLight3D.new()
			sl.position = Vector3(0.25, 0, 0)
			sl.rotation = Vector3(0, -PI / 2, 0)
			sl.rotate_object_local(Vector3.RIGHT, -0.25)
			sl.spot_range = 45.0
			sl.spot_angle = 18.0
			sl.light_color = Color("fff6e0")
			sl.light_energy = 0.0
			head.add_child(sl)
			r.set_meta("spot", sl)
			r.set_meta("head", head)
		"solar":
			_mk(r, id, func(m):
				for x in [-0.36, 0.36]:
					for z in [-0.5, 0.5]:
						m.tube([_v(x, 0, z), _v(x, 0.28 + x * 0.15, z)], 0.02, STEEL2, "m", 6)
				m.xf = Transform3D(Basis(Vector3(0, 0, 1), 0.15), _v(0, 0.3, 0))
				m.box(_v(1.18, 0.04, 1.62), Vector3.ZERO, STEEL, "p", Vector3.ZERO, 0.01)
				for i in 4:
					for j in 6:
						if i == 3 and j == 1:
							m.box(_v(0.26, 0.012, 0.24), _v(-0.42 + i * 0.28, 0.024, -0.65 + j * 0.26), Color("8a6f45"), "r", Vector3(0, 0.1, 0))   # 碎了一格，糊块胶带
							continue
						m.box(_v(0.26, 0.012, 0.24), _v(-0.42 + i * 0.28, 0.024, -0.65 + j * 0.26), Color("24385c").lightened(0.05 * ((i + j) % 3)), "c")
				m.xf = Transform3D.IDENTITY
				m.tube([_v(-0.5, 0.2, 0.6), _v(-0.6, 0.05, 0.5), _v(-0.6, 0.02, -0.2)], 0.014, Color("1c1a18"), "r", 5)
				)
		"tank":
			_mk(r, id + kind, func(m):
				var c := Color("96402c")
				if kind == "side":
					m.cyl(0.27, 1.3, _v(0, -0.35, 0.22), c, "p", X, 14)
					for e in [-1.0, 1.0]:
						m.ball(0.27, _v(e * 0.65, -0.35, 0.22), c, "p", _v(0.35, 1, 1), 14)
						m.cyl(0.285, 0.06, _v(e * 0.4, -0.35, 0.22), STEEL2, "m", X, 14)
						m.box(_v(0.06, 0.1, 0.3), _v(e * 0.4, -0.1, 0.04), STEEL2, "m")
					m.cyl(0.06, 0.07, _v(0.1, -0.06, 0.24), STEEL, "m", Vector3.ZERO, 9)
					m.box(_v(0.3, 0.16, 0.012), _v(0, -0.33, 0.495), Color("ddc89a"), "r", Vector3.ZERO)
					m.prism([Vector2(-0.06, -0.39), Vector2(0.06, -0.39), Vector2(0, -0.27)], 0.5, 0.508, Color("b03a2a"), "r")
				else:
					m.box(_v(0.08, 0.06, 1.4), _v(-0.1, -0.3, 0), STEEL2, "p")
					m.box(_v(0.5, 0.04, 1.4), _v(-0.3, -0.32, 0), STEEL2, "p")
					for z in [-0.4, 0.4]:
						var q := c if z < 0 else Color("6a6f4a")
						m.cyl(0.25, 0.78, _v(-0.32, 0.1, z), q, "p", Vector3.ZERO, 14)
						for yy in [-0.12, 0.14, 0.47]:
							m.cyl(0.262, 0.03, _v(-0.32, yy, z), q.darkened(0.25), "p", Vector3.ZERO, 14)
						m.cyl(0.05, 0.05, _v(-0.4, 0.51, z + 0.08), STEEL, "m", Vector3.ZERO, 8)
					m.tube([_v(0, 0.2, -0.72), _v(-0.6, 0.2, -0.6), _v(-0.6, 0.2, 0.6), _v(0, 0.2, 0.72)], 0.018, Color("8a6f45"), "r", 5)
				)
		"rack":
			_mk(r, id, func(m):
				for s in [-1.0, 1.0]:
					m.tube([_v(-0.6, 0.24, s * 0.88), _v(0.6, 0.24, s * 0.88)], 0.022, STEEL2, "m", 6)
					m.tube([_v(s * 0.6, 0.24, -0.88), _v(s * 0.6, 0.24, 0.88)], 0.022, STEEL2, "m", 6)
					m.tube([_v(-0.6, 0.06, s * 0.88), _v(0.6, 0.06, s * 0.88)], 0.018, STEEL2, "m", 6)
					for x in [-0.6, 0.0, 0.6]:
						m.tube([_v(x, 0, s * 0.88), _v(x, 0.24, s * 0.88)], 0.018, STEEL2, "m", 6)
				for k in 7:
					m.box(_v(0.09, 0.02, 1.76), _v(-0.54 + k * 0.18, 0.06, 0), Color("6f5236"), "r")
				Art._crate(m, _v(-0.25, 0.07, -0.45), _v(0.55, 0.42, 0.55), Color("7d5c3a"), 0.08)
				Art._crate(m, _v(0.25, 0.07, 0.35), _v(0.55, 0.32, 0.5), Color("5f6b46"), -0.1)
				Art._jerry(m, _v(0.35, 0.07, -0.3), Color("96402c"), PI / 2)
				Art._jerry(m, _v(0.35, 0.07, -0.5), Color("46647a"), PI / 2)
				Art._bag(m, _v(-0.3, 0.07, 0.42), _v(0.46, 0.5, 0.5), Color("7a6a4c"))
				m.tube([_v(-0.6, 0.24, -0.1), _v(-0.1, 0.5, -0.1), _v(0.6, 0.24, -0.1)], 0.013, Color("b89c66"), "r", 5)
				)
	return r

const X := Vector3(0, 0, PI / 2)   # 圆柱横过来指向 +x

static func _v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)

static func _mk(n: Node3D, key: String, fn: Callable) -> void:
	MK.make(n, "part|" + key, fn, 1.6, 0.6)

# 炮架：两边的叉臂 + 转盘上的螺丝
static func _cradle(m, c: Color) -> void:
	m.cyl(0.24, 0.06, _v(0, 0.03, 0), c.darkened(0.2), "p", Vector3.ZERO, 12)
	for s in [-1.0, 1.0]:
		m.prism([Vector2(-0.2, 0.04), Vector2(0.18, 0.04), Vector2(0.08, 0.32), Vector2(-0.08, 0.32)], s * 0.16 - 0.02, s * 0.16 + 0.02, c, "p", 0.006)
		m.cyl(0.045, 0.05, _v(0, 0.23, s * 0.18), STEEL, "m", Vector3(PI / 2, 0, 0), 8)

static func _ammo(m, p: Vector3) -> void:
	m.box(_v(0.28, 0.19, 0.16), p + _v(0, 0.095, 0), Color("5b5f3c"), "p", Vector3.ZERO, 0.015)
	m.box(_v(0.29, 0.03, 0.17), p + _v(0, 0.185, 0), Color("474b2e"), "p", Vector3.ZERO, 0.008)
	m.box(_v(0.12, 0.05, 0.165), p + _v(0, 0.09, 0), Color("c2a24a"), "r")

# 拼的防盾：左右两块斜钢板，中间留射击口
static func _shield(m, x: float, w: float, h: float) -> void:
	for s in [-1.0, 1.0]:
		var c := OLIVE.lightened(0.05) if s < 0 else Color("7b7468")
		m.box(_v(0.03, h, w * 0.4), _v(x - 0.02, 0.3, s * w * 0.34), c, "p", Vector3(0, s * 0.35, 0.16), 0.01)
		for yy in [-0.36, 0.36]:
			m.box(_v(0.05, 0.03, 0.03), _v(x - 0.02 - yy * h * 0.16, 0.3 + yy * h, s * w * 0.4), Color("b4ab98"), "m")
	m.box(_v(0.03, h * 0.3, w * 0.3), _v(x - 0.05, 0.3 + h * 0.42, 0), Color("6a604e"), "p", Vector3(0, 0, 0.16), 0.008)

# 侧面的大钢板：一块块拼，带铆钉
static func _plates(m, list: Array) -> void:
	for k in list.size():
		var q: Array = list[k]
		m.box(_v(q[1], 1.0, 0.05), _v(q[0], q[2], 0.03 + 0.012 * (k % 2)), q[3], "p", Vector3(0, 0, (k - 1) * 0.015), 0.014)
		for ex in [-1.0, 1.0]:
			for j in 4:
				m.box(_v(0.04, 0.04, 0.03), _v(q[0] + ex * (q[1] / 2 - 0.07), q[2] - 0.4 + j * 0.27, 0.065 + 0.012 * (k % 2)), Color("b4ab98"), "m")

# 底座（车侧的武器用支架伸出去）
static func _base(r: Node3D, kind: String) -> void:
	_mk(r, "base" + ("s" if kind == "side" else "r"), func(m):
		if kind == "side":
			m.box(_v(0.4, 0.05, 0.5), _v(0, 0.09, 0.28), STEEL2, "p", Vector3.ZERO, 0.012)
			for x in [-0.15, 0.15]:
				m.prism([Vector2(x - 0.02, -0.3), Vector2(x + 0.02, -0.3), Vector2(x + 0.02, 0.08), Vector2(x - 0.02, 0.08)], 0.0, 0.05, STEEL2, "p")
				m.tube([_v(x, -0.28, 0.04), _v(x, 0.07, 0.46)], 0.022, STEEL2, "m", 6)
		else:
			m.box(_v(0.86, 0.03, 0.86), _v(0, 0.012, 0), Color("5d574c"), "p", Vector3(0, 0.0, 0), 0.008)
			m.cyl(0.36, 0.1, _v(0, 0.07, 0), Color("454238"), "p", Vector3.ZERO, 16)
			m.cyl(0.31, 0.03, _v(0, 0.13, 0), STEEL, "m", Vector3.ZERO, 16)
			for k in 8:
				var a := k * TAU / 8.0 + 0.2
				m.cyl(0.022, 0.03, _v(cos(a) * 0.335, 0.13, sin(a) * 0.335), Color("b4ab98"), "m", Vector3.ZERO, 6)
			for x in [-0.37, 0.37]:
				for z in [-0.37, 0.37]:
					m.cyl(0.03, 0.03, _v(x, 0.035, z), Color("b4ab98"), "m", Vector3.ZERO, 6)
		)

static func _yaw(r: Node3D, kind: String) -> Node3D:
	var y := Node3D.new()
	y.position = Vector3(0, 0.14, 0.35) if kind == "side" else Vector3(0, 0.14, 0)
	if kind == "front" or kind == "rear":
		y.position = Vector3(0.1 if kind == "front" else -0.1, 0, 0)
	r.add_child(y)
	r.set_meta("yaw", y)
	return y
