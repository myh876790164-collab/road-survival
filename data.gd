# 游戏数据表：资源、车上的挂载点、改装件、路边建筑能搜到什么
extends RefCounted

const RES := {
	"fuel": {"name": "燃油", "col": "e0703a"},
	"scrap": {"name": "零件", "col": "a8a49a"},
	"food": {"name": "食物", "col": "d8a23c"},
	"water": {"name": "水", "col": "6aa8d8"},
	"med": {"name": "药品", "col": "e05a5a"},
	"ammo": {"name": "弹药", "col": "c8b070"},
	"power": {"name": "电力", "col": "73eff7"},
	"alien": {"name": "外星晶体", "col": "c27bd6"},
	"bio": {"name": "生物质", "col": "9be05a"},   # 外星生物路线：打怪掉，孵虫子用
}
const RES_ORDER := ["fuel", "power", "scrap", "food", "water", "med", "ammo", "alien", "bio"]
const START_RES := {"fuel": 70.0, "scrap": 10.0, "food": 6.0, "water": 6.0, "med": 2.0, "ammo": 150.0, "power": 20.0, "alien": 0.0, "bio": 0.0}
const POWER_CAP := 30.0    # 车自带电瓶能存多少电（电池组家具 +50）

# ---------- 改装件品阶（照网页版 RD_TIER_NAME / RD_TIER_COLOR）----------
# 下标 1~6：破旧 / 普通 / 精良 / 军用 / 传说 / 外星；mul = 数值倍数
const TIERS := [
	{},
	{"name": "破旧", "col": "94b0c2", "mul": 0.7},
	{"name": "普通", "col": "a7f070", "mul": 1.0},
	{"name": "精良", "col": "41a6f6", "mul": 1.3},
	{"name": "军用", "col": "c27bd6", "mul": 1.7},
	{"name": "传说", "col": "ffcd75", "mul": 2.2},
	{"name": "外星", "col": "73eff7", "mul": 3.0},
]

# 一件改装件 = {"id": 种类, "t": 品阶}；旧存档里只有种类名字的，当作「普通」
static func item(x) -> Dictionary:
	if x is String:
		return {"id": x, "t": 2}
	return {"id": String(x.id), "t": int(x.get("t", 2))}

# 随机一种改装件（不出路线专属的）
static func random_part() -> String:
	while true:
		var id: String = PARTS.keys().pick_random()
		if not PARTS[id].has("path"):
			return id
	return "mg"

# 这个改装件能不能装在这类挂载点（炮车的重型挂点也能装普通车顶改装件）
static func fits(id: String, kind: String) -> bool:
	var k: Array = PARTS[id].kinds
	return kind in k or (kind == "heavy" and "roof" in k)

static func item_name(it: Dictionary) -> String:
	return "%s·%s" % [TIERS[it.t].name, PARTS[it.id].name]

# 拆解能换多少（照网页版 rdScrapValue）：外星品阶拆出外星晶体
static func scrap_value(it: Dictionary) -> Dictionary:
	if it.t >= 6:
		return {"scrap": 25, "alien": 3}
	return {"scrap": roundi(5.0 * pow(it.t, 1.8))}

# 搜到的改装件是什么品阶：开得越远越好；bonus = 建筑加成（军事检查站 +1）；外星品阶只在外星坠落舱 / 外星区出
# 这个型号能有的品阶范围（比如割草机引擎最多「普通」，外星改装件只有「外星」）
static func tier_range(id: String) -> Vector2i:
	var p: Dictionary = PARTS[id]
	return Vector2i(int(p.get("tmin", 1)), int(p.get("tmax", 6)))

static func clamp_tier(id: String, t: int) -> int:
	var r := tier_range(id)
	return clampi(t, r.x, r.y)

static func roll_tier(km: float, bonus: int, alien_ok: bool) -> int:
	var w := [0.0, 34.0, 40.0, 18.0, 6.0, 1.5, 0.0]
	var shift := km / 8.0       # 每 8 公里，好东西多一档
	for k in range(1, 6):
		w[k] *= pow(1.6, shift * (k - 2.5) / 2.5)
	if alien_ok:
		w[6] = 6.0 + km * 0.3
	var total := 0.0
	for k in range(1, 7):
		total += w[k]
	var r := randf() * total
	for k in range(1, 7):
		r -= w[k]
		if r <= 0.0:
			return mini(k + bonus, 6 if alien_ok else 5)
	return 2

# 挂载点：kind 决定能装哪类改装件；pos 是在车上的位置（x 往车头，z 往右）
const SLOTS := {
	"cab_roof": {"name": "驾驶室顶", "kind": "roof", "pos": Vector3(1.88, 2.33, 0), "side": 0},
	"roof_f": {"name": "车顶前", "kind": "roof", "pos": Vector3(0.75, 2.86, 0), "side": 0},
	"roof_m": {"name": "车顶中", "kind": "roof", "pos": Vector3(-0.55, 2.86, 0), "side": 0},
	"roof_b": {"name": "车顶后", "kind": "roof", "pos": Vector3(-1.85, 2.86, 0), "side": 0},
	"front": {"name": "车头", "kind": "front", "pos": Vector3(2.62, 0.85, 0), "side": 0},
	"side_l": {"name": "左侧", "kind": "side", "pos": Vector3(-0.6, 1.45, -1.1), "side": -1},
	"side_r": {"name": "右侧", "kind": "side", "pos": Vector3(-0.6, 1.45, 1.1), "side": 1},
	"rear": {"name": "车尾", "kind": "rear", "pos": Vector3(-2.62, 1.2, 0), "side": 0},
	"trl_roof": {"name": "挂车顶", "kind": "roof", "pos": Vector3.ZERO, "side": 0},
	"car_roof1": {"name": "炮台车厢前", "kind": "roof", "pos": Vector3.ZERO, "side": 0},
	"car_roof2": {"name": "炮台车厢后", "kind": "roof", "pos": Vector3.ZERO, "side": 0},
	# 火车头编组的炮车：gun<车厢编号>a / b（consist.gd）
	"gun1a": {"name": "炮车1 前", "kind": "heavy", "pos": Vector3.ZERO, "side": 0},
	"gun1b": {"name": "炮车1 后", "kind": "heavy", "pos": Vector3.ZERO, "side": 0},
	"gun2a": {"name": "炮车2 前", "kind": "heavy", "pos": Vector3.ZERO, "side": 0},
	"gun2b": {"name": "炮车2 后", "kind": "heavy", "pos": Vector3.ZERO, "side": 0},
	"gun3a": {"name": "炮车3 前", "kind": "heavy", "pos": Vector3.ZERO, "side": 0},
	"gun3b": {"name": "炮车3 后", "kind": "heavy", "pos": Vector3.ZERO, "side": 0},
	"gun4a": {"name": "炮车4 前", "kind": "heavy", "pos": Vector3.ZERO, "side": 0},
	"gun4b": {"name": "炮车4 后", "kind": "heavy", "pos": Vector3.ZERO, "side": 0},
	"gun5a": {"name": "炮车5 前", "kind": "heavy", "pos": Vector3.ZERO, "side": 0},
	"gun5b": {"name": "炮车5 后", "kind": "heavy", "pos": Vector3.ZERO, "side": 0},
	"gun6a": {"name": "炮车6 前", "kind": "heavy", "pos": Vector3.ZERO, "side": 0},
	"gun6b": {"name": "炮车6 后", "kind": "heavy", "pos": Vector3.ZERO, "side": 0},
	"engine": {"name": "动力系统", "kind": "engine", "pos": Vector3.ZERO, "side": 0},
	"tires": {"name": "轮胎", "kind": "tires", "pos": Vector3.ZERO, "side": 0},
	"chassis": {"name": "底盘悬挂", "kind": "chassis", "pos": Vector3.ZERO, "side": 0},
	"space": {"name": "空间核心", "kind": "space", "pos": Vector3.ZERO, "side": 0},
}
const SLOT_ORDER := ["space", "engine", "tires", "chassis", "cab_roof", "roof_f", "roof_m", "roof_b", "front", "side_l", "side_r", "rear", "trl_roof", "car_roof1", "car_roof2", "gun1a", "gun1b", "gun2a", "gun2b", "gun3a", "gun3b", "gun4a", "gun4b", "gun5a", "gun5b", "gun6a", "gun6b"]
const KIND_NAMES := {"roof": "车顶", "front": "车头", "side": "车侧", "rear": "车尾", "engine": "动力", "tires": "轮胎", "chassis": "底盘", "space": "空间核心", "heavy": "重型武器 / 车顶"}

# 改装件：kinds = 能装在哪类挂载点
# weapon：dmg 伤害、gap 开火间隔秒、range 射程米、ammo 每发耗弹（fuel = 耗油）
const PARTS := {
	# ---- 列车重炮：只能装在火车头路线的炮车上（heavy），要先研究；prefer = 优先打 air 飞行怪 / heavy 大怪
	"h_rocket": {"name": "列车火箭巢", "kinds": ["heavy"], "tmin": 3, "path": "train", "plv": 5, "heavy": true, "desc": "一次齐射 12 发火箭弹，炸一大片", "look": "h_rocket",
		"weapon": {"type": "rocket", "dmg": 30.0, "count": 12, "gap": 6.0, "range": 42.0, "res": "ammo", "use": 6.0, "splash": 2.6, "spread": 4.0}},
	"h_aa": {"name": "高射机关炮", "kinds": ["heavy"], "tmin": 3, "path": "train", "plv": 5, "heavy": true, "desc": "四管连射，专打飞行怪（对空伤害 ×3）", "look": "h_aa",
		"weapon": {"type": "mg", "dmg": 10.0, "gap": 0.08, "range": 46.0, "res": "ammo", "use": 0.12, "air": 3.0, "prefer": "air"}},
	"h_howitzer": {"name": "巨型榴弹炮", "kinds": ["heavy"], "tmin": 3, "path": "train", "plv": 6, "heavy": true, "desc": "超远射程，一炮一个大坑，优先打大怪", "look": "h_howitzer",
		"weapon": {"type": "cannon", "dmg": 260.0, "gap": 4.5, "range": 62.0, "res": "ammo", "use": 4.0, "splash": 6.0, "noair": true, "prefer": "heavy", "big": true}},
	"h_rail": {"name": "铁道炮", "kinds": ["heavy"], "tmin": 4, "path": "train", "plv": 8, "heavy": true, "desc": "电磁加速，一发穿透整条路；耗电", "look": "h_rail",
		"weapon": {"type": "pierce", "dmg": 300.0, "gap": 4.0, "range": 75.0, "res": "power", "use": 5.0, "fx": "rail", "width": 1.8, "prefer": "heavy", "big": true}},
	"mg": {"name": "车顶机枪", "kinds": ["roof", "side"], "desc": "连射，射程中等",
		"weapon": {"type": "mg", "dmg": 7.0, "gap": 0.16, "range": 24.0, "ammo": 0.1}},
	"shotgun": {"name": "霰弹炮", "kinds": ["roof", "front", "side"], "desc": "一次打一片，近距离很猛",
		"weapon": {"type": "shotgun", "dmg": 9.0, "gap": 0.9, "range": 14.0, "ammo": 0.5}},
	"cannon": {"name": "榴弹炮", "kinds": ["roof"], "desc": "打得远，落地爆炸伤一圈",
		"weapon": {"type": "cannon", "dmg": 38.0, "gap": 1.8, "range": 34.0, "ammo": 1.0}},
	"flamer": {"name": "喷火器", "kinds": ["front", "side", "rear"], "desc": "烧前方一片，耗燃油不耗弹药",
		"weapon": {"type": "flamer", "dmg": 4.0, "gap": 0.1, "range": 9.0, "fuel": 0.04}},
	"ram": {"name": "钢管撞角", "kinds": ["front"], "desc": "撞怪伤害 +80%，撞怪不伤车", "ram": 0.8},
	"plow": {"name": "推土铲", "kinds": ["front"], "desc": "撞怪伤害 +160%，车耐久 +15", "ram": 1.6, "armor": 15.0},
	"plate": {"name": "钢板装甲", "kinds": ["side", "rear", "front"], "desc": "车耐久 +25", "armor": 25.0},
	"spikes": {"name": "尖刺护板", "kinds": ["side", "rear"], "desc": "车耐久 +8，扒车的怪会被扎伤", "armor": 8.0, "thorns": 6.0},
	"light": {"name": "探照灯", "kinds": ["roof"], "desc": "夜里照亮前路"},
	"solar": {"name": "太阳能板", "kinds": ["roof"], "desc": "白天发电（中午每分钟约 +4 电）", "solar": 0.07},
	"tank": {"name": "副油箱", "kinds": ["rear", "side"], "desc": "油箱容量 +40", "tank": 40.0},
	"rack": {"name": "行李架", "kinds": ["roof"], "desc": "搜索收获 +25%", "loot": 0.25},
	# ===== 第 8 步：补齐网页版的改装件（tmin / tmax = 这个型号能出的品阶范围）=====
	# ---- 车顶武器 / 各处武器（res 用什么、use 每发用多少；type：mg 单发 / shotgun 霰弹 / cannon 爆炸 / flamer 喷火 / chain 闪电连锁 / pierce 穿透一条线 / rocket 齐射 / grav 引力奇点）
	"slingshot": {"name": "弹弓发射器", "kinds": ["roof", "side", "front"], "tmax": 3, "desc": "用零件当子弹，打不到会飞的", "look": "sling",
		"weapon": {"type": "mg", "dmg": 6.0, "gap": 0.83, "range": 18.0, "res": "scrap", "use": 0.2, "fx": "rock", "noair": true}},
	"nailgun": {"name": "钉枪炮台", "kinds": ["roof", "side", "front"], "tmax": 3, "desc": "工地钉枪改的连射炮台，用零件", "look": "nail",
		"weapon": {"type": "mg", "dmg": 4.0, "gap": 0.33, "range": 16.0, "res": "scrap", "use": 0.08, "fx": "nail"}},
	"hunting": {"name": "改装猎枪", "kinds": ["roof", "side", "front"], "tmax": 4, "desc": "固定在车上的猎枪，一枪一个准", "look": "hunt",
		"weapon": {"type": "mg", "dmg": 16.0, "gap": 1.1, "range": 19.0, "res": "ammo", "use": 0.2}},
	"pipecannon": {"name": "自制土炮", "kinds": ["roof"], "tmax": 3, "desc": "水管焊的土炮，塞零件打出去会炸", "look": "pipe",
		"weapon": {"type": "cannon", "dmg": 24.0, "gap": 2.5, "range": 22.0, "res": "scrap", "use": 0.5, "splash": 2.2, "noair": true}},
	"harpoon": {"name": "鱼叉炮", "kinds": ["roof", "side", "front"], "tmin": 2, "desc": "一叉穿两只，用零件", "look": "harpoon",
		"weapon": {"type": "pierce", "dmg": 30.0, "gap": 1.67, "range": 27.0, "res": "scrap", "use": 0.3, "fx": "harpoon", "noair": true}},
	"twinmg": {"name": "双联机枪", "kinds": ["roof", "side"], "tmin": 2, "desc": "两挺机枪并联", "look": "twin",
		"weapon": {"type": "mg", "dmg": 7.0, "gap": 0.14, "range": 26.0, "res": "ammo", "use": 0.12}},
	"ballista": {"name": "复合弩炮", "kinds": ["roof", "side"], "tmin": 2, "desc": "大号弩，一箭穿三只，用零件", "look": "ballista",
		"weapon": {"type": "pierce", "dmg": 40.0, "gap": 1.25, "range": 32.0, "res": "scrap", "use": 0.3, "fx": "harpoon"}},
	"tesla": {"name": "特斯拉线圈", "kinds": ["roof", "side", "rear"], "tmin": 3, "desc": "耗电，闪电在怪物之间跳", "look": "tesla",
		"weapon": {"type": "chain", "dmg": 22.0, "gap": 0.83, "range": 19.0, "res": "power", "use": 0.5, "chain": 3}},
	"rocketpod": {"name": "火箭巢", "kinds": ["roof"], "tmin": 3, "desc": "一次齐射 4 枚火箭", "look": "rockets",
		"weapon": {"type": "rocket", "dmg": 30.0, "count": 4, "gap": 2.0, "range": 37.0, "res": "ammo", "use": 1.5, "splash": 2.5}},
	"gatling": {"name": "加特林转管机枪", "kinds": ["roof", "side"], "tmin": 3, "desc": "弹雨，非常费子弹", "look": "gatling",
		"weapon": {"type": "mg", "dmg": 7.0, "gap": 0.07, "range": 27.0, "res": "ammo", "use": 0.1}},
	"mortar": {"name": "迫击炮", "kinds": ["roof"], "tmin": 4, "desc": "高抛的大炮，炸一大片", "look": "mortar",
		"weapon": {"type": "cannon", "dmg": 110.0, "gap": 2.5, "range": 40.0, "res": "ammo", "use": 1.5, "splash": 5.0, "noair": true}},
	# 车辆升级路线专属（path = 哪条路线，plv = 几级解锁；升到那一级送一件，之后能在工作台做；搜索、商人不会出）
	"acidgland": {"name": "酸液喷吐腺", "kinds": ["roof", "side"], "tmin": 3, "path": "bio", "plv": 3, "desc": "外星生物路线专属：喷出一团酸液，腐蚀一片怪；靠生物质，不耗弹药", "look": "acid",
		"weapon": {"type": "cannon", "dmg": 34.0, "gap": 1.3, "range": 24.0, "splash": 3.5, "res": "none", "fx": "plasma"}},
	"bonecannon": {"name": "骨刺炮", "kinds": ["roof"], "tmin": 4, "path": "bio", "plv": 7, "desc": "外星生物路线专属：射出一根长骨刺，穿透一整排怪；不耗弹药", "look": "bone",
		"weapon": {"type": "pierce", "dmg": 70.0, "gap": 1.1, "range": 34.0, "res": "none", "fx": "nail"}},
	"photon": {"name": "光子炮", "kinds": ["roof", "side", "front"], "tmin": 5, "path": "tech", "plv": 5, "desc": "外星科技路线专属：一道青色光束穿透一整排怪；耗一点电", "look": "photon",
		"weapon": {"type": "pierce", "dmg": 45.0, "gap": 0.6, "range": 36.0, "res": "power", "use": 0.2, "fx": "void"}},
	"gravcannon": {"name": "引力奇点炮", "kinds": ["roof"], "tmin": 6, "path": "tech", "plv": 9, "desc": "外星科技路线专属：打出一个微型黑洞，把一大圈怪吸到一起碾碎；耗电", "look": "gravc",
		"weapon": {"type": "grav", "dmg": 110.0, "gap": 2.2, "range": 40.0, "res": "power", "use": 2.0, "splash": 8.0}},
	"railgun": {"name": "电磁轨道炮", "kinds": ["roof"], "tmin": 4, "desc": "耗电，一条线上的怪全打穿", "look": "rail",
		"weapon": {"type": "pierce", "dmg": 160.0, "gap": 2.0, "range": 50.0, "res": "power", "use": 2.0, "fx": "rail"}},
	"napalm": {"name": "凝固汽油喷射器", "kinds": ["front", "side", "rear"], "tmin": 4, "desc": "烧得更猛的喷火器，耗燃油", "look": "napalm",
		"weapon": {"type": "flamer", "dmg": 14.0, "gap": 0.1, "range": 14.0, "res": "fuel", "use": 0.03}},
	"xlaser": {"name": "外星激光阵列", "kinds": ["roof", "side", "front"], "tmin": 6, "desc": "耗电，指哪打哪的激光", "look": "xlaser",
		"weapon": {"type": "mg", "dmg": 18.0, "gap": 0.125, "range": 40.0, "res": "power", "use": 0.25, "fx": "laser"}},
	"plasma": {"name": "等离子炮", "kinds": ["roof"], "tmin": 6, "desc": "耗电，炽热的等离子团", "look": "plasma",
		"weapon": {"type": "cannon", "dmg": 90.0, "gap": 0.83, "range": 38.0, "res": "power", "use": 1.2, "splash": 3.5, "fx": "plasma"}},
	"gravgun": {"name": "重力奇点发射器", "kinds": ["roof"], "tmin": 6, "desc": "耗电，把一圈怪吸到一起再碾碎", "look": "grav",
		"weapon": {"type": "grav", "dmg": 70.0, "gap": 2.0, "range": 35.0, "res": "power", "use": 3.0, "splash": 6.0}},
	"voidbeam": {"name": "虚空切割光束", "kinds": ["roof", "front"], "tmin": 6, "desc": "耗电，撕开空间的光束，一条线全打穿", "look": "void",
		"weapon": {"type": "pierce", "dmg": 40.0, "gap": 0.33, "range": 48.0, "res": "power", "use": 0.8, "fx": "void"}},
	"acidjet": {"name": "生物酸液喷射器", "kinds": ["roof", "side", "front"], "tmin": 6, "desc": "基因改造的腺体，自己产酸液，不耗任何东西", "look": "acid",
		"weapon": {"type": "mg", "dmg": 20.0, "gap": 0.25, "range": 24.0, "res": "none", "use": 0.0, "fx": "acid"}},
	# ---- 6 种车外自瞄炮塔（哪个挂载点都能装）
	"t_mg": {"name": "自动机枪塔", "kinds": ["roof", "side", "front", "rear"], "tmin": 3, "desc": "带转台的自动机枪", "look": "turret", "tcol": "5e6a4a",
		"weapon": {"type": "mg", "dmg": 6.0, "gap": 0.17, "range": 29.0, "res": "ammo", "use": 0.1}},
	"t_twin": {"name": "双联自动炮塔", "kinds": ["roof", "side", "front", "rear"], "tmin": 4, "desc": "两门炮，子弹能穿透", "look": "turret", "tcol": "4a5a6a",
		"weapon": {"type": "pierce", "dmg": 18.0, "gap": 0.33, "range": 35.0, "res": "ammo", "use": 0.3}},
	"t_aa": {"name": "防空速射炮塔", "kinds": ["roof", "side", "front", "rear"], "tmin": 4, "desc": "打会飞的怪伤害翻倍", "look": "turret", "tcol": "6a6a5a",
		"weapon": {"type": "mg", "dmg": 9.0, "gap": 0.125, "range": 38.0, "res": "ammo", "use": 0.12, "air": 2.0}},
	"t_missile": {"name": "追踪导弹塔", "kinds": ["roof", "side", "front", "rear"], "tmin": 5, "desc": "一次两枚追踪导弹", "look": "turret", "tcol": "5a4a3a",
		"weapon": {"type": "rocket", "dmg": 36.0, "count": 2, "gap": 1.4, "range": 48.0, "res": "ammo", "use": 1.0, "splash": 2.8}},
	"t_laser": {"name": "激光点防御塔", "kinds": ["roof", "side", "front", "rear"], "tmin": 5, "desc": "耗电，激光点射", "look": "turret", "tcol": "3a4a5a",
		"weapon": {"type": "mg", "dmg": 13.0, "gap": 0.14, "range": 38.0, "res": "power", "use": 0.2, "fx": "laser"}},
	"t_xeno": {"name": "外星哨兵炮塔", "kinds": ["roof", "side", "front", "rear"], "tmin": 6, "desc": "悬浮在车上，自动发射等离子团", "look": "turret", "tcol": "4a3a6e",
		"weapon": {"type": "cannon", "dmg": 45.0, "gap": 0.5, "range": 45.0, "res": "power", "use": 0.8, "splash": 3.8, "fx": "plasma"}},
	# ---- 前撞角（ram 撞怪伤害加成）
	"woodram": {"name": "木板撞角", "kinds": ["front"], "tmax": 2, "desc": "几块木板钉成楔形", "ram": 0.3, "look": "wood"},
	"cartram": {"name": "购物车护栏", "kinds": ["front"], "tmax": 2, "desc": "压扁的购物车，意外地好用", "ram": 0.2, "look": "cart"},
	"spikefence": {"name": "尖刺栅栏", "kinds": ["front"], "tmax": 4, "desc": "一排磨尖的钢筋", "ram": 0.65, "look": "spikes"},
	"sawram": {"name": "锯齿破城锤", "kinds": ["front"], "tmin": 2, "desc": "布满锯齿的撞锤，专门撞怪", "ram": 0.9, "look": "saw"},
	"grinder": {"name": "旋转绞肉滚筒", "kinds": ["front"], "tmin": 3, "desc": "车头的滚刀不停旋转", "ram": 1.2, "look": "grinder"},
	"hydram": {"name": "液压撞锤", "kinds": ["front"], "tmin": 3, "desc": "撞上的瞬间液压杆猛地弹出", "ram": 1.6, "look": "hydro"},
	"snowplow": {"name": "犁雪铲刀", "kinds": ["front"], "tmin": 3, "desc": "巨大的铲刀，什么都能推开；车耐久 +20", "ram": 1.1, "armor": 20.0, "look": "snowplow"},
	"emram": {"name": "电磁冲击撞角", "kinds": ["front"], "tmin": 4, "desc": "撞击时释放强电磁脉冲", "ram": 2.6, "look": "em"},
	"xforce": {"name": "外星力场犁", "kinds": ["front"], "tmin": 6, "desc": "车头前方的力场把一切弹开", "ram": 4.0, "look": "force"},
	# ---- 装甲（armor 车耐久、dr 减伤、regen 每分钟自己修几点、shield 护盾）
	"patch": {"name": "铁皮补丁", "kinds": ["side", "rear", "front"], "tmax": 2, "desc": "捡来的铁皮铆在车身上；耐久 +15、减伤 3%", "armor": 15.0, "dr": 0.03, "look": "patch"},
	"doors": {"name": "车门拼接甲", "kinds": ["side"], "tmax": 2, "desc": "拆下别的车门挂上去；耐久 +12", "armor": 12.0, "dr": 0.02, "look": "doors"},
	"tirearmor": {"name": "废轮胎缓冲甲", "kinds": ["side", "rear", "front"], "tmax": 3, "desc": "一圈旧轮胎；耐久 +22、减伤 4%", "armor": 22.0, "dr": 0.04, "look": "tires"},
	"signs": {"name": "路牌鳞甲", "kinds": ["side", "rear"], "tmax": 3, "desc": "一路收集的路牌拼成鳞片；耐久 +25、减伤 4%", "armor": 25.0, "dr": 0.04, "look": "signs"},
	"wirecage": {"name": "铁丝网刺笼", "kinds": ["side", "rear"], "tmin": 2, "desc": "怪物扒车会被扎得鲜血淋漓；耐久 +25", "armor": 25.0, "dr": 0.04, "thorns": 6.0, "look": "cage"},
	"ceramic": {"name": "复合陶瓷装甲", "kinds": ["side", "rear", "front"], "tmin": 3, "desc": "陶瓷 + 钢的夹层装甲；耐久 +50、减伤 8%", "armor": 50.0, "dr": 0.08, "look": "ceramic"},
	"titanium": {"name": "钛合金蒙皮", "kinds": ["side", "rear", "front"], "tmin": 3, "desc": "轻量又坚固的航空材料；耐久 +55、减伤 9%", "armor": 55.0, "dr": 0.09, "look": "titanium"},
	"riot": {"name": "防暴车装甲", "kinds": ["side", "front"], "tmin": 3, "desc": "带电击网；耐久 +70、减伤 10%、扎伤扒车的怪", "armor": 70.0, "dr": 0.1, "thorns": 4.0, "look": "riot"},
	"reactive": {"name": "军用反应装甲", "kinds": ["side", "rear", "front"], "tmin": 4, "desc": "受击时外层炸开抵消冲击；耐久 +85、减伤 12%", "armor": 85.0, "dr": 0.12, "look": "reactive"},
	"tankarmor": {"name": "重型坦克装甲", "kinds": ["side", "rear", "front"], "tmin": 4, "desc": "从坦克残骸上切下来的；耐久 +140、减伤 15%", "armor": 140.0, "dr": 0.15, "look": "tank"},
	"nano": {"name": "纳米蜂窝装甲", "kinds": ["side", "rear", "front"], "tmin": 5, "desc": "纳米胶慢慢填补裂缝；耐久 +100、减伤 12%、每分钟修 4", "armor": 100.0, "dr": 0.12, "regen": 4.0, "look": "nano"},
	"xshell": {"name": "外星生物甲壳", "kinds": ["side", "rear", "front"], "tmin": 6, "desc": "活着的甲壳，会自己长好伤口；耐久 +150、减伤 14%、每分钟修 15", "armor": 150.0, "dr": 0.14, "regen": 15.0, "look": "xshell"},
	"xshield": {"name": "外星相位护盾", "kinds": ["side", "rear", "front"], "tmin": 6, "desc": "护盾先挨打，不受伤时慢慢充满（护盾 120）；耗电", "armor": 75.0, "dr": 0.1, "shield": 120.0, "look": "xshield"},
	# ---- 车顶装备
	"canopy": {"name": "帆布遮阳棚", "kinds": ["roof"], "tmax": 3, "desc": "停车时坐在下面歇会；舒适 +1", "comfort": 1, "look": "canopy"},
	"lookout": {"name": "瞭望台", "kinds": ["roof"], "tmin": 2, "desc": "站得高看得远：所有武器射程 +15%", "range": 0.15, "look": "lookout"},
	"radar": {"name": "雷达天线", "kinds": ["roof"], "tmin": 3, "desc": "武器射程 +10%、搜索快 15%", "range": 0.1, "search": 0.15, "look": "radar"},
	"windgen": {"name": "风力发电机", "kinds": ["roof"], "tmin": 2, "desc": "开车时发电（每分钟约 +3 电）", "wind": 0.05, "look": "wind"},
	"bigsolar": {"name": "大型光伏阵列", "kinds": ["roof"], "tmin": 3, "desc": "白天大量发电（中午每分钟约 +11 电）", "solar": 0.18, "look": "bigsolar"},
	"drone": {"name": "无人机机库", "kinds": ["roof"], "tmin": 4, "desc": "无人机帮忙搜索：快 40%、收获 +20%", "search": 0.4, "loot": 0.2, "look": "drone"},
	"raincatch": {"name": "雨水收集棚", "kinds": ["roof"], "tmax": 4, "desc": "慢慢收集露水和雨水（每分钟 +0.3 水，下雨时更多）", "rain": 0.3, "look": "rain"},
	"photonsail": {"name": "外星光子帆", "kinds": ["roof"], "tmin": 6, "desc": "连星光都能转成电，夜里也有一半发电", "solar": 0.4, "night_solar": 0.5, "look": "sail"},
	# ---- 车身外挂
	"winch": {"name": "绞盘", "kinds": ["front", "rear"], "tmax": 3, "desc": "撞怪时车受的伤减半", "ramguard": 0.5, "look": "winch"},
	"barbwire": {"name": "带刺铁丝网", "kinds": ["side", "rear"], "tmax": 3, "desc": "扒车的怪物会受伤", "thorns": 4.0, "look": "barb"},
	"storagebox": {"name": "外挂储物箱", "kinds": ["side", "rear"], "tmax": 3, "desc": "多装点东西：搜索收获 +10%", "loot": 0.1, "look": "box"},
	"speaker": {"name": "车外扬声器", "kinds": ["roof", "side", "rear"], "tmin": 2, "desc": "放点音乐：舒适 +1，商人更愿意靠近（打 9 折）", "comfort": 1, "trade": 0.1, "look": "speaker"},
	"smoke": {"name": "烟雾发生器", "kinds": ["rear", "side"], "tmin": 3, "desc": "路上遇到的怪物少 20%", "stealth": 0.2, "look": "smoke"},
	"shockrail": {"name": "电击护栏", "kinds": ["side", "rear", "front"], "tmin": 3, "desc": "通电的护栏，扒车的怪被电得很惨；耗电", "thorns": 15.0, "look": "shock"},
	"extinguisher": {"name": "自动灭火系统", "kinds": ["side", "rear"], "tmin": 4, "desc": "车每分钟自己修 6 点", "regen": 6.0, "look": "extinguisher"},
	"arm": {"name": "机械臂回收器", "kinds": ["side", "rear"], "tmin": 4, "desc": "开着自动驾驶路过建筑会自己停车，用机械臂搜（主角不用下车，搜完接着开）；零件 +30%。还能开「挂机模式」（按 H）", "scrap": 0.3, "armsearch": true, "look": "arm"},
	"emp": {"name": "EMP脉冲器", "kinds": ["roof", "side", "rear"], "tmin": 5, "desc": "怪物少 30%，扒车的怪被电伤", "stealth": 0.3, "thorns": 10.0, "look": "emp"},
	"cloak": {"name": "外星隐形力场", "kinds": ["roof", "side", "rear"], "tmin": 6, "desc": "怪物很难发现你：怪物少 50%", "stealth": 0.5, "look": "cloak"},
	"nanocloud": {"name": "外星纳米修复云", "kinds": ["roof", "side", "rear"], "tmin": 6, "desc": "车每分钟自己修 25 点", "regen": 25.0, "look": "nanocloud"},
	# ---- 空间核心（space：车内空间倍数；车外看还是原来那么大）
	"fold1": {"name": "空间折叠装置·I型", "kinds": ["space"], "tmin": 6, "desc": "车内空间 ×1.5（外面看还是原来那么大）；耗电", "space": 1.5, "look": "fold"},
	"fold2": {"name": "空间折叠装置·II型", "kinds": ["space"], "tmin": 6, "desc": "车内空间 ×2；更耗电", "space": 2.0, "look": "fold"},
	"fold3": {"name": "空间折叠装置·III型", "kinds": ["space"], "tmin": 6, "desc": "车内空间 ×3，像住进了一栋房子；很耗电", "space": 3.0, "look": "fold"},
	# ---- 动力系统（speed 最高速度、fuel_pct 油耗增减、alt 开车时发电、electric 改成用电跑）
	"mower": {"name": "割草机引擎", "kinds": ["engine"], "tmax": 2, "desc": "慢，但特别省油（速度 -10%、油耗 -35%）", "speed": -0.1, "fuel_pct": -0.35, "alt": 0.01, "look": "eng"},
	"diesel": {"name": "老旧柴油机", "kinds": ["engine"], "tmax": 3, "desc": "突突突，扛得住；冒黑烟", "alt": 0.02, "armor": 10.0, "look": "eng"},
	"v6": {"name": "改装汽油V6", "kinds": ["engine"], "tmin": 2, "desc": "更快一些（速度 +12%、油耗 +10%）", "speed": 0.12, "fuel_pct": 0.1, "alt": 0.02, "look": "eng"},
	"twin": {"name": "摩托车双缸", "kinds": ["engine"], "tmin": 2, "tmax": 4, "desc": "小巧轻快（速度 +10%、油耗 -10%）", "speed": 0.1, "fuel_pct": -0.1, "alt": 0.01, "look": "eng"},
	"emotor": {"name": "电动机组", "kinds": ["engine"], "tmin": 2, "desc": "改成用电跑，不烧油（每公里 1.8 电）", "speed": 0.06, "electric": 1.8, "look": "emotor"},
	"biodiesel": {"name": "生物柴油引擎", "kinds": ["engine"], "tmin": 3, "desc": "省油的环保引擎（速度 +6%、油耗 -30%）", "speed": 0.06, "fuel_pct": -0.3, "alt": 0.03, "look": "eng"},
	"v8": {"name": "涡轮增压V8", "kinds": ["engine"], "tmin": 3, "desc": "咆哮的大马力（速度 +25%、油耗 +25%）", "speed": 0.25, "fuel_pct": 0.25, "alt": 0.03, "look": "v8"},
	"multifuel": {"name": "军用多燃料引擎", "kinds": ["engine"], "tmin": 4, "desc": "什么油都能烧（速度 +18%、油耗 -15%）", "speed": 0.18, "fuel_pct": -0.15, "alt": 0.04, "armor": 20.0, "look": "eng"},
	"hydrogen": {"name": "氢燃料电池", "kinds": ["engine"], "tmin": 4, "desc": "用电跑，效率很高（每公里 1.2 电、速度 +15%）", "speed": 0.15, "electric": 1.2, "look": "emotor"},
	"hybrid": {"name": "混动引擎", "kinds": ["engine"], "tmin": 5, "desc": "又快又省还能发电（速度 +25%、油耗 -40%）", "speed": 0.25, "fuel_pct": -0.4, "alt": 0.06, "look": "eng"},
	"jet": {"name": "喷气推进器", "kinds": ["engine"], "tmin": 5, "desc": "车尾喷火，快得离谱（速度 +60%），油老虎（油耗 +90%）", "speed": 0.6, "fuel_pct": 0.9, "alt": 0.02, "look": "jet"},
	"antimatter": {"name": "外星反物质核心", "kinds": ["engine"], "tmin": 6, "desc": "不再需要燃料，还能大量发电（速度 +40%）", "speed": 0.4, "fuel_pct": -1.0, "alt": 0.12, "look": "core"},
	"zeropoint": {"name": "零点能引擎", "kinds": ["engine"], "tmin": 6, "desc": "从真空里抽取能量（速度 +70%、不耗油、大量发电）", "speed": 0.7, "fuel_pct": -1.0, "alt": 0.25, "look": "core"},
	# ---- 轮胎（snow 冰雪 / 暴雨不减速）
	"bald": {"name": "光头旧胎", "kinds": ["tires"], "tmax": 1, "desc": "花纹都磨平了（速度 -5%）", "speed": -0.05, "look": "bald"},
	"solid": {"name": "实心橡胶胎", "kinds": ["tires"], "tmax": 2, "desc": "不会爆胎；车耐久 +10", "speed": -0.03, "armor": 10.0, "look": "solid"},
	"offroad": {"name": "越野胎", "kinds": ["tires"], "tmin": 2, "desc": "大块花纹，烂路也能跑（速度 +2%）", "speed": 0.02, "armor": 10.0, "look": "offroad"},
	"tractor": {"name": "拖拉机大轮", "kinds": ["tires"], "tmin": 2, "tmax": 4, "desc": "巨大的轮子，慢但稳：耐久 +25、撞怪 +20%", "speed": -0.06, "armor": 25.0, "ram": 0.2, "look": "tractor"},
	"snowchain": {"name": "防滑雪地链", "kinds": ["tires"], "tmin": 2, "desc": "暴风雪、暴雨不减速", "speed": -0.02, "snow": true, "look": "chain"},
	"runflat": {"name": "防爆缺气保用胎", "kinds": ["tires"], "tmin": 3, "desc": "扎破了也能继续跑：耐久 +20、速度 +4%", "speed": 0.04, "armor": 20.0, "look": "runflat"},
	"spiked": {"name": "钉刺轮胎", "kinds": ["tires"], "tmin": 3, "desc": "轮子上全是钉子：撞怪 +20%", "speed": 0.02, "ram": 0.2, "look": "spiked"},
	"miltire": {"name": "军用全地形胎", "kinds": ["tires"], "tmin": 4, "desc": "什么路都能跑：速度 +8%、风雪不减速", "speed": 0.08, "armor": 15.0, "snow": true, "look": "mil"},
	"tracks": {"name": "履带套件", "kinds": ["tires"], "tmin": 4, "desc": "像坦克一样碾过去：撞怪 +30%、耐久 +30、风雪不减速；速度 -10%", "speed": -0.1, "ram": 0.3, "armor": 30.0, "snow": true, "look": "tracks"},
	"racing": {"name": "碳纤维竞速胎", "kinds": ["tires"], "tmin": 5, "desc": "赛车用的轮胎：速度 +20%", "speed": 0.2, "look": "racing"},
	"smart": {"name": "智能变形轮", "kinds": ["tires"], "tmin": 5, "desc": "自动适应路面：速度 +14%、风雪不减速", "speed": 0.14, "armor": 20.0, "snow": true, "look": "smart"},
	# ---- 底盘悬挂（lift 车身抬高、hover 悬浮）
	"leaf": {"name": "弹簧钢板悬挂", "kinds": ["chassis"], "tmax": 2, "desc": "老式板簧：耐久 +10", "armor": 10.0, "lift": 0.08, "look": "leaf"},
	"lift": {"name": "加高悬挂", "kinds": ["chassis"], "tmin": 2, "desc": "底盘抬高：速度 +2%、耐久 +10", "speed": 0.02, "armor": 10.0, "lift": 0.25, "look": "lift"},
	"hydraulic": {"name": "液压气动悬挂", "kinds": ["chassis"], "tmin": 3, "desc": "车里更平稳：舒适 +1、速度 +4%", "speed": 0.04, "comfort": 1, "lift": 0.18, "look": "hydro"},
	"electro": {"name": "主动电磁减震", "kinds": ["chassis"], "tmin": 4, "desc": "几乎感觉不到颠簸：舒适 +2、速度 +6%", "speed": 0.06, "comfort": 2, "lift": 0.15, "look": "electro"},
	"heavychs": {"name": "军用重载底盘", "kinds": ["chassis"], "tmin": 5, "desc": "能扛更多：耐久 +60", "armor": 60.0, "lift": 0.12, "look": "heavy"},
	"antigrav": {"name": "反重力漂浮装置", "kinds": ["chassis"], "tmin": 6, "desc": "整辆车浮离地面！速度 +30%、省油 25%、风雪不减速；耗电", "speed": 0.3, "fuel_pct": -0.25, "hover": 0.7, "snow": true, "look": "hover"},
	"gravwave": {"name": "引力波悬浮阵列", "kinds": ["chassis"], "tmin": 6, "desc": "悬浮得更高更稳：速度 +45%、省油 30%、舒适 +1；耗电", "speed": 0.45, "fuel_pct": -0.3, "hover": 1.1, "comfort": 1, "snow": true, "look": "hover"},
}

# ---------- 研究和制作（照网页版 RD_RESEARCH，换成 3D 版现有的改装件和家具）----------
# 在车里的工作台上做：主角有空时自己去干活。time = 要干多少秒；cost 开始时一次付清
# parts = 学会后能制作的改装件；furn = 学会后能造的家具；tier = 学会后能做到的最高品阶
const BP_START := ["plate", "ram", "spikes", "rack", "tank", "slingshot", "nailgun", "pipecannon", "woodram", "cartram", "patch", "doors", "tirearmor", "signs", "winch", "barbwire", "storagebox", "mower", "diesel", "bald", "solid", "leaf", "canopy", "raincatch"]   # 一开始就会做的（简单的铁皮活）
const CRAFT_TIER_START := 2
const RESEARCH := [
	{"id": "arms", "name": "武器工坊", "lv": 1, "cost": {"scrap": 40}, "time": 60.0, "parts": ["mg", "shotgun", "hunting", "twinmg", "harpoon", "ballista"], "d": "学会制作车顶机枪、霰弹炮、改装猎枪、双联机枪、鱼叉炮、复合弩炮"},
	{"id": "solar", "name": "光伏改良", "lv": 1, "cost": {"scrap": 40}, "time": 60.0, "parts": ["solar", "light", "windgen", "bigsolar"], "d": "学会制作太阳能板、探照灯、风力发电机、大型光伏阵列"},
	{"id": "hydro", "name": "无土栽培", "lv": 1, "cost": {"scrap": 30, "water": 10}, "time": 60.0, "furn": ["planter", "condenser"], "d": "学会造种植架：用水和电慢慢种出食物；还能造冷凝净水器"},
	{"id": "elec", "name": "电力工程", "lv": 1, "cost": {"scrap": 50}, "time": 70.0, "furn": ["battery", "generator", "carpc", "hibattery", "chargectl"], "parts": ["emotor", "tesla", "shockrail", "speaker", "radar"], "d": "学会造电池组、发电机、车载电脑；制作电动机组、特斯拉线圈、电击护栏、车外扬声器、雷达天线；还能造高能电池组、智能充电控制器"},
	{"id": "heavy", "name": "重型改装", "lv": 2, "cost": {"scrap": 90}, "time": 100.0, "parts": ["plow", "cannon", "sawram", "grinder", "snowplow", "mortar", "rocketpod", "reactive", "tankarmor", "spikefence"], "need": "arms", "furn": ["diesel"], "d": "学会制作推土铲、榴弹炮、锯齿破城锤、绞肉滚筒、犁雪铲刀、迫击炮、火箭巢、反应装甲、坦克装甲、尖刺栅栏；还能造大功率柴油发电机"},
	{"id": "fire", "name": "火焰喷射", "lv": 2, "cost": {"scrap": 60, "fuel": 20}, "time": 90.0, "parts": ["flamer", "napalm", "smoke"], "need": "arms", "d": "学会制作喷火器、凝固汽油喷射器、烟雾发生器"},
	{"id": "precise", "name": "精密加工", "lv": 2, "cost": {"scrap": 100}, "time": 120.0, "tier": 3, "furn": ["protein"], "d": "能制作「精良」品阶的改装件；还能造蛋白质合成设备"},
	{"id": "milspec", "name": "军工标准", "lv": 3, "cost": {"scrap": 180, "ammo": 40}, "time": 160.0, "tier": 4, "need": "precise", "furn": ["ssbattery"], "d": "能制作「军用」品阶的改装件；还能造军用固态电池阵列"},
	{"id": "legend", "name": "传奇工艺", "lv": 4, "cost": {"scrap": 300, "alien": 10}, "time": 220.0, "tier": 5, "need": "milspec", "d": "能制作「传说」品阶的改装件"},
	{"id": "xmat", "name": "外星材料分析", "lv": 3, "cost": {"alien": 8}, "time": 140.0, "xtier": true, "d": "能制作「外星」品阶的改装件（要外星晶体）"},
	{"id": "xbio", "name": "基因工程", "lv": 3, "cost": {"alien": 12}, "time": 160.0, "furn": ["genesynth", "clonepod"], "need": "hydro", "d": "学会造基因合成器、外星克隆蔬菜舱：用电合成食物和药品"},
	{"id": "gunsmith", "name": "枪械制造", "lv": 2, "cost": {"scrap": 80, "ammo": 20}, "time": 100.0, "gear": ["crossbow", "revolver", "dshotgun", "chainsaw"], "need": "arms", "d": "学会制作自制弩、左轮手枪、双管霰弹枪、电锯"},
	{"id": "armorer", "name": "护甲工坊", "lv": 2, "cost": {"scrap": 70}, "time": 90.0, "gear": ["vest", "hazmat", "moto"], "d": "学会制作防弹背心、防化服、摩托护甲"},
	{"id": "milgear", "name": "单兵装备", "lv": 3, "cost": {"scrap": 200, "ammo": 60}, "time": 180.0, "gear": ["rifle", "sniper", "exo", "lead"], "need": "gunsmith", "d": "学会制作突击步枪、狙击步枪、军用外骨骼、铅衬防辐射甲"},
	{"id": "xlaser", "name": "定向能武器", "lv": 3, "cost": {"alien": 15}, "time": 180.0, "gear": ["xblade", "xpistol"], "need": "xmat", "d": "学会制作外星光刃、外星离子手枪"},
	{"id": "towing", "name": "拖挂工程", "lv": 1, "cost": {"scrap": 60}, "time": 80.0, "trailers": ["cart", "teardrop", "container"], "d": "学会制作小推车、水滴露营车、集装箱挂车"},
	{"id": "rvmod", "name": "房车改装", "lv": 2, "cost": {"scrap": 150}, "time": 140.0, "trailers": ["rv2"], "need": "towing", "d": "学会制作双层房车"},
	{"id": "armtrl", "name": "装甲挂车", "lv": 3, "cost": {"scrap": 200, "ammo": 40}, "time": 160.0, "trailers": ["apc"], "need": "rvmod", "d": "学会制作装甲运兵挂车"},
	{"id": "xgrav", "name": "反重力原理", "lv": 3, "cost": {"alien": 15}, "time": 180.0, "trailers": ["xpod"], "need": "xmat", "d": "学会制作外星悬浮舱"},
	{"id": "motor", "name": "发动机改装", "lv": 2, "cost": {"scrap": 80}, "time": 100.0, "parts": ["v6", "v8", "biodiesel", "twin", "offroad", "snowchain", "runflat", "spiked", "lift", "hydraulic", "tractor", "lookout", "wirecage", "ceramic", "titanium"], "d": "学会制作 V6 / V8 / 生物柴油 / 双缸引擎、越野胎、雪地链、防爆胎、钉刺胎、拖拉机轮、加高 / 液压悬挂、瞭望台、刺笼、陶瓷和钛合金装甲"},
	{"id": "turret", "name": "自动炮塔", "lv": 2, "cost": {"scrap": 90, "ammo": 30}, "time": 120.0, "parts": ["t_mg", "t_aa", "gatling"], "need": "arms", "d": "学会制作自动机枪塔、防空速射炮塔、加特林"},
	{"id": "turret2", "name": "智能火控", "lv": 3, "cost": {"scrap": 150, "power": 40}, "time": 160.0, "parts": ["t_twin", "t_missile", "t_laser", "railgun", "drone"], "need": "turret", "d": "学会制作双联自动炮塔、追踪导弹塔、激光点防御塔、电磁轨道炮、无人机机库"},
	{"id": "milveh", "name": "军用车辆", "lv": 3, "cost": {"scrap": 160}, "time": 160.0, "parts": ["multifuel", "hydrogen", "hybrid", "miltire", "tracks", "electro", "heavychs", "riot", "hydram", "extinguisher", "arm"], "need": "motor", "d": "学会制作军用引擎、氢燃料电池、混动引擎、军用胎、履带、电磁减震、重载底盘、防暴装甲、液压撞锤、自动灭火、机械臂"},
	{"id": "railart", "name": "列车重炮", "lv": 3, "cost": {"scrap": 150, "ammo": 60}, "time": 150.0, "path": "train", "plv": 5, "parts": ["h_rocket", "h_aa"], "d": "火车头路线：学会制作只能装在炮车上的列车火箭巢、高射机关炮"},
	{"id": "railart2", "name": "超级火炮", "lv": 4, "cost": {"scrap": 260, "ammo": 100}, "time": 200.0, "path": "train", "plv": 6, "need": "railart", "parts": ["h_howitzer", "h_rail"], "d": "火车头路线：学会制作巨型榴弹炮；车辆 Lv8 后还能做铁道炮"},
	{"id": "jet", "name": "喷气推进", "lv": 4, "cost": {"scrap": 220, "fuel": 50}, "time": 200.0, "parts": ["jet", "racing", "smart", "emram", "nano", "emp"], "need": "milveh", "d": "学会制作喷气推进器、竞速胎、变形轮、电磁撞角、纳米装甲、EMP"},
	{"id": "xweap", "name": "外星武器", "lv": 4, "cost": {"alien": 20}, "time": 200.0, "parts": ["xlaser", "plasma", "voidbeam", "acidjet", "t_xeno", "xforce", "xshell"], "need": "xmat", "d": "学会制作外星激光、等离子炮、虚空光束、酸液喷射器、哨兵炮塔、力场犁、生物甲壳"},
	{"id": "xgravtech", "name": "引力操控", "lv": 5, "cost": {"alien": 30}, "time": 240.0, "parts": ["antigrav", "gravwave", "gravgun", "xshield", "cloak"], "need": "xweap", "d": "学会制作反重力漂浮、引力波悬浮、重力奇点发射器、相位护盾、隐形力场"},
	{"id": "xzero", "name": "零点能", "lv": 5, "cost": {"alien": 45}, "time": 280.0, "parts": ["antimatter", "zeropoint", "photonsail", "nanocloud"], "need": "xgravtech", "d": "学会制作反物质核心、零点能引擎、光子帆、纳米修复云"},
	{"id": "xspace", "name": "空间折叠理论", "lv": 4, "cost": {"alien": 20}, "time": 200.0, "parts": ["fold1"], "furn": ["stasis", "watersynth"], "need": "xmat", "d": "学会做空间折叠货舱模块；学会制作空间折叠装置·I型（车内变大 1.5 倍）、静滞力场柜、分子水合成器"},
	{"id": "xspace2", "name": "高维空间", "lv": 5, "cost": {"alien": 40}, "time": 260.0, "parts": ["fold2"], "need": "xspace", "d": "学会制作空间折叠装置·II型（车内变大 2 倍）"},
	{"id": "xspace3", "name": "口袋宇宙", "lv": 5, "cost": {"alien": 60}, "time": 320.0, "parts": ["fold3"], "need": "xspace2", "d": "学会制作空间折叠装置·III型（车内变大 3 倍）"},
	{"id": "xenergy", "name": "外星能源", "lv": 4, "cost": {"alien": 20}, "time": 200.0, "furn": ["fusion", "emc"], "need": "xmat", "d": "学会造外星聚变电池、质能方程反应堆"},
	{"id": "xmind", "name": "外星智能", "lv": 4, "cost": {"alien": 25}, "time": 220.0, "furn": ["aicore", "holo"], "need": "xmat", "d": "学会造外星 AI 核心（武器伤害 +30%、干活更快）、全息娱乐室"},
	{"id": "xlife", "name": "外星生态学", "lv": 4, "cost": {"alien": 20}, "time": 200.0, "furn": ["alienbed", "cryo", "ecowall", "nanopod"], "need": "xbio", "d": "学会造外星悬浮床、冬眠舱、生态墙、纳米修复舱"},
]

static func research(id: String) -> Dictionary:
	for r in RESEARCH:
		if r.id == id:
			return r
	return {}

# 制作一个改装件要多少（照网页版 rdCraftCost）
static func craft_cost(t: int) -> Dictionary:
	if t >= 6:
		return {"scrap": 60, "alien": 8}
	return {"scrap": roundi(10.0 * pow(t, 1.8))}

# 制作要干多少秒
static func craft_time(t: int) -> float:
	return 15.0 + t * 10.0

# 做这种改装件要多少：列车重炮贵一倍
static func part_cost(id: String, t: int) -> Dictionary:
	var c := craft_cost(t)
	if PARTS[id].get("heavy", false):
		for k in c:
			c[k] *= 2
	return c

static func cost_text(c: Dictionary) -> String:
	var a: Array = []
	for k in c:
		a.append("%s %d" % [RES[k].name, c[k]])
	return "、".join(a)

# ---------- 主角的随身武器和防护服（照网页版 hand / suit，品阶是固定的）----------
# 武器：dmg 伤害、rate 每秒几下、range 射程米（近战 1.6 米左右）、ammo 用什么（ammo 弹药 / scrap 零件 / fuel 燃油 / power 电）、use 每下用多少
# count 一次几发（霰弹）、splash 爆炸半径
const HAND := {
	"crowbar": {"name": "生锈撬棍", "t": 1, "dmg": 6.0, "rate": 1.2, "range": 1.6, "look": "bar", "d": "近战"},
	"bat": {"name": "棒球棍", "t": 1, "dmg": 8.0, "rate": 1.0, "range": 1.6, "look": "bat", "d": "近战"},
	"axe": {"name": "消防斧", "t": 1, "dmg": 12.0, "rate": 0.8, "range": 1.6, "look": "axe", "d": "近战"},
	"crossbow": {"name": "自制弩", "t": 2, "dmg": 14.0, "rate": 0.8, "range": 9.0, "ammo": "scrap", "use": 0.1, "look": "bow", "d": "用零件当箭"},
	"revolver": {"name": "左轮手枪", "t": 2, "dmg": 12.0, "rate": 1.5, "range": 10.0, "ammo": "ammo", "use": 0.2, "look": "pistol"},
	"dshotgun": {"name": "双管霰弹枪", "t": 3, "dmg": 7.0, "count": 5, "rate": 0.8, "range": 7.0, "ammo": "ammo", "use": 0.4, "look": "rifle"},
	"chainsaw": {"name": "电锯", "t": 3, "dmg": 10.0, "rate": 5.0, "range": 1.8, "ammo": "fuel", "use": 0.01, "look": "saw", "d": "近战，烧一点油"},
	"rifle": {"name": "突击步枪", "t": 4, "dmg": 9.0, "rate": 6.0, "range": 13.0, "ammo": "ammo", "use": 0.15, "look": "rifle"},
	"sniper": {"name": "狙击步枪", "t": 4, "dmg": 60.0, "rate": 0.5, "range": 20.0, "ammo": "ammo", "use": 0.4, "look": "long"},
	"rocket": {"name": "单兵火箭筒", "t": 5, "dmg": 80.0, "rate": 0.3, "range": 18.0, "ammo": "ammo", "use": 1.5, "splash": 3.0, "look": "tube"},
	"fist": {"name": "动力拳套", "t": 5, "dmg": 50.0, "rate": 1.5, "range": 1.6, "look": "fist", "d": "近战，一拳一个"},
	"xblade": {"name": "外星光刃", "t": 6, "dmg": 60.0, "rate": 2.0, "range": 1.9, "look": "blade", "d": "近战"},
	"xpistol": {"name": "外星离子手枪", "t": 6, "dmg": 30.0, "rate": 3.0, "range": 16.0, "ammo": "power", "use": 0.2, "look": "xgun"},
}
# 防护服：armor 减伤比例、hp 多加血量、rad 挡辐射 / 冻伤比例、walk 走路更快、regen 每分钟回血
const SUIT := {
	"jacket": {"name": "旧皮夹克", "t": 1, "armor": 0.08, "col": "6a4a32"},
	"raincoat": {"name": "自制防辐射雨衣", "t": 1, "rad": 0.3, "col": "d8b830", "d": "辐射 -30%"},
	"vest": {"name": "防弹背心", "t": 2, "armor": 0.2, "col": "4a5a4a"},
	"hazmat": {"name": "防化服", "t": 2, "rad": 0.6, "armor": 0.05, "col": "e0c040", "helmet": true},
	"moto": {"name": "摩托护甲", "t": 3, "armor": 0.25, "hp": 20.0, "col": "2a2a32"},
	"exo": {"name": "军用外骨骼", "t": 4, "armor": 0.35, "hp": 40.0, "walk": 0.3, "col": "5a6a4a", "frame": true, "d": "走路更快"},
	"lead": {"name": "铅衬防辐射甲", "t": 4, "rad": 0.8, "armor": 0.2, "col": "7a7a72", "helmet": true},
	"powerarmor": {"name": "动力装甲", "t": 5, "armor": 0.5, "hp": 80.0, "rad": 0.5, "walk": 0.2, "col": "8a6a3a", "helmet": true, "frame": true},
	"xsuit": {"name": "外星共生服", "t": 6, "armor": 0.45, "hp": 60.0, "rad": 1.0, "regen": 5.0, "col": "6a4a9a", "helmet": true, "d": "完全挡住辐射和冻伤，还会慢慢治疗你"},
}
const START_HAND := "crowbar"
const START_SUIT := "jacket"
# 随身装备的研究（学会后能在工作台制作）
const GEAR_BP_START := ["crowbar", "bat", "axe", "jacket", "raincoat"]

static func gear(id: String) -> Dictionary:
	return HAND[id] if HAND.has(id) else SUIT[id]

static func gear_desc(id: String) -> String:
	var g := gear(id)
	if HAND.has(id):
		var s := "伤害 %d、每秒 %.1f 下、%s" % [int(g.dmg), g.rate, "近战" if g.range < 3.0 else "射程 %d 米" % int(g.range)]
		if g.has("ammo"):
			s += "、每下用 %s %s" % [str(g.use), RES[g.ammo].name]
		return s
	var a: Array = []
	if g.has("armor"):
		a.append("减伤 %d%%" % int(g.armor * 100))
	if g.has("hp"):
		a.append("血量 +%d" % int(g.hp))
	if g.has("rad"):
		a.append("挡辐射 / 冻伤 %d%%" % int(g.rad * 100))
	if g.has("walk"):
		a.append("走路 +%d%%" % int(g.walk * 100))
	if g.has("regen"):
		a.append("每分钟回 %d 血" % int(g.regen))
	return "、".join(a)

const START_MOUNTS := {"roof_f": {"id": "mg", "t": 2}}
const START_INV := [{"id": "plate", "t": 1}]

# 路边建筑：time 搜索要几秒、res 能搜到的资源 [最少, 最多]、parts 可能出的改装件、furn 可能出的家具
# w 出现权重、km 多少公里以后才出现
# danger：一搜就拉响警报，周围冲出一群怪 [怪的种类, 几只]
# gift：幸存者营地 —— 不用搜，大家聊聊天、送你东西，主角心情变好
const BUILDINGS := {
	"gas": {"name": "加油站", "w": 3.0, "km": 0.0, "time": 5.0, "res": {"fuel": [15, 35], "scrap": [2, 6], "food": [0, 2]}, "parts": ["tank", "light", "solar", "diesel", "v6", "bald", "solid", "raincatch", "winch"]},
	"shack": {"name": "民居", "w": 3.0, "km": 0.0, "time": 4.0, "res": {"food": [2, 5], "water": [2, 5], "med": [0, 2]}, "parts": ["rack", "spikes", "slingshot", "doors", "storagebox", "canopy"], "furn": ["cardboard", "mattress", "radio", "harmonica", "books", "puzzle", "poster", "photo", "curtain", "desk", "boxes", "cooler", "bag", "chair", "plant", "rug", "table"], "gear": ["bat", "axe", "jacket", "crossbow"]},
	"market": {"name": "超市", "w": 2.0, "km": 0.0, "time": 5.0, "res": {"food": [4, 9], "water": [4, 9], "med": [0, 1]}, "parts": ["rack", "solar", "cartram", "storagebox", "speaker"], "furn": ["cooler", "boxes", "rack", "coffee", "campstove", "shelf", "plant"]},
	"pharmacy": {"name": "药店", "w": 2.0, "km": 0.0, "time": 4.0, "res": {"med": [3, 7], "water": [0, 2]}, "parts": [], "furn": ["firstaid", "medbed", "medcab"], "gear": ["raincoat", "hazmat"]},
	"garage": {"name": "汽修厂", "w": 2.0, "km": 0.0, "time": 6.0, "res": {"scrap": [6, 14], "fuel": [0, 10], "ammo": [0, 15]}, "parts": ["ram", "plow", "plate", "spikes", "tank", "diesel", "v6", "v8", "twin", "offroad", "runflat", "spiked", "leaf", "lift", "hydraulic", "winch", "sawram", "patch"], "furn": ["toolwall", "leadbat", "rack", "bench"], "gear": ["crowbar", "axe", "chainsaw", "moto"]},
	"farm": {"name": "农场", "w": 2.0, "km": 0.0, "time": 5.0, "res": {"food": [6, 12], "water": [2, 5]}, "parts": ["solar", "mower", "tractor", "leaf", "windgen", "raincatch", "woodram"], "furn": ["barrel", "grill", "growbox", "plant", "cot", "table"], "trailers": ["cart"]},
	"rv": {"name": "房车营地", "w": 1.5, "km": 0.3, "time": 5.0, "res": {"fuel": [5, 15], "food": [2, 5], "water": [2, 5]}, "parts": ["rack", "tank", "light", "canopy", "speaker", "storagebox", "biodiesel"], "furn": ["hammock", "campstove", "lights", "minifridge", "shower", "dining", "burner", "cot", "bed", "lamp", "chair"], "trailers": ["teardrop", "rv2"]},
	"furnstore": {"name": "家具卖场", "w": 1.5, "km": 0.3, "time": 6.0, "res": {"scrap": [2, 6]}, "parts": [], "furn": ["mattress", "bunk", "bigbed", "sofa", "beanbag", "desk", "easel", "dining", "woodfloor", "wallpaper", "curtain", "locker", "books", "bed", "cot", "table", "shelf", "rug", "plant", "lamp", "chair", "tv"], "furn_chance": 1.0, "furn_n": 2},
	"electro": {"name": "家电城", "w": 1.5, "km": 0.5, "time": 6.0, "res": {"scrap": [4, 9], "power": [5, 20]}, "parts": ["solar", "light", "speaker", "radar", "emotor", "bigsolar"], "furn": ["console", "record", "speaker", "induction", "minifridge", "bigfridge", "freezer", "washer", "heater", "ac", "coffee", "treadmill", "aquarium", "tv", "fridge", "filter", "lamp", "kitchen"], "furn_chance": 0.8},
	"junkyard": {"name": "废车场", "w": 1.5, "km": 0.5, "time": 7.0, "res": {"scrap": [12, 25], "fuel": [0, 8]}, "parts": ["ram", "plow", "plate", "tank", "spikes", "patch", "doors", "tirearmor", "signs", "woodram", "cartram", "bald", "solid", "winch", "pipecannon", "nailgun"], "gear": ["crowbar", "chainsaw", "crossbow", "moto"], "trailers": ["cart", "container"]},
	"police": {"name": "警察局", "w": 1.5, "km": 0.6, "time": 6.0, "res": {"ammo": [40, 90], "med": [1, 3]}, "parts": ["mg", "shotgun", "cannon", "flamer", "plate", "hunting", "twinmg", "riot", "smoke"], "gear": ["revolver", "dshotgun", "vest", "rifle"]},
	"factory": {"name": "工厂", "w": 1.2, "km": 0.8, "time": 8.0, "res": {"scrap": [15, 30], "fuel": [0, 10], "power": [0, 10]}, "parts": ["plate", "spikes", "plow", "flamer", "nailgun", "pipecannon", "grinder", "sawram", "ceramic", "windgen", "wirecage"], "furn": ["workshop", "rack", "locker", "toolwall", "bench", "shelf"], "gear": ["chainsaw", "lead", "fist"], "trailers": ["container"]},
	"camp": {"name": "幸存者营地", "w": 1.0, "km": 1.0, "time": 6.0, "res": {"food": [2, 5], "water": [2, 5], "med": [1, 2], "ammo": [10, 25]}, "parts": ["mg", "light", "rack", "harpoon", "ballista", "signs", "tirearmor"], "furn": ["hammock", "harmonica", "barrel", "wallfilter", "chair", "rug", "lamp"], "gift": true, "gear": ["crossbow", "revolver", "jacket"]},
	"military": {"name": "军事检查站", "w": 1.0, "km": 1.5, "time": 8.0, "res": {"ammo": [70, 140], "fuel": [5, 15], "med": [1, 3]}, "parts": ["mg", "cannon", "shotgun", "plate", "plow", "light", "t_mg", "t_aa", "t_twin", "gatling", "rocketpod", "mortar", "reactive", "tankarmor", "tracks", "miltire", "multifuel", "heavychs", "smoke", "lookout"], "danger": ["ghoul", 6], "part_chance": 0.9, "tier_bonus": 1, "gear": ["rifle", "sniper", "vest", "exo", "rocket"], "trailers": ["apc"]},
	"lab": {"name": "研究所", "w": 0.8, "km": 2.5, "time": 8.0, "res": {"med": [2, 5], "scrap": [5, 10], "alien": [0, 2], "power": [0, 15]}, "parts": ["cannon", "solar", "flamer", "tesla", "railgun", "electro", "radar", "drone", "emp", "hydrogen", "t_laser"], "furn": ["hydrocab", "ro", "terminal", "medbed", "medcab", "filter"], "danger": ["spider", 4], "gear": ["hazmat", "lead", "powerarmor"]},
	"pod": {"name": "外星坠落舱", "w": 0.5, "km": 4.0, "time": 7.0, "res": {"scrap": [15, 30], "ammo": [20, 40], "alien": [3, 7], "power": [10, 30]}, "alien_tier": true, "parts": ["cannon", "flamer", "solar", "xlaser", "plasma", "gravgun", "voidbeam", "acidjet", "t_xeno", "xforce", "xshell", "xshield", "photonsail", "cloak", "nanocloud", "antimatter", "antigrav", "fold1", "fold2"], "danger": ["crawler", 4], "part_chance": 1.0, "gear": ["xblade", "xpistol", "xsuit"], "trailers": ["xpod"]},
}
const PART_CHANCE := 0.6   # 每次搜索出改装件的概率（建筑没写 part_chance 时）
const FURN_CHANCE := 0.4
const GEAR_CHANCE := 0.3   # 每次搜索出随身装备的概率
const TRAILER_CHANCE := 0.15   # 每次搜索出挂车的概率   # 每次搜索出家具的概率（建筑没写 furn_chance 时）
