# 快递车：驾驶、耗油、撞怪、挂载点上的改装件和武器、车内小窝
extends Node3D

const LP = preload("res://scripts/lp.gd")
const D = preload("res://scripts/data.gd")
const Parts = preload("res://scripts/parts.gd")
const Hero = preload("res://scripts/hero.gd")
const VPath = preload("res://scripts/vpath.gd")
const Minion = preload("res://scripts/minion.gd")
const Brood = preload("res://scripts/brood.gd")
const Drone = preload("res://scripts/drone.gd")
const Consist = preload("res://scripts/consist.gd")
const Shell = preload("res://scripts/shell.gd")
const F = preload("res://scripts/furniture.gd")
const Pet = preload("res://scripts/pet.gd")
const Vehicles = preload("res://scripts/vehicles.gd")
const Paths = preload("res://scripts/veh_paths.gd")

var main: Node
var veh_id := "courier"     # 哪辆车（开局选的）
var V: Dictionary = {}      # 这辆车的数据（vehicles.gd）
var slot_pos := {}          # 这辆车的挂载点位置
var cols := 12              # 车厢地板格子
var rows := 6
var x0 := -1.8
var z0 := -0.9
# ---- 驾驶 ----
var speed := 0.0            # 米/秒（显示时 ×3.6 = 公里/小时）
const ROAD_HALF := 4.4      # 车中心最多偏离路中间多少米
const FUEL_PER_M := 0.001   # 每米耗油（1 公里 1 单位）
var auto := true
var target_lane := 0.0
var vz := 0.0
var hp := 100.0
var broken := false         # 车耐久归零 = 瘫痪，要花零件修
var dist := 0.0             # 总里程（米）
var shake := 0.0
var dun_drive := ""        # 副本里：stop / go / boost（空 = 不在副本里）
var dun_creep := false     # 副本里刹车时前面有矿点：慢慢挪到它旁边
var block_x := INF         # 副本里：前面有挡路的东西，车头最多开到这里
var locked := false         # 主角在车外时车不能开

# ---- 改装 ----
var mounts := {}            # 挂载点 -> 改装件 id
var inv: Array = []         # 仓库里没装上的改装件
var gear: Array = []        # 仓库里的随身武器、防护服（id）
var mount_nodes := {}
var weapons: Array = []     # [{slot, def, yaw, cd}]
var max_hp := 100.0
var ram_bonus := 0.0
var thorns := 0.0
var solar := 0.0
var fuel_cap := 100.0
var loot_bonus := 0.0
var spots: Array = []
# 第 8 步：引擎、轮胎、底盘和各种外挂带来的数值
var speed_pct := 0.0        # 最高速度加成
var fuel_pct := 0.0         # 油耗增减（-1 = 不耗油）
var alt := 0.0              # 开车时发电（每秒）
var wind := 0.0             # 风力发电（开车时每秒）
var night_solar := 0.0      # 夜里也能发电的比例
var eng_electric := 0.0     # 引擎改成用电跑（每公里耗电）
var dr := 0.0               # 减伤
var regen := 0.0            # 每分钟自己修几点
var shield_max := 0.0
var shield := 0.0
var shield_t := 0.0         # 多久没挨打了
var stealth := 0.0          # 怪物少多少
var range_pct := 0.0        # 武器射程加成
var search_cut := 0.0       # 搜索快多少
var rain := 0.0             # 每分钟收集水
var lift := 0.0             # 车身抬高
var hover := 0.0            # 悬浮高度
var snow_ok := false        # 风雪暴雨不减速
var part_comfort := 0
var scrap_bonus := 0.0
var ramguard := 0.0         # 撞怪时车少受伤
var trade_bonus := 0.0      # 商人给的折扣（冰淇淋车、扬声器）
var engine_look := ""
var tire_look := ""
var mod_vis: Node3D         # 引擎 / 轮胎 / 悬浮的外观
var marker: Node3D          # 改装界面里选中的挂载点

# ---- 外观 ----
var low: Node3D
var body: Node3D
var wheels: Array = []
var deco: Array = []       # 绑在车上的家当（veh_art.gd）：占着的挂点装了改装件就收起来
var fade_parts: Array = []
var roof_open := false
var test_closed := false  # 测试：拉近看外观，车顶不打开
var auto_roof := false
var headlights: Array = []
var dust: CPUParticles3D
var muzzle_light: OmniLight3D

# ---- 车内 ----
var cargo: Node3D
var lamp: OmniLight3D
var steam: CPUParticles3D
var hero: Node3D
var furn: Array = []        # 摆好的家具 [{id, i, j, r, node}]
var furn_inv: Array = []    # 造好了还没摆的家具
var furn_root: Node3D
var inner: Node3D           # 车内的东西（家具、主角、宠物）都挂在这里；装了空间核心时整体缩小 = 车里变大
var space_mul := 1.0        # 车内空间倍数
var vlv := 1               # 车辆等级（vpath.gd）
var vxp := 0.0             # 车辆经验（升级会扣掉）
var vpath := ""            # 进化路线：bio / tech / train（第一次升级时选）
var vp_gen := 0.0          # 路线给的每秒发电
var path_vis: Node3D       # 路线外观（挂在车身上）
var path_fades: Array = [] # 路线外观里能变透明的部分（重建时从 fade_parts 里拿掉）
var bio_legs: Array = []   # 外星生物：节肢步足 [{node, ph}]
var bio_pulse: Array = []  # 外星生物：会一鼓一鼓的肉囊
var burrow_t := 0.0        # 外星生物 Lv8：潜地剩余时间（这段时间不受伤）
var burrow_cd := 0.0
var sink := 0.0            # 潜地时车身往下沉多少
var brood := {}            # 外星生物：虫巢里的虫子 品种 -> {n 数量, lv 进化等级}（brood.gd）
var hatch_q: Array = []    # 孵化队列 [{k 品种, t 已经孵了几秒}]
var pool_t := 0.0          # 孵化池产出计时
var rooms: Array = []      # 外星科技：空间门后的舱室 [{id, name, node, cols, rows}]（vpath.ROOMS）
var view_room := -1        # 正在看哪个舱室（-1 = 看车）
var gate_vis: Node3D       # 车厢里的空间门
var drones: Array = []     # 舰桥的无人机
var green_t := 0.0         # 温室舱产食物
var green_w := 0.0         # 温室舱产水
const ALC := 1.4           # 舱室一头的「凹室」放专属摆设（不占家具格子）
const ROOM_X := 300.0      # 舱室挂在车内坐标很远的地方（车外看不见）
const ROOM_Y := 80.0
const ROOM_GAP := 26.0
var bug_busy := {}         # 正在被工虫搜的建筑 key（主角、机械臂、自动停车都跳过它）
var expeds: Array = []     # 出去远征的飞虫 [{t 剩几秒, lv 进化等级}]
var storm_t := 30.0        # 外星生物 Lv10：下次虫群风暴
var minions: Array = []
var free_energy := false   # 外星科技 Lv6：无尽能源，开车不耗油不耗电
var phase_t := 0.0         # 外星科技 Lv3：护盾破了，几秒后重启
var phase_cd := 0.0
var jump_cd := 8.0         # 外星科技 Lv7：相位跃迁冷却
var strike_t := 20.0       # 外星科技 Lv10：轨道打击
var shield_bubble: MeshInstance3D
var tech_spin: Array = []  # 会转的光环
var consist: Array = []    # 火车头编组：[{uid, type}]，从车头往后（consist.gd）
var shop_off := {}          # 关掉的车间设备
var shop_t := {}            # 车间设备的进度（秒）
var carriages: Array = []  # 火车头的车厢 [{node, root, x, uid, type, fades}]（不在 path_vis 里：里面摆着家具，不能跟着外观重建）
const CAR_L := 3.2         # 一节车厢多长
var boost_t := 0.0         # 火车头 Lv4：锅炉增压剩余时间
var boost_cd := 6.0
var whistle_cd := 10.0     # 火车头 Lv8：汽笛震慑
var salvo_t := 15.0        # 火车头 Lv10：全车齐射
var smoke: CPUParticles3D
var arm_search := false    # 装了机械臂回收器：路过建筑自动停车用机械臂搜
var fold_lv := 0            # 用过几个「空间折叠货舱模块」（最多 3）
var fold_items := 0         # 仓库里还没用的折叠模块
const FOLD_MUL := [1.0, 1.3, 1.6, 2.0]   # 折叠等级 → 车内空间倍数（和空间核心相乘）
var space_s := 1.0          # 车内缩放（= 1 / √倍数）
var eco_t := 0.0
var clone_t := 0.0
var wsyn_t := 0.0
var pet: Node3D = null      # 收留的猫 / 狗（只能养一只）
var bowl := 0.0             # 食盆里还有几顿
# ---- 工作台：研究和制作 ----
var learned := {}           # 学会的研究 id -> true
var researching := {}       # 正在研究 {"id", "p" 已经干了几秒}
var crafts: Array = []      # 制作队列 [{"id", "t", "p"}]
var spark_t := 0.0
var grow_t := 0.0           # 种植架计时
var cond_t := 0.0           # 冷凝净水器计时
var prot_t := 0.0           # 蛋白质合成设备计时
var gene_t := 0.0           # 基因合成器计时

# ======================= 对战 =======================
# 对战里的对手（rival.gd）也是一辆 Car，ghost = true：不耗资源、不搜东西，只会动、会朝 foe（你的车）开火
var ghost := false
var foe: Node3D
var ghost_aim := 1.0
var dead: bool:            # 给武器瞄准用（对手的武器把你的车当目标）
	get: return broken

func is_flying() -> bool:
	return false

func is_heavy() -> bool:
	return true

func hurt(d: float) -> void:
	take_damage(d * main.dun.duel_k)

# 对战里双方伤害都缩小了，回护盾也跟着慢（不然护盾车打不死）
func heal_k() -> float:
	return clampf(main.dun.duel_k * 6.0, 0.05, 1.0) if main.dun.dueling() else 1.0

# 武器能打谁
func foes() -> Array:
	return [foe] if ghost else main.monsters.get_children()

# 车内的瞄准加成（智能 AI、瞄准类家具）
func aim_bonus() -> float:
	if ghost:
		return ghost_aim
	return (1.3 if has_effect("ai") else 1.0) * (1.0 + minf(0.3, furn_sum("aim")))

# 按对战数据装好（ghost 专用，add_child 之后调用）
func load_snap(d: Dictionary) -> void:
	vlv = d.vlv
	vpath = d.vpath
	ghost_aim = d.aim
	for x in d.c:
		consist.append({"uid": x[0], "type": x[1]})
	for k in d.m:
		mounts[k] = {"id": d.m[k][0], "t": d.m[k][1]}
	hero.set_look(d.look)
	if d.trl != "":
		set_trailer(d.trl)
	else:
		apply_mounts()
	hp = max_hp
	shield = shield_max

func _ghost_tick(dt: float) -> void:
	muzzle_light.light_energy = move_toward(muzzle_light.light_energy, 0.0, 40.0 * dt)
	shield_t += dt
	if not broken and main.dun.phase == "run":
		hp = minf(max_hp, hp + regen / 60.0 * dt)
		if shield_max > 0.0 and (shield_t > 4.0 or vpath == "tech"):   # 和玩家一样：星舰路线打仗时护盾也回
			shield = minf(shield_max, shield + (shield_max / 20.0 * dt) * heal_k())
		if not foe.broken:
			_weapons(dt)
	_motion_visuals(dt)

func _ready() -> void:
	V = Vehicles.VEH[veh_id]
	slot_pos = Vehicles.slots(veh_id)
	slot_pos["engine"] = Vector3(V.front - 0.5, 1.0, 0)
	slot_pos["tires"] = Vector3(V.front - 0.9, 0.5, V.hw)
	slot_pos["chassis"] = Vector3(0, 0.5, 0)
	slot_pos["space"] = Vector3(V.cx, V.fy + 0.3, 0)
	cols = V.cols
	rows = V.rows
	x0 = -cols * F.CELL / 2.0
	z0 = -rows * F.CELL / 2.0
	Vehicles.build(self, veh_id)
	_build_interior()
	_build_effects()
	hero = Hero.new()
	hero.main = main
	hero.car = self
	hero.position = Vector3(0, FLOOR_Y, 0.0)
	hero.scale = Vector3.ONE * minf(1.0, (float(V.H) / space_s - 0.05) / 1.65)   # 车厢矮（皮卡、电单车），主角弯着腰
	inner.add_child(hero)
	hero.process_mode = Node.PROCESS_MODE_DISABLED if ghost else Node.PROCESS_MODE_PAUSABLE  # 改装界面暂停时主角也暂停
	marker = Node3D.new()
	var ring := LP.cyl(marker, 0.55, 0.05, Vector3.ZERO, Color("ffd860"), Vector3.ZERO, 16, -1.0, 3.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.visible = false
	add_child(marker)

# ======================= 改装 =======================
func apply_mounts() -> void:
	_ensure_carriages()   # 先把车厢摆好（可能会卸下挂车 → 里面又调一次 apply_mounts）
	for k in mount_nodes:
		mount_nodes[k].queue_free()
	mount_nodes.clear()
	slot_pos.erase("car_roof1")
	slot_pos.erase("car_roof2")
	for u in range(1, Consist.MAX + 1):
		slot_pos.erase("gun%da" % u)
		slot_pos.erase("gun%db" % u)
	for c in carriages:   # 火车头编组：炮车顶 2 个挂点
		if c.type == "gun":
			slot_pos["gun%da" % c.uid] = Vector3(float(c.x) + 0.8, V.fy + V.H + 0.13, 0)
			slot_pos["gun%db" % c.uid] = Vector3(float(c.x) - 0.8, V.fy + V.H + 0.13, 0)
	weapons.clear()
	spots.clear()
	max_hp = V.hp + trailer_data().get("hp", 0.0)
	ram_bonus = V.get("ram", 0.0)
	thorns = 0.0
	solar = V.get("solar", 0.0)
	fuel_cap = V.tank
	loot_bonus = trailer_data().get("loot", 0.0)
	speed_pct = 0.0
	fuel_pct = 0.0
	alt = 0.0
	wind = 0.0
	night_solar = 0.0
	eng_electric = 0.0
	dr = 0.0
	regen = 0.0
	shield_max = 0.0
	stealth = 0.0
	range_pct = 0.0
	search_cut = 0.0
	rain = 0.0
	lift = 0.0
	hover = 0.0
	snow_ok = false
	part_comfort = 0
	scrap_bonus = 0.0
	ramguard = 0.0
	trade_bonus = V.get("trade", 0.0)
	engine_look = ""
	tire_look = ""
	var new_space := 1.0
	arm_search = false
	for slot in mounts:
		if not slot_pos.has(slot):
			continue   # 这辆车没有这个挂载点
		var it: Dictionary = mounts[slot]
		var id: String = it.id
		var p: Dictionary = D.PARTS[id]
		var s: Dictionary = D.SLOTS[slot]
		var mul: float = D.TIERS[it.t].mul   # 品阶越高数值越好
		var n := Parts.build(id, s.kind, s.side)
		n.position = slot_pos[slot]
		body.add_child(n)  # 跟着车身一起颠
		mount_nodes[slot] = n
		max_hp += p.get("armor", 0.0) * mul
		ram_bonus += p.get("ram", 0.0) * mul
		thorns += p.get("thorns", 0.0) * mul
		solar += p.get("solar", 0.0) * mul
		fuel_cap += p.get("tank", 0.0) * mul
		loot_bonus += p.get("loot", 0.0) * mul
		# 正面的数值按品阶放大，负面的（比如割草机引擎慢）不变
		var up := func(k: String) -> float:
			var v: float = p.get(k, 0.0)
			return v * mul if v > 0.0 else v
		speed_pct += up.call("speed")
		fuel_pct += p.get("fuel_pct", 0.0) * (1.0 if p.get("fuel_pct", 0.0) < 0.0 else 1.0 / mul)
		alt += up.call("alt")
		wind += up.call("wind")
		night_solar = maxf(night_solar, p.get("night_solar", 0.0))
		if p.has("electric"):
			eng_electric = p.electric / mul
		dr += up.call("dr")
		regen += up.call("regen")
		shield_max += up.call("shield")
		stealth += p.get("stealth", 0.0)
		range_pct += up.call("range")
		search_cut += up.call("search")
		rain += up.call("rain")
		lift = maxf(lift, p.get("lift", 0.0))
		hover = maxf(hover, p.get("hover", 0.0))
		snow_ok = snow_ok or p.get("snow", false)
		part_comfort += int(p.get("comfort", 0))
		scrap_bonus += up.call("scrap")
		ramguard = maxf(ramguard, p.get("ramguard", 0.0))
		trade_bonus += p.get("trade", 0.0)
		arm_search = arm_search or p.get("armsearch", false)
		if s.kind == "space":
			new_space = maxf(new_space, p.get("space", 1.0))
		if s.kind == "engine":
			engine_look = p.get("look", "")
		if s.kind == "tires":
			tire_look = p.get("look", "")
		if p.has("weapon"):
			var w: Dictionary = p.weapon.duplicate()
			w.dmg *= mul
			w.range *= 1.0 + 0.06 * (it.t - 2)
			weapons.append({"slot": slot, "def": w, "yaw": n.get_meta("yaw"), "cd": randf() * 0.3})
		if n.has_meta("spot"):
			spots.append(n.get_meta("spot"))
	# 车辆升级路线的基础加成
	var vb: Dictionary = VPath.bonus(vpath, vlv) if vpath != "" else {}
	max_hp *= 1.0 + vb.get("hp", 0.0)
	regen += vb.get("regen", 0.0)
	ram_bonus += vb.get("ram", 0.0)
	dr += vb.get("dr", 0.0)
	speed_pct += vb.get("speed", 0.0)
	shield_max += vb.get("shield", 0.0)
	fuel_pct += vb.get("fuel", 0.0)
	part_comfort += int(vb.get("comfort", 0))
	hover = maxf(hover, vb.get("hover", 0.0))
	new_space *= 1.0 + vb.get("space", 0.0)
	vp_gen = vb.get("gen", 0.0)
	if vpath == "bio" and vlv >= 4:
		snow_ok = true   # 节肢步足：风雪不减速
	free_energy = vpath == "tech" and vlv >= 6
	# 火车头编组：货车、装甲车的加成；车太长变慢
	for c in consist:
		match String(c.type):
			"cargo":
				fuel_cap += 60.0
				loot_bonus += 0.1
			"armor":
				max_hp *= 1.1
				dr += 0.04
	speed_pct -= Consist.slow(consist.size())
	_ensure_rooms()
	if inner:
		_set_space(new_space * FOLD_MUL[clampi(fold_lv, 0, 3)])
		_fold_style()
	dr = minf(dr, 0.6)
	stealth = minf(stealth, 0.7)
	search_cut = minf(search_cut, 0.6)
	fuel_pct = maxf(fuel_pct, -1.0)
	shield = minf(shield, shield_max)
	hp = minf(hp, max_hp)
	if not ghost:
		main.res.fuel = minf(main.res.fuel, fuel_cap)
	_mod_visuals()
	_path_visuals()
	_deco_visuals()

# 家当：挂点空着才摆；车身被火车 / 星舰外壳包住以后也收起来。火车头路线把汽车驾驶室换成机车驾驶舱
func _deco_visuals() -> void:
	var wrap: bool = vpath == "train" or (vpath == "tech" and vlv >= 4) or vpath == "bio"
	for g in deco:
		for n in g.nodes:
			n.visible = not wrap if g.slot == "skin" else (vpath != "train" if g.slot == "cab" else not mounts.has(g.slot) and not wrap)
	if vpath == "train" and mount_nodes.has("front"):
		mount_nodes.front.position.x = slot_pos.front.x + 0.95   # 装到排障器前面

# 引擎、轮胎、底盘的外观
func _mod_visuals() -> void:
	if mod_vis:
		mod_vis.queue_free()
	mod_vis = Node3D.new()
	low.add_child(mod_vis)
	var own_wheels: Array = []
	for w in wheels:
		if trl.is_empty() or not (w in trl.wheels):
			own_wheels.append(w)
	# 悬浮：轮子收起来，车底亮起悬浮盘
	for w in own_wheels:
		w.visible = hover <= 0.0 and tire_look != "tracks"
		w.scale = Vector3.ONE * (1.25 if tire_look == "tractor" else 1.0)
	if hover > 0.0:
		for x in [V.front - 0.9, V.rear + 0.9]:
			for z in [-0.6, 0.6]:
				Paths.hover_pad(mod_vis, x, z)
	elif tire_look != "":
		for w in own_wheels:
			var tc := Color("221e1a")
			match tire_look:
				"racing":
					LP.cyl(w, 0.25, 0.37, Vector3.ZERO, Color("c8433a"), Vector3(PI / 2, 0, 0), 8)
				"spiked":
					for k in 6:
						var a := k * TAU / 6.0
						LP.box(w, Vector3(0.08, 0.12, 0.08), Vector3(cos(a) * 0.45, sin(a) * 0.45, 0), Color("c8c4b8"), Vector3(0, 0, a))
				"chain", "mil":
					for k in 4:
						var a := k * TAU / 4.0
						LP.box(w, Vector3(0.06, 0.06, 0.38), Vector3(cos(a) * 0.42, sin(a) * 0.42, 0), Color("8a8a82") if tire_look == "chain" else Color("4a5a3a"))
				"smart":
					LP.cyl(w, 0.3, 0.37, Vector3.ZERO, Color("41a6f6"), Vector3(PI / 2, 0, 0), 8, -1.0, 1.5)
				"offroad", "runflat":
					for k in 6:
						var a := k * TAU / 6.0
						LP.box(w, Vector3(0.1, 0.06, 0.38), Vector3(cos(a) * 0.42, sin(a) * 0.42, 0), tc, Vector3(0, 0, a))
		# 履带：两边各一条长长的履带
		if tire_look == "tracks":
			Paths.tracks(mod_vis, V, veh_id)
	if space_mul > 1.0:
		var ring := LP.cyl(mod_vis, 0.75, 0.04, Vector3(V.cx - V.L / 2.0 - 0.06, V.fy + V.H * 0.48, 0), Color("c27bd6"), Vector3(0, 0, PI / 2), 18, -1.0, 2.5)
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color(0.76, 0.48, 0.84, 0.5)
		rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rm.emission_enabled = true
		rm.emission = Color(0.76, 0.48, 0.84)
		rm.emission_energy_multiplier = 2.0
		ring.material_override = rm
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 引擎：喷气推进器车尾喷火、外星核心车头发光、柴油机冒黑烟
	match engine_look:
		"jet":
			for z in [-0.4, 0.4]:
				LP.cyl(mod_vis, 0.18, 0.5, Vector3(V.rear - 0.15, 1.0, z), Color("4a4a4a"), Vector3(0, 0, PI / 2), 10, 0.25)
				LP.cyl(mod_vis, 0.14, 0.7, Vector3(V.rear - 0.7, 1.0, z), Color("ffa040"), Vector3(0, 0, PI / 2), 8, 0.02, 4.0)
		"core":
			LP.ball(mod_vis, 0.18, Vector3(V.front + 0.05, 0.9, 0), Color("c27bd6"), Vector3.ONE, 4.0, 10)
		"v8":
			LP.box(mod_vis, Vector3(0.4, 0.25, 0.5), Vector3(V.front - 0.5, 2.0 if veh_id != "pickup" else 1.4, 0), Color("a8a8a0"))   # 增压器

func install(slot: String, it: Dictionary) -> void:
	if mounts.has(slot):
		inv.append(mounts[slot])
	inv.erase(it)
	mounts[slot] = it
	main.snd.play("build")
	apply_mounts()

# 拆掉仓库里的改装件，换成零件（外星改装件拆出外星晶体）
func dismantle(it: Dictionary) -> Dictionary:
	inv.erase(it)
	var v := D.scrap_value(it)
	for k in v:
		main.res[k] += v[k]
	return v

func uninstall(slot: String) -> void:
	if mounts.has(slot):
		inv.append(mounts[slot])
		mounts.erase(slot)
		apply_mounts()

func show_marker(slot: String) -> void:
	marker.visible = slot != ""
	if slot != "":
		marker.position = slot_pos[slot] + Vector3(0, 0.05, 0)

# ======================= 外观 =======================
func _fade_part(nodes: Array, normal: Vector3, roof := false, is_trl := false, center: Node3D = null) -> void:
	var mats: Array = []
	for n in nodes:
		var m: StandardMaterial3D = n.material_override.duplicate()   # 自己一份材质（发光的还发光）
		n.material_override = m
		m.set_meta("a", m.albedo_color.a)
		mats.append(m)
	fade_parts.append({"mats": mats, "nodes": nodes, "n": normal, "roof": roof, "trl": is_trl, "c": center})

func _build_interior() -> void:
	var c := cargo
	LP.box(c, Vector3(V.L - 0.2, 0.02, V.W - 0.18), Vector3(0, 0.05, 0), Color("7a5a3c"))
	inner = Node3D.new()
	c.add_child(inner)
	# 家具都挂在这个节点下面，可以随时重新摆
	furn_root = Node3D.new()
	inner.add_child(furn_root)
	_main_zone()
	# 串灯
	var nb := int(V.L / 0.45)
	for i in nb:
		LP.ball(c, 0.04, Vector3(-V.L / 2 + 0.2 + i * 0.45, V.H - 0.15, -(V.W / 2 - 0.1)), [Color("ffd860"), Color("ef7d57"), Color("a7f070")][i % 3], Vector3.ONE, 3.0, 4)
	lamp = OmniLight3D.new()
	lamp.position = Vector3(-0.3, V.H - 0.35, 0)
	lamp.light_color = Color("ffc890")
	lamp.omni_range = 3.2
	lamp.light_energy = 0.6
	inner.add_child(lamp)
	steam = CPUParticles3D.new()
	steam.position = Vector3(0.5, 1.1, -0.72)
	steam.amount = 12
	steam.lifetime = 1.2
	steam.direction = Vector3.UP
	steam.spread = 15
	steam.gravity = Vector3(0, 0.6, 0)
	steam.initial_velocity_min = 0.3
	steam.initial_velocity_max = 0.5
	var sm := SphereMesh.new()
	sm.radius = 0.05
	sm.height = 0.1
	sm.radial_segments = 4
	sm.rings = 2
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(1, 1, 1, 0.5)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = smat
	steam.mesh = sm
	steam.emitting = false
	steam.local_coords = false
	inner.add_child(steam)

func _build_effects() -> void:
	for z in [-0.72, 0.72]:
		var l := SpotLight3D.new()
		l.position = Vector3(V.front + 0.05, V.hl, z * (0.0 if veh_id in ["ebike", "trike"] else 1.0))
		l.rotation = Vector3(0, -PI / 2, 0)
		l.rotate_object_local(Vector3.RIGHT, -0.08)
		l.spot_range = 32.0
		l.spot_angle = 28.0
		l.light_color = Color("fff0c8")
		l.light_energy = 0.0
		add_child(l)
		headlights.append(l)
	dust = CPUParticles3D.new()
	dust.position = Vector3(V.rear + 0.2, 0.2, 0)
	dust.amount = 40
	dust.lifetime = 1.4
	dust.local_coords = false
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(0.2, 0.1, 1.0)
	dust.direction = Vector3(-1, 0.6, 0)
	dust.spread = 25
	dust.gravity = Vector3(0, 0.4, 0)
	dust.initial_velocity_min = 1.0
	dust.initial_velocity_max = 2.5
	dust.scale_amount_min = 0.9
	dust.scale_amount_max = 2.2
	var cv := Curve.new()   # 越飘越大
	cv.max_value = 2.0
	cv.add_point(Vector2(0, 0.35))
	cv.add_point(Vector2(1, 1.4))
	dust.scale_amount_curve = cv
	var gr := Gradient.new()   # 越飘越淡
	gr.set_color(0, Color(1, 1, 1, 0.0))
	gr.set_color(1, Color(1, 1, 1, 0.0))
	gr.add_point(0.12, Color(1, 1, 1, 0.24))
	dust.color_ramp = gr
	var dm := SphereMesh.new()
	dm.radius = 0.2
	dm.height = 0.36
	dm.radial_segments = 7
	dm.rings = 4
	var dmat := StandardMaterial3D.new()
	dmat.vertex_color_use_as_albedo = true
	dmat.albedo_color = Color("e0c8a4")
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.material = dmat
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.mesh = dm
	add_child(dust)
	muzzle_light = OmniLight3D.new()
	muzzle_light.light_color = Color("ffc060")
	muzzle_light.omni_range = 6.0
	muzzle_light.light_energy = 0.0
	add_child(muzzle_light)

func is_roof_open() -> bool:
	return (roof_open or auto_roof or view_room >= 0) and not test_closed

# ======================= 每帧 =======================
func _physics_process(dt: float) -> void:
	if ghost:
		_ghost_tick(dt)
		return
	# 自动修车、护盾慢慢充满、收集雨水
	if not broken and regen > 0.0:
		hp = minf(max_hp, hp + regen / 60.0 * dt)
	shield_t += dt
	if shield_max > 0.0 and shield_t > 4.0 and powered():
		shield = minf(shield_max, shield + (shield_max / 20.0 * dt) * heal_k())
	if rain > 0.0:
		main.res.water += rain / 60.0 * dt * (3.0 if main.weather.kind == "rain" else 1.0)
	_drive(dt)
	_ram()
	_weapons(dt)
	_power(dt)
	_produce(dt)
	_auto_research(dt)
	if vpath == "bio":
		_bio_tick(dt)
	elif vpath == "tech":
		_tech_tick(dt)
	elif vpath == "train":
		_train_tick(dt)
	_motion_visuals(dt)   # 轮子、车身起伏放在物理帧里（开了物理插值，画面会自动补帧变顺滑）
	# 净水器：每分钟产 1 水（要有电）
	if has_effect("water"):
		main.res.water += dt / 60.0

# ---------------- 电力 ----------------
func has_room(id: String) -> bool:
	for R in rooms:
		if R.id == id:
			return true
	return false

func power_cap() -> float:
	var c: float = D.POWER_CAP + V.get("battery", 0.0) + (200.0 if has_room("power") else 0.0) + furn_sum("batt")   # 能源舱
	for e in furn:
		if e.id == "battery":
			c += 50.0
		elif e.id == "fusion":
			c += 200.0
		elif e.id == "hibattery":
			c += 150.0
		elif e.id == "ssbattery":
			c += 320.0
		elif e.id == "emc":
			c += 400.0
	return c

func powered() -> bool:
	return ghost or main.res.power > 0.0

func _power(dt: float) -> void:
	var r: Dictionary = main.res
	var night: float = main.night
	var gain := 0.0
	var wx: float = 0.4 if main.weather.amount > 0.3 else 1.0   # 沙尘、下雨、辐射风暴、下雪：太阳能只剩四成
	gain += (solar * (1.0 - night) + solar * night_solar * night) * wx   # 太阳能板：白天发电（光子帆夜里也发一半）
	if speed > 5.0 and not broken:
		gain += alt + wind   # 引擎发电、风力发电
	if speed > 5.0 and not broken:
		gain += 0.03                             # 开车时发动机给电瓶充电
	if has_furn("diesel") and r.power < power_cap() * 0.4 and r.fuel > 1.0:
		r.fuel -= 0.025 * dt                     # 大功率柴油发电机：发电 2.5 倍，同样的电只烧一半油
		gain += 0.25
	elif has_furn("generator") and r.power < power_cap() * 0.4 and r.fuel > 1.0:
		r.fuel -= 0.02 * dt                      # 发电机：电不够时烧油发电
		gain += 0.1
	if has_furn("chargectl"):
		gain *= 1.25                             # 智能充电控制器：所有发电 +25%
	# 用电（照网页版按使用算）：冰箱、净水、种植、产食物 / 水的设备一直开着；
	# 床、电视、全息室、医疗舱这些主角要「用」的，只有主角正在用的时候全功率，平时待机只耗 10%；落地灯夜里才亮
	var use := 0.0
	var busy: Dictionary = hero.use_e if (not hero.outside and not hero.seated and hero.act in ["sleep", "heal", "tv", "guitar", "cook", "work", "game", "leis", "shower"]) else {}
	for e in furn:
		var f: Dictionary = F.FURN[e.id]
		var pw: float = f.get("power", 0.0)
		if pw <= 0.0:
			continue
		if e.id == "lamp" or e.id == "lights":
			pw *= night
		elif f.has("use"):
			pw *= 1.0 if (not busy.is_empty() and busy.get("node") == e.node) else 0.1
		use += pw
	var pc := best_pc()   # 电脑算的时候耗电
	if not pc.is_empty() and (pc_auto or (hero.act == "work" and hero.at_pc) or hero.act == "game"):
		use += float(F.FURN[pc.id].pcw)
	use += spots.size() * 0.02 * night
	if trailer == "xpod":
		use += 0.01
	use += (space_mul - 1.0) * 0.02   # 空间核心越大越耗电
	gain += vp_gen   # 外星科技路线：自带发电
	if has_room("power"):
		gain += 0.02   # 能源舱
	if has_furn("fusion"):
		gain += 0.03
	if has_furn("emc"):
		gain += 0.12
	pow_net = gain - use
	r.power = clampf(r.power + (gain - use) * dt, 0.0, power_cap())

# ======================= 研究和制作 =======================
func knows_part(id: String) -> bool:
	if id in D.BP_START:
		return true
	var pp: Dictionary = D.PARTS[id]
	if pp.has("path"):
		if pp.path != vpath or vlv < int(pp.plv):
			return false
		if not pp.get("heavy", false):
			return true   # 路线专属：到了等级就会做（列车重炮还要研究）
	for k in learned:
		if id in D.research(k).get("parts", []):
			return true
	return false

func knows_trailer(id: String) -> bool:
	for k in learned:
		if id in D.research(k).get("trailers", []):
			return true
	return false

func queue_trailer(id: String) -> bool:
	var cost: Dictionary = Vehicles.TRAILERS[id].cost
	if not can_afford(cost):
		return false
	pay(cost)
	crafts.append({"id": id, "t": 3, "p": 0.0, "trailer": true})
	return true

const FOLD_COST := {"scrap": 100, "alien": 15}
func queue_fold() -> bool:
	if not can_afford(FOLD_COST):
		return false
	pay(FOLD_COST)
	crafts.append({"id": "foldmod", "t": 5, "p": 0.0, "fold": true})
	return true

# 换上仓库里的挂车（原来的挂车放回仓库）
func hitch(id: String) -> void:
	if carriage_count() > 0:
		main.say("火车头挂着自己的车厢，不能再挂挂车了")
		return
	trl_inv.erase(id)
	if trailer != "":
		trl_inv.append(trailer)
	set_trailer(id)

func unhitch() -> void:
	if trailer != "":
		trl_inv.append(trailer)
		set_trailer("")

func knows_gear(id: String) -> bool:
	if id in D.GEAR_BP_START:
		return true
	for k in learned:
		if id in D.research(k).get("gear", []):
			return true
	return false

# 换上随身武器 / 防护服（换下来的放回仓库）
func equip_gear(id: String) -> void:
	gear.erase(id)
	var old: String = hero.hand if D.HAND.has(id) else hero.suit
	gear.append(old)
	hero.equip(id)

func dismantle_gear(id: String) -> Dictionary:
	gear.erase(id)
	var v := D.scrap_value({"id": id, "t": D.gear(id).t})
	for k in v:
		main.res[k] += v[k]
	return v

func queue_gear(id: String) -> bool:
	var c := D.craft_cost(D.gear(id).t)
	if not can_afford(c):
		return false
	pay(c)
	crafts.append({"id": id, "t": D.gear(id).t, "p": 0.0, "gear": true})
	return true

func knows_furn(id: String) -> bool:
	if F.FURN[id].has("need_path"):
		var np: Array = F.FURN[id].need_path
		return vpath == np[0] and vlv >= int(np[1])
	var need: String = F.FURN[id].get("need", "")
	return need == "" or learned.has(need)

func craft_tier_max() -> int:
	var t: int = D.CRAFT_TIER_START
	for k in learned:
		t = maxi(t, int(D.research(k).get("tier", 0)))
	return t

func can_alien_tier() -> bool:
	return learned.has("xmat")

func can_afford(cost: Dictionary) -> bool:
	for k in cost:
		if main.res[k] < cost[k]:
			return false
	return true

func pay(cost: Dictionary) -> void:
	for k in cost:
		main.res[k] -= cost[k]

func research_ready(r: Dictionary) -> bool:
	if r.has("path") and (r.path != vpath or vlv < int(r.plv)):
		return false
	return not learned.has(r.id) and (not r.has("need") or learned.has(r.need))

func start_research(id: String) -> bool:
	var r := D.research(id)
	if not researching.is_empty() or not research_ready(r) or not can_afford(r.cost):
		return false
	pay(r.cost)
	researching = {"id": id, "p": 0.0}
	return true

func queue_craft(id: String, t: int) -> bool:
	var c := D.part_cost(id, t)
	if not can_afford(c):
		return false
	pay(c)
	main.snd.play("build")
	crafts.append({"id": id, "t": t, "p": 0.0})
	return true

func has_job() -> bool:
	return not job_spot().is_empty()

# 车里最好的电脑（研究用）；没有返回 {}
func best_pc() -> Dictionary:
	var best := {}
	for e in furn:
		if F.FURN[e.id].has("pc") and (best.is_empty() or F.FURN[e.id].pc > F.FURN[best.id].pc):
			best = e
	return best

# 能在哪儿研究：有电脑去电脑前，没电脑在工作台
func research_spot() -> Dictionary:
	var pc := best_pc()
	return pc if not pc.is_empty() else best_bench()

# 主角现在该去哪儿干活：研究优先（电脑 / 工作台），然后是工作台的制作
func job_spot() -> Dictionary:
	if not researching.is_empty():
		var rs := research_spot()
		if not rs.is_empty():
			return rs
	if not crafts.is_empty():
		return best_bench()
	return {}

var pow_net := 0.0     # 每秒净发电（发电 - 用电），仪表盘显示
var pc_auto := false   # 这一帧电脑在自己算（主角不在电脑前）

# 电脑挂机运算：有电脑、有电、主角没坐在电脑前时，研究按一半速度自己推进（照网页版）
func _auto_research(dt: float) -> void:
	pc_auto = false
	if researching.is_empty() or main.res.power <= 0.0:
		return
	var pc := best_pc()
	if pc.is_empty():
		return
	if (hero.act == "work" and hero.at_pc) or hero.act == "game":
		return   # 主角在电脑前研究（全速）/ 占着电脑打游戏
	pc_auto = true
	_research_progress(dt * 0.5 * float(F.FURN[pc.id].pc))

func _research_progress(dt: float) -> void:
	if has_effect("ai"):
		dt *= 1.5   # 外星 AI 核心帮忙
	if hero:
		dt *= 1.0 + float(hero.ce().get("research", 0.0))   # 科研套装
	if has_room("lab"):
		dt *= 1.5   # 实验舱
	researching.p += dt
	var r := D.research(researching.id)
	if researching.p >= r.time:
		learned[r.id] = true
		researching = {}
		main.say("研究完成：【%s】—— %s" % [r.name, r.d])
		main.save_game()

func job_text() -> String:
	if not researching.is_empty():
		var r := D.research(researching.id)
		return "研究【%s】%d%%%s" % [r.name, int(researching.p / r.time * 100.0), "（电脑自己在算，半速）" if pc_auto else ""]
	if not crafts.is_empty():
		var j: Dictionary = crafts[0]
		var nm: String = D.gear(j.id).name if j.get("gear", false) else D.item_name({"id": j.id, "t": j.t})
		if j.get("trailer", false):
			nm = Vehicles.TRAILERS[j.id].name
		if j.get("fold", false):
			nm = "空间折叠货舱模块"
		return "制作【%s】%d%%" % [nm, int(j.p / D.craft_time(j.t) * 100.0)]
	return ""

# 主角在电脑前（研究，全速 × 电脑倍数）或工作台前（没电脑时研究；制作）干活
func work(dt: float, e: Dictionary) -> void:
	if F.FURN[e.id].has("pc"):
		if not researching.is_empty():
			_research_progress(dt * float(F.FURN[e.id].pc))
		return
	spark_t -= dt
	if spark_t <= 0.0:
		spark_t = 0.35
		LP.burst(main.fx, e.node.global_position + Vector3(0, 0.95, 0), Color("ffd860"), 5, 2.0, 0.04)
	if not researching.is_empty() and best_pc().is_empty():
		_research_progress(dt)
	elif not crafts.is_empty():
		if has_effect("ai"):
			dt *= 1.5
		dt *= craft_speed(e.id)   # 好工作台做得快
		var j: Dictionary = crafts[0]
		j.p += dt
		if j.p >= D.craft_time(j.t):
			crafts.pop_front()
			if j.get("fold", false):
				fold_items += 1
				main.say("做好了【空间折叠货舱模块】，按 G 在改装界面「使用」")
			elif j.get("trailer", false):
				trl_inv.append(j.id)
				main.say("做好了【%s】，按 G →「挂车」挂上" % Vehicles.TRAILERS[j.id].name)
			elif j.get("gear", false):
				gear.append(j.id)
				main.say("做好了【%s】，按 G →「主角装备」换上" % D.gear(j.id).name)
			else:
				var it := {"id": j.id, "t": j.t}
				inv.append(it)
				main.say("做好了【%s】，按 G 装上" % D.item_name(it))
			main.save_game()

# ---------------- 车间设备（火车头编组的车间车厢，数据在 consist.gd 的 MACHINES） ----------------
# 车里摆着的生产设备种类（不含精炼炉）
func machines() -> Array:
	var a: Array = []
	for id in Consist.MACHINES:
		if has_furn(id):
			a.append(id)
	return a

func _machine_n(id: String) -> int:
	var n := 0
	for e in furn:
		if e.id == id:
			n += 1
	return n

# 现在为什么没在产（"" = 正在产）
func machine_stop(id: String) -> String:
	if shop_off.get(id, false):
		return "停着"
	var M: Dictionary = Consist.MACHINES[id]
	for k in M.out:
		var cap: float = fuel_cap - float(M.out[k]) if k == "fuel" else float(M.cap)
		if main.res[k] >= cap:
			return "%s够多了，先歇着" % D.RES[k].name
	for k in M.use:
		if main.res[k] < float(M.use[k]) + float(M.keep.get(k, 0.0)):
			return "%s不够" % D.RES[k].name
	return ""

func machine_text(id: String) -> String:
	var M: Dictionary = Consist.MACHINES[id]
	var n := _machine_n(id)
	var outs: Array = []
	for k in M.out:
		outs.append("%s +%s/分" % [D.RES[k].name, str(snappedf(float(M.out[k]) * n * 60.0 / float(M.every), 0.1))])
	var st := machine_stop(id)
	return "【%s】×%d　%s　%s" % [F.FURN[id].name, n, "、".join(outs), st if st != "" else "生产中 %d%%" % int(float(shop_t.get(id, 0.0)) / float(M.every) * 100.0)]

# 主界面上的一行：车间在产什么
func shop_text() -> String:
	var a: Array = []
	for id in machines():
		var M: Dictionary = Consist.MACHINES[id]
		for k in M.out:
			a.append("%s%s" % [D.RES[k].name, " +%s/分" % str(snappedf(float(M.out[k]) * _machine_n(id) * 60.0 / float(M.every), 0.1)) if machine_stop(id) == "" else " 停"])
	return "  ".join(a)

func _shop_tick(dt: float) -> void:
	for id in machines():
		if machine_stop(id) != "":
			continue
		var M: Dictionary = Consist.MACHINES[id]
		shop_t[id] = float(shop_t.get(id, 0.0)) + dt * _machine_n(id)
		if shop_t[id] < float(M.every):
			continue
		shop_t[id] = 0.0
		for k in M.use:
			main.res[k] -= float(M.use[k])
		for k in M.out:
			main.res[k] += float(M.out[k])
		main.res.fuel = minf(main.res.fuel, fuel_cap)
		var e := find_furn(id)
		if not e.is_empty():
			LP.burst(main.fx, e.node.global_position + Vector3(0, 1.2, 0), Color("ffe0a0"), 6, 1.5, 0.05)

# 精炼炉：一件改装件 → 35% 变成高一级（种类不变），没成就拆成零件（多给一半）
func smelt(it: Dictionary) -> String:
	if not has_furn("smelter"):
		return "车间里没有精炼炉"
	if not inv.has(it):
		return ""
	var nt := D.clamp_tier(it.id, int(it.t) + 1)
	inv.erase(it)
	if nt > int(it.t) and randf() < Consist.SMELT_CHANCE:
		var n := {"id": it.id, "t": nt}
		inv.append(n)
		return "精炼成功！得到【%s】" % D.item_name(n)
	var v := roundi(float(D.scrap_value(it).scrap) * 1.5)
	main.res.scrap += float(v)
	return "没炼成，化成了 %d 零件" % v

# 种植架、基因合成器：慢慢产出
func _produce(dt: float) -> void:
	var r: Dictionary = main.res
	if vpath == "train":
		_shop_tick(dt)
	if has_room("green"):   # 温室舱：不靠阳光种菜、集水
		green_t += dt
		green_w += dt
		if green_t >= 45.0:
			green_t = 0.0
			r.food += 1.0
		if green_w >= 60.0:
			green_w = 0.0
			r.water += 1.0
	var planters := 0
	for e in furn:
		if e.id == "planter":
			planters += 1
	if planters > 0 and powered():
		grow_t += dt * planters
		if grow_t >= 120.0 and r.water >= 0.5:
			grow_t = 0.0
			r.water -= 0.5
			r.food += 1.0
	# 外星生态墙：慢慢长出食物和水；克隆蔬菜舱：产食物；分子水合成器：产水
	if has_effect("eco"):
		eco_t += dt
		if eco_t >= 150.0:
			eco_t = 0.0
			r.food += 1.0
			r.water += 1.0
	if has_effect("clone"):
		clone_t += dt
		if clone_t >= 40.0:
			clone_t = 0.0
			r.food += 1.0
	if has_effect("watersyn"):
		wsyn_t += dt
		if wsyn_t >= 25.0:
			wsyn_t = 0.0
			r.water += 1.0
	# 冷凝净水器：产水；蛋白质合成设备：产食物（都要有电）
	if has_furn("condenser") and powered():
		cond_t += dt
		if cond_t >= 40.0:
			cond_t = 0.0
			r.water += 1.0
	if has_furn("protein") and powered():
		prot_t += dt
		if prot_t >= 75.0:
			prot_t = 0.0
			r.food += 1.0
	# 第二批家具：gen = 每分钟产出（要用电的没电就停）
	for e in furn:
		var gf: Dictionary = F.FURN[e.id]
		if gf.has("gen") and (not gf.has("power") or powered()):
			for k in gf.gen:
				r[k] += float(gf.gen[k]) / 60.0 * dt
	if has_effect("gene"):
		gene_t += dt
		if gene_t >= 90.0 and r.power >= 6.0:
			gene_t = 0.0
			r.power -= 6.0
			r.food += 1.0
			r.med += 0.5

func _owns_furn(id: String) -> bool:
	return has_furn(id) or furn_inv.has(id)

func has_furn(id: String) -> bool:
	for e in furn:
		if e.id == id:
			return true
	return false


func _drive(dt: float) -> void:
	var steer := Input.get_axis("steer_left", "steer_right")
	var thr := Input.get_axis("brake", "accel")
	if main.test_throttle:
		thr = 1.0   # 测试：一直踩油门
	var joy: Vector2 = main.joy_value()
	if joy.length() > 0.15:
		steer = joy.x
		thr = -joy.y
	var elec := V.has("electric") or eng_electric > 0.0
	var energy: float = main.res.power if elec else (1.0 if fuel_pct <= -1.0 else main.res.fuel)   # 用电跑的车看电量
	if dun_drive != "" or free_energy:
		energy = 1.0   # 副本里不耗油；无尽能源核心
	var can_go: bool = not broken and not locked and energy > 0.0 and not main.over
	if not can_go:
		speed = move_toward(speed, 0.0, 20.0 * dt)
		vz = move_toward(vz, 0.0, 10.0 * dt)
	elif dun_drive != "":
		if Input.is_action_just_pressed("steer_left") or (joy.x < -0.6 and absf(position.z - target_lane) < 0.3):
			target_lane = maxf(-3.5, target_lane - 3.5)
		if Input.is_action_just_pressed("steer_right") or (joy.x > 0.6 and absf(position.z - target_lane) < 0.3):
			target_lane = minf(3.5, target_lane + 3.5)
		var cr: float = V.cruise * _speed_mul()
		var want := cr
		if dun_drive == "boost":
			want = maxf(cr * 1.35, minf(V.vmax * _speed_mul(), cr * 1.5))
		elif dun_drive == "stop":
			want = 4.0 if dun_creep else 0.0
		speed = move_toward(speed, want, (25.0 if want < speed else (12.0 if dun_drive == "boost" else 8.0)) * dt)
		vz = clampf((target_lane - position.z) * 2.0, -4.0, 4.0)
	elif auto:
		if Input.is_action_just_pressed("steer_left") or (joy.x < -0.6 and absf(position.z - target_lane) < 0.3):
			target_lane = maxf(-3.5, target_lane - 3.5)
		if Input.is_action_just_pressed("steer_right") or (joy.x > 0.6 and absf(position.z - target_lane) < 0.3):
			target_lane = minf(3.5, target_lane + 3.5)
		var want: float = (V.cruise + thr * 8.0) * _speed_mul()
		speed = move_toward(speed, want, 8.0 * dt)
		vz = clampf((target_lane - position.z) * 2.0, -4.0, 4.0)
	else:
		if thr > 0.0:
			speed = move_toward(speed, V.vmax * _speed_mul(), 9.0 * thr * dt)
		elif thr < 0.0:
			speed = move_toward(speed, 0.0, 18.0 * -thr * dt)
		else:
			speed = move_toward(speed, 0.0, 2.0 * dt)
		vz = move_toward(vz, steer * 5.0 * clampf(speed / 8.0, 0.0, 1.0), 14.0 * dt)
	var moved := speed * dt
	if position.x + moved > block_x:   # 副本里被大门 / 能量核心挡住
		moved = maxf(0.0, block_x - position.x)
		speed = minf(speed, 3.0)
	position.x += moved
	position.z = clampf(position.z + vz * dt, -ROAD_HALF, ROAD_HALF)
	dist += moved
	# 耗油：白天装了太阳能板省油
	var night: float = main.night
	var tow := 1.0 + tow_weight() * 2.0
	if dun_drive != "" or free_energy:
		pass
	elif eng_electric > 0.0:
		main.res.power = maxf(0.0, main.res.power - moved / 1000.0 * eng_electric * tow)
	elif V.has("electric"):
		main.res.power = maxf(0.0, main.res.power - moved / 1000.0 * V.electric * tow)
	else:
		main.res.fuel = maxf(0.0, main.res.fuel - moved / 1000.0 * V.fuel * tow * maxf(0.0, 1.0 + fuel_pct))
	rotation.y = lerp_angle(rotation.y, -atan2(vz, maxf(speed, 3.0)), 1.0 - exp(-8.0 * dt))

# 速度倍数：天气（雪地链等不怕风雪）、挂车、引擎轮胎加成
func _speed_mul() -> float:
	var w: float = main.weather.speed_mul()
	if snow_ok:
		w = 1.0
	return w * (1.0 - tow_weight()) * maxf(0.3, 1.0 + speed_pct) * (1.6 if boost_t > 0.0 else 1.0)   # 火车头锅炉增压

func _ram() -> void:
	for m in main.monsters.get_children():
		if m.dead or m.knocked or m.is_flying() or m.kind == "rival":
			continue
		var lp: Vector3 = to_local(m.global_position)
		if lp.x < V.front + 0.3 and lp.x > V.rear - 0.2 and absf(lp.z) < V.hw + 0.4:
			if speed > 5.0:
				var side := 1.0 if lp.z > 0.0 else -1.0
				var push := global_transform.basis.x * speed * 0.7 + global_transform.basis.z * side * 5.0 + Vector3.UP * (5.0 + speed * 0.25)
				var mhp: float = m.info().hp
				m.hit_by_car(speed * 2.2 * (1.0 + ram_bonus) * (2.0 if boost_t > 0.0 else 1.0), push)
				if ram_bonus <= 0.0:
					take_damage((0.4 + mhp * 0.02) * (1.0 - ramguard))
				shake = maxf(shake, 0.12)
				main.add_bump()
			else:
				m.position += global_transform.basis.z * signf(lp.z) * 0.1

# 车现在的速度向量（怪物远程攻击算提前量用）
func velocity() -> Vector3:
	return global_transform.basis.x * speed + Vector3(0, 0, vz)

# 这个位置有没有被车灯 / 探照灯照到（夜里才算；白天到处都亮）
func is_lit(p: Vector3) -> bool:
	if main.night < 0.5:
		return true
	var lp := to_local(p)
	if lp.x > 1.5 and lp.x < 32.0 and absf(lp.z) < 2.0 + lp.x * 0.3:
		return true
	return not spots.is_empty() and lp.x > 1.0 and lp.x < 45.0 and absf(lp.z) < 1.0 + lp.x * 0.2

func take_damage(d: float) -> void:
	if broken:
		return
	if main.dun.dueling() and (main.dun.phase != "run" or main.dun.done):
		return   # 对战还没开始 / 已经分出胜负
	if burrow_t > 0.0:
		return   # 钻在地下，打不到
	d *= maxf(0.3, 1.0 - V.get("armor", 0.0) - dr)   # 垃圾车皮厚、装甲减伤
	if vpath == "bio":
		d *= 1.0 - minf(0.3, 0.1 * live_bugs("tank"))   # 巨甲虫顶在前面
	if not ghost and vpath == "bio" and vlv >= 8 and burrow_cd <= 0.0 and hp - d < max_hp * 0.35:
		burrow_t = 4.0
		burrow_cd = 40.0
		main.say("潜地！车钻进地下躲开了这一波攻击")
		LP.burst(main.fx, global_position + Vector3(0, 0.5, 0), Color("8a6a48"), 40, 7.0, 0.2)
		return
	shield_t = 0.0
	if shield > 0.0:   # 护盾先挨打
		var a := minf(shield, d)
		shield -= a
		d -= a
		if shield <= 0.0 and vpath == "tech" and vlv >= 3 and phase_cd <= 0.0:
			phase_t = 3.0   # 相位护盾：3 秒后自动重启
	hp = maxf(0.0, hp - d)
	main.snd.play("hit", global_position if ghost else null, clampf(d - 4.0, -4.0, 6.0))
	shake = maxf(shake, clampf(d * 0.015, 0.0, 0.15))   # 被咬一口只晃一点点，挨重击才晃得厉害
	if hp <= 0.0:
		broken = true
		if dun_drive == "" and not ghost:
			main.say("车被打瘫了！按 F 花 %d 零件修车" % repair_cost())

func repair() -> bool:
	var cost := float(repair_cost())   # 车里有工作台修车更省
	if main.res.scrap < cost:
		main.say("零件不够 %d 个，修不了车" % int(cost))
		return false
	main.res.scrap -= cost
	hp = minf(max_hp, hp + max_hp * 0.5)
	broken = false
	main.say("修好了一半耐久（零件 -%d）" % int(cost))
	return true

# ======================= 车内家具 =======================
# 车厢分成几个「区域」：0 = 主车厢，1 = 挂车车厢（有的话）。每个区域自己一套地板格子。
# 主角、宠物都用主车厢的坐标；挂车区域的家具位置加上 off 就是主车厢坐标（从车尾门走进挂车）
const FLOOR_Y := 0.06
var zones: Array = []       # [{root, cols, rows, x0, z0, off}]

func _main_zone() -> void:
	var zc := int(round(cols / space_s))
	var zr := int(round(rows / space_s))
	zones = [{"root": furn_root, "cols": zc, "rows": zr, "x0": -zc * F.CELL / 2.0, "z0": -zr * F.CELL / 2.0, "off": Vector3.ZERO, "key": "main"}]

# 挂车车厢也一起变大（同一个缩放）
func _trailer_zone() -> void:
	if trailer == "" or trl.is_empty():
		return
	var t: Dictionary = Vehicles.TRAILERS[trailer]
	if t.cols <= 0:
		return
	var root: Node3D = trl.get("root")
	if root == null:
		root = Node3D.new()
		trl.cargo.add_child(root)
		trl.root = root
	root.scale = Vector3.ONE * space_s
	root.position.y = FLOOR_Y * (1.0 - space_s)
	var zc := int(round(t.cols / space_s))
	var zr := int(round(t.rows / space_s))
	var tx := Vehicles.trailer_x(veh_id, trailer)
	zones.append({"root": root, "cols": zc, "rows": zr, "x0": -zc * F.CELL / 2.0, "z0": -zr * F.CELL / 2.0,
		"off": Vector3(tx - V.cx, t.fy - V.fy, 0) / space_s, "key": "trl"})

# 空间核心变了：车内重新缩放，家具按原来的位置摆回去（摆不下的收进仓库）
# ---------------- 车辆经验和升级 ----------------
func add_vxp(x: float) -> void:
	if vlv >= VPath.MAX_LV:
		return
	var before := vxp >= VPath.need(vlv)
	vxp += x
	if not before and vxp >= VPath.need(vlv):
		main.say("车辆经验够了，可以升级到 Lv%d！按 U 打开「车辆升级」%s" % [vlv + 1, "（第一次升级要选进化路线）" if vpath == "" else ""])

func can_upgrade() -> bool:
	return vlv < VPath.MAX_LV and vxp >= VPath.need(vlv)

# 升一级；第一次升级要给路线
func upgrade(path: String) -> bool:
	if not can_upgrade():
		return false
	if vpath == "":
		if not VPath.PATHS.has(path):
			return false
		vpath = path
	main.snd.play("win")
	vxp -= VPath.need(vlv)
	vlv += 1
	apply_mounts()
	hp = max_hp   # 升级顺便修满
	broken = false
	var P: Dictionary = VPath.PATHS[vpath]
	var news: Array = []
	for id in D.PARTS:
		var pp: Dictionary = D.PARTS[id]
		if pp.get("path", "") == vpath and int(pp.get("plv", 0)) == vlv and (not pp.get("heavy", false) or id == "h_rocket"):   # 重炮只送第一门火箭巢，别的自己做
			var it := {"id": id, "t": D.clamp_tier(id, mini(6, 2 + vlv / 2))}
			inv.append(it)
			news.append("送你一件【%s】（按 G 装上，以后也能在工作台做）" % D.item_name(it))
	if vpath == "train" and vlv == 3 and consist.is_empty():
		consist.append({"uid": 1, "type": "pass"})
		apply_mounts()
		news.append("送你第一节【客车】（按 G →「列车编组」造更多车厢）")
	if vpath == "bio" and vlv == 3 and not _owns_furn("hatchpool"):
		furn_inv.append("hatchpool")
		news.append("送你一个【孵化池】（按 B 摆进车里，按 J 打开虫巢）")
	for u in P.unlocks:
		if u[0] == vlv:
			news.append("%s：%s" % [u[1], u[2]])
	main.say("%s升到了 Lv%d！%s" % [V.name, vlv, ("解锁 " + "；".join(news)) if not news.is_empty() else ""])
	main.chat.sys("【系统】%s 的%s进化到了「%s」Lv%d！" % [main.chat.me, V.name, P.nick, vlv], 0.5)
	for k in 3:
		LP.burst(main.fx, global_position + Vector3(randf_range(-2, 2), 1.5, randf_range(-1, 1)), Color(P.col), 30, 6.0, 0.12)
	shake = 0.5
	main.save_game()
	return true

# ---------------- 外星生物路线：能力 ----------------
func _bio_tick(dt: float) -> void:
	burrow_cd -= dt
	if burrow_t > 0.0:
		burrow_t -= dt
		if burrow_t <= 0.0:
			main.say("钻出地面！")
			LP.burst(main.fx, global_position + Vector3(0, 0.5, 0), Color("8a6a48"), 30, 6.0, 0.18)
	minions = minions.filter(func(x): return is_instance_valid(x))
	_brood_tick(dt)
	# Lv10 虫群风暴：附近有 4 只以上的怪时，一圈酸雾 + 孵出一窝小虫
	if vlv >= 10:
		storm_t -= dt
		if storm_t <= 0.0 and _monsters_near(18.0) >= 4:
			storm_t = 45.0
			for m in main.monsters.get_children():
				if not m.dead and m.global_position.distance_to(global_position) < 12.0:
					m.hurt(80.0 * (1.0 + vlv * 0.1))
			for k in 4:
				LP.burst(main.fx, global_position + Vector3(randf_range(-6, 6), 0.8, randf_range(-5, 5)), Color("9be05a"), 40, 8.0, 0.2)
			_hatch(6)   # 虫后一口气孵一窝
			shake = 0.6
			main.say("虫群风暴！酸雾吞没了周围的怪")

func _monsters_near(r: float) -> int:
	var n := 0
	for m in main.monsters.get_children():
		if not m.dead and m.global_position.distance_to(global_position) < r:
			n += 1
	return n

# ---------------- 虫巢（brood.gd） ----------------
func brood_n(k: String) -> int:
	return int(brood.get(k, {}).get("n", 0))

func brood_lv(k: String) -> int:
	return int(brood.get(k, {}).get("lv", 1))

func brood_total() -> int:
	var n := hatch_q.size()
	for k in brood:
		n += brood_n(k)
	return n

func _brood_set(k: String, n: int, lv: int) -> void:
	brood[k] = {"n": maxi(0, n), "lv": clampi(lv, 1, Brood.MAX_EVO)}

# 排队孵一只；不行就返回原因
func queue_hatch(k: String) -> String:
	var K: Dictionary = Brood.KINDS[k]
	if vpath != "bio" or vlv < int(K.lv):
		return "要外星生物路线 Lv%d 才能孵%s" % [K.lv, K.name]
	if not K.ready:
		return "%s还没开放（下一步做）" % K.name
	if not has_furn("hatchpool"):
		return "车里要摆一个孵化池才能孵虫子（按 B 布置）"
	if brood_total() >= Brood.cap(vlv):
		return "虫子满了（最多 %d 只，车辆升级能养更多）" % Brood.cap(vlv)
	if main.res.bio < float(K.cost):
		return "生物质不够（要 %d）" % K.cost
	main.res.bio -= float(K.cost)
	hatch_q.append({"k": k, "t": 0.0})
	return ""

func evolve(k: String) -> String:
	var lv := brood_lv(k)
	if lv >= Brood.MAX_EVO:
		return "已经进化到顶了"
	var c := Brood.evo_cost(lv)
	if main.res.bio < float(c):
		return "生物质不够（要 %d）" % c
	main.res.bio -= float(c)
	_brood_set(k, brood_n(k), lv + 1)
	for mn in minions:
		if mn.persistent and mn.kind == k:
			mn.set_evo(lv + 1)
	main.say("%s进化到了 %d 级！" % [Brood.KINDS[k].name, lv + 1])
	return ""

# 孵化队列、孵化池产出、让场上的常驻虫子数量和虫巢里记的一致
func _brood_tick(dt: float) -> void:
	var pool := has_furn("hatchpool")
	if pool:
		pool_t += dt
		if pool_t >= 60.0:
			pool_t = 0.0
			main.res.bio += 2.0
			main.res.food += 1.0
	if pool and not hatch_q.is_empty():
		var q: Dictionary = hatch_q[0]
		q.t = float(q.t) + dt * (2.0 if vlv >= 10 else 1.0)   # Lv10 虫后：孵得快一倍
		if q.t >= float(Brood.KINDS[q.k].time):
			hatch_q.pop_front()
			_brood_set(q.k, brood_n(q.k) + 1, brood_lv(q.k))
			main.say("孵化池里爬出一只%s" % Brood.KINDS[q.k].name)
	if main.dun.active and main.dun.phase in ["warp_in", "warp_out"]:
		return
	_exped_tick(dt)
	# 场上的常驻虫子数量跟虫巢里记的一致（死了少的、刚孵的要放出来；出去远征的飞虫不算）
	for k in Brood.ORDER:
		var want := brood_n(k) - (expeds.size() if k == "flyer" else 0)
		if live_bugs(k) < want:
			_spawn_bug(k, true)
	_dispatch_workers()

func live_bugs(k: String) -> int:
	var n := 0
	for mn in minions:
		if is_instance_valid(mn) and mn.persistent and mn.kind == k:
			n += 1
	return n

func idle_workers() -> int:
	var n := 0
	for mn in minions:
		if is_instance_valid(mn) and mn.persistent and mn.kind == "worker" and not mn.on_job():
			n += 1
	return n

# 工虫：路边有没搜过的建筑，就派一只闲着的工虫去（车不用停）
func _dispatch_workers() -> void:
	if main.dun.active or idle_workers() <= 0:
		return
	for b in main.road.buildings.values():
		var key := str(b.key)
		if main.road.searched.has(key) or bug_busy.has(key) or main.pending_search.get("key", null) == b.key or main.arm_b.get("key", null) == b.key or (hero.outside and hero.search_b.get("key", null) == b.key):
			continue
		var ahead: float = b.x - position.x
		if ahead < -12.0 or ahead > 28.0:
			continue
		for mn in minions:
			if is_instance_valid(mn) and mn.persistent and mn.kind == "worker" and not mn.on_job():
				mn.start_job(b)
				bug_busy[key] = true
				main.say("工虫爬去搜【%s】" % b.name)
				return

# ---------------- 飞虫远征 ----------------
func send_flyer() -> String:
	for mn in minions:
		if is_instance_valid(mn) and mn.persistent and mn.kind == "flyer":
			expeds.append({"t": Brood.EXPED_TIME, "lv": mn.evo})
			LP.burst(main.fx, mn.global_position, Color("9be05a"), 10, 3.0, 0.06)
			minions.erase(mn)
			mn.queue_free()
			main.say("一只飞虫飞去远方探索了（%d 秒后回来）" % int(Brood.EXPED_TIME))
			return ""
	return "没有在家的飞虫"

func _exped_tick(dt: float) -> void:
	for e in expeds.duplicate():
		e.t = float(e.t) - dt
		if e.t > 0.0:
			continue
		expeds.erase(e)
		var lv: int = int(e.lv)
		if randf() < Brood.exped_risk(lv):
			_brood_set("flyer", brood_n("flyer") - 1, brood_lv("flyer"))
			main.say("一只出去远征的飞虫没有回来……")
			continue
		var km: float = position.x / 1000.0
		var r: Dictionary = main.res
		var got: Array = []
		var mul := 1.0 + 0.15 * (lv - 1) + km * 0.03
		var cache := randf() < 0.1
		if cache:
			mul *= 3.0
		for k in [["scrap", 8, 20], ["ammo", 10, 30], ["fuel", 3, 10], ["bio", 2, 6]]:
			var n := roundi(randf_range(k[1], k[2]) * mul)
			r[k[0]] += n
			got.append("%s +%d" % [D.RES[k[0]].name, n])
		if cache:
			r.alien += 3.0
			r.food += 4.0
			r.med += 2.0
			got.append("外星晶体 +3、食物 +4、药品 +2")
		if randf() < (0.4 if not cache else 1.0):
			var it := {"id": D.random_part(), "t": 1}
			it.t = D.clamp_tier(it.id, D.roll_tier(km, 1 if cache else 0, false))
			inv.append(it)
			got.append("改装件【%s】" % D.item_name(it))
		if randf() < 0.3:
			var cid: String = main.Clothes.roll(["market", "military", "lab", "farm", "camp"].pick_random(), km, 0)
			if cid != "":
				hero.add_cloth(cid)
				got.append("衣服【%s】" % main.Clothes.get_item(cid).name)
		main.say("飞虫远征回来了%s：%s" % ["，还发现了一个隐藏补给点" if cache else "", "、".join(got)])

func _spawn_bug(k: String, persistent: bool) -> Node3D:
	var mn := Minion.new()
	mn.setup(main, k, brood_lv(k), persistent)
	main.fx.add_child(mn)
	mn.global_position = global_position + global_transform.basis.x * V.rear + Vector3(0, 0, randf_range(-1.0, 1.0))
	minions.append(mn)
	LP.burst(main.fx, mn.global_position + Vector3(0, 0.6, 0), Color("9be05a"), 12, 4.0, 0.1)
	return mn

# 常驻虫子被打死了
func on_bug_dead(mn: Node) -> void:
	var k: String = mn.kind
	if mn.on_job():
		bug_busy.erase(str(mn.job.key))   # 没搜完，建筑还能再搜
	minions.erase(mn)
	_brood_set(k, brood_n(k) - 1, brood_lv(k))
	main.say("一只%s被打死了（虫巢 J 里能再孵）" % Brood.KINDS[k].name)

# 虫群风暴孵的临时小虫（打一会儿就化掉）
func _hatch(n: int) -> void:
	for k in n:
		var mn := Minion.new()
		mn.setup(main, "warrior", maxi(brood_lv("warrior"), 2), false)
		main.fx.add_child(mn)
		mn.global_position = global_position + global_transform.basis.x * V.rear + Vector3(0, 0, randf_range(-1.0, 1.0))
		minions.append(mn)
	LP.burst(main.fx, global_position + global_transform.basis.x * V.rear + Vector3(0, 0.6, 0), Color("9be05a"), 16, 4.0, 0.1)

# Lv6 生物质消化：打死怪回点血，偶尔吐出一份食物
func on_kill_path(mhp := 0.0) -> void:
	if vpath == "bio" and vlv >= 3:
		main.res.bio += Brood.kill_bio(mhp)   # 生物质
	if vpath == "bio" and vlv >= 6:
		hp = minf(max_hp, hp + max_hp * 0.015)
		if randf() < 0.06:
			main.res.food += 1.0   # 悄悄加，不刷屏

# ---------------- 外星科技路线：能力 ----------------
func _tech_tick(dt: float) -> void:
	# 舰桥：2 架无人机
	drones = drones.filter(func(x): return is_instance_valid(x))
	if has_room("bridge") and drones.size() < 2:
		var dn := Drone.new()
		dn.main = main
		dn.idx = drones.size()
		main.fx.add_child(dn)
		dn.global_position = global_position + Vector3(0, 3.0, 0)
		drones.append(dn)
	# 外星科技：护盾一直在慢慢回（打仗时也回），每秒回 5%
	if phase_t <= 0.0 and shield < shield_max:
		shield = minf(shield_max, shield + (shield_max * 0.05 * dt) * heal_k())
	phase_cd -= dt
	jump_cd -= dt
	if phase_t > 0.0:
		phase_t -= dt
		if phase_t <= 0.0:
			shield = shield_max
			phase_cd = 20.0
			main.say("相位护盾重启！")
			LP.burst(main.fx, global_position + Vector3(0, 1.2, 0), Color("73eff7"), 30, 5.0, 0.1)
	# Lv7 相位跃迁：前面挡着大家伙、或者被围住又快不行了 → 瞬间往前闪 18 米
	if vlv >= 7 and jump_cd <= 0.0 and not locked and not broken and speed > 2.0:
		var want := false
		for m in main.monsters.get_children():
			if m.dead:
				continue
			var lp: Vector3 = to_local(m.global_position)
			if m.is_heavy() and not m.info().get("block", false) and lp.x > 0.0 and lp.x < 10.0 and absf(lp.z) < 2.5:
				want = true
		if hp < max_hp * 0.5 and _monsters_near(8.0) >= 3:
			want = true
		if want:
			var to: float = minf(position.x + 18.0, block_x - 0.5)
			if to > position.x + 4.0:
				jump_cd = 25.0
				LP.burst(main.fx, global_position + Vector3(0, 1.0, 0), Color("73eff7"), 40, 6.0, 0.12)
				position.x = to
				reset_physics_interpolation()
				LP.burst(main.fx, global_position + Vector3(0, 1.0, 0), Color("e2fbff"), 40, 6.0, 0.12)
				main.say("相位跃迁！")
	# Lv10 轨道打击：怪多的时候，从天上打一道光柱到怪最密的地方
	if vlv >= 10:
		strike_t -= dt
		if strike_t <= 0.0 and _monsters_near(35.0) >= 4:
			strike_t = 40.0
			var best: Node3D = null
			var bn := 0
			for m in main.monsters.get_children():
				if m.dead or m.global_position.distance_to(global_position) > 35.0:
					continue
				var c := 0
				for o in main.monsters.get_children():
					if not o.dead and o.global_position.distance_to(m.global_position) < 7.0:
						c += 1
				if c > bn:
					bn = c
					best = m
			if best:
				var at: Vector3 = best.global_position
				for m in main.monsters.get_children():
					if not m.dead and m.global_position.distance_to(at) < 7.0:
						m.hurt(150.0 * (1.0 + vlv * 0.1))
				var beam := LP.cyl(main.fx, 2.2, 60.0, at + Vector3(0, 30, 0), Color("a8f8ff"), Vector3.ZERO, 12, -1.0, 6.0)
				beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var tw := main.create_tween()
				tw.tween_property(beam, "scale", Vector3(0.05, 1, 0.05), 0.7)
				tw.tween_callback(beam.queue_free)
				LP.burst(main.fx, at + Vector3(0, 0.5, 0), Color("73eff7"), 60, 12.0, 0.25)
				shake = 0.7
				main.say("轨道打击！")

# ---------------- 路线外观 ----------------
func _path_fade(nodes: Array, n: Vector3, roof := false) -> void:
	_fade_part(nodes, n, roof)
	path_fades.append(fade_parts.back())

func _path_visuals() -> void:
	for f in path_fades:
		fade_parts.erase(f)
	path_fades.clear()
	bio_legs.clear()
	bio_pulse.clear()
	tech_spin.clear()
	shield_bubble = null
	smoke = null
	if path_vis:
		path_vis.free()
	path_vis = Node3D.new()
	body.add_child(path_vis)
	if vpath == "bio":
		Paths.bio(self, path_vis, vlv)
	elif vpath == "tech":
		Paths.tech(self, path_vis, vlv)
	elif vpath == "train":
		Paths.train(self, path_vis, vlv)

# ---------------- 火车头：车厢 ----------------
func carriage_count() -> int:
	return consist.size() if vpath == "train" else 0

# ---------------- 火车头编组（consist.gd） ----------------
func _free_uid() -> int:
	for u in range(1, Consist.MAX + 1):
		var used := false
		for c in consist:
			if int(c.uid) == u:
				used = true
		if not used:
			return u
	return -1

# 造一节新车厢挂在最后面；不行返回原因
func add_carriage(type: String) -> String:
	if vpath != "train":
		return "只有火车头路线能挂车厢"
	if consist.size() >= Consist.cap(vlv):
		return "车厢满了（Lv%d 最多 %d 节，升级能多挂）" % [vlv, Consist.cap(vlv)]
	if vlv < int(Consist.TYPES[type].lv):
		return "%s要 Lv%d 才能造" % [Consist.TYPES[type].name, Consist.TYPES[type].lv]
	var cost := Consist.build_cost(consist.size())
	if main.res.scrap < float(cost):
		return "零件不够（要 %d）" % cost
	main.res.scrap -= float(cost)
	consist.append({"uid": _free_uid(), "type": type})
	apply_mounts()
	return ""

# 换车厢类型：客车 / 车间里的家具收进仓库，炮车上的武器拆回仓库
func set_carriage_type(i: int, type: String) -> String:
	var c: Dictionary = consist[i]
	if c.type == type:
		return ""
	if vlv < int(Consist.TYPES[type].lv):
		return "%s要 Lv%d 才能换" % [Consist.TYPES[type].name, Consist.TYPES[type].lv]
	if main.res.scrap < float(Consist.CHANGE_COST):
		return "零件不够（要 %d）" % Consist.CHANGE_COST
	main.res.scrap -= float(Consist.CHANGE_COST)
	_strip_carriage(c)
	c.type = type
	apply_mounts()
	return ""

func remove_carriage(i: int) -> void:
	var c: Dictionary = consist[i]
	_strip_carriage(c)
	consist.remove_at(i)
	main.res.scrap += float(Consist.build_cost(consist.size()) / 2)   # 拆掉退一半零件
	apply_mounts()

func move_carriage(i: int, d: int) -> void:
	var j := i + d
	if j < 0 or j >= consist.size():
		return
	var c: Dictionary = consist[i]
	consist[i] = consist[j]
	consist[j] = c
	apply_mounts()

func _strip_carriage(c: Dictionary) -> void:
	for s in ["gun%da" % c.uid, "gun%db" % c.uid]:
		if mounts.has(s):
			inv.append(mounts[s])
			mounts.erase(s)
	var zk := "car_%d" % c.uid
	for e in furn.duplicate():
		if e.z < zones.size() and zones[e.z].get("key", "") == zk:
			furn_inv.append(e.id)
			remove_furn(e)

func _carriage_x(i: int) -> float:
	return V.rear - 0.55 - CAR_L / 2.0 - i * (CAR_L + 0.55)

# 编组变了（多了 / 少了 / 换类型 / 换顺序）：车厢全部重造、重新划家具区域（家具按车厢编号摆回去）
func _ensure_carriages() -> void:
	var want: Array = consist if vpath == "train" else []
	var same := want.size() == carriages.size()
	if same:
		for i in want.size():
			if int(want[i].uid) != int(carriages[i].uid) or String(want[i].type) != String(carriages[i].type):
				same = false
	if same:
		return
	if not want.is_empty() and trailer != "":
		trl_inv.append(trailer)
		set_trailer("")
		main.say("火车头要挂自己的车厢：原来的挂车收进仓库了")
	var keep: Array = furn_save() if inner else []
	for c in carriages:
		for f in c.fades:
			fade_parts.erase(f)
		c.node.queue_free()
	carriages.clear()
	for i in want.size():
		carriages.append(_build_carriage(i, int(want[i].uid), String(want[i].type)))
	if inner:
		for e in furn:
			e.node.queue_free()
		furn.clear()
		_rebuild_zones()
		furn_from(keep)

func _build_carriage(i: int, uid: int, type: String) -> Dictionary:
	var x := _carriage_x(i)
	var T: Dictionary = Consist.TYPES[type]
	var n := Node3D.new()
	n.position = Vector3(x, V.fy, 0)
	body.add_child(n)
	var f0 := fade_parts.size()
	Paths.carriage(self, n, type, CAR_L)
	if not T.furn:   # 不住人的车厢里堆点货
		for k in 3:
			LP.box(n, Vector3(0.5, 0.4, 0.5), Vector3(-0.9 + k * 0.9, 0.24, (k % 2 - 0.5) * 0.4), [Color("8a6a42"), Color("4c5a36"), Color("6a6a62")][k])
	var root := Node3D.new()
	n.add_child(root)
	return {"node": n, "root": root, "x": x, "uid": uid, "type": type, "fades": fade_parts.slice(f0)}

func _carriage_zones() -> void:
	for c in carriages:
		if not Consist.TYPES[c.type].furn:
			continue   # 货车、装甲车、炮车里不摆家具
		var root: Node3D = c.root
		root.scale = Vector3.ONE * space_s
		root.position.y = FLOOR_Y * (1.0 - space_s)
		var zc := int(round((int(CAR_L / F.CELL) - 1) / space_s))
		var zr := int(round(rows / space_s))
		zones.append({"root": root, "cols": zc, "rows": zr, "x0": -zc * F.CELL / 2.0, "z0": -zr * F.CELL / 2.0,
			"off": Vector3(float(c.x) - V.cx, 0, 0) / space_s, "key": "car_%d" % int(c.uid), "shop": c.type == "shop"})

# 区域变了（多了车厢）：家具按原来的位置摆回去
func _relayout() -> void:
	var keep := furn_save()
	for e in furn:
		e.node.queue_free()
	furn.clear()
	_rebuild_zones()
	furn_from(keep)

# 重新划所有家具区域：主车厢、挂车、火车车厢、外星科技舱室
func _rebuild_zones() -> void:
	_main_zone()
	_trailer_zone()
	_carriage_zones()
	_room_zones()

# ---------------- 外星科技：空间门和舱室 ----------------
func _ensure_rooms() -> void:
	if inner == null or ghost:
		return
	var want: Array = []
	if vpath == "tech":
		for R in VPath.ROOMS:
			if vlv >= int(R.lv):
				want.append(R)
	if want.size() == rooms.size():
		return
	for k in range(rooms.size(), want.size()):
		rooms.append(_build_room(want[k], k))
	if gate_vis == null:
		gate_vis = _gate_node(inner)
		_void_node()
	_relayout()
	if main.started:
		main.say("空间门那边多了一个【%s】（按 V 切换去看，按 B 布置家具）" % rooms.back().name)

func _room_zones() -> void:
	for k in rooms.size():
		var R: Dictionary = rooms[k]
		zones.append({"root": R.node, "cols": R.cols, "rows": R.rows, "x0": -R.cols * F.CELL / 2.0, "z0": -R.rows * F.CELL / 2.0,
			"off": R.node.position, "key": "room_" + String(R.id), "room": k, "name": R.name})
	if gate_vis:
		gate_vis.position = Vector3(0, 0, zones[0].z0 + 0.02)

# 舱室下面的「虚空」：一大片深蓝带星星，看舱室时像飘在太空里
func _void_node() -> void:
	var v := Node3D.new()
	v.position = Vector3(ROOM_X + ROOM_GAP * 2.0, ROOM_Y - 6.0, 0)
	inner.add_child(v)
	LP.box(v, Vector3(220, 0.1, 220), Vector3.ZERO, Color("0a0e24"), Vector3.ZERO, 1.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for k in 260:
		var c: Color = [Color("f4f4ff"), Color("73eff7"), Color("c27bd6")][k % 3]
		LP.box(v, Vector3.ONE * rng.randf_range(0.06, 0.18), Vector3(rng.randf_range(-100, 100), 0.1, rng.randf_range(-100, 100)), c, Vector3.ZERO, 4.0)
	for mi in v.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# 空间门：一圈发紫光的椭圆 + 半透明的「水面」（面朝 +z）
func _gate_node(parent: Node3D) -> Node3D:
	var g := Node3D.new()
	parent.add_child(g)
	var ring := LP.cyl(g, 0.45, 0.05, Vector3(0, 0.75, 0.02), Color("c27bd6"), Vector3(PI / 2, 0, 0), 20, -1.0, 3.0)
	ring.scale = Vector3(0.75, 1.0, 1.55)
	var disk := LP.cyl(g, 0.4, 0.02, Vector3(0, 0.75, 0.04), Color("73eff7"), Vector3(PI / 2, 0, 0), 20, -1.0, 2.0)
	disk.scale = Vector3(0.75, 1.0, 1.55)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.93, 0.97, 0.45)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = Color("73eff7")
	m.emission_energy_multiplier = 1.5
	disk.material_override = m
	for mi in g.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return g

func _build_room(R: Dictionary, k: int) -> Dictionary:
	var n := Node3D.new()
	n.position = Vector3(ROOM_X + k * ROOM_GAP, ROOM_Y, 0)
	inner.add_child(n)
	var cols: int = int(R.cols)
	var rws: int = int(R.rows)
	var W: float = cols * F.CELL
	var Dp: float = rws * F.CELL
	var H := 2.6
	var wall := Color("b8bec8")
	LP.box(n, Vector3(W + ALC + 0.2, 0.1, Dp + 0.2), Vector3(ALC / 2, 0.0, 0), Color(R.floor))   # 地板（+x 那头多出一块凹室）
	LP.box(n, Vector3(0.04, 0.02, Dp), Vector3(W / 2 + 0.02, 0.06, 0), Color("73eff7"), Vector3.ZERO, 3.0)   # 凹室分界线
	for z in [-1, 1]:   # 地板两边的青色灯带
		LP.box(n, Vector3(W, 0.02, 0.04), Vector3(0, 0.06, z * (Dp / 2 - 0.1)), Color("73eff7"), Vector3.ZERO, 3.0)
	# 四面墙（看舱室时朝着镜头的那面变透明）；长边墙上开窗，窗外是星空
	for s in [-1, 1]:
		var wl := LP.box(n, Vector3(W + ALC + 0.2, H, 0.1), Vector3(ALC / 2, H / 2, s * (Dp / 2 + 0.05)), wall)
		var parts: Array = [wl]
		var nw: int = maxi(1, int(W / 2.2))
		for w in nw:
			var wx: float = -W / 2 + (w + 0.5) * W / nw
			if s == -1 and absf(wx) < 0.8:
				continue   # 空间门的位置不开窗
			parts.append(LP.box(n, Vector3(1.2, 0.9, 0.12), Vector3(wx, 1.5, s * (Dp / 2 + 0.05)), Color("0a0e24"), Vector3.ZERO, 0.6))
			for st in 6:
				parts.append(LP.box(n, Vector3(0.03, 0.03, 0.13), Vector3(wx + randf_range(-0.55, 0.55), 1.5 + randf_range(-0.4, 0.4), s * (Dp / 2 + 0.05)), Color("f4f4ff"), Vector3.ZERO, 3.0))
		_fade_part(parts, Vector3(0, 0, s), false, false, n)
	for s in [-1, 1]:
		var ew := LP.box(n, Vector3(0.1, H, Dp + 0.2), Vector3(s * (W / 2 + 0.05) + (ALC if s > 0 else 0.0), H / 2, 0), wall.darkened(0.06))
		_fade_part([ew], Vector3(s, 0, 0), false, false, n)
	var g := _gate_node(n)
	g.position = Vector3(0, 0, -Dp / 2 + 0.02)
	var nm := Label3D.new()
	nm.text = String(R.name)
	nm.font = main.ui_font
	nm.font_size = 64
	nm.pixel_size = 0.006
	nm.modulate = Color(R.col)
	nm.outline_size = 10
	nm.position = Vector3(0, 2.25, -Dp / 2 + 0.12)
	_room_decor(n, String(R.id), W, Dp)
	n.add_child(nm)
	var lt := OmniLight3D.new()
	lt.position = Vector3(0, H - 0.3, 0)
	lt.omni_range = maxf(W, Dp) * 0.9
	lt.light_energy = 0.6
	lt.light_color = Color(R.col)
	n.add_child(lt)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return {"id": R.id, "name": R.name, "node": n, "cols": cols, "rows": rws, "d": String(R.get("d", ""))}

# 每个舱室凹室里的专属摆设（x 在 W/2 ~ W/2 + ALC 之间，不占家具格子）
func _room_decor(n: Node3D, id: String, W: float, Dp: float) -> void:
	var ax := W / 2 + ALC / 2 + 0.05
	match id:
		"live":   # 大沙发 + 书架 + 大盆栽
			LP.box(n, Vector3(0.7, 0.4, 2.0), Vector3(ax, 0.25, 0), Color("6a4a8a"))
			LP.box(n, Vector3(0.2, 0.7, 2.0), Vector3(ax + 0.3, 0.5, 0), Color("5a3a7a"))
			for z in [-1, 1]:
				LP.box(n, Vector3(0.7, 0.55, 0.2), Vector3(ax, 0.3, z * 1.0), Color("5a3a7a"))
			LP.box(n, Vector3(0.4, 1.8, 1.0), Vector3(ax + 0.3, 0.9, Dp / 2 - 0.7), Color("8a6a48"))
			for k in 4:
				LP.box(n, Vector3(0.3, 0.3, 0.8), Vector3(ax + 0.25, 0.35 + k * 0.42, Dp / 2 - 0.7), [Color("b13e53"), Color("3b5dc9"), Color("e8c25a"), Color("2f7f6a")][k])
			LP.cyl(n, 0.2, 0.4, Vector3(ax, 0.25, -Dp / 2 + 0.7), Color("c8ccd4"))
			LP.ball(n, 0.45, Vector3(ax, 0.8, -Dp / 2 + 0.7), Color("38b764"), Vector3(1, 1.2, 1), 0.0, 8)
		"power":   # 发光的无尽能源核心 + 电池柜
			LP.cyl(n, 0.4, 0.2, Vector3(ax, 0.1, 0), Color("566c86"))
			LP.cyl(n, 0.22, 1.8, Vector3(ax, 1.1, 0), Color("73eff7"), Vector3.ZERO, 12, -1.0, 4.0)
			LP.cyl(n, 0.4, 0.2, Vector3(ax, 2.1, 0), Color("566c86"))
			for k in 3:
				LP.cyl(n, 0.34, 0.05, Vector3(ax, 0.5 + k * 0.5, 0), Color("c27bd6"), Vector3.ZERO, 16, -1.0, 3.0)
			for z in [-1, 1]:
				LP.box(n, Vector3(0.6, 1.6, 0.8), Vector3(ax + 0.1, 0.8, z * (Dp / 2 - 0.6)), Color("3a4250"))
				for k in 4:
					LP.box(n, Vector3(0.05, 0.1, 0.5), Vector3(ax - 0.21, 0.4 + k * 0.32, z * (Dp / 2 - 0.6)), Color("a7f070"), Vector3.ZERO, 3.0)
			var lt := OmniLight3D.new()
			lt.position = Vector3(ax, 1.2, 0)
			lt.light_color = Color("73eff7")
			lt.light_energy = 1.0
			lt.omni_range = 3.5
			n.add_child(lt)
		"green":   # 三层种植架 + 紫色补光灯
			for z in [-1, 0, 1]:
				var zz: float = z * (Dp / 3.2)
				for k in 3:
					LP.box(n, Vector3(0.8, 0.06, 0.9), Vector3(ax, 0.35 + k * 0.6, zz), Color("8a6a48"))
					for p in 3:
						LP.ball(n, 0.14, Vector3(ax - 0.25 + p * 0.25, 0.48 + k * 0.6, zz), [Color("38b764"), Color("a7f070"), Color("e23b3b")][(p + k) % 3], Vector3(1, 1.1, 1), 0.0, 6)
					LP.box(n, Vector3(0.7, 0.03, 0.05), Vector3(ax, 0.85 + k * 0.6, zz), Color("e04f8f"), Vector3.ZERO, 4.0)
			var gl := OmniLight3D.new()
			gl.position = Vector3(ax, 1.8, 0)
			gl.light_color = Color("e080ff")
			gl.light_energy = 0.8
			gl.omni_range = 3.0
			n.add_child(gl)
		"lab":   # 实验台 + 冒光的试管 + 大屏幕
			LP.box(n, Vector3(0.8, 0.9, Dp - 1.0), Vector3(ax, 0.45, 0), Color("e0e4ec"))
			for k in 8:
				var z: float = -Dp / 2 + 0.8 + k * (Dp - 1.6) / 7.0
				LP.cyl(n, 0.05, 0.3, Vector3(ax - 0.1, 1.05, z), [Color("73eff7"), Color("a7f070"), Color("c27bd6")][k % 3], Vector3.ZERO, 8, -1.0, 3.0)
			LP.box(n, Vector3(0.05, 0.9, 1.6), Vector3(ax + 0.6, 1.7, 0), Color("1a1c2c"))
			LP.box(n, Vector3(0.06, 0.8, 1.5), Vector3(ax + 0.57, 1.7, 0), Color("41a6f6"), Vector3.ZERO, 1.5)
		"bridge":   # 驾驶台 + 舰长椅 + 全息星图
			LP.box(n, Vector3(0.5, 0.8, Dp - 1.2), Vector3(ax + 0.35, 0.4, 0), Color("2a2e40"))
			for k in 5:
				LP.box(n, Vector3(0.05, 0.3, 0.6), Vector3(ax + 0.1, 0.95, -Dp / 2 + 1.0 + k * (Dp - 2.0) / 4.0), Color("73eff7"), Vector3(0, 0, -0.5), 2.0)
			LP.box(n, Vector3(0.5, 0.1, 0.5), Vector3(ax - 0.35, 0.45, 0), Color("c27bd6"))
			LP.box(n, Vector3(0.1, 0.7, 0.5), Vector3(ax - 0.55, 0.8, 0), Color("c27bd6"))
			LP.cyl(n, 0.08, 0.45, Vector3(ax - 0.35, 0.2, 0), Color("566c86"))
			var holo := LP.ball(n, 0.35, Vector3(ax - 0.3, 1.8, 0), Color("73eff7"), Vector3.ONE, 2.0, 10)
			var hm := StandardMaterial3D.new()
			hm.albedo_color = Color(0.45, 0.93, 0.97, 0.35)
			hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			hm.emission_enabled = true
			hm.emission = Color("73eff7")
			holo.material_override = hm
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# 这个 x 在哪边：-1 = 车里（车厢、挂车、车厢们），>= 0 = 第几个舱室
func realm_of(x: float) -> int:
	return int(zones[zone_at(x)].get("room", -1))

# 空间门站的位置（车内坐标）
func gate_pos(realm: int) -> Vector3:
	if realm < 0:
		return Vector3(0, FLOOR_Y, zones[0].z0 + 0.35)
	for zn in zones:
		if int(zn.get("room", -1)) == realm:
			return zn.off + Vector3(0, FLOOR_Y, zn.z0 + 0.35)
	return Vector3(0, FLOOR_Y, 0)

# 走路时：要去的地方在空间门另一边，就先走到门口，到了就「穿」过去
func portal_goal(n: Node3D, target: Vector3) -> Vector3:
	if rooms.is_empty():
		return target
	var rf := realm_of(n.position.x)
	var rt := realm_of(target.x)
	if rf == rt:
		return target
	var g := gate_pos(rf)
	var d := g - n.position
	d.y = 0.0
	if d.length() > 0.12:
		return g
	LP.burst(main.fx, n.global_position + Vector3(0, 0.7, 0), Color("c27bd6"), 12, 2.0, 0.05)
	n.position = gate_pos(rt)
	n.reset_physics_interpolation()
	LP.burst(main.fx, n.global_position + Vector3(0, 0.7, 0), Color("73eff7"), 12, 2.0, 0.05)
	return target

# ---------------- 火车头：能力 ----------------
func _train_tick(dt: float) -> void:
	boost_cd -= dt
	whistle_cd -= dt
	if boost_t > 0.0:
		boost_t -= dt
	if smoke:
		smoke.speed_scale = 2.2 if boost_t > 0.0 else clampf(0.6 + speed / 25.0, 0.6, 1.4)   # 增压时浓烟滚滚
	# Lv4 锅炉增压：前面一群怪 / 大家伙 → 猛冲 4 秒（速度 ×1.6、撞击 ×2）
	if vlv >= 4 and boost_cd <= 0.0 and speed > 5.0 and not locked:
		var ahead := 0
		for m in main.monsters.get_children():
			if m.dead or m.is_flying():
				continue
			var lp: Vector3 = to_local(m.global_position)
			if lp.x > 0.0 and lp.x < 16.0 and absf(lp.z) < 3.0:
				ahead += 3 if m.is_heavy() else 1
		if ahead >= 3:
			boost_t = 4.0
			boost_cd = 20.0
			main.say("锅炉增压！全速冲过去")
	# Lv8 汽笛震慑：被一群小怪围住 → 鸣笛把它们震开
	if vlv >= 8 and whistle_cd <= 0.0:
		var near: Array = []
		for m in main.monsters.get_children():
			if not m.dead and not m.is_heavy() and m.global_position.distance_to(global_position) < 10.0:
				near.append(m)
		if near.size() >= 4:
			whistle_cd = 25.0
			for m in near:
				var dv: Vector3 = m.global_position - global_position
				dv.y = 0.0
				m.position += dv.normalized() * 6.0
				m.hurt(20.0)
			LP.burst(main.fx, global_position + Vector3(V.front - 0.5, 2.5, 0), Color("f4f4f4"), 50, 8.0, 0.25)
			shake = 0.3
			main.say("呜——！汽笛震慑，小怪都被吓退了")
	# Lv10 全车齐射：每节车厢、车头一起开火，打最近的一圈怪
	if vlv >= 10:
		salvo_t -= dt
		if salvo_t <= 0.0 and _monsters_near(30.0) >= 3:
			salvo_t = 30.0
			var list: Array = []
			for m in main.monsters.get_children():
				if not m.dead and m.global_position.distance_to(global_position) < 30.0:
					list.append(m)
			list.sort_custom(func(a, b): return a.global_position.distance_to(global_position) < b.global_position.distance_to(global_position))
			var heavy := 0   # 炮车上的重型武器全部免费开一炮，伤害 ×1.5
			for w in weapons:
				if String(w.slot).begins_with("gun"):
					var ht: Node3D = _pick_target(w)
					if ht:
						heavy += 1
						w.yaw.global_rotation = Vector3(0, atan2(-(ht.global_position.z - w.yaw.global_position.z), ht.global_position.x - w.yaw.global_position.x), 0)
						_fire(w, ht, 1.5)
			var guns: Array = [Vector3(V.front - 0.5, V.fy + V.H + 0.3, 0), Vector3(V.cx, V.fy + V.H + 0.3, 0)]
			for c in carriages:
				guns.append(Vector3(float(c.x), V.fy + V.H + 0.3, 0))
			for k in mini(10, list.size()):
				var m: Node3D = list[k]
				var from: Vector3 = to_global(guns[k % guns.size()])
				_tracer(from, m.global_position + Vector3(0, 0.6, 0), Color("ffb050"), 0.1)
				m.hurt(70.0 * (1.0 + vlv * 0.1))
				LP.burst(main.fx, m.global_position + Vector3(0, 0.5, 0), Color("ff8a30"), 14, 5.0, 0.12)
			shake = 0.5
			main.say("全车齐射！" + ("%d 门重炮一起开火" % heavy if heavy > 0 else ""))

func use_fold() -> String:
	if fold_items <= 0:
		return "仓库里没有空间折叠货舱模块"
	if fold_lv >= 3:
		return "已经折叠到最大（Lv3）了"
	if main.dun.active:
		return "副本里不能用"
	fold_items -= 1
	fold_lv += 1
	if veh_id == "ebike":
		veh_id = "trike"
		return "trike"
	apply_mounts()
	main.say("空间折叠启动！车内空间 ×%.1f%s" % [FOLD_MUL[fold_lv], "，车内换成了银白科技舱" if fold_lv == 1 else ""])
	main.save_game()
	return ""

# 折叠过的车：车厢地板换成银白色、地上一圈青色灯带（不挡视线）
func _fold_style() -> void:
	var old := cargo.get_node_or_null("fold_deco")
	if old:
		old.free()
	if fold_lv <= 0 and not (vpath == "tech" and vlv >= 4):
		return   # 空间折叠模块、或外星科技 Lv4 起：银白科技舱
	var n := Node3D.new()
	n.name = "fold_deco"
	cargo.add_child(n)
	LP.box(n, Vector3(V.L - 0.22, 0.02, V.W - 0.2), Vector3(0, 0.07, 0), Color("c8ccd4"))
	for k in int(V.L / 0.6):
		LP.box(n, Vector3(0.02, 0.022, V.W - 0.24), Vector3(-V.L / 2 + 0.4 + k * 0.6, 0.075, 0), Color("9aa8b8"))
	for z in [-1, 1]:
		LP.box(n, Vector3(V.L - 0.25, 0.03, 0.03), Vector3(0, 0.1, z * (V.W / 2 - 0.12)), Color("73eff7"), Vector3.ZERO, 3.0)
	LP.box(n, Vector3(0.03, 0.03, V.W - 0.25), Vector3(-V.L / 2 + 0.12, 0.1, 0), Color("73eff7"), Vector3.ZERO, 3.0)

func _set_space(mul: float) -> void:
	if is_equal_approx(mul, space_mul):
		return
	var keep := furn_save()
	for e in furn:
		e.node.queue_free()
	furn.clear()
	space_mul = mul
	space_s = 1.0 / sqrt(mul)
	inner.scale = Vector3.ONE * space_s
	inner.position.y = FLOOR_Y * (1.0 - space_s)   # 地板高度对齐
	_rebuild_zones()
	furn_from(keep)
	hero.scale = Vector3.ONE * minf(1.0, (float(V.H) / space_s - 0.05) / 1.65)
	if not hero.outside and not hero.seated:
		hero.position = clamp_floor(hero.position)
	if pet:
		pet.position = clamp_floor(pet.position)

func furn_center(id: String, i: int, j: int, r: int, z := 0) -> Vector3:
	var s := F.size_of(id, r)
	var zn: Dictionary = zones[z]
	return Vector3(zn.x0 + (i + s.x / 2.0) * F.CELL, FLOOR_Y, zn.z0 + (j + s.y / 2.0) * F.CELL)

func can_place(id: String, i: int, j: int, r: int, ignore = null, z := 0) -> bool:
	if z >= zones.size():
		return false
	var zn: Dictionary = zones[z]
	var s := F.size_of(id, r)
	if i < 0 or j < 0 or i + s.x > zn.cols or j + s.y > zn.rows:
		return false
	if F.FURN[id].get("shop", false) and not zn.get("shop", false):
		return false   # 生产设备只能摆在车间车厢
	var ly := F.layer(id)
	if ly == "floor":
		return true
	if ly != "":   # 墙上的东西：背面要贴着车壁
		var ok := (r == 0 and j == 0) or (r == 2 and j + s.y == int(zn.rows)) or (r == 1 and i == 0) or (r == 3 and i + s.x == int(zn.cols))
		if not ok or zn.has("room"):
			return false
	if zn.has("room"):   # 舱室：空间门前面留出通道
		var gi: int = int(zn.cols) / 2 - 2
		if i < gi + 4 and gi < i + s.x and j < 3:
			return false
	for e in furn:
		if e == ignore or e.z != z:
			continue
		var el := F.layer(e.id)
		# 同一层才会互相挡；墙上的东西和地上的高家具也互相挡
		if el != ly and not (el == "wall" and ly == "" and id in F.TALL) and not (ly == "wall" and el == "" and e.id in F.TALL):
			continue
		var es := F.size_of(e.id, e.r)
		if i < e.i + es.x and e.i < i + s.x and j < e.j + es.y and e.j < j + s.y:
			return false
	return true

func place_furn(id: String, i: int, j: int, r: int, z := 0) -> Dictionary:
	var n := F.build(id)
	n.position = furn_center(id, i, j, r, z)
	n.rotation.y = r * PI / 2.0
	zones[z].root.add_child(n)
	var e := {"id": id, "i": i, "j": j, "r": r, "z": z, "node": n}
	furn.append(e)
	fs_cache.clear()
	return e

func remove_furn(e: Dictionary) -> void:
	furn.erase(e)
	fs_cache.clear()
	e.node.queue_free()

# 车里所有家具某个数值加起来（loot 搜索收获、batt 存电、aim 武器伤害、fit 血量、cool 顶饱、joy 吃饭心情……）
var fs_cache := {}
func furn_sum(k: String) -> float:
	if not fs_cache.has(k):
		var v := 0.0
		for e in furn:
			v += float(F.FURN[e.id].get(k, 0.0))
		fs_cache[k] = v
	return fs_cache[k]

# 最好的工作台（制作速度最快的）；没有返回 {}
func best_bench() -> Dictionary:
	var best := {}
	for e in furn:
		if craft_speed(e.id) > (0.0 if best.is_empty() else craft_speed(best.id)):
			best = e
	return best

static func craft_speed(id: String) -> float:
	return 1.0 if id == "bench" else float(F.FURN[id].get("craft", 0.0))

func repair_cost() -> int:
	var c := 10
	for e in furn:
		c = mini(c, 7 if e.id == "bench" else int(F.FURN[e.id].get("fix", 10)))
	return c

# 这个格子上的家具（优先返回地上的，其次墙上的，最后地毯）
func furn_at(c: Vector2i, z := 0) -> Dictionary:
	var floor_hit := {}
	var wall_hit := {}
	for e in furn:
		if e.z != z:
			continue
		var s := F.size_of(e.id, e.r)
		if c.x >= e.i and c.x < e.i + s.x and c.y >= e.j and c.y < e.j + s.y:
			var ly := F.layer(e.id)
			if ly == "floor":
				floor_hit = e
			elif ly != "":
				if wall_hit.is_empty() or ly == "wall":
					wall_hit = e
			else:
				return e
	return wall_hit if not wall_hit.is_empty() else floor_hit

func cell_of(local: Vector3, z := 0) -> Vector2i:
	var zn: Dictionary = zones[z]
	return Vector2i(floori((local.x - zn.x0) / F.CELL), floori((local.z - zn.z0) / F.CELL))

# 家具中心（主车厢坐标）
func furn_pos(e: Dictionary) -> Vector3:
	return e.node.position + zones[e.z].off

# 主角用这件家具时站的位置（家具正面前方；正面贴墙就站到背面）——主车厢坐标
func use_spot(e: Dictionary) -> Vector3:
	var zn: Dictionary = zones[e.z]
	var front := Vector3(0, 0, 1).rotated(Vector3.UP, e.r * PI / 2.0)
	var d: float = F.FURN[e.id].d * F.CELL
	var c: Vector3 = e.node.position
	var p := c + front * (d / 2.0 + 0.28)
	var mx: float = -zn.x0 - 0.1
	var mz: float = -zn.z0 - 0.08
	if absf(p.x) > mx or absf(p.z) > mz:
		p = c - front * (d / 2.0 + 0.28)
	return Vector3(clampf(p.x, -mx, mx), FLOOR_Y, clampf(p.z, -mz, mz)) + zn.off

# 这个 x 在哪个区域（找不到就找最近的）
func zone_at(x: float) -> int:
	var best := 0
	var bd := INF
	for k in zones.size():
		var zn: Dictionary = zones[k]
		var lo: float = zn.off.x + zn.x0
		var hi: float = zn.off.x - zn.x0
		var d := 0.0 if (x >= lo and x <= hi) else minf(absf(x - lo), absf(x - hi))
		if d < bd:
			bd = d
			best = k
	return best

# 地板高度（走进挂车时高度会变）
func floor_y_at(x: float) -> float:
	return FLOOR_Y + zones[zone_at(x)].off.y

# 让一个点待在车厢地板里面（主车厢坐标）
func clamp_floor(p: Vector3) -> Vector3:
	var zn: Dictionary = zones[zone_at(p.x)]
	var lx: float = p.x - zn.off.x
	return Vector3(clampf(lx, zn.x0 + 0.15, -zn.x0 - 0.15) + zn.off.x, FLOOR_Y + zn.off.y, clampf(p.z, zn.z0 + 0.1, -zn.z0 - 0.1))

# ======================= 挂车 =======================
var trailer := ""           # 现在挂着的挂车（空 = 没挂）
var trl_inv: Array = []     # 仓库里的挂车
var trl: Dictionary = {}    # {"node", "cargo", "wheels"}

func trailer_data() -> Dictionary:
	return Vehicles.TRAILERS.get(trailer, {})

# 换挂车：旧挂车里的家具收进仓库；tid = "" 表示卸下
func set_trailer(tid: String) -> void:
	if trailer != "":
		for e in furn.duplicate():
			if e.z == 1:
				furn_inv.append(e.id)
				remove_furn(e)
		if hero.position.x < V.cx - V.L / 2.0:
			hero.position = Vector3(0, FLOOR_Y, 0)
		if pet and pet.position.x < V.cx - V.L / 2.0:
			pet.position = Vector3(0, FLOOR_Y, 0)
		if mounts.has("trl_roof"):
			inv.append(mounts["trl_roof"])
			mounts.erase("trl_roof")
		trl.node.queue_free()
		for w in trl.wheels:
			wheels.erase(w)
			w.queue_free()
		var keep: Array = []
		for p in fade_parts:
			if not p.get("trl", false):
				keep.append(p)
		fade_parts = keep
		slot_pos.erase("trl_roof")
		trl = {}
	trailer = tid
	if tid != "":
		var t: Dictionary = Vehicles.TRAILERS[tid]
		trl = Vehicles.build_trailer(self, tid)
		if t.get("gun", false):
			slot_pos["trl_roof"] = Vector3(Vehicles.trailer_x(veh_id, tid), t.fy + t.H + 0.09, 0)
	# 扬尘从最后面（挂车后面）扬起来
	dust.position.x = (Vehicles.trailer_x(veh_id, tid) - Vehicles.TRAILERS[tid].L / 2.0 if tid != "" else V.rear) + 0.2
	if inner:
		_relayout()   # 区域编号会变：按区域名字把家具摆回去
	apply_mounts()

# 拖着挂车：变慢、费油（皮卡拖挂不减速）
func tow_weight() -> float:
	if trailer == "" or veh_id == "pickup":
		return 0.0
	return trailer_data().weight

# 车尾门外面（主角下车 / 上车的地方）
func door_pos() -> Vector3:
	var back: float = V.rear - 0.35
	if trailer != "":
		back = Vehicles.trailer_x(veh_id, trailer) - trailer_data().L / 2.0 - 0.35   # 有挂车就从挂车后面下
	var p := to_global(Vector3(back, 0, 0))
	p.y = 0.0
	return p

# 这辆车有哪些挂载点（按改装界面的顺序）
func slot_list() -> Array:
	var l: Array = []
	for s in D.SLOT_ORDER:
		if slot_pos.has(s):
			l.append(s)
	return l

func find_use(use: String) -> Dictionary:
	var cands: Array = []
	for e in furn:
		if F.FURN[e.id].get("use", "") == use:
			if F.FURN[e.id].has("power") and not powered():
				continue   # 没电的电视看不了
			cands.append(e)
	if cands.is_empty():
		return {}
	if use == "fun":
		return cands.pick_random()
	cands.sort_custom(func(a, b): return F.FURN[a.id].rate > F.FURN[b.id].rate)
	return cands[0]

func has_effect(eff: String) -> bool:
	if eff == "fridge" and V.get("fridge", false):
		return true   # 冰淇淋车自带冷柜
	for e in furn:
		if F.FURN[e.id].get("effect", "") == eff:
			if F.FURN[e.id].has("power") and not powered():
				continue   # 冰箱、净水器没电就不工作
			return true
	return false

func comfort() -> int:
	var c: int = V.get("comfort", 0) + int(trailer_data().get("comfort", 0)) + part_comfort
	for e in furn:
		c += int(F.FURN[e.id].get("comfort", 0))
	c += (2 if has_room("live") else 0) + (3 if has_room("bridge") else 0)   # 外星科技舱室
	return c

# 地上随便一个空着的位置（没床时睡地上、闲逛用）——主车厢坐标，可能在挂车里
# 主角要不要坐驾驶座：自己开车（没开自动驾驶）时要；副本、搜索停车、车坏了不用
func must_drive() -> bool:
	return not auto and dun_drive == "" and not locked and not broken and not main.over

# 从驾驶室进出车厢的地方（车厢最前面、靠驾驶座那边；主车厢坐标）
func cab_door_inner() -> Vector3:
	var p := inner.to_local(body.to_global(Vector3(V.cx + V.L / 2.0 - 0.35, 0, -0.35)))
	return clamp_floor(Vector3(p.x, FLOOR_Y, p.z))

func free_floor_spot() -> Vector3:
	for k in 30:
		var z := randi() % zones.size()
		var zn: Dictionary = zones[z]
		var c := Vector2i(randi() % int(zn.cols), randi() % int(zn.rows))
		var e := furn_at(c, z)
		if e.is_empty() or F.layer(e.id) != "":
			return Vector3(zn.x0 + (c.x + 0.5) * F.CELL, FLOOR_Y, zn.z0 + (c.y + 0.5) * F.CELL) + zn.off
	return Vector3(0, FLOOR_Y, 0)

func furn_from(list: Array) -> void:
	for e in furn:
		e.node.queue_free()
	furn.clear()
	fs_cache.clear()
	for a in list:
		var id: String = a[0] if a is Array else a.id
		var i: int = int(a[1] if a is Array else a.i)
		var j: int = int(a[2] if a is Array else a.j)
		var r: int = int(a[3] if a is Array else a.r)
		var z: int = int(a[4] if a is Array and a.size() > 4 else (a.get("z", 0) if a is Dictionary else 0))
		var zk: String = String(a.get("zk", "")) if a is Dictionary else ""
		if zk.begins_with("car") and not zk.begins_with("car_"):
			zk = "car_%d" % (int(zk.substr(3)) + 1)   # 旧存档（车厢按顺序编号）→ 按车厢编号
		if zk != "":
			z = _zone_by_key(zk)   # 按区域名字找（挂车挂上 / 卸下后编号会变）
		if F.FURN.has(id) and z >= 0 and can_place(id, i, j, r, null, z):
			place_furn(id, i, j, r, z)
		elif F.FURN.has(id) and not _auto_room_place(id):
			furn_inv.append(id)   # 摆不下（比如挂车没了）就收进仓库

func _zone_by_key(k: String) -> int:
	for z in zones.size():
		if zones[z].get("key", "") == k:
			return z
	return -1

# 外星科技：车厢里摆不下的家具自动搬进舱室（旧存档原来是缩小摆的）
func _auto_room_place(id: String) -> bool:
	for z in zones.size():
		if not zones[z].has("room"):
			continue
		for r in [0, 1]:
			for j in int(zones[z].rows):
				for i in int(zones[z].cols):
					if can_place(id, i, j, r, null, z):
						place_furn(id, i, j, r, z)
						return true
	return false

# 车里某种家具（有好几件就随便挑一件）
func find_furn(id: String) -> Dictionary:
	var l: Array = []
	for e in furn:
		if e.id == id:
			l.append(e)
	return {} if l.is_empty() else l.pick_random()

# 收留宠物
func adopt(kind: String, pname: String, d := {}) -> void:
	if pet:
		pet.queue_free()
	pet = Pet.new()
	pet.setup(main, self, kind, pname)
	pet.hunger = d.get("hunger", 70.0)
	pet.energy = d.get("energy", 80.0)
	pet.position = free_floor_spot()
	pet.process_mode = Node.PROCESS_MODE_PAUSABLE
	inner.add_child(pet)
	if d.is_empty() and main.started:
		pet.run_in()   # 刚收养：从车门跑进来

func furn_save() -> Array:
	var out: Array = []
	for e in furn:
		out.append({"id": e.id, "i": e.i, "j": e.j, "r": e.r, "z": e.z, "zk": String(zones[e.z].get("key", "")) if e.z < zones.size() else ""})
	return out

func on_monster_attack(m: Node) -> void:
	if thorns > 0.0:
		m.hurt(thorns)

# ---------------- 武器 ----------------
func _weapons(dt: float) -> void:
	muzzle_light.light_energy = move_toward(muzzle_light.light_energy, 0.0, 40.0 * dt)
	var free: bool = main.dun.dueling()   # 对战里开火不耗东西
	if free and (main.dun.phase != "run" or main.dun.done):
		return
	for w in weapons:
		w.cd -= dt
		var def: Dictionary = w.def
		var yaw: Node3D = w.yaw
		var best := _pick_target(w)
		var from := yaw.global_position
		if best == null:
			continue
		var aim := best.global_position + Vector3(0, 0.5, 0)
		var want := atan2(-(aim.z - from.z), aim.x - from.x)
		var nr := lerp_angle(yaw.global_rotation.y, want, 1.0 - exp(-12.0 * dt))
		yaw.global_rotation = Vector3(0, nr, 0)
		if absf(angle_difference(nr, want)) > 0.3 or w.cd > 0.0:
			continue
		# 用什么开火（弹药 / 燃油 / 电 / 零件 / 什么都不用）；不够就不开火
		var rk: String = def.get("res", "ammo" if def.has("ammo") else ("fuel" if def.has("fuel") else "none"))
		var use: float = def.get("use", def.get("ammo", def.get("fuel", 0.0)))
		if free:
			rk = "none"
		if rk != "none" and main.res[rk] < use:
			continue
		w.cd = def.gap
		if rk != "none":
			main.res[rk] -= use
		_fire(w, best, 1.0)

# 这门武器现在打谁：射程内最近的；prefer = 优先打飞行怪 / 大怪
func _pick_target(w: Dictionary) -> Node3D:
	var def: Dictionary = w.def
	var best: Node3D = null
	var rg: float = def.range * main.weather.range_mul() * (1.0 + range_pct)
	var bd := rg
	var from: Vector3 = w.yaw.global_position
	var pf: String = def.get("prefer", "")
	for m in foes():
		if m.dead or (def.get("noair", false) and m.is_flying()):
			continue   # 有的武器打不到会飞的
		var d: float = (m.global_position - from).length()
		if d > rg:
			continue
		if (pf == "air" and m.is_flying()) or (pf == "heavy" and m.is_heavy()):
			d -= 1000.0
		if d < bd:
			bd = d
			best = m
	return best

# 开一炮（不管弹药和冷却）
func _fire(w: Dictionary, best: Node3D, mul: float) -> void:
	var def: Dictionary = w.def
	var yaw: Node3D = w.yaw
	var aim := best.global_position + Vector3(0, 0.5, 0)
	var dmg: float = def.dmg * (def.get("air", 1.0) if best.is_flying() else 1.0) * aim_bonus() * mul
	var muzzle := yaw.to_global(yaw.get_meta("muzzle", Vector3(0.8, 0.2, 0)))
	muzzle_light.global_position = muzzle
	muzzle_light.light_energy = 8.0 if def.get("big", false) else 3.0
	if def.get("big", false):   # 重炮：炮口一团火和烟，炮身往后一顿
		LP.burst(main.fx, muzzle, Color("ffd080"), 18, 6.0, 0.18)
		LP.burst(main.fx, muzzle, Color("8a8680"), 14, 3.0, 0.3)
		shake = maxf(shake, 0.15)
		var tw := yaw.create_tween()
		for ch in yaw.get_children():
			ch.position.x -= 0.25
			tw.parallel().tween_property(ch, "position:x", ch.position.x + 0.25, 0.4)
	var fxn: String = def.get("fx", "")
	main.snd.play("cannon" if def.get("big", false) else ("laser" if fxn == "laser" else ("rail" if fxn in ["rail", "void"] else FIRE_SND.get(def.type, "shot"))), muzzle)
	match def.type:
		"mg":
			var fc: Color = FX_COL.get(def.get("fx", ""), Color("ffe08a"))
			_tracer(muzzle, aim, fc, 0.06 if def.get("fx", "") in ["laser", "acid"] else 0.04)
			best.hurt(dmg)
			LP.burst(main.fx, aim, fc, 4, 3.0, 0.07)
		"pierce":
			# 穿透：一条线上的怪全打到
			var dir := (aim - muzzle).normalized()
			var end: Vector3 = muzzle + dir * def.range * (1.0 + range_pct)
			var fc: Color = FX_COL.get(def.get("fx", ""), Color("ffe08a"))
			_tracer(muzzle, end, fc, 0.3 if def.get("big", false) else (0.1 if def.get("fx", "") in ["rail", "void"] else 0.05), 0.18 if def.get("big", false) else 0.05)
			for m in foes():
				if m.dead:
					continue
				var mp: Vector3 = m.global_position + Vector3(0, 0.5, 0)
				var tt: float = (mp - muzzle).dot(dir)
				if tt > 0.0 and (muzzle + dir * tt).distance_to(mp) < def.get("width", 1.0) and tt < def.range * (1.0 + range_pct):
					m.hurt(dmg)
			LP.burst(main.fx, aim, fc, 6, 3.0, 0.08)
		"chain":
			# 闪电在怪物之间跳
			var hit: Array = [best]
			var last: Vector3 = muzzle
			var cur: Node3D = best
			for k in int(def.get("chain", 3)) + 1:
				var cp: Vector3 = cur.global_position + Vector3(0, 0.6, 0)
				_tracer(last, cp, Color("73eff7"), 0.05)
				cur.hurt(dmg)
				LP.burst(main.fx, cp, Color("a0f8ff"), 5, 3.0, 0.05)
				last = cp
				var nxt: Node3D = null
				var nd := 6.0
				for m in foes():
					if m.dead or m in hit:
						continue
					var dd: float = m.global_position.distance_to(cur.global_position)
					if dd < nd:
						nd = dd
						nxt = m
				if nxt == null:
					break
				hit.append(nxt)
				cur = nxt
		"rocket":
			# 齐射：几发火箭一发接一发飞出去，落在目标附近，各炸一圈
			var sp: float = def.get("spread", 1.5)
			var cnt := int(def.get("count", 2))
			for k in cnt:
				_shell("rocket", muzzle + Vector3(0, randf_range(-0.15, 0.15), randf_range(-0.2, 0.2)), best, dmg, def, k * 0.07, Vector3(randf_range(-sp, sp), 0, randf_range(-sp, sp)) if k > 0 else Vector3.ZERO)
		"grav":
			# 引力奇点：把一圈怪吸到中心再碾碎
			var center := best.global_position
			_tracer(muzzle, aim, Color("c27bd6"), 0.12)
			for m in foes():
				if m.dead or m.global_position.distance_to(center) > def.get("splash", 6.0):
					continue
				if not m.is_heavy():
					m.position = m.position.lerp(center, 0.6)
				m.hurt(dmg)
			LP.burst(main.fx, aim, Color("c27bd6"), 30, -6.0, 0.15)
			LP.burst(main.fx, aim, Color("1a1028"), 16, 4.0, 0.3)
		"shotgun":
			for m in foes():
				if m.dead:
					continue
				var mp: Vector3 = m.global_position + Vector3(0, 0.5, 0)
				if mp.distance_to(aim) < 3.5:
					_tracer(muzzle, mp, Color("ffc070"), 0.05)
					m.hurt(dmg)
			LP.burst(main.fx, muzzle, Color("ffd090"), 8, 4.0, 0.08)
		"cannon":
			if def.get("fx", "") == "plasma":
				_tracer(muzzle, aim, Color("a7f070"), 0.12)
				var center := best.global_position
				for m in foes():
					if not m.dead and m.global_position.distance_to(center) < def.get("splash", 3.5):
						m.hurt(dmg)
				Shell.boom_fx(main, center, float(def.get("splash", 3.5)), Color("a7f070"))
				shake = maxf(shake, 0.07)
			else:
				_shell("big" if def.get("big", false) else "shell", muzzle, best, dmg, def, 0.0, Vector3.ZERO)
		"flamer":
			var fwd := aim - muzzle
			fwd.y = 0.0
			fwd = fwd.normalized()
			for m in foes():
				if m.dead:
					continue
				var to: Vector3 = m.global_position - muzzle
				to.y = 0.0
				if to.length() < def.range and to.normalized().dot(fwd) > 0.75:
					m.hurt(dmg)
			_flame(muzzle, fwd)

func _shell(kind: String, from: Vector3, target: Node3D, dmg: float, def: Dictionary, delay: float, off: Vector3) -> void:
	var s := Shell.new()
	s.main = main
	s.by = self
	s.kind = kind
	s.from = from
	s.target = target
	s.to = target.global_position + off
	s.off = off
	s.dmg = dmg
	s.splash = float(def.get("splash", 3.5))
	s.noair = def.get("noair", false)
	s.delay = delay
	var d := from.distance_to(target.global_position)
	s.dur = clampf(d / (38.0 if kind == "rocket" else 55.0), 0.12, 1.1)
	s.arc = d * (0.12 if kind == "rocket" else 0.06) + (1.0 if kind == "big" else 0.0)
	main.fx.add_child(s)

const FIRE_SND := {"mg": "shot", "pierce": "shot", "chain": "zap", "rocket": "rocket", "grav": "grav", "shotgun": "shotgun", "cannon": "cannon", "flamer": "flame"}
const FX_COL := {"laser": Color("c27bd6"), "acid": Color("a7f070"), "nail": Color("c8c4b8"), "rock": Color("a8865a"),
	"harpoon": Color("d8d0c0"), "rail": Color("41a6f6"), "void": Color("73eff7"), "plasma": Color("a7f070")}

func _tracer(a: Vector3, b: Vector3, c: Color, w: float, life := 0.05) -> void:
	var t := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, w, maxf(a.distance_to(b), 0.05))
	t.mesh = bm
	t.material_override = LP.mat(c, 1.5)
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.fx.add_child(t)
	t.global_position = (a + b) / 2.0
	if a.distance_to(b) > 0.05:
		t.look_at(b, Vector3.UP)
	get_tree().create_timer(life).timeout.connect(t.queue_free)

func _flame(p: Vector3, dir: Vector3) -> void:
	var f := CPUParticles3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * 0.25
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = m
	f.mesh = bm
	f.amount = 6
	f.one_shot = true
	f.explosiveness = 0.8
	f.lifetime = 0.45
	f.direction = dir
	f.spread = 18.0
	f.gravity = Vector3(0, 2, 0)
	f.initial_velocity_min = 12.0
	f.initial_velocity_max = 18.0
	f.scale_amount_min = 0.6
	f.scale_amount_max = 2.0
	var g := Gradient.new()
	g.set_color(0, Color("fff0a0"))
	g.set_color(1, Color(0.4, 0.15, 0.05, 0.0))
	g.add_point(0.4, Color("ff7020"))
	f.color_ramp = g
	main.fx.add_child(f)
	f.global_position = p
	f.emitting = true
	get_tree().create_timer(0.8).timeout.connect(f.queue_free)

# ======================= 画面 =======================
# 会动的东西（轮子转、车身起伏）：物理帧里改
func _motion_visuals(dt: float) -> void:
	for w in wheels:
		w.rotation.z -= speed / 0.42 * dt
	var bob := (sin(dist * 1.7) * 0.025 + sin(dist * 0.6) * 0.02) * clampf(speed / 10.0, 0.0, 1.0)
	if hover > 0.0:
		bob = hover + sin(main.run_t * 2.0) * 0.05   # 悬浮着轻轻上下飘
	sink = move_toward(sink, 1.2 if burrow_t > 0.0 else 0.0, dt * 3.0)
	body.position.y = lift + bob - sink
	var walk := clampf(speed / 6.0, 0.0, 1.0)
	for l in bio_legs:
		if is_instance_valid(l.node):
			l.node.rotation.z = sin(dist * 2.4 + l.ph) * 0.45 * walk
	for r in tech_spin:
		if is_instance_valid(r):
			r.rotation.y += dt * 1.5
	for p in bio_pulse:
		if is_instance_valid(p):
			p.scale = Vector3.ONE * (1.0 + sin(main.run_t * 3.0 + p.position.x * 4.0) * 0.12)

func _process(dt: float) -> void:
	_visuals(dt)

# 不动位置的（车顶变透明、车灯、落地灯）：每帧改（改装 / 布置界面暂停时也要变）
func _visuals(dt: float) -> void:
	if shield_bubble and is_instance_valid(shield_bubble):
		var f: float = shield / maxf(1.0, shield_max)
		var flick := 0.5 + 0.5 * sin(main.run_t * 30.0) if phase_t > 0.0 else 1.0
		(shield_bubble.material_override as ShaderMaterial).set_shader_parameter("power", (0.35 + 0.65 * f) * flick)
		shield_bubble.visible = f > 0.02 or phase_t > 0.0
	dust.emitting = speed > 4.0
	var gc: Color = main.Regions.mix(main.Regions.blend(position.x / 1000.0), "g", 2)   # 扬尘跟着地面颜色（雪地扬雪）
	(dust.mesh.material as StandardMaterial3D).albedo_color = gc.lightened(0.25).lerp(Color("1a1c26"), main.night * 0.7)
	var cam := get_viewport().get_camera_3d()
	var open := is_roof_open()
	for p in fade_parts:
		var target := 1.0
		if open:
			if p.roof:
				target = 0.0
			else:
				var n: Vector3 = (global_transform.basis * p.n)
				var cn: Node3D = p.get("c")
				var to_cam := (cam.global_position - (cn.global_position if cn else global_position)).normalized()   # 舱室的墙按舱室中心算
				target = 0.08 if n.dot(to_cam) > 0.05 else 1.0
		for m in p.mats:
			var full: float = m.get_meta("a", 1.0)   # 玻璃本来就是半透明的
			var a := move_toward(m.albedo_color.a, target * full, dt * 4.0)
			m.albedo_color.a = a
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if a < 0.99 else BaseMaterial3D.TRANSPARENCY_DISABLED
		if p.get("c") == null:   # 舱室不投影子（它挂在半空里）
			for n2 in p.nodes:
				if n2.has_meta("noshadow"):
					continue
				n2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if open else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var night: float = main.night
	for l in headlights:
		l.light_energy = night * 9.0
	for s in spots:
		s.light_energy = night * 6.0
	lamp.light_energy = 0.5 + night * 1.2
	# 落地灯没电就不亮
	var on := powered()
	for e in furn:
		if e.id == "lamp":
			for l in e.node.find_children("*", "OmniLight3D", true, false):
				l.visible = on
	if marker.visible:
		marker.rotation.y += dt * 2.0

# ======================= 存档 =======================
func to_dict() -> Dictionary:
	return {"veh": veh_id, "x": position.x, "z": position.z, "dist": dist, "hp": hp, "broken": broken, "auto": auto,
		"mounts": mounts, "inv": inv, "hero": hero.to_dict(), "furn": furn_save(), "finv": furn_inv, "pet": pet.to_dict() if pet else {}, "bowl": bowl,
		"learned": learned, "researching": researching, "crafts": crafts, "gear": gear, "trailer": trailer, "trl_inv": trl_inv, "fold_lv": fold_lv, "fold_items": fold_items, "vlv": vlv, "vxp": vxp, "vpath": vpath, "brood": brood, "hatch_q": hatch_q, "expeds": expeds, "consist": consist, "shop_off": shop_off}

func from_dict(d: Dictionary) -> void:
	fold_lv = int(d.get("fold_lv", 0))
	vlv = clampi(int(d.get("vlv", 1)), 1, VPath.MAX_LV)
	vxp = float(d.get("vxp", 0.0))
	vpath = String(d.get("vpath", ""))
	consist = []
	shop_off = d.get("shop_off", {})
	for c in d.get("consist", []):
		if Consist.TYPES.has(String(c.get("type", ""))):
			consist.append({"uid": int(c.uid), "type": String(c.type)})
	if vpath == "train" and not d.has("consist"):   # 旧存档：原来到等级自动挂的车厢 → 客车
		for u in (2 if vlv >= 7 else (1 if vlv >= 3 else 0)):
			consist.append({"uid": u + 1, "type": "pass"})
	fold_items = int(d.get("fold_items", 0))
	position.x = d.get("x", 0.0)
	position.z = d.get("z", 0.0)
	target_lane = clampf(round(position.z / 3.5) * 3.5, -3.5, 3.5)
	dist = d.get("dist", 0.0)
	mounts = {}
	for k in d.get("mounts", {}):
		mounts[k] = D.item(d.mounts[k])
	inv = []
	for x in d.get("inv", []):
		inv.append(D.item(x))
	for k in ["car_roof1", "car_roof2"]:   # 旧存档的炮台车厢挂点 → 武器拆回仓库（现在要造「炮车」）
		if mounts.has(k):
			inv.append(mounts[k])
			mounts.erase(k)
	trl_inv = Array(d.get("trl_inv", [])).duplicate()
	var tid: String = d.get("trailer", "")
	if Vehicles.TRAILERS.has(tid):
		set_trailer(tid)
	else:
		apply_mounts()
	furn_from(d.get("furn", F.START))
	furn_inv = Array(d.get("finv", [])).duplicate()
	brood = {}
	for k in d.get("brood", {}):
		if Brood.KINDS.has(k):
			_brood_set(k, int(d.brood[k].get("n", 0)), int(d.brood[k].get("lv", 1)))
	hatch_q = []
	for q in d.get("hatch_q", []):
		if Brood.KINDS.has(String(q.get("k", ""))):
			hatch_q.append({"k": String(q.k), "t": float(q.get("t", 0.0))})
	expeds = []
	for e in d.get("expeds", []):
		expeds.append({"t": float(e.get("t", 60.0)), "lv": int(e.get("lv", 1))})
	if vpath == "bio" and vlv >= 3 and not d.has("brood"):   # 旧存档：送孵化池，Lv5 以上送两只战虫（原来的小虫是自动孵的）
		if not _owns_furn("hatchpool"):
			furn_inv.append("hatchpool")
		if vlv >= 5:
			_brood_set("warrior", 2, 1)
	bowl = d.get("bowl", 0.0)
	learned = Dictionary(d.get("learned", {})).duplicate()
	gear = []
	for g in d.get("gear", []):
		if D.HAND.has(g) or D.SUIT.has(g):
			gear.append(String(g))
	researching = Dictionary(d.get("researching", {})).duplicate()
	crafts = []
	for j in d.get("crafts", []):
		crafts.append({"id": String(j.id), "t": int(j.t), "p": float(j.p), "gear": j.get("gear", false), "trailer": j.get("trailer", false), "fold": j.get("fold", false)})
	var pd: Dictionary = d.get("pet", {})
	if not pd.is_empty():
		adopt(pd.kind, pd.name, pd)
	hp = d.get("hp", max_hp)
	broken = d.get("broken", false)
	auto = d.get("auto", true)
	hero.from_dict(d.get("hero", {}))
