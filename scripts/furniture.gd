# 车内家具：数据表 + 低多边形外观
# 车厢地板分成 12 × 6 个格子（每格 0.3 米）。w = 沿车身方向占几格，d = 横向占几格。
# 每件家具的「正面」朝 +Z（主角站在正面使用它）。
extends RefCounted

const LP = preload("res://scripts/lp.gd")
const F2 = preload("res://scripts/furniture2.gd")   # 第二批家具

const CELL := 0.3
const COLS := 12
const ROWS := 6

# use：主角拿它干什么（sleep 睡觉 / cook 做饭 / fun 娱乐）；rate：效果倍数；comfort：舒适度
# effect：放在车里就有的效果；floor：铺在地上的（可以和别的家具重叠）；top：躺 / 坐的高度
const FURN1 := {
	"bag": {"name": "睡袋", "w": 6, "d": 2, "cost": 0, "use": "sleep", "rate": 0.6, "top": 0.12, "desc": "能睡，但不太舒服"},
	"cot": {"name": "行军床", "w": 6, "d": 3, "cost": 6, "use": "sleep", "rate": 0.8, "top": 0.45, "desc": "睡觉回精力 ×0.8"},
	"bed": {"name": "木床", "w": 6, "d": 3, "cost": 15, "use": "sleep", "rate": 1.0, "top": 0.55, "comfort": 2, "desc": "睡得最香，舒适 +2"},
	"burner": {"name": "酒精炉", "w": 2, "d": 2, "cost": 4, "use": "cook", "rate": 0.7, "desc": "能做饭，慢一点"},
	"kitchen": {"name": "灶台", "w": 3, "d": 2, "cost": 12, "use": "cook", "rate": 1.0, "comfort": 1, "desc": "做饭快，舒适 +1"},
	"fridge": {"name": "冰箱", "w": 2, "d": 2, "cost": 10, "effect": "fridge", "power": 0.01, "desc": "做的饭更顶饱（+30%）；耗电"},
	"filter": {"name": "净水器", "w": 2, "d": 2, "cost": 12, "effect": "water", "power": 0.02, "desc": "每分钟自己产 1 水；耗电"},
	"chair": {"name": "椅子和吉他", "w": 2, "d": 2, "cost": 4, "use": "fun", "act": "guitar", "rate": 1.0, "desc": "无聊时弹吉他"},
	"tv": {"name": "电视柜", "w": 3, "d": 2, "cost": 14, "use": "fun", "act": "tv", "rate": 1.3, "comfort": 1, "power": 0.05, "desc": "看电视更解闷，舒适 +1；看的时候耗电（平时待机耗一点点）"},
	"table": {"name": "小桌", "w": 2, "d": 2, "cost": 5, "comfort": 1, "desc": "舒适 +1"},
	"shelf": {"name": "储物架", "w": 2, "d": 1, "cost": 5, "comfort": 1, "desc": "放罐头的架子，舒适 +1"},
	"rug": {"name": "地毯", "w": 4, "d": 3, "cost": 3, "comfort": 1, "floor": true, "desc": "铺在地上，舒适 +1"},
	"plant": {"name": "盆栽", "w": 1, "d": 1, "cost": 3, "comfort": 1, "desc": "一点绿色，舒适 +1"},
	"lamp": {"name": "落地灯", "w": 1, "d": 1, "cost": 4, "comfort": 1, "power": 0.008, "desc": "暖光，舒适 +1；夜里耗电"},
	"cryo": {"name": "外星冬眠舱", "w": 6, "d": 3, "cost": 25, "alien": 4, "need": "xlife", "use": "sleep", "rate": 1.6, "top": 0.5, "comfort": 1, "power": 0.008, "desc": "睡着时饿得慢一半；耗电"},
	"stasis": {"name": "外星静滞力场柜", "w": 2, "d": 2, "cost": 15, "alien": 3, "need": "xspace", "effect": "fridge", "power": 0.003, "desc": "比冰箱还好：饭更顶饱，几乎不耗电"},
	"watersynth": {"name": "外星分子水合成器", "w": 2, "d": 2, "cost": 20, "alien": 4, "need": "xspace", "effect": "watersyn", "power": 0.02, "desc": "从空气里合成水：每 25 秒 +1 水；耗电"},
	"nanopod": {"name": "外星纳米修复舱", "w": 3, "d": 2, "cost": 25, "alien": 5, "need": "xlife", "use": "heal", "rate": 1.0, "power": 0.01, "desc": "主角受伤时自己进去躺一会：回 30 血；耗电"},
	"fusion": {"name": "外星聚变电池", "w": 2, "d": 2, "cost": 20, "alien": 6, "need": "xenergy", "effect": "fusion", "desc": "多存 200 电，还会自己慢慢发电"},
	"emc": {"name": "外星质能方程反应堆", "w": 3, "d": 2, "cost": 40, "alien": 12, "need": "xenergy", "effect": "emc", "desc": "E=mc²：多存 400 电，大量发电"},
	"aicore": {"name": "外星AI核心", "w": 2, "d": 1, "cost": 30, "alien": 8, "need": "xmind", "effect": "ai", "power": 0.02, "desc": "车载武器伤害 +30%，主角研究制作快 50%；耗电"},
	"holo": {"name": "外星全息娱乐室", "w": 4, "d": 3, "cost": 30, "alien": 8, "need": "xmind", "use": "fun", "act": "tv", "rate": 2.2, "comfort": 1, "power": 0.08, "desc": "全息影像，解闷最快；用的时候耗电"},
	"ecowall": {"name": "外星生态墙", "w": 2, "d": 1, "cost": 15, "alien": 4, "need": "xlife", "effect": "eco", "comfort": 2, "desc": "会发光的外星植物：舒适 +2，慢慢长出食物和水"},
	"clonepod": {"name": "外星克隆蔬菜舱", "w": 2, "d": 2, "cost": 20, "alien": 5, "need": "xbio", "effect": "clone", "power": 0.015, "desc": "克隆蔬菜：每 40 秒 +1 食物；耗电"},
	"battery": {"name": "电池组", "w": 2, "d": 1, "cost": 10, "need": "elec", "desc": "多存 50 电"},
	"generator": {"name": "发电机", "w": 2, "d": 2, "cost": 15, "need": "elec", "desc": "电不够时自动烧油发电"},
	"planter": {"name": "种植架", "w": 2, "d": 1, "cost": 10, "need": "hydro", "power": 0.005, "comfort": 1, "desc": "每 2 分钟用半份水种出 1 份食物（几个一起种更快）；耗电"},
	"genesynth": {"name": "基因合成器", "w": 2, "d": 2, "cost": 25, "need": "xbio", "effect": "gene", "power": 0.0, "desc": "每 1.5 分钟用 6 电合成 1 食物、半份药品"},
	"alienbed": {"name": "外星悬浮床", "w": 6, "d": 3, "cost": 30, "need": "xlife", "use": "sleep", "rate": 1.6, "top": 0.75, "comfort": 3, "power": 0.005, "desc": "飘在半空，睡得最香，舒适 +3；耗电"},
	# 电脑（照网页版）：pc = 研究速度倍数；pcw = 算的时候每秒耗电
	"laptop": {"name": "旧笔记本电脑", "w": 3, "d": 3, "cost": 8, "pc": 1.0, "pcw": 0.012, "desc": "小桌子 + 凳子 + 笔记本。有电时研究自己慢慢算（半速），主角坐在前面全速；算的时候耗电"},
	"carpc": {"name": "车载电脑", "w": 3, "d": 3, "cost": 22, "need": "elec", "pc": 1.5, "pcw": 0.02, "comfort": 1, "desc": "电脑桌：显示器 + 主机，研究快 50%。没人时自己慢慢算；算的时候耗电；舒适 +1"},
	"bench": {"name": "工作台", "w": 3, "d": 2, "cost": 12, "effect": "bench", "desc": "修车只要 7 零件"},
	"petbed": {"name": "宠物窝", "w": 2, "d": 2, "cost": 3, "comfort": 1, "pet": true, "desc": "宠物睡觉的软垫；有了它路上更容易收留流浪狗"},
	"cattree": {"name": "猫爬架", "w": 2, "d": 2, "cost": 8, "comfort": 1, "pet": true, "desc": "猫爬上去巡视、睡觉；有了它更容易收留流浪猫"},
	"petbowl": {"name": "宠物食盆", "w": 1, "d": 1, "cost": 2, "desc": "主角会往里添粮，宠物饿了自己去吃"},
	"pettoy": {"name": "宠物玩具篮", "w": 1, "d": 1, "cost": 3, "desc": "主角陪宠物玩（心情大涨），宠物自己也会玩"},
	# 网页版 11-28 更新的新家具
	"windowseat": {"name": "窗边软垫", "w": 3, "d": 2, "cost": 6, "comfort": 1, "sun": true, "desc": "主角喜欢端着咖啡坐在这儿看风景；白天宠物会趴在上面晒太阳；舒适 +1"},
	"condenser": {"name": "冷凝净水器", "w": 2, "d": 2, "cost": 18, "need": "hydro", "power": 0.025, "desc": "用电把空气里的水汽冷凝下来：每 40 秒 +1 水；耗电"},
	"protein": {"name": "蛋白质合成设备", "w": 3, "d": 2, "cost": 30, "need": "precise", "power": 0.04, "desc": "用电培养藻类和菌丝，压成蛋白块：每 75 秒 +1 食物；耗电"},
	"hibattery": {"name": "高能电池组", "w": 2, "d": 1, "cost": 30, "need": "elec", "desc": "高密度锂电芯：多存 150 电"},
	"chargectl": {"name": "智能充电控制器", "w": 1, "d": 1, "cost": 25, "need": "elec", "desc": "所有发电（太阳能、风力、发动机、发电机）+25%"},
	"diesel": {"name": "大功率柴油发电机", "w": 3, "d": 2, "cost": 35, "need": "heavy", "desc": "电不够时自动启动，发电是普通发电机的 2.5 倍，还省一半油"},
	"ssbattery": {"name": "军用固态电池阵列", "w": 2, "d": 2, "cost": 55, "need": "milspec", "desc": "军用储能柜，不怕颠簸也不会起火：多存 320 电"},
	# 车辆升级路线解锁的家具（need_path = [路线, 等级]）
	"hatchpool": {"name": "孵化池", "w": 3, "d": 3, "cost": 20, "need_path": ["bio", 3], "comfort": 1, "desc": "外星生物路线 Lv3：咕嘟冒泡的生物质池。虫巢（J）要在这里孵虫子；每 60 秒产 2 生物质、1 份食物；舒适 +1"},
	"fleshbed": {"name": "肉质睡床", "w": 6, "d": 3, "cost": 25, "need_path": ["bio", 9], "use": "sleep", "rate": 1.5, "top": 0.5, "comfort": 2, "desc": "外星生物路线 Lv9：跟着呼吸起伏的温暖肉床，睡得很香；舒适 +2"},
	# 车间设备（shop = 只能摆在火车头编组的车间车厢；产量在 consist.gd 的 MACHINES）
	"ammofac": {"name": "弹药厂", "w": 4, "d": 2, "cost": 35, "need_path": ["train", 7], "shop": true, "desc": "车间设备：每 30 秒 3 零件 + 1 电 → 14 弹药"},
	"oiltower": {"name": "炼油塔", "w": 2, "d": 2, "cost": 35, "need_path": ["train", 7], "shop": true, "desc": "车间设备：每 40 秒 2 零件 + 半份食物残渣 → 8 燃油"},
	"hydrofarm": {"name": "水培农场", "w": 4, "d": 2, "cost": 30, "need_path": ["train", 7], "shop": true, "desc": "车间设备：每 40 秒 1 水 + 2 电 → 2 食物"},
	"pharm": {"name": "制药台", "w": 3, "d": 2, "cost": 40, "need_path": ["train", 7], "shop": true, "desc": "车间设备：每 80 秒 2 食物 + 4 电 → 1 药品"},
	"smelter": {"name": "精炼炉", "w": 3, "d": 3, "cost": 50, "need_path": ["train", 7], "shop": true, "desc": "车间设备：按 G 把不要的改装件「精炼」，35% 几率变成高一级的，没成就拆成零件（多给一半）"},
	"medcab": {"name": "医药柜", "w": 2, "d": 1, "cost": 10, "effect": "med", "desc": "睡觉时慢慢回血"},
}
const ORDER1 := ["bag", "cot", "bed", "burner", "kitchen", "fridge", "filter", "chair", "tv", "table", "shelf", "rug", "plant", "lamp", "laptop", "carpc", "bench", "medcab", "petbed", "cattree", "petbowl", "pettoy", "windowseat", "battery", "hibattery", "ssbattery", "chargectl", "generator", "diesel", "condenser", "protein", "hatchpool", "fleshbed", "ammofac", "oiltower", "hydrofarm", "pharm", "smelter", "planter", "genesynth", "alienbed", "cryo", "stasis", "watersynth", "nanopod", "fusion", "emc", "aicore", "holo", "ecowall", "clonepod"]

static var FURN: Dictionary = FURN1.merged(F2.FURN)
static var ORDER: Array = ORDER1 + F2.FURN.keys()

# 这些家具很高，墙上同一个位置就不能再挂东西
const TALL := ["shelf", "fridge", "filter", "medcab", "bigfridge", "hydrocab", "rack", "chef", "bunk", "bath", "shower", "decon", "workshop", "cattree", "capsule", "quantum", "terminal", "bench", "carpc", "aquagen", "cryo", "nanopod", "ecowall", "holo", "condenser", "oiltower", "smelter"]

# 哪一层：floor 铺地上 / paper 墙纸 / wall 挂墙上 / 空 = 普通家具
static func layer(id: String) -> String:
	var f: Dictionary = FURN[id]
	return "floor" if f.get("floor", false) else String(f.get("wall", ""))

# 布置界面：这件家具属于哪一类
static func in_cat(id: String, cat: String) -> bool:
	if cat == "全部":
		return true
	if cat == "外星":
		return FURN[id].get("alien", 0) > 0
	if cat == "车辆专属":
		return FURN[id].has("need_path")
	return id in F2.CAT_OF.get(cat, [])

# 开局的布置：[家具, 格子 i, 格子 j, 朝向 0~3]
const START := [["bed", 0, 0, 0], ["kitchen", 7, 0, 0], ["fridge", 10, 4, 2], ["chair", 5, 4, 2], ["shelf", 0, 5, 2], ["rug", 4, 2, 0]]

static func size_of(id: String, rot: int) -> Vector2i:
	var f: Dictionary = FURN[id]
	return Vector2i(f.d, f.w) if rot % 2 == 1 else Vector2i(f.w, f.d)

# ---------------- 外观（原点 = 占地中心、地板高度，正面朝 +Z） ----------------
static func build(id: String) -> Node3D:
	if F2.FURN.has(id):
		return F2.build(id)
	var r := Node3D.new()
	var f: Dictionary = FURN[id]
	var W: float = f.w * CELL
	var D: float = f.d * CELL
	var wood := Color("6e4a36")
	var wood2 := Color("8a6a48")
	match id:
		"bag":
			LP.box(r, Vector3(W - 0.1, 0.1, D - 0.15), Vector3(0, 0.05, 0), Color("4a6a3a"))
			LP.box(r, Vector3(W * 0.45, 0.12, D - 0.12), Vector3(W * 0.2, 0.07, 0), Color("5a7a4a"))
			LP.box(r, Vector3(0.3, 0.1, D - 0.25), Vector3(-W / 2 + 0.25, 0.12, 0), Color("c8b89a"))
		"cot":
			for x in [-W / 2 + 0.1, W / 2 - 0.1]:
				LP.box(r, Vector3(0.05, 0.35, D - 0.1), Vector3(x, 0.18, 0), Color("4a5a4a"), Vector3(0.35, 0, 0))
			LP.box(r, Vector3(W - 0.05, 0.06, D - 0.1), Vector3(0, 0.4, 0), Color("6a7a5a"))
			LP.box(r, Vector3(0.35, 0.08, D - 0.3), Vector3(-W / 2 + 0.3, 0.46, 0), Color("d8ccb0"))
		"bed":
			LP.box(r, Vector3(W - 0.05, 0.3, D - 0.05), Vector3(0, 0.2, 0), wood)
			LP.box(r, Vector3(W - 0.1, 0.14, D - 0.1), Vector3(0, 0.42, 0), Color("e6dcc6"))
			LP.box(r, Vector3(W * 0.6, 0.1, D - 0.08), Vector3(W * 0.17, 0.5, 0), Color("5a7a8a"))
			LP.box(r, Vector3(0.35, 0.12, D * 0.6), Vector3(-W / 2 + 0.3, 0.53, 0), Color("d8ccb0"))
			LP.box(r, Vector3(0.08, 0.7, D - 0.05), Vector3(-W / 2 + 0.04, 0.35, 0), wood.darkened(0.15))  # 床头板
		"burner":
			LP.box(r, Vector3(W - 0.1, 0.4, D - 0.1), Vector3(0, 0.2, 0), Color("6a5a4a"))   # 木箱当底座
			LP.cyl(r, 0.12, 0.08, Vector3(0, 0.44, 0), Color("8a8a82"), Vector3.ZERO, 8)
			LP.cyl(r, 0.14, 0.14, Vector3(0, 0.55, 0), Color("3a3430"), Vector3.ZERO, 8)
		"kitchen":
			LP.box(r, Vector3(W - 0.05, 0.85, D - 0.05), Vector3(0, 0.43, 0), Color("8a8070"))
			LP.box(r, Vector3(W, 0.05, D), Vector3(0, 0.88, 0), Color("4a4440"))
			LP.cyl(r, 0.16, 0.16, Vector3(-0.15, 0.98, -0.05), Color("3a3430"), Vector3.ZERO, 8)
			LP.box(r, Vector3(0.3, 0.04, 0.25), Vector3(0.25, 0.92, 0), Color("6a8aa0"))   # 水槽
			for x in [-0.25, 0.2]:
				LP.box(r, Vector3(0.3, 0.5, 0.02), Vector3(x, 0.4, D / 2 - 0.01), Color("a0968a"))  # 柜门
		"fridge":
			LP.box(r, Vector3(W - 0.08, 1.35, D - 0.08), Vector3(0, 0.68, 0), Color("d2cec2"))
			LP.box(r, Vector3(W - 0.1, 0.02, 0.02), Vector3(0, 0.95, D / 2 - 0.03), Color("a0a098"))
			LP.box(r, Vector3(0.04, 0.35, 0.04), Vector3(W / 2 - 0.12, 1.1, D / 2 - 0.02), Color("8a8070"))
		"filter":
			LP.box(r, Vector3(W - 0.1, 0.5, D - 0.1), Vector3(0, 0.25, 0), Color("6a7a8a"))
			LP.cyl(r, 0.18, 0.6, Vector3(0, 0.8, 0), Color("8ac0e0"), Vector3.ZERO, 8)
			LP.cyl(r, 0.19, 0.06, Vector3(0, 1.12, 0), Color("4a5a6a"), Vector3.ZERO, 8)
			LP.box(r, Vector3(0.06, 0.06, 0.15), Vector3(0.15, 0.4, D / 2 - 0.05), Color("a8a49a"))
		"chair":
			LP.box(r, Vector3(0.45, 0.06, 0.45), Vector3(0, 0.45, 0), wood2)
			LP.box(r, Vector3(0.45, 0.5, 0.06), Vector3(0, 0.7, -0.2), wood2)
			for p in [Vector3(-0.18, 0.22, -0.18), Vector3(0.18, 0.22, -0.18), Vector3(-0.18, 0.22, 0.18), Vector3(0.18, 0.22, 0.18)]:
				LP.box(r, Vector3(0.05, 0.44, 0.05), p, wood)
			LP.ball(r, 0.12, Vector3(0.24, 0.5, 0.1), Color("c87a3a"), Vector3(1, 1.3, 0.5), 0.0, 6)   # 靠着的吉他
			LP.box(r, Vector3(0.04, 0.4, 0.03), Vector3(0.24, 0.78, 0.1), Color("4a3020"))
		"tv":
			LP.box(r, Vector3(W - 0.05, 0.45, D - 0.15), Vector3(0, 0.23, -0.05), wood)
			LP.box(r, Vector3(0.6, 0.42, 0.12), Vector3(0, 0.7, -0.1), Color("2a2622"))
			LP.box(r, Vector3(0.5, 0.33, 0.02), Vector3(0, 0.7, -0.035), Color("6ab0c8"), Vector3.ZERO, 1.5)  # 亮着的屏幕
			LP.box(r, Vector3(0.18, 0.06, 0.12), Vector3(0.3, 0.49, 0.05), Color("3a3a3a"))  # 游戏机
		"table":
			LP.box(r, Vector3(W - 0.1, 0.05, D - 0.1), Vector3(0, 0.5, 0), wood2)
			for x in [-W / 2 + 0.1, W / 2 - 0.1]:
				for z in [-D / 2 + 0.1, D / 2 - 0.1]:
					LP.box(r, Vector3(0.05, 0.5, 0.05), Vector3(x, 0.25, z), wood)
			LP.cyl(r, 0.05, 0.1, Vector3(0.1, 0.58, 0.05), Color("e6dcc6"), Vector3.ZERO, 6)   # 杯子
			LP.box(r, Vector3(0.2, 0.03, 0.15), Vector3(-0.1, 0.54, -0.05), Color("a8432e"))  # 书
		"shelf":
			LP.box(r, Vector3(W - 0.05, 1.4, D - 0.05), Vector3(0, 0.7, -0.01), wood)
			for y in [0.45, 0.9, 1.3]:
				for x in [-0.15, 0.0, 0.15]:
					LP.cyl(r, 0.05, 0.12, Vector3(x, y, 0.05), [Color("a8432e"), Color("d8a23c"), Color("5a7a8a")][int((x + 0.15) / 0.15)], Vector3.ZERO, 6)
		"rug":
			LP.box(r, Vector3(W - 0.05, 0.02, D - 0.05), Vector3(0, 0.015, 0), Color("a8432e"))
			LP.box(r, Vector3(W * 0.6, 0.02, D * 0.6), Vector3(0, 0.02, 0), Color("d8a23c"))
			LP.box(r, Vector3(W * 0.3, 0.02, D * 0.25), Vector3(0, 0.025, 0), Color("a8432e"))
		"plant":
			LP.cyl(r, 0.12, 0.22, Vector3(0, 0.11, 0), Color("a8603a"), Vector3.ZERO, 8, 0.1)
			LP.ball(r, 0.16, Vector3(0, 0.36, 0), Color("5a8a3a"), Vector3(1, 1.2, 1), 0.0, 6)
			LP.ball(r, 0.1, Vector3(0.08, 0.5, 0.04), Color("6e9a4a"), Vector3.ONE, 0.0, 6)
		"lamp":
			LP.cyl(r, 0.12, 0.04, Vector3(0, 0.02, 0), Color("3a3430"), Vector3.ZERO, 8)
			LP.cyl(r, 0.02, 1.3, Vector3(0, 0.67, 0), Color("3a3430"), Vector3.ZERO, 6)
			LP.cyl(r, 0.18, 0.22, Vector3(0, 1.35, 0), Color("ffd890"), Vector3.ZERO, 8, 0.1, 2.0)
			var l := OmniLight3D.new()
			l.position = Vector3(0, 1.3, 0)
			l.light_color = Color("ffc070")
			l.omni_range = 2.2
			l.light_energy = 0.8
			r.add_child(l)
		"bench":
			LP.box(r, Vector3(W - 0.05, 0.08, D - 0.05), Vector3(0, 0.8, 0), Color("6a5a4a"))
			for x in [-W / 2 + 0.1, W / 2 - 0.1]:
				LP.box(r, Vector3(0.08, 0.8, D - 0.15), Vector3(x, 0.4, 0), Color("4a4440"))
			LP.box(r, Vector3(0.25, 0.18, 0.2), Vector3(-0.25, 0.93, -0.1), Color("a8432e"))  # 工具箱
			LP.box(r, Vector3(0.3, 0.04, 0.05), Vector3(0.2, 0.86, 0.05), Color("8a8a82"))    # 扳手
			LP.box(r, Vector3(W - 0.1, 0.5, 0.03), Vector3(0, 1.2, -D / 2 + 0.02), Color("8a7a5a"))  # 挂工具的洞洞板
		"laptop", "carpc":
			# 后半边是桌子，前半边放凳子（家具正面 = +Z，主角坐在凳子上面朝桌子）
			var dz := -D * 0.2
			LP.box(r, Vector3(W - 0.08, 0.05, D * 0.5), Vector3(0, 0.72, dz), wood2)
			for x in [-W / 2 + 0.08, W / 2 - 0.08]:
				for z in [dz - D * 0.2, dz + D * 0.2]:
					LP.box(r, Vector3(0.05, 0.72, 0.05), Vector3(x, 0.36, z), wood)
			LP.cyl(r, 0.15, 0.06, Vector3(0, 0.42, D * 0.26), Color("5a4a3a"), Vector3.ZERO, 10)   # 凳子
			LP.cyl(r, 0.04, 0.4, Vector3(0, 0.2, D * 0.26), Color("3a3430"), Vector3.ZERO, 6)
			if id == "laptop":
				LP.box(r, Vector3(0.38, 0.03, 0.26), Vector3(0, 0.76, dz + 0.04), Color("6a6a72"))
				LP.box(r, Vector3(0.38, 0.26, 0.03), Vector3(0, 0.89, dz - 0.1), Color("5a5a62"), Vector3(-0.25, 0, 0))
				var sc := LP.box(r, Vector3(0.33, 0.21, 0.01), Vector3(0, 0.89, dz - 0.08), Color("7ad8a8"), Vector3(-0.25, 0, 0), 1.6)
				r.set_meta("screen", sc)
			else:
				LP.box(r, Vector3(0.08, 0.2, 0.08), Vector3(0, 0.84, dz - 0.08), Color("2a2622"))
				LP.box(r, Vector3(0.62, 0.38, 0.05), Vector3(0, 1.1, dz - 0.1), Color("2a2622"))
				var sc := LP.box(r, Vector3(0.56, 0.32, 0.01), Vector3(0, 1.1, dz - 0.07), Color("6ab0e8"), Vector3.ZERO, 1.6)
				r.set_meta("screen", sc)
				LP.box(r, Vector3(0.42, 0.02, 0.14), Vector3(0, 0.755, dz + 0.1), Color("3a3632"))   # 键盘
				LP.box(r, Vector3(0.2, 0.45, 0.38), Vector3(W / 2 - 0.16, 0.23, dz), Color("2e2a28"))   # 主机
				LP.box(r, Vector3(0.02, 0.03, 0.03), Vector3(W / 2 - 0.16, 0.38, dz + 0.2), Color("a7f070"), Vector3.ZERO, 3.0)
		"medcab":
			LP.box(r, Vector3(W - 0.05, 0.9, D - 0.05), Vector3(0, 0.95, -0.01), Color("d2cec2"))
			LP.box(r, Vector3(0.22, 0.06, 0.02), Vector3(0, 1.1, D / 2 - 0.02), Color("e05a5a"))
			LP.box(r, Vector3(0.06, 0.22, 0.02), Vector3(0, 1.1, D / 2 - 0.02), Color("e05a5a"))
			LP.box(r, Vector3(W - 0.1, 0.5, D - 0.1), Vector3(0, 0.25, 0), Color("8a8070"))
		"planter":
			LP.box(r, Vector3(W - 0.05, 0.3, D - 0.05), Vector3(0, 0.6, 0), Color("6a5a4a"))
			for x in [-W / 2 + 0.05, W / 2 - 0.05]:
				LP.box(r, Vector3(0.04, 0.6, 0.04), Vector3(x, 0.3, 0), Color("4a4440"))
			for k in 4:
				LP.ball(r, 0.08, Vector3(-0.22 + k * 0.15, 0.82, 0), Color("5a9a3a") if k % 2 == 0 else Color("7aba4a"), Vector3(1, 1.4, 1), 0.0, 5)
			LP.box(r, Vector3(W - 0.1, 0.03, 0.06), Vector3(0, 1.25, 0), Color("e070e0"), Vector3.ZERO, 2.5)   # 紫色种植灯
		"genesynth":
			LP.box(r, Vector3(W - 0.1, 0.9, D - 0.15), Vector3(0, 0.45, -0.03), Color("d8d8e0"))
			LP.cyl(r, 0.14, 0.4, Vector3(-0.12, 1.1, 0), Color("a7f070"), Vector3.ZERO, 8, -1.0, 1.5)   # 发光培养罐
			LP.cyl(r, 0.1, 0.3, Vector3(0.15, 1.05, 0), Color("73eff7"), Vector3.ZERO, 8, -1.0, 1.5)
			LP.box(r, Vector3(0.3, 0.2, 0.02), Vector3(0.05, 0.6, D / 2 - 0.08), Color("2a3a4a"))
			LP.box(r, Vector3(0.24, 0.12, 0.01), Vector3(0.05, 0.6, D / 2 - 0.065), Color("73eff7"), Vector3.ZERO, 2.0)
		"alienbed":
			LP.box(r, Vector3(W - 0.1, 0.12, D - 0.1), Vector3(0, 0.6, 0), Color("4a3a6e"))   # 飘在半空的床
			LP.box(r, Vector3(W - 0.15, 0.1, D - 0.15), Vector3(0, 0.7, 0), Color("c8b8f0"))
			LP.box(r, Vector3(0.4, 0.1, D * 0.6), Vector3(-W / 2 + 0.35, 0.78, 0), Color("e8e0ff"))
			for x in [-W / 3, W / 3]:
				LP.cyl(r, 0.25, 0.04, Vector3(x, 0.08, 0), Color("c27bd6"), Vector3.ZERO, 10, -1.0, 3.0)   # 悬浮盘
				LP.cyl(r, 0.18, 0.45, Vector3(x, 0.32, 0), Color("c27bd6"), Vector3.ZERO, 8, 0.05, 0.8)   # 光束
		"cryo":
			LP.box(r, Vector3(W - 0.1, 0.35, D - 0.1), Vector3(0, 0.18, 0), Color("4a5a7a"))
			var lid := LP.ball(r, 0.5, Vector3(0, 0.4, 0), Color("a0e0ff"), Vector3(W * 0.9, 0.5, D * 0.85) * 1.9, 0.6, 12)
			var lm := StandardMaterial3D.new()
			lm.albedo_color = Color(0.63, 0.88, 1.0, 0.35)
			lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			lm.emission_enabled = true
			lm.emission = Color(0.63, 0.88, 1.0)
			lm.emission_energy_multiplier = 0.5
			lid.material_override = lm
			LP.box(r, Vector3(0.1, 0.1, D * 0.6), Vector3(-W / 2 + 0.1, 0.4, 0), Color("73eff7"), Vector3.ZERO, 2.5)
		"stasis":
			LP.box(r, Vector3(W - 0.08, 1.3, D - 0.08), Vector3(0, 0.65, 0), Color("3a3a5a"))
			LP.box(r, Vector3(W - 0.2, 1.1, 0.03), Vector3(0, 0.7, D / 2 - 0.03), Color("73eff7"), Vector3.ZERO, 1.5)
		"watersynth":
			LP.box(r, Vector3(W - 0.1, 0.4, D - 0.1), Vector3(0, 0.2, 0), Color("4a4a6a"))
			LP.ball(r, 0.22, Vector3(0, 0.7, 0), Color("41a6f6"), Vector3(1, 1.3, 1), 1.5, 10)
			LP.cyl(r, 0.25, 0.05, Vector3(0, 0.42, 0), Color("c27bd6"), Vector3.ZERO, 12, -1.0, 2.0)
		"nanopod":
			LP.box(r, Vector3(W - 0.1, 0.3, D - 0.1), Vector3(0, 0.15, 0), Color("e6e2ee"))
			LP.box(r, Vector3(W - 0.2, 0.06, D - 0.2), Vector3(0, 0.33, 0), Color("a7f070"), Vector3.ZERO, 1.2)
			for x in [-W / 2 + 0.1, W / 2 - 0.1]:
				LP.box(r, Vector3(0.06, 0.8, D - 0.1), Vector3(x, 0.4, 0), Color("c8c4d8"))
		"fusion", "emc":
			var big: bool = id == "emc"
			LP.box(r, Vector3(W - 0.1, 0.3, D - 0.1), Vector3(0, 0.15, 0), Color("2a2a3a"))
			LP.cyl(r, 0.25 if not big else 0.35, 0.8 if not big else 1.1, Vector3(0, 0.6 if not big else 0.75, 0), Color("c27bd6") if big else Color("73eff7"), Vector3.ZERO, 10, -1.0, 2.5)
			var ring := LP.cyl(r, 0.36 if not big else 0.5, 0.05, Vector3(0, 0.6 if not big else 0.8, 0), Color("e8e0ff"), Vector3(0.3, 0, 0), 14, -1.0, 2.0)
		"aicore":
			LP.box(r, Vector3(W - 0.08, 1.2, D - 0.06), Vector3(0, 0.6, -0.01), Color("1a1a2a"))
			LP.ball(r, 0.14, Vector3(0, 0.9, D / 2 - 0.05), Color("ff4a5a"), Vector3(1, 1, 0.4), 3.0, 10)   # 红色电子眼
			for k in 4:
				LP.box(r, Vector3(W - 0.2, 0.02, 0.02), Vector3(0, 0.3 + k * 0.12, D / 2 - 0.03), Color("73eff7"), Vector3.ZERO, 2.0)
		"holo":
			LP.cyl(r, 0.5, 0.08, Vector3(0, 0.04, 0), Color("2a2a3a"), Vector3.ZERO, 14)
			var h := LP.cyl(r, 0.45, 1.3, Vector3(0, 0.75, 0), Color("73eff7"), Vector3.ZERO, 14, 0.2, 1.0)
			var hm := StandardMaterial3D.new()
			hm.albedo_color = Color(0.45, 0.94, 0.97, 0.2)
			hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			h.material_override = hm
			LP.ball(r, 0.15, Vector3(0, 0.9, 0), Color("c27bd6"), Vector3.ONE, 3.0, 8)
			LP.box(r, Vector3(0.6, 0.06, 0.4), Vector3(0, 0.25, D / 2 - 0.3), Color("6a4a8a"))   # 坐垫
		"ecowall":
			LP.box(r, Vector3(W - 0.05, 1.4, 0.12), Vector3(0, 0.7, -D / 2 + 0.08), Color("3a2a4a"))
			for k in 6:
				LP.ball(r, 0.12, Vector3(-0.2 + (k % 3) * 0.2, 0.4 + (k / 3) * 0.5, -D / 2 + 0.18), Color("a7f070") if k % 2 == 0 else Color("73eff7"), Vector3.ONE, 1.5, 6)
		"clonepod":
			LP.box(r, Vector3(W - 0.1, 0.5, D - 0.1), Vector3(0, 0.25, 0), Color("d8d8e0"))
			var g := LP.cyl(r, 0.25, 0.6, Vector3(0, 0.8, 0), Color("a0ffb0"), Vector3.ZERO, 10)
			var gm := StandardMaterial3D.new()
			gm.albedo_color = Color(0.6, 1.0, 0.7, 0.35)
			gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.material_override = gm
			LP.ball(r, 0.15, Vector3(0, 0.75, 0), Color("5a9a3a"), Vector3(1, 1.3, 1), 0.5, 6)
		"battery":
			LP.box(r, Vector3(W - 0.08, 0.45, D - 0.06), Vector3(0, 0.23, 0), Color("3a4a5a"))
			for k in 4:
				LP.box(r, Vector3(0.08, 0.06, 0.04), Vector3(-0.21 + k * 0.14, 0.32, D / 2 - 0.02), Color("a7f070"), Vector3.ZERO, 2.0)   # 电量灯
			for x in [-0.15, 0.15]:
				LP.cyl(r, 0.03, 0.06, Vector3(x, 0.48, 0), Color("c8433a") if x < 0 else Color("2a2a2a"), Vector3.ZERO, 6)
		"generator":
			LP.box(r, Vector3(W - 0.1, 0.4, D - 0.15), Vector3(0, 0.25, 0), Color("c8a030"))
			for x in [-W / 2 + 0.08, W / 2 - 0.08]:
				LP.box(r, Vector3(0.04, 0.5, D - 0.1), Vector3(x, 0.25, 0), Color("2a2a2a"))   # 钢管架
			LP.cyl(r, 0.12, 0.25, Vector3(0.1, 0.5, -0.05), Color("4a4440"), Vector3(PI / 2, 0, 0), 8)
			LP.cyl(r, 0.03, 0.3, Vector3(-0.2, 0.6, -0.15), Color("5a5a5a"), Vector3.ZERO, 6)   # 排气管
		"ammofac":   # 冲压机 + 传送带上一排子弹 + 弹药箱
			LP.box(r, Vector3(W - 0.1, 0.4, D - 0.15), Vector3(0, 0.2, 0), Color("4c5a36"))
			LP.box(r, Vector3(W - 0.14, 0.04, 0.22), Vector3(0, 0.42, 0.05), Color("2a2a2a"))
			for k in 6:
				LP.cyl(r, 0.025, 0.14, Vector3(-0.4 + k * 0.15, 0.51, 0.05), Color("d8a840"), Vector3.ZERO, 6)
			for x in [-0.16, 0.16]:
				LP.box(r, Vector3(0.07, 0.7, 0.1), Vector3(-0.3 + x, 0.75, -0.1), Color("6a6e74"))
			LP.box(r, Vector3(0.45, 0.2, 0.3), Vector3(-0.3, 1.1, -0.06), Color("c8a030"))
			LP.cyl(r, 0.06, 0.3, Vector3(-0.3, 0.86, 0.02), Color("aab0b8"), Vector3.ZERO, 8)
			LP.box(r, Vector3(0.28, 0.2, 0.22), Vector3(0.4, 0.5, -0.1), Color("5e6a3a"))
			LP.ball(r, 0.04, Vector3(-0.1, 1.15, 0.1), Color("a7f070"), Vector3.ONE, 3.0, 6)
		"oiltower":   # 细高的分馏塔 + 平台 + 管子 + 小火苗
			LP.cyl(r, 0.2, 1.35, Vector3(-0.04, 0.68, -0.04), Color("c8ccd0"), Vector3.ZERO, 10)
			for k in 3:
				LP.cyl(r, 0.24, 0.05, Vector3(-0.04, 0.35 + k * 0.4, -0.04), Color("c86a2a"), Vector3.ZERO, 10)
			LP.cyl(r, 0.035, 1.1, Vector3(0.2, 0.6, 0.1), Color("8a5a3a"), Vector3.ZERO, 6)
			LP.box(r, Vector3(0.2, 0.05, 0.05), Vector3(0.12, 1.15, 0.05), Color("8a5a3a"))
			LP.cyl(r, 0.11, 0.3, Vector3(0.14, 0.15, 0.17), Color("a8432e"), Vector3.ZERO, 8)
			LP.ball(r, 0.06, Vector3(-0.04, 1.42, -0.04), Color("ffa040"), Vector3(1, 1.7, 1), 4.0, 6)
		"hydrofarm":   # 两层水槽 + 菜 + 紫色补光灯
			for x in [-W / 2 + 0.06, W / 2 - 0.06]:
				LP.box(r, Vector3(0.05, 1.3, D - 0.1), Vector3(x, 0.65, 0), Color("d8dce0"))
			for k in 2:
				var yy := 0.35 + k * 0.5
				LP.box(r, Vector3(W - 0.1, 0.1, D - 0.12), Vector3(0, yy, 0), Color("5aa0c8"))
				for c in 5:
					LP.ball(r, 0.1, Vector3(-0.44 + c * 0.22, yy + 0.12, (c % 2 - 0.5) * 0.16), Color("6ac04a") if (c + k) % 3 else Color("e05a4a"), Vector3(1, 0.9, 1), 0.0, 6)
				LP.box(r, Vector3(W - 0.14, 0.03, 0.08), Vector3(0, yy + 0.4, 0), Color("e08aff"), Vector3.ZERO, 2.0)
		"pharm":   # 白色台面 + 烧瓶 + 药瓶 + 红十字
			LP.box(r, Vector3(W - 0.06, 0.75, D - 0.08), Vector3(0, 0.38, 0), Color("e8ecf0"))
			LP.box(r, Vector3(W - 0.02, 0.04, D - 0.04), Vector3(0, 0.77, 0), Color("7a8a96"))
			LP.box(r, Vector3(0.24, 0.07, 0.02), Vector3(0, 0.45, D / 2 - 0.03), Color("d83a3a"))
			LP.box(r, Vector3(0.07, 0.24, 0.02), Vector3(0, 0.45, D / 2 - 0.03), Color("d83a3a"))
			LP.ball(r, 0.11, Vector3(-0.25, 0.9, 0), Color("73eff7"), Vector3.ONE, 1.0, 8)
			LP.cyl(r, 0.03, 0.16, Vector3(-0.25, 1.05, 0), Color("c8e8f0"), Vector3.ZERO, 6)
			for k in 4:
				LP.cyl(r, 0.035, 0.12, Vector3(0.0 + k * 0.1, 0.85, -0.12), [Color("e8a040"), Color("e05a5a"), Color("6ac04a"), Color("8a6ad8")][k], Vector3.ZERO, 6)
			LP.box(r, Vector3(0.3, 0.2, 0.15), Vector3(0.2, 0.89, 0.08), Color("3a4a5a"))
		"smelter":   # 砖炉 + 炽热炉口 + 烟囱 + 坩埚
			LP.box(r, Vector3(W - 0.1, 0.8, D - 0.12), Vector3(0, 0.4, 0), Color("8a4a36"))
			for k in 3:
				LP.box(r, Vector3(W - 0.08, 0.03, D - 0.1), Vector3(0, 0.2 + k * 0.22, 0), Color("5a3226"))
			LP.box(r, Vector3(0.4, 0.3, 0.04), Vector3(0, 0.32, D / 2 - 0.05), Color("ff8a30"), Vector3.ZERO, 3.0)
			LP.box(r, Vector3(0.5, 0.06, 0.08), Vector3(0, 0.5, D / 2 - 0.05), Color("3a3a3a"))
			LP.cyl(r, 0.14, 0.6, Vector3(-0.18, 1.05, -0.18), Color("4a4a4a"), Vector3.ZERO, 8)
			LP.cyl(r, 0.13, 0.18, Vector3(0.2, 0.9, 0.1), Color("3a3a3a"), Vector3.ZERO, 8, 0.17)
			LP.cyl(r, 0.14, 0.03, Vector3(0.2, 0.98, 0.1), Color("ffc040"), Vector3.ZERO, 8, -1.0, 3.0)
		"hatchpool":
			LP.cyl(r, W / 2 - 0.05, 0.35, Vector3(0, 0.17, 0), Color("6a4a5a"), Vector3.ZERO, 12)
			LP.cyl(r, W / 2 - 0.15, 0.04, Vector3(0, 0.34, 0), Color("9be05a"), Vector3.ZERO, 12, -1.0, 1.2)   # 发光的生物质
			for k in 5:
				var a := k * TAU / 5.0
				LP.ball(r, 0.09, Vector3(cos(a) * 0.22, 0.38, sin(a) * 0.22), Color("e8dcb0"), Vector3(1, 1.3, 1), 0.0, 6)   # 虫卵
			for k in 6:
				var a2 := k * TAU / 6.0 + 0.3
				LP.cyl(r, 0.05, 0.3, Vector3(cos(a2) * (W / 2 - 0.08), 0.42, sin(a2) * (W / 2 - 0.08)), Color("8a5a7a"), Vector3(0, 0, 0.3), 5, 0.0)   # 肉刺
		"fleshbed":
			LP.box(r, Vector3(W - 0.06, 0.34, D - 0.08), Vector3(0, 0.2, 0), Color("8a4a5a"))
			LP.box(r, Vector3(W - 0.14, 0.14, D - 0.16), Vector3(0, 0.42, 0), Color("c87a8a"))
			LP.ball(r, 0.2, Vector3(-W / 2 + 0.3, 0.52, 0), Color("d89aa8"), Vector3(1.2, 0.5, 1.6), 0.0, 8)   # 肉枕头
			for k in 4:
				LP.box(r, Vector3(W * 0.6, 0.02, 0.03), Vector3(0.1, 0.495, -D / 2 + 0.2 + k * (D - 0.4) / 3.0), Color("6a2a3a"), Vector3(0, k * 0.3 - 0.4, 0))   # 血管
		"windowseat":
			# 贴墙的长软垫（正面 +Z 朝车厢里，靠背在 -Z 贴墙）
			LP.box(r, Vector3(W - 0.06, 0.3, D - 0.1), Vector3(0, 0.15, 0), wood)
			LP.box(r, Vector3(W - 0.1, 0.12, D - 0.14), Vector3(0, 0.36, 0), Color("d8a868"))
			LP.box(r, Vector3(W - 0.1, 0.3, 0.12), Vector3(0, 0.55, -D / 2 + 0.1), Color("c89858"))
			for x in [-W / 2 + 0.22, W / 2 - 0.22]:
				LP.box(r, Vector3(0.24, 0.2, 0.1), Vector3(x, 0.5, -D / 2 + 0.2), Color("e88a8a") if x < 0 else Color("8ac0e0"), Vector3(-0.3, 0, 0))   # 靠枕
		"condenser":
			LP.box(r, Vector3(W - 0.1, 0.3, D - 0.1), Vector3(0, 0.15, 0), Color("6a7a8a"))
			LP.cyl(r, 0.2, 0.75, Vector3(0, 0.68, 0), Color("a8b8c8"), Vector3.ZERO, 10)
			LP.cyl(r, 0.17, 0.35, Vector3(0, 0.55, 0), Color("4aa8e8"), Vector3.ZERO, 10, -1.0, 1.2)   # 里面的水
			for k in 4:
				LP.cyl(r, 0.215, 0.03, Vector3(0, 0.45 + k * 0.14, 0), Color("c8c4bc"), Vector3.ZERO, 10)   # 冷凝管
			LP.box(r, Vector3(0.05, 0.05, 0.05), Vector3(0.15, 0.25, D / 2 - 0.04), Color("73eff7"), Vector3.ZERO, 3.0)
		"protein":
			LP.box(r, Vector3(W - 0.08, 0.4, D - 0.1), Vector3(0, 0.2, 0), Color("5a6a5a"))
			for k in 3:
				LP.cyl(r, 0.11, 0.6, Vector3(-W / 2 + 0.2 + k * (W - 0.4) / 2.0, 0.7, -0.05), Color("6ac86a"), Vector3.ZERO, 8, -1.0, 0.9)   # 培养藻类的管子
				LP.cyl(r, 0.12, 0.04, Vector3(-W / 2 + 0.2 + k * (W - 0.4) / 2.0, 1.02, -0.05), Color("3a4a3a"), Vector3.ZERO, 8)
			LP.box(r, Vector3(0.25, 0.08, 0.15), Vector3(0, 0.44, D / 2 - 0.12), Color("e8d8a8"))   # 压好的蛋白块
		"hibattery", "ssbattery":
			var mil: bool = id == "ssbattery"
			LP.box(r, Vector3(W - 0.08, 0.6 if mil else 0.5, D - 0.06), Vector3(0, 0.3 if mil else 0.25, 0), Color("4a5a3a") if mil else Color("2a3a5a"))
			for k in (6 if mil else 4):
				LP.box(r, Vector3(0.06, 0.05, 0.03), Vector3(-W / 2 + 0.12 + k * 0.08, 0.45 if mil else 0.38, D / 2 - 0.02), Color("a7f070") if mil else Color("73eff7"), Vector3.ZERO, 2.5)
			if mil:
				LP.box(r, Vector3(W - 0.2, 0.12, 0.01), Vector3(0, 0.25, D / 2 - 0.02), Color("e8d8a0"))   # 喷漆字
		"chargectl":
			LP.box(r, Vector3(0.22, 0.3, 0.12), Vector3(0, 0.95, -D / 2 + 0.07), Color("3a3a42"))   # 挂在墙上
			LP.box(r, Vector3(0.16, 0.08, 0.01), Vector3(0, 1.02, -D / 2 + 0.135), Color("73eff7"), Vector3.ZERO, 2.5)
			LP.box(r, Vector3(0.04, 0.65, 0.04), Vector3(0.06, 0.4, -D / 2 + 0.05), Color("2a2a2a"))   # 电线
		"diesel":
			LP.box(r, Vector3(W - 0.1, 0.5, D - 0.12), Vector3(0, 0.3, 0), Color("b84a2a"))
			for x in [-W / 2 + 0.08, W / 2 - 0.08]:
				LP.box(r, Vector3(0.05, 0.6, D - 0.08), Vector3(x, 0.3, 0), Color("2a2a2a"))
			LP.box(r, Vector3(0.4, 0.2, 0.3), Vector3(-0.15, 0.62, 0), Color("4a4440"))
			LP.cyl(r, 0.05, 0.55, Vector3(0.3, 0.8, -0.15), Color("5a5a5a"), Vector3.ZERO, 6)   # 排气管
			LP.cyl(r, 0.14, 0.3, Vector3(0.15, 0.6, 0.1), Color("3a3632"), Vector3(PI / 2, 0, 0), 8)
		"petbed":
			LP.cyl(r, 0.27, 0.14, Vector3(0, 0.07, 0), Color("8a5a4a"), Vector3.ZERO, 10)
			LP.cyl(r, 0.21, 0.06, Vector3(0, 0.12, 0), Color("e0b8a0"), Vector3.ZERO, 10)   # 软垫
			LP.box(r, Vector3(0.12, 0.03, 0.1), Vector3(0.08, 0.16, 0.05), Color("c8433a"))   # 小骨头玩具
		"cattree":
			LP.box(r, Vector3(0.55, 0.06, 0.55), Vector3(0, 0.03, 0), Color("a89a88"))
			LP.cyl(r, 0.07, 1.0, Vector3(-0.1, 0.5, -0.1), Color("c8b08a"), Vector3.ZERO, 6)   # 麻绳柱
			LP.cyl(r, 0.06, 0.6, Vector3(0.15, 0.3, 0.12), Color("c8b08a"), Vector3.ZERO, 6)
			LP.box(r, Vector3(0.4, 0.05, 0.35), Vector3(0.12, 0.6, 0.1), Color("a89a88"))
			LP.box(r, Vector3(0.45, 0.05, 0.45), Vector3(-0.05, 1.0, -0.05), Color("a89a88"))
			LP.ball(r, 0.05, Vector3(0.25, 0.5, 0.25), Color("e8c030"), Vector3.ONE, 0.0, 5)   # 吊着的毛球
		"petbowl":
			LP.cyl(r, 0.12, 0.07, Vector3(0, 0.035, 0), Color("3a8aa8"), Vector3.ZERO, 10, 0.1)
			LP.cyl(r, 0.08, 0.02, Vector3(0, 0.07, 0), Color("a87a4a"), Vector3.ZERO, 8)   # 狗粮
		"pettoy":
			LP.cyl(r, 0.13, 0.16, Vector3(0, 0.08, 0), Color("b8945a"), Vector3.ZERO, 8, 0.15)
			LP.ball(r, 0.05, Vector3(0.03, 0.19, 0.02), Color("c8e040"), Vector3.ONE, 0.0, 6)   # 网球
			LP.cyl(r, 0.01, 0.35, Vector3(-0.05, 0.3, 0), Color("6a4a3a"), Vector3(0, 0, 0.4), 4)   # 逗猫棒
			LP.ball(r, 0.04, Vector3(-0.12, 0.45, 0), Color("e05ab0"), Vector3.ONE, 0.0, 5)
	return r
