# 第 8 步新加的改装件外观（按 data.gd 里每个改装件的 look 来画）
# 车侧改装件「往外 = +Z」（parts.gd 已经把左侧转过来了）；车头「往外 = +X」；车尾「往外 = -X」
extends RefCounted

const LP = preload("res://scripts/lp.gd")
const D = preload("res://scripts/data.gd")
const Spin = preload("res://scripts/spin.gd")
const MK = preload("res://scripts/meshkit.gd")
const Art = preload("res://scripts/veh_art.gd")

const GUN := Color("2e2a26")
const STEEL := Color("8a8a82")
const DARK := Color("3a3a3a")

static func make(r: Node3D, id: String, kind: String) -> void:
	var p: Dictionary = D.PARTS[id]
	var look: String = p.get("look", "")
	if p.has("weapon"):
		_weapon(r, look, kind, p)
		return
	match kind:
		"front":
			if p.has("ram"):
				_ram(r, look)
			else:
				_armor_or_util(r, look, kind)
		"roof":
			_roof(r, look)
		_:
			_armor_or_util(r, look, kind)

# ---------------- 小工具 ----------------
static func _base(r: Node3D, kind: String, big := false) -> void:
	if kind == "side":
		LP.box(r, Vector3(0.4, 0.05, 0.5), Vector3(0, 0.07, 0.25), Color("565049"))
		for x in [-0.15, 0.15]:
			LP.box(r, Vector3(0.04, 0.5, 0.04), Vector3(x, -0.1, 0.22), Color("565049"), Vector3(0.85, 0, 0))
	elif kind == "roof":
		var q := 0.44 if big else 0.36
		LP.box(r, Vector3(q * 2.3, 0.03, q * 2.3), Vector3(0, 0.012, 0), Color("5d574c"))
		LP.cyl(r, q, 0.1, Vector3(0, 0.07, 0), Color("454238"), Vector3.ZERO, 16)
		LP.cyl(r, q * 0.86, 0.03, Vector3(0, 0.13, 0), Color("807b70"), Vector3.ZERO, 16)
		for k in 8:
			LP.box(r, Vector3(0.04, 0.03, 0.04), Vector3(cos(k * TAU / 8.0 + 0.2) * q * 0.93, 0.13, sin(k * TAU / 8.0 + 0.2) * q * 0.93), Color("b4ab98"))

static func _yaw(r: Node3D, kind: String) -> Node3D:
	var y := Node3D.new()
	y.position = Vector3(0, 0.14, 0.35) if kind == "side" else Vector3(0, 0.14, 0)
	if kind == "front" or kind == "rear":
		y.position = Vector3(0.15 if kind == "front" else -0.15, 0.1, 0)
	r.add_child(y)
	r.set_meta("yaw", y)
	return y

static func _barrel(y: Node3D, ln: float, th: float, pos: Vector3, c := GUN) -> void:
	LP.cyl(y, th, ln, pos + Vector3(ln / 2.0, 0, 0), c, Vector3(0, 0, PI / 2), 10)
	if ln > 0.5:   # 炮箍、炮口
		LP.cyl(y, th * 1.35, ln * 0.12, pos + Vector3(ln * 0.94, 0, 0), c.lightened(0.12), Vector3(0, 0, PI / 2), 10)
		LP.cyl(y, th * 1.25, 0.03, pos + Vector3(ln * 0.35, 0, 0), c.lightened(0.2), Vector3(0, 0, PI / 2), 10)

# 车侧 / 车头 / 车尾的平面坐标：u 沿着车身、v 往上、n 往外
static func _axes(kind: String) -> Array:
	match kind:
		"front":
			return [Vector3(0, 0, 1), Vector3.UP, Vector3(1, 0, 0)]
		"rear":
			return [Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0)]
	return [Vector3(1, 0, 0), Vector3.UP, Vector3(0, 0, 1)]

static func _pt(ax: Array, u: float, v: float, n: float) -> Vector3:
	return ax[0] * u + ax[1] * v + ax[2] * n

static func _sz(ax: Array, u: float, v: float, n: float) -> Vector3:
	var s: Vector3 = ax[0] * u + ax[1] * v + ax[2] * n
	return Vector3(absf(s.x), absf(s.y), absf(s.z))

# ---------------- 武器 ----------------
static func _weapon(r: Node3D, look: String, kind: String, p: Dictionary) -> void:
	var big := look == "turret" or look == "mortar" or look == "rail" or look == "rockets" or look.begins_with("h_")
	_base(r, kind, big)
	var y := _yaw(r, kind)
	var muzzle := Vector3(0.8, 0.2, 0)
	if look in ["hunt", "harpoon", "ballista", "pipe"]:   # 立柱 + 叉架，不然枪像浮在半空
		LP.cyl(y, 0.05, 0.2, Vector3(0.02, 0.06, 0), STEEL)
		LP.box(y, Vector3(0.14, 0.05, 0.2), Vector3(0.02, 0.14, 0), Color("565049"))
		for z in [-0.09, 0.09]:
			LP.box(y, Vector3(0.1, 0.14, 0.025), Vector3(0.02, 0.2, z), Color("565049"))
	match look:
		"sling":
			LP.box(y, Vector3(0.3, 0.25, 0.3), Vector3(0, 0.12, 0), Color("6a4a32"))
			for z in [-0.15, 0.15]:
				LP.box(y, Vector3(0.06, 0.45, 0.06), Vector3(0.25, 0.4, z), Color("7a5a3c"), Vector3(0, 0, -0.3))
			LP.box(y, Vector3(0.03, 0.03, 0.3), Vector3(0.36, 0.6, 0), Color("c8433a"))
			muzzle = Vector3(0.4, 0.6, 0)
		"nail":
			LP.box(y, Vector3(0.45, 0.25, 0.3), Vector3(0.05, 0.15, 0), Color("e8c030"))
			_barrel(y, 0.35, 0.05, Vector3(0.28, 0.2, 0), DARK)
			muzzle = Vector3(0.65, 0.2, 0)
		"hunt":
			LP.box(y, Vector3(0.42, 0.09, 0.07), Vector3(0.1, 0.17, 0), Color("6a4a32"))
			LP.box(y, Vector3(0.34, 0.14, 0.06), Vector3(-0.25, 0.13, 0), Color("6a4a32"), Vector3(0, 0, 0.2))
			LP.cyl(y, 0.035, 0.26, Vector3(0.08, 0.31, 0), Color("1c1a18"), Vector3(0, 0, PI / 2), 8)   # 瞄准镜
			LP.box(y, Vector3(0.03, 0.05, 0.03), Vector3(0.08, 0.27, 0), STEEL)
			_barrel(y, 0.9, 0.035, Vector3(0.05, 0.22, 0))
			muzzle = Vector3(0.95, 0.22, 0)
		"pipe":
			LP.box(y, Vector3(0.4, 0.2, 0.4), Vector3(0, 0.1, 0), Color("6a5a4a"))
			_barrel(y, 0.8, 0.13, Vector3(0.0, 0.3, 0), Color("8a8a82"))
			LP.cyl(y, 0.15, 0.06, Vector3(0.8, 0.3, 0), Color("6a6a6a"), Vector3(0, 0, PI / 2), 8)
			muzzle = Vector3(0.85, 0.3, 0)
		"harpoon", "ballista":
			var c := Color("7a5a3c") if look == "harpoon" else Color("5a5a5a")
			LP.box(y, Vector3(0.7, 0.12, 0.12), Vector3(0.2, 0.2, 0), c)
			LP.box(y, Vector3(0.08, 0.06, 0.9 if look == "ballista" else 0.6), Vector3(0.45, 0.22, 0), c, Vector3(0, 0, 0))
			LP.box(y, Vector3(0.8, 0.03, 0.03), Vector3(0.45, 0.28, 0), Color("c8c4b8"))   # 搭着的叉 / 箭
			muzzle = Vector3(0.85, 0.28, 0)
		"twin":
			LP.box(y, Vector3(0.5, 0.3, 0.5), Vector3(0, 0.16, 0), Color("5e6a4a"))
			for z in [-0.08, 0.08]:
				_barrel(y, 0.9, 0.04, Vector3(0.2, 0.22, z))
			muzzle = Vector3(1.1, 0.22, 0)
		"acid":   # 酸液喷吐腺：一团紫绿色的肉囊 + 喷口
			LP.ball(y, 0.3, Vector3(0, 0.25, 0), Color("6a4a8a"), Vector3(1.2, 0.9, 1.0), 0.0, 8)
			LP.ball(y, 0.16, Vector3(-0.1, 0.42, 0.1), Color("9be05a"), Vector3.ONE, 2.0, 6)
			LP.cyl(y, 0.12, 0.45, Vector3(0.4, 0.28, 0), Color("8a5a7a"), Vector3(0, 0, -PI / 2), 8, 0.07)
			LP.ball(y, 0.07, Vector3(0.62, 0.28, 0), Color("a7f070"), Vector3.ONE, 3.0, 6)
			muzzle = Vector3(0.66, 0.28, 0)
		"bone":   # 骨刺炮：一节节骨头接成的长炮管
			LP.ball(y, 0.32, Vector3(-0.1, 0.25, 0), Color("6a4a8a"), Vector3(1.3, 0.8, 1.0), 0.0, 8)
			for k in 4:
				LP.cyl(y, 0.11 - k * 0.015, 0.3, Vector3(0.2 + k * 0.28, 0.32, 0), Color("e8dcc0") if k % 2 == 0 else Color("c8b898"), Vector3(0, 0, -PI / 2), 6)
			LP.cyl(y, 0.06, 0.3, Vector3(1.32, 0.32, 0), Color("f4ecd8"), Vector3(0, 0, -PI / 2), 5, 0.0)
			muzzle = Vector3(1.45, 0.32, 0)
		"photon":   # 光子炮：银白色流线炮管 + 一圈圈发光线圈
			LP.box(y, Vector3(0.5, 0.22, 0.32), Vector3(0, 0.16, 0), Color("d8dce4"))
			LP.cyl(y, 0.07, 0.9, Vector3(0.55, 0.2, 0), Color("c8ccd4"), Vector3(0, 0, -PI / 2), 8)
			for k in 3:
				LP.cyl(y, 0.1, 0.05, Vector3(0.3 + k * 0.22, 0.2, 0), Color("73eff7"), Vector3(0, 0, -PI / 2), 8, -1.0, 3.0)
			muzzle = Vector3(1.02, 0.2, 0)
		"gravc":   # 引力奇点炮：一颗黑色核心，外面两圈紫色光环
			LP.cyl(y, 0.32, 0.12, Vector3(0, 0.08, 0), Color("5a5a6a"), Vector3.ZERO, 10)
			LP.ball(y, 0.2, Vector3(0.15, 0.45, 0), Color("1a1028"), Vector3.ONE, 0.0, 10)
			LP.cyl(y, 0.36, 0.03, Vector3(0.15, 0.45, 0), Color("c27bd6"), Vector3(PI / 2, 0, 0), 14, -1.0, 3.0)
			LP.cyl(y, 0.3, 0.03, Vector3(0.15, 0.45, 0), Color("e2b8ff"), Vector3(0, 0, PI / 2), 14, -1.0, 3.0)
			muzzle = Vector3(0.4, 0.45, 0)
		"h_rocket":   # 列车火箭巢：3×4 的大发射箱，翘起来
			LP.cyl(y, 0.5, 0.12, Vector3(0, 0.02, 0), DARK, Vector3.ZERO, 12)
			for z in [-0.48, 0.48]:
				LP.box(y, Vector3(0.35, 0.6, 0.1), Vector3(-0.05, 0.32, z), Color("4c5a36"))
			var box := Node3D.new()
			box.position = Vector3(0, 0.55, 0)
			box.rotation.z = 0.3
			y.add_child(box)
			LP.box(box, Vector3(1.15, 0.62, 0.84), Vector3.ZERO, Color("5e6a3e"))
			LP.box(box, Vector3(0.08, 0.68, 0.9), Vector3(0.5, 0, 0), Color("c8a030"))
			for a in 4:
				for b in 3:
					LP.cyl(box, 0.085, 0.04, Vector3(0.58, (b - 1) * 0.19, (a - 1.5) * 0.2), Color("1a1a1a"), Vector3(0, 0, PI / 2), 8)
					LP.cyl(box, 0.06, 0.08, Vector3(0.6, (b - 1) * 0.19, (a - 1.5) * 0.2), Color("c8433a"), Vector3(0, 0, -PI / 2), 6, 0.0)
			muzzle = Vector3(0.75, 0.75, 0)
		"h_aa":   # 高射机关炮：四根长管 + 圆弹鼓 + 防盾
			LP.box(y, Vector3(0.7, 0.4, 0.6), Vector3(-0.1, 0.25, 0), Color("6a7078"))
			LP.box(y, Vector3(0.06, 0.6, 0.95), Vector3(0.25, 0.45, 0), Color("5a6068"), Vector3(0, 0, 0.25))
			for z in [-0.42, 0.42]:
				LP.cyl(y, 0.2, 0.18, Vector3(-0.1, 0.4, z), Color("4a4e42"), Vector3(PI / 2, 0, 0), 10)
			var up := Node3D.new()
			up.position = Vector3(0.1, 0.5, 0)
			up.rotation.z = 0.28
			y.add_child(up)
			for z in [-0.2, 0.2]:
				for h in [0.0, 0.16]:
					_barrel(up, 1.5, 0.035, Vector3(0, h, z))
					LP.cyl(up, 0.06, 0.16, Vector3(1.5, h, z), DARK, Vector3(0, 0, PI / 2), 6)
			muzzle = Vector3(1.6, 0.95, 0)
		"h_howitzer":   # 巨型榴弹炮：粗得夸张的长炮管
			LP.box(y, Vector3(1.0, 0.5, 0.95), Vector3(-0.25, 0.28, 0), Color("4a4e42"))
			LP.box(y, Vector3(0.1, 0.75, 1.1), Vector3(0.3, 0.5, 0), Color("5a5e4e"), Vector3(0, 0, 0.2))
			var bar := Node3D.new()
			bar.position = Vector3(0.0, 0.55, 0)
			bar.rotation.z = 0.22
			y.add_child(bar)
			LP.cyl(bar, 0.24, 0.8, Vector3(0.3, 0, 0), Color("3a3e34"), Vector3(0, 0, PI / 2), 12)
			LP.cyl(bar, 0.19, 1.5, Vector3(1.2, 0, 0), Color("2e322a"), Vector3(0, 0, PI / 2), 12)
			LP.cyl(bar, 0.27, 0.24, Vector3(1.95, 0, 0), Color("3a3e34"), Vector3(0, 0, PI / 2), 12)
			LP.cyl(bar, 0.2, 0.02, Vector3(0.75, 0, 0), Color("c8a030"), Vector3(0, 0, PI / 2), 12)
			for z in [-0.3, 0.3]:
				LP.cyl(bar, 0.05, 0.9, Vector3(0.5, -0.2, z), Color("aab0b8"), Vector3(0, 0, PI / 2), 6)
			muzzle = Vector3(2.05, 1.0, 0)
		"h_rail":   # 铁道炮：两条长导轨 + 一排发光线圈 + 电容
			LP.box(y, Vector3(0.9, 0.45, 0.8), Vector3(-0.3, 0.26, 0), Color("3a4450"))
			for z in [-0.14, 0.14]:
				LP.box(y, Vector3(2.4, 0.16, 0.09), Vector3(0.9, 0.5, z), Color("9aa4b0"))
			for k in 6:
				LP.box(y, Vector3(0.09, 0.28, 0.44), Vector3(0.05 + k * 0.36, 0.5, 0), Color("2a3440"))
				LP.box(y, Vector3(0.05, 0.31, 0.47), Vector3(0.05 + k * 0.36, 0.5, 0), Color("41a6f6"), Vector3.ZERO, 2.5)
			for z in [-0.3, 0.0, 0.3]:
				LP.cyl(y, 0.11, 0.35, Vector3(-0.5, 0.62, z), Color("73eff7") if z == 0.0 else Color("c87a3a"), Vector3.ZERO, 8, -1.0, 1.5 if z == 0.0 else 0.0)
			muzzle = Vector3(2.15, 0.5, 0)
		"tesla":
			for k in 4:
				LP.cyl(y, 0.18 - k * 0.025, 0.12, Vector3(0, 0.12 + k * 0.14, 0), Color("b87a3a") if k % 2 == 0 else Color("6a6a6a"), Vector3.ZERO, 8)
			LP.ball(y, 0.15, Vector3(0, 0.75, 0), Color("73eff7"), Vector3.ONE, 3.0, 8)
			muzzle = Vector3(0, 0.75, 0)
		"rockets":
			LP.box(y, Vector3(0.7, 0.45, 0.55), Vector3(0.05, 0.3, 0), Color("4a5a3a"))
			for a in [-0.12, 0.12]:
				for b in [-0.1, 0.1]:
					LP.cyl(y, 0.08, 0.05, Vector3(0.41, 0.3 + b, a), DARK, Vector3(0, 0, PI / 2), 8)
			muzzle = Vector3(0.45, 0.3, 0)
		"gatling":
			LP.box(y, Vector3(0.45, 0.3, 0.4), Vector3(-0.05, 0.16, 0), Color("5a5a52"))
			var sp := Spin.new()
			sp.position = Vector3(0.2, 0.22, 0)
			sp.axis = Vector3(1, 0, 0)
			sp.speed = 12.0
			y.add_child(sp)
			for k in 6:
				var a := k * TAU / 6.0
				_barrel(sp, 0.8, 0.025, Vector3(0, cos(a) * 0.07, sin(a) * 0.07))
			muzzle = Vector3(1.0, 0.22, 0)
		"mortar":
			LP.box(y, Vector3(0.6, 0.2, 0.6), Vector3(0, 0.1, 0), Color("4a5a3a"))
			LP.cyl(y, 0.16, 0.8, Vector3(0.15, 0.5, 0), Color("3a4a2a"), Vector3(0, 0, -0.7), 8)
			muzzle = Vector3(0.4, 0.8, 0)
		"rail":
			LP.box(y, Vector3(0.5, 0.3, 0.5), Vector3(-0.1, 0.16, 0), Color("3a4a5a"))
			for z in [-0.08, 0.08]:
				LP.box(y, Vector3(1.4, 0.06, 0.05), Vector3(0.6, 0.25, z), Color("8a8a92"))
			for k in 4:
				LP.box(y, Vector3(0.05, 0.12, 0.22), Vector3(0.2 + k * 0.3, 0.25, 0), Color("41a6f6"), Vector3.ZERO, 2.0)
			muzzle = Vector3(1.3, 0.25, 0)
		"napalm":
			LP.cyl(y, 0.2, 0.7, Vector3(-0.1, 0.05, 0.0), Color("2a2a2a"), Vector3(PI / 2, 0, 0), 8)
			LP.box(y, Vector3(0.12, 0.08, 0.72), Vector3(-0.1, 0.05, 0), Color("e08a30"))
			_barrel(y, 0.7, 0.06, Vector3(0.1, 0.05, 0), Color("5a5a5a"))
			LP.ball(y, 0.06, Vector3(0.82, 0.05, 0), Color("ff7020"), Vector3.ONE, 4.0, 4)
			muzzle = Vector3(0.85, 0.05, 0)
		"xlaser":
			LP.box(y, Vector3(0.4, 0.25, 0.4), Vector3(0, 0.12, 0), Color("4a3a6e"))
			LP.cyl(y, 0.12, 0.6, Vector3(0.35, 0.22, 0), Color("c27bd6"), Vector3(0, 0, -PI / 2), 6, 0.02, 2.5)
			muzzle = Vector3(0.7, 0.22, 0)
		"plasma":
			LP.box(y, Vector3(0.55, 0.35, 0.5), Vector3(0, 0.18, 0), Color("3a3a5a"))
			_barrel(y, 0.7, 0.12, Vector3(0.15, 0.28, 0), Color("4a4a6a"))
			LP.ball(y, 0.12, Vector3(0.9, 0.28, 0), Color("a7f070"), Vector3.ONE, 3.0, 8)
			muzzle = Vector3(0.95, 0.28, 0)
		"grav":
			LP.box(y, Vector3(0.5, 0.3, 0.5), Vector3(0, 0.15, 0), Color("2a2a3a"))
			LP.cyl(y, 0.3, 0.05, Vector3(0.45, 0.35, 0), Color("c27bd6"), Vector3(0, 0, PI / 2), 14, -1.0, 2.0)
			LP.ball(y, 0.15, Vector3(0.45, 0.35, 0), Color("0a0a12"), Vector3.ONE, 0.0, 8)
			muzzle = Vector3(0.55, 0.35, 0)
		"void":
			LP.box(y, Vector3(0.9, 0.18, 0.18), Vector3(0.3, 0.22, 0), Color("1a1a2a"), Vector3(0.785, 0, 0))
			LP.box(y, Vector3(0.95, 0.03, 0.03), Vector3(0.3, 0.22, 0), Color("73eff7"), Vector3.ZERO, 3.0)
			muzzle = Vector3(0.8, 0.22, 0)
		"acid":
			LP.ball(y, 0.25, Vector3(0, 0.25, 0), Color("6a8a3a"), Vector3(1.2, 1, 1), 0.0, 8)
			LP.ball(y, 0.1, Vector3(0.05, 0.42, 0.1), Color("a7f070"), Vector3.ONE, 2.0, 6)
			LP.cyl(y, 0.07, 0.5, Vector3(0.4, 0.25, 0), Color("4a6a2a"), Vector3(0, 0, PI / 2), 6, 0.04)
			muzzle = Vector3(0.65, 0.25, 0)
		"turret":
			var tc := Color(p.get("tcol", "5e6a4a"))
			if p.has("tmin") and int(p.tmin) >= 6:
				LP.cyl(r, 0.4, 0.04, Vector3(0, 0.05, 0 if kind != "side" else 0.35), Color("c27bd6"), Vector3.ZERO, 12, -1.0, 3.0)   # 悬浮盘
				y.position.y += 0.25
			LP.ball(y, 0.36, Vector3(0, 0.25, 0), tc, Vector3(1, 0.75, 1), 0.0, 10)
			LP.box(y, Vector3(0.5, 0.08, 0.6), Vector3(0, 0.1, 0), tc.darkened(0.2))
			match p.weapon.get("fx", ""):
				"laser":
					LP.cyl(y, 0.06, 0.7, Vector3(0.5, 0.3, 0), Color("73eff7"), Vector3(0, 0, PI / 2), 6, -1.0, 2.5)
				"plasma":
					LP.ball(y, 0.14, Vector3(0.45, 0.3, 0), Color("c27bd6"), Vector3.ONE, 3.0, 8)
				_:
					var n: int = 2 if p.weapon.type in ["pierce", "rocket"] else 1
					for k in n:
						_barrel(y, 0.75, 0.05 if n == 1 else 0.07, Vector3(0.2, 0.3, (k - (n - 1) / 2.0) * 0.16))
			muzzle = Vector3(0.95, 0.3, 0)
	y.set_meta("muzzle", muzzle)

# ---------------- 撞角（车头，往外 = +X） ----------------
static func _ram(r: Node3D, look: String) -> void:
	match look:
		"wood":
			for k in 4:
				LP.box(r, Vector3(0.08, 0.15, 1.9), Vector3(0.25 + k * 0.05, -0.05 + k * 0.17, 0), Color("7a5a3c").darkened(k * 0.06), Vector3(0, 0, -0.3))
		"cart":
			for k in 7:
				LP.box(r, Vector3(0.04, 0.7, 0.04), Vector3(0.3, 0.15, -0.9 + k * 0.3), STEEL)
			for v in [-0.15, 0.2, 0.45]:
				LP.box(r, Vector3(0.04, 0.04, 1.9), Vector3(0.3, v, 0), STEEL)
		"spikes":
			LP.box(r, Vector3(0.1, 0.12, 2.0), Vector3(0.25, 0.1, 0), DARK)
			for k in 8:
				LP.cyl(r, 0.06, 0.6, Vector3(0.55, 0.1, -0.88 + k * 0.25), Color("a8a8a0"), Vector3(0, 0, -PI / 2), 5, 0.0)
		"saw":
			LP.box(r, Vector3(0.3, 0.5, 1.8), Vector3(0.35, 0.15, 0), Color("5a5a52"))
			for k in 9:
				LP.box(r, Vector3(0.2, 0.2, 0.05), Vector3(0.55, 0.15, -0.8 + k * 0.2), Color("c8c4b8"), Vector3(0, 0, 0.785))
		"grinder":
			for z in [-0.9, 0.9]:
				LP.box(r, Vector3(0.5, 0.1, 0.08), Vector3(0.3, 0.1, z), DARK)
			var sp := Spin.new()
			sp.position = Vector3(0.55, 0.1, 0)
			sp.axis = Vector3(0, 0, 1)
			sp.speed = 10.0
			r.add_child(sp)
			LP.cyl(sp, 0.2, 1.7, Vector3.ZERO, Color("6a6a62"), Vector3(PI / 2, 0, 0), 8)
			for k in 6:
				var b := Node3D.new()
				b.rotation.z = k * TAU / 6.0
				sp.add_child(b)
				LP.box(b, Vector3(0.05, 0.22, 1.7), Vector3(0, 0.25, 0), Color("c8c4b8"))
		"hydro":
			for z in [-0.6, 0.6]:
				LP.cyl(r, 0.1, 0.6, Vector3(0.3, 0.15, z), Color("c8a030"), Vector3(0, 0, PI / 2), 8)
				LP.cyl(r, 0.06, 0.4, Vector3(0.7, 0.15, z), STEEL, Vector3(0, 0, PI / 2), 8)
			LP.box(r, Vector3(0.15, 0.7, 1.9), Vector3(0.95, 0.15, 0), Color("4a4a4a"))
		"snowplow":
			LP.box(r, Vector3(0.6, 0.12, 0.4), Vector3(0.3, -0.1, -0.6), DARK)
			LP.box(r, Vector3(0.6, 0.12, 0.4), Vector3(0.3, -0.1, 0.6), DARK)
			LP.box(r, Vector3(0.14, 1.1, 2.8), Vector3(0.75, 0.1, 0), Color("e8a020"), Vector3(0.0, 0.35, -0.3))
			for z in [-1.2, -0.4, 0.4, 1.2]:
				LP.box(r, Vector3(0.15, 0.1, 0.4), Vector3(0.7, -0.35, z), Color("2a2a2a"), Vector3(0, 0.35, 0))
		"em":
			LP.box(r, Vector3(0.12, 0.6, 1.8), Vector3(0.6, 0.15, 0), Color("2a3a5a"))
			for z in [-0.6, 0.0, 0.6]:
				for k in 3:
					LP.cyl(r, 0.1, 0.06, Vector3(0.3 + k * 0.1, 0.15, z), Color("b87a3a"), Vector3(0, 0, PI / 2), 8)
			LP.box(r, Vector3(0.04, 0.5, 1.7), Vector3(0.67, 0.15, 0), Color("41a6f6"), Vector3.ZERO, 2.5)
		"force":
			LP.box(r, Vector3(0.2, 0.2, 1.2), Vector3(0.2, 0.1, 0), Color("4a3a6e"))
			var f := LP.ball(r, 0.9, Vector3(0.8, 0.3, 0), Color("73eff7"), Vector3(0.35, 0.8, 1.3), 1.5, 12)
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.45, 0.94, 0.97, 0.3)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			f.material_override = m
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ---------------- 装甲和车身外挂 ----------------
static func _armor_or_util(r: Node3D, look: String, kind: String) -> void:
	var ax := _axes(kind)
	var W := 2.8 if kind == "side" else 1.8     # 沿车身方向多长
	var Hh := 0.95 if kind == "side" else (0.75 if kind == "front" else 1.1)
	var cy := -0.1 if kind == "side" else (0.2 if kind == "front" else 0.1)
	match look:
		"patch":
			var cs := [Color("8a8a82"), Color("7a7a72"), Color("9a8a72"), Color("6a6a62")]
			for k in 5:
				LP.box(r, _sz(ax, W * 0.25, Hh * (0.4 + (k % 2) * 0.3), 0.05), _pt(ax, -W * 0.4 + k * W * 0.2, cy + (k % 3 - 1) * 0.15, 0.03), cs[k % 4])
		"doors":
			for k in 2:
				var c: Color = [Color("3a6aa8"), Color("a8432e")][k]
				LP.box(r, _sz(ax, W * 0.45, Hh, 0.06), _pt(ax, (k - 0.5) * W * 0.5, cy, 0.03), c.darkened(0.2))
				LP.box(r, _sz(ax, W * 0.3, Hh * 0.35, 0.07), _pt(ax, (k - 0.5) * W * 0.5, cy + Hh * 0.25, 0.04), Color("2a3238"))
		"tires":
			var n := int(W / 0.55)
			MK.make(r, "part|tires|" + kind, func(m):
				for k in n:
					m.xf = Transform3D(Basis(Vector3.UP, 0.0 if kind == "side" else PI / 2) * Basis(Vector3(0, 0, 1), k * 0.9), _pt(ax, -W / 2 + 0.28 + k * 0.55, cy + (k % 2) * 0.06, 0.1))
					Art._wheel_mesh(m, 0.29, 0.18, "off" if k % 2 == 0 else "truck")
				m.xf = Transform3D.IDENTITY
				for v in [-0.1, 0.14]:
					m.tube([_pt(ax, -W / 2, cy + v, 0.21), _pt(ax, W / 2, cy + v, 0.21)], 0.014, Color("6b655b"), "m", 5)   # 铁链
				, 1.4, 0.4)
		"signs":
			var cs := [Color("e8c030"), Color("3a8a4a"), Color("c8433a"), Color("3a6aa8")]
			for k in 6:
				LP.box(r, _sz(ax, 0.42, 0.42, 0.04), _pt(ax, -W * 0.42 + k * W * 0.17, cy + (k % 2) * 0.25 - 0.1, 0.03 + k * 0.004), cs[k % 4], Vector3(0, 0, 0.785) if kind == "side" else Vector3(0.785, 0, 0))
		"cage":
			var n := int(W / 0.25)
			for k in n + 1:
				LP.box(r, _sz(ax, 0.02, Hh, 0.02), _pt(ax, -W / 2 + k * 0.25, cy, 0.12), STEEL)
			for v in 4:
				LP.box(r, _sz(ax, W, 0.02, 0.02), _pt(ax, 0, cy - Hh / 2 + v * Hh / 3.0, 0.12), STEEL)
		"ceramic", "titanium", "riot", "reactive", "tank", "nano", "xshell":
			var base: Color = {"ceramic": Color("d8d0c0"), "titanium": Color("b8bcc4"), "riot": Color("2a2a2e"), "reactive": Color("6a7a4a"),
				"tank": Color("4a5a3a"), "nano": Color("2a3a3a"), "xshell": Color("5a3a7a")}[look]
			var th := 0.14 if look == "tank" else 0.07
			LP.box(r, _sz(ax, W, Hh, th), _pt(ax, 0, cy, th / 2), base)
			match look:
				"ceramic":
					for a in 6:
						for b in 3:
							LP.box(r, _sz(ax, W / 6 - 0.04, Hh / 3 - 0.04, 0.02), _pt(ax, -W / 2 + (a + 0.5) * W / 6, cy - Hh / 2 + (b + 0.5) * Hh / 3, th + 0.01), base.darkened(0.08 * ((a + b) % 2)))
				"titanium":
					LP.box(r, _sz(ax, W, 0.04, 0.02), _pt(ax, 0, cy + Hh * 0.2, th + 0.01), Color("e0e4ec"))
				"riot":
					for k in int(W / 0.3):
						LP.box(r, _sz(ax, 0.02, Hh * 0.8, 0.02), _pt(ax, -W / 2 + 0.15 + k * 0.3, cy, th + 0.02), Color("41a6f6"), Vector3.ZERO, 1.5)
				"reactive":
					for a in 5:
						for b in 2:
							LP.box(r, _sz(ax, W / 5 - 0.06, Hh / 2 - 0.06, 0.1), _pt(ax, -W / 2 + (a + 0.5) * W / 5, cy - Hh / 4 + b * Hh / 2, th + 0.04), base.lightened(0.1))
				"tank":
					for k in 8:
						LP.ball(r, 0.04, _pt(ax, -W / 2 + 0.2 + k * (W - 0.4) / 7.0, cy + Hh * 0.38, th + 0.01), STEEL, Vector3.ONE, 0.0, 4)
				"nano":
					for a in 7:
						for b in 3:
							LP.cyl(r, 0.1, 0.02, _pt(ax, -W / 2 + 0.2 + a * (W - 0.4) / 6.0 + (b % 2) * 0.1, cy - Hh / 3 + b * Hh / 3, th + 0.01), Color("a7f070"), Vector3(PI / 2, 0, 0) if kind == "side" else Vector3(0, 0, PI / 2), 6, -1.0, 1.0)
				"xshell":
					for k in 5:
						LP.ball(r, 0.25, _pt(ax, -W / 2 + 0.3 + k * (W - 0.6) / 4.0, cy, th + 0.05), Color("7a4a9a"), _sz(ax, 1.4, 1.6, 0.5) + Vector3(0.01, 0.01, 0.01), 0.3, 8)
		"xshield":
			LP.box(r, _sz(ax, 0.3, 0.3, 0.1), _pt(ax, 0, cy, 0.05), Color("4a3a6e"))
			var f := LP.ball(r, 1.0, _pt(ax, 0, cy + 0.2, 0.3), Color("73eff7"), _sz(ax, W * 0.6, 1.0, 0.35) + Vector3(0.01, 0.01, 0.01), 1.2, 12)
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.45, 0.94, 0.97, 0.22)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			f.material_override = m
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# ---- 车身外挂
		"winch":
			LP.cyl(r, 0.14, 0.6, _pt(ax, 0, cy - 0.1, 0.15), DARK, Vector3(PI / 2, 0, 0), 8)
			LP.box(r, _sz(ax, 0.8, 0.2, 0.2), _pt(ax, 0, cy - 0.1, 0.1), Color("c8433a"))
			LP.box(r, _sz(ax, 0.06, 0.12, 0.25), _pt(ax, 0, cy - 0.1, 0.35), STEEL)
		"barb":
			for k in int(W / 0.4):
				LP.cyl(r, 0.18, 0.02, _pt(ax, -W / 2 + 0.2 + k * 0.4, cy, 0.12), Color("9a9a92"), Vector3(PI / 2, 0, 0) if kind == "side" else Vector3(0, 0, PI / 2), 8)
		"box":
			LP.box(r, _sz(ax, 1.0, 0.55, 0.4), _pt(ax, -0.3, cy - 0.1, 0.2), Color("5a6a4a"))
			LP.box(r, _sz(ax, 0.6, 0.4, 0.35), _pt(ax, 0.6, cy - 0.15, 0.18), Color("8a6a48"))
		"speaker":
			LP.box(r, _sz(ax, 0.3, 0.3, 0.2), _pt(ax, 0, cy + 0.1, 0.1), DARK)
			LP.cyl(r, 0.22, 0.4, _pt(ax, 0, cy + 0.1, 0.35), Color("c8c4b8"), Vector3(PI / 2, 0, 0) if kind == "side" else Vector3(0, 0, PI / 2 if kind == "front" else -PI / 2), 10, 0.06)
		"smoke":
			LP.cyl(r, 0.15, 0.7, _pt(ax, 0, cy, 0.18), Color("6a6a6a"), Vector3.ZERO, 8)
			var sm := CPUParticles3D.new()
			sm.position = _pt(ax, 0, cy + 0.4, 0.2)
			sm.amount = 10
			sm.lifetime = 2.0
			sm.direction = Vector3.UP
			sm.gravity = Vector3(0, 0.5, 0)
			sm.initial_velocity_min = 0.3
			sm.initial_velocity_max = 0.6
			sm.scale_amount_min = 1.0
			sm.scale_amount_max = 2.5
			var bm := SphereMesh.new()
			bm.radius = 0.15
			bm.height = 0.3
			bm.radial_segments = 5
			bm.rings = 3
			var mm := StandardMaterial3D.new()
			mm.albedo_color = Color(0.7, 0.7, 0.7, 0.35)
			mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			bm.material = mm
			sm.mesh = bm
			sm.local_coords = false
			r.add_child(sm)
		"shock":
			for v in [-0.2, 0.15]:
				LP.box(r, _sz(ax, W, 0.05, 0.05), _pt(ax, 0, cy + v, 0.15), Color("41a6f6"), Vector3.ZERO, 2.5)
			for k in 5:
				LP.box(r, _sz(ax, 0.05, 0.5, 0.1), _pt(ax, -W / 2 + k * W / 4.0, cy, 0.08), DARK)
		"extinguisher":
			for k in 3:
				LP.cyl(r, 0.1, 0.5, _pt(ax, -0.35 + k * 0.35, cy, 0.12), Color("d03a2a"), Vector3.ZERO, 8)
				LP.cyl(r, 0.04, 0.1, _pt(ax, -0.35 + k * 0.35, cy + 0.3, 0.12), DARK, Vector3.ZERO, 6)
		"arm":
			LP.box(r, _sz(ax, 0.3, 0.3, 0.2), _pt(ax, 0, cy, 0.1), Color("c8a030"))
			var sp := Spin.new()
			sp.position = _pt(ax, 0, cy + 0.1, 0.2)
			sp.axis = ax[2]
			sp.speed = 1.0
			sp.swing = true
			r.add_child(sp)
			LP.box(sp, Vector3(0.1, 0.9, 0.1), Vector3(0, 0.45, 0), Color("c8a030"))
			LP.box(sp, Vector3(0.25, 0.08, 0.08), Vector3(0.1, 0.9, 0), DARK)
		"emp":
			LP.cyl(r, 0.12, 0.3, _pt(ax, 0, cy + 0.15, 0.15), DARK, Vector3.ZERO, 8)
			LP.cyl(r, 0.35, 0.04, _pt(ax, 0, cy + 0.35, 0.15), Color("41a6f6"), Vector3.ZERO, 12, -1.0, 2.5)
		"cloak", "nanocloud":
			LP.box(r, _sz(ax, 0.3, 0.25, 0.15), _pt(ax, 0, cy, 0.08), Color("4a3a6e"))
			LP.ball(r, 0.1, _pt(ax, 0, cy + 0.2, 0.1), Color("73eff7") if look == "cloak" else Color("a7f070"), Vector3.ONE, 3.0, 6)
			if look == "nanocloud":
				var pc := CPUParticles3D.new()
				pc.position = _pt(ax, 0, cy + 0.3, 0.2)
				pc.amount = 16
				pc.lifetime = 1.5
				pc.spread = 180
				pc.gravity = Vector3.ZERO
				pc.initial_velocity_min = 0.3
				pc.initial_velocity_max = 0.8
				var bm := SphereMesh.new()
				bm.radius = 0.03
				bm.height = 0.06
				bm.radial_segments = 4
				bm.rings = 2
				var mm := StandardMaterial3D.new()
				mm.albedo_color = Color(0.65, 0.94, 0.44)
				mm.emission_enabled = true
				mm.emission = Color(0.65, 0.94, 0.44)
				mm.emission_energy_multiplier = 3.0
				bm.material = mm
				pc.mesh = bm
				r.add_child(pc)

# ---------------- 车顶装备 ----------------
static func _roof(r: Node3D, look: String) -> void:
	match look:
		"canopy":
			for x in [-0.5, 0.5]:
				for z in [-0.6, 0.6]:
					LP.box(r, Vector3(0.04, 0.6, 0.04), Vector3(x, 0.3, z), STEEL)
			LP.box(r, Vector3(1.2, 0.04, 1.4), Vector3(0, 0.62, 0), Color("4a8a6a"), Vector3(0, 0, 0.08))
		"lookout":
			LP.box(r, Vector3(1.0, 0.08, 1.0), Vector3(0, 0.6, 0), Color("7a5a3c"))
			for x in [-0.45, 0.45]:
				for z in [-0.45, 0.45]:
					LP.box(r, Vector3(0.05, 0.6, 0.05), Vector3(x, 0.3, z), Color("6a4a32"))
					LP.box(r, Vector3(0.04, 0.35, 0.04), Vector3(x, 0.8, z), Color("6a4a32"))
			for s in [-1, 1]:
				LP.box(r, Vector3(1.0, 0.25, 0.04), Vector3(0, 0.8, s * 0.47), Color("b8a070"))
		"radar":
			LP.cyl(r, 0.05, 0.5, Vector3(0, 0.25, 0), STEEL, Vector3.ZERO, 6)
			var sp := Spin.new()
			sp.position = Vector3(0, 0.55, 0)
			sp.axis = Vector3.UP
			sp.speed = 2.0
			r.add_child(sp)
			LP.box(sp, Vector3(0.08, 0.35, 0.9), Vector3(0.05, 0.05, 0), Color("c8c4b8"), Vector3(0, 0, 0.3))
		"wind":
			LP.cyl(r, 0.05, 0.9, Vector3(0, 0.45, 0), STEEL, Vector3.ZERO, 6)
			var sp := Spin.new()
			sp.position = Vector3(0.12, 0.9, 0)
			sp.axis = Vector3(1, 0, 0)
			sp.speed = 6.0
			r.add_child(sp)
			for k in 3:
				var b := Node3D.new()
				b.rotation.x = k * TAU / 3.0
				sp.add_child(b)
				LP.box(b, Vector3(0.03, 0.5, 0.1), Vector3(0, 0.26, 0), Color("e6e2d6"))
		"bigsolar":
			for x in [-0.5, 0.5]:
				LP.box(r, Vector3(0.06, 0.25, 0.06), Vector3(x, 0.12, 0), STEEL)
			for k in 2:
				LP.box(r, Vector3(1.0, 0.04, 1.9), Vector3(-0.52 + k * 1.04, 0.3, 0), Color("2a3a5a"), Vector3(0, 0, 0.12))
				for z in [-0.6, 0.0, 0.6]:
					LP.box(r, Vector3(1.0, 0.05, 0.02), Vector3(-0.52 + k * 1.04, 0.31, z), Color("8aa0c8"), Vector3(0, 0, 0.12))
		"drone":
			LP.box(r, Vector3(1.0, 0.4, 1.0), Vector3(0, 0.2, 0), Color("5a6a5a"))
			LP.box(r, Vector3(0.6, 0.04, 0.6), Vector3(0, 0.42, 0), Color("e8c030"))
			var sp := Spin.new()
			sp.position = Vector3(0, 0.9, 0)
			sp.axis = Vector3.UP
			sp.speed = 0.8
			r.add_child(sp)
			LP.box(sp, Vector3(0.25, 0.08, 0.25), Vector3(0.4, 0, 0), DARK)   # 小无人机绕着飞
			for a in [Vector3(0.15, 0, 0.15), Vector3(-0.15, 0, 0.15), Vector3(0.15, 0, -0.15), Vector3(-0.15, 0, -0.15)]:
				LP.cyl(sp, 0.08, 0.01, Vector3(0.4, 0.06, 0) + a, Color("c8c4b8"), Vector3.ZERO, 6)
		"rain":
			LP.box(r, Vector3(1.0, 0.04, 1.2), Vector3(0, 0.45, 0), Color("6a8aa0"), Vector3(0.25, 0, 0))
			LP.cyl(r, 0.25, 0.5, Vector3(0.3, 0.25, 0.4), Color("3a6aa8"), Vector3.ZERO, 8)
			for z in [-0.5, 0.5]:
				LP.box(r, Vector3(0.04, 0.45, 0.04), Vector3(-0.4, 0.22, z), STEEL)
		"sail":
			LP.cyl(r, 0.04, 1.6, Vector3(0, 0.8, 0), Color("4a3a6e"), Vector3.ZERO, 6)
			var s := LP.box(r, Vector3(0.02, 1.2, 1.4), Vector3(0.05, 1.0, 0), Color("c27bd6"), Vector3(0, 0, 0.1), 1.5)
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.76, 0.48, 0.84, 0.55)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.emission_enabled = true
			m.emission = Color(0.76, 0.48, 0.84)
			m.emission_energy_multiplier = 1.2
			s.material_override = m
