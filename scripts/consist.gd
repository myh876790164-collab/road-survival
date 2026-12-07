# 火车头路线的「列车编组」（设计见 tasks/车辆路线深化.md）：
# 车上记着 consist = [{uid, type}]（从车头往后排）；uid 是车厢自己的编号（1~6，家具区域名 car_<uid>、炮车挂点名 gun<uid>a / gun<uid>b 都用它，排顺序不会乱）。
extends RefCounted

const MAX := 6
# lv = 车辆几级能造这种车厢；furn = 里面能摆家具
const TYPES := {
	"pass": {"name": "客车", "lv": 3, "furn": true, "col": "2f5a3a", "d": "住人：里面能摆家具"},
	"cargo": {"name": "货车", "lv": 3, "furn": false, "col": "7a4a2a", "d": "油箱上限 +60、搜到的东西 +10%"},
	"armor": {"name": "装甲车", "lv": 3, "furn": false, "col": "5a6068", "d": "整列车：耐久 +10%、减伤 +4%"},
	"gun": {"name": "炮车", "lv": 5, "furn": false, "col": "3a4030", "d": "车顶 2 个重型挂点：装列车重炮，也能装普通车顶武器"},
	"shop": {"name": "车间", "lv": 7, "furn": true, "col": "8a6a3a", "d": "里面摆生产设备（弹药厂、炼油塔……）自动生产，也能摆家具"},
}
const ORDER := ["pass", "cargo", "armor", "gun", "shop"]
const CHANGE_COST := 15

# 能挂几节：Lv3 1 节，之后每升一级多 1 节，最多 6 节
static func cap(vlv: int) -> int:
	return clampi(vlv - 2, 0, MAX)

# 造第 n+1 节要多少零件
static func build_cost(n: int) -> int:
	return 40 + 25 * n

# 车太长会变慢：超过 2 节，每多一节速度 -3%
static func slow(n: int) -> float:
	return 0.03 * maxi(0, n - 2)

# 车间里的生产设备（家具，furniture.gd 里 shop = true，只能摆在车间车厢）：
# every = 几秒一轮；use = 一轮用掉什么；out = 一轮产出什么；keep = 原料留着这么多不用；cap = 产出存到这么多就先停
const MACHINES := {
	"ammofac": {"every": 30.0, "use": {"scrap": 3.0, "power": 1.0}, "out": {"ammo": 14.0}, "keep": {"scrap": 30.0}, "cap": 400.0},
	"oiltower": {"every": 40.0, "use": {"scrap": 2.0, "food": 0.5}, "out": {"fuel": 8.0}, "keep": {"scrap": 30.0, "food": 6.0}, "cap": 0.0},   # 燃油存到油箱满
	"hydrofarm": {"every": 40.0, "use": {"water": 1.0, "power": 2.0}, "out": {"food": 2.0}, "keep": {"water": 6.0}, "cap": 60.0},
	"pharm": {"every": 80.0, "use": {"food": 2.0, "power": 4.0}, "out": {"med": 1.0}, "keep": {"food": 8.0}, "cap": 20.0},
}
const SMELT_CHANCE := 0.35   # 精炼炉：炼出高一级改装件的几率
