# 五辆车（照网页版 RD_VEHICLES）：数据（外观在 veh_art.gd）
# 每辆车：车身大小、车厢（货厢）尺寸和地板格子、挂载点位置、数值特点、开局的家具
extends RefCounted

const Art = preload("res://scripts/veh_art.gd")

const ORDER := ["courier", "garbage", "ebike", "pickup", "icecream"]

# hp 车耐久、cruise / vmax 自动驾驶速度 / 最高速度（米/秒）、fuel 每公里耗油、tank 油箱
# armor 减伤、scrap 搜到零件加成、search 搜索时间倍数、electric 用电跑（每公里耗电）、battery 多存电、solar 自带太阳能
# comfort 舒适度加成、fridge 自带冷柜、ram 撞击加成
# 车厢：L 长、H 高、W 宽、cx 车厢中心在车上的位置、fy 车厢地板高度、cols × rows 地板格子
# front / rear 车头车尾、hw 半宽、hl 车灯高度
const VEH := {
	"courier": {"name": "快递车", "desc": "各项均衡的厢式货车，车厢能改成一个小家。新手推荐。", "perk": "均衡：没有明显短板",
		"hp": 100.0, "cruise": 18.0, "vmax": 26.0, "fuel": 1.0, "tank": 100.0,
		"L": 3.9, "H": 1.95, "W": 2.08, "cx": -0.6, "fy": 0.82, "cols": 12, "rows": 6,
		"front": 2.55, "rear": -2.62, "hw": 1.04, "hl": 1.08,
		"start": [["bed", 0, 0, 0], ["kitchen", 7, 0, 0], ["fridge", 10, 4, 2], ["chair", 5, 4, 2], ["shelf", 0, 5, 2], ["rug", 4, 2, 0]]},
	"garbage": {"name": "垃圾车", "desc": "又慢又费油，但皮糙肉厚、车厢最大。后斗的压缩机能把垃圾变成宝贝。", "perk": "压缩机：搜到的零件 +40%；减伤 8%；车厢最大",
		"hp": 160.0, "cruise": 15.0, "vmax": 21.0, "fuel": 1.6, "tank": 140.0, "armor": 0.08, "scrap": 0.4,
		"L": 4.6, "H": 2.15, "W": 2.24, "cx": -0.95, "fy": 0.92, "cols": 15, "rows": 7,
		"front": 2.8, "rear": -3.3, "hw": 1.12, "hl": 1.15,
		"start": [["bed", 0, 0, 0], ["kitchen", 7, 0, 0], ["fridge", 13, 5, 2], ["chair", 5, 5, 2], ["shelf", 0, 6, 2], ["rug", 4, 2, 0], ["bench", 10, 0, 0]]},
	"ebike": {"name": "电单车", "desc": "最快、不烧油，靠电池跑。后面只拖着一个小货舱，住得很挤。高难度。", "perk": "轻快：最快、用电不用油、自带太阳能、搜索快 30%；车很脆",
		"hp": 60.0, "cruise": 22.0, "vmax": 30.0, "fuel": 0.0, "tank": 30.0, "electric": 1.5, "battery": 60.0, "solar": 0.03, "search": 0.7,
		"L": 1.9, "H": 1.3, "W": 1.45, "cx": -1.0, "fy": 0.55, "cols": 6, "rows": 4,
		"front": 1.85, "rear": -2.0, "hw": 0.75, "hl": 1.1,
		"start": [["bag", 0, 0, 0], ["burner", 0, 2, 2], ["plant", 5, 3, 0]]},
	# 电动三轮车：电单车用了「空间折叠货舱模块」后进化成的（开局不能选）
	"trike": {"name": "电动三轮车", "desc": "电单车用空间折叠技术撑出了一个银白色的科技货舱，后面多了两个轮子。", "perk": "轻快：用电不用油、自带太阳能、搜索快 30%；货舱比电单车大很多",
		"hp": 80.0, "cruise": 21.0, "vmax": 29.0, "fuel": 0.0, "tank": 30.0, "electric": 1.6, "battery": 80.0, "solar": 0.04, "search": 0.7,
		"L": 2.6, "H": 1.55, "W": 1.7, "cx": -1.3, "fy": 0.55, "cols": 8, "rows": 5,
		"front": 1.85, "rear": -2.65, "hw": 0.88, "hl": 1.1,
		"start": [["bag", 0, 0, 0]]},
	"pickup": {"name": "皮卡", "desc": "车头有钢管防撞架，后斗加了个帆布车篷当家。车内很挤，但撞怪很猛。", "perk": "防撞架：撞怪伤害 +30%；跑得比快递车快",
		"hp": 120.0, "cruise": 19.0, "vmax": 27.0, "fuel": 1.3, "tank": 120.0, "ram": 0.3,
		"L": 2.7, "H": 1.35, "W": 2.0, "cx": -1.25, "fy": 0.85, "cols": 8, "rows": 6,
		"front": 2.75, "rear": -2.65, "hw": 1.02, "hl": 1.05,
		"start": [["bag", 0, 0, 0], ["burner", 6, 0, 0], ["chair", 6, 4, 2], ["rug", 1, 3, 0]]},
	"icecream": {"name": "冰淇淋车", "desc": "自带冷柜和音乐喇叭的粉色冰淇淋车。末日里也要有一点甜。", "perk": "自带冷柜（不用电、不占地方）；车里舒适 +2；商人更爱来、打 85 折；车比较脆",
		"hp": 90.0, "cruise": 17.0, "vmax": 24.0, "fuel": 1.1, "tank": 100.0, "fridge": true, "comfort": 2, "trade": 0.15,
		"L": 3.9, "H": 2.0, "W": 2.08, "cx": -0.6, "fy": 0.82, "cols": 12, "rows": 6,
		"front": 2.55, "rear": -2.62, "hw": 1.04, "hl": 1.08,
		"start": [["bed", 0, 0, 0], ["kitchen", 7, 0, 0], ["chair", 5, 4, 2], ["shelf", 0, 5, 2], ["rug", 4, 2, 0], ["plant", 11, 0, 0], ["table", 10, 4, 2]]},
}

# 挂载点在这辆车上的位置（按车厢尺寸算；电单车没有驾驶室顶）
static func slots(id: String) -> Dictionary:
	var v: Dictionary = VEH[id]
	var top: float = v.fy + v.H + 0.09
	var s := {
		"roof_f": Vector3(v.cx + v.L * 0.33, top, 0),
		"roof_m": Vector3(v.cx, top, 0),
		"roof_b": Vector3(v.cx - v.L * 0.33, top, 0),
		"front": Vector3(v.front + 0.07, 0.75 if id in ["ebike", "trike"] else 0.85, 0),
		"side_l": Vector3(v.cx, v.fy + 0.63, -(v.W / 2.0 + 0.06)),
		"side_r": Vector3(v.cx, v.fy + 0.63, v.W / 2.0 + 0.06),
		"rear": Vector3(v.rear - 0.02, 0.9 if id in ["ebike", "trike"] else 1.2, 0),
	}
	match id:
		"courier", "icecream":
			s.cab_roof = Vector3(1.88, 2.33, 0)
		"garbage":
			s.cab_roof = Vector3(2.15, 2.47, 0)
		"pickup":
			s.cab_roof = Vector3(0.85, 2.22, 0)
		"ebike":
			s.erase("roof_m")   # 小货舱顶上只放得下两件
	return s

# ======================= 外观 =======================
# 造好车身，填好 car 的 low / body / wheels / cargo（车厢墙和顶用 car._fade_part 登记，可以变透明）
static func build(car: Node3D, id: String) -> void:
	var v: Dictionary = VEH[id]
	car.low = Node3D.new()
	car.add_child(car.low)
	car.body = Node3D.new()
	car.low.add_child(car.body)
	match id:
		"garbage":
			Art.garbage(car, v)
		"ebike":
			Art.ebike(car, v)
		"trike":
			Art.trike(car, v)
		"pickup":
			Art.pickup(car, v)
		_:
			Art.boxtruck(car, v, id == "icecream")

# ======================= 挂车（照网页版 6 种挂车） =======================
# 挂在车尾后面；有车厢的挂车里也能摆家具（cols × rows 格；小推车没有车厢）
# weight 拖着会变慢多少（皮卡拖挂不减速）、loot 搜索收获加成、comfort 舒适、hp 车耐久加成、gun 车顶多一个武器挂点
# cost 在工作台制作要多少（研究「拖挂工程」等以后）
const TRAILERS := {
	"cart": {"name": "小推车", "L": 1.7, "H": 0.55, "W": 1.4, "fy": 0.45, "cols": 0, "rows": 0, "weight": 0.03, "loot": 0.15,
		"cost": {"scrap": 30}, "d": "能多装东西：搜索收获 +15%"},
	"teardrop": {"name": "水滴露营车", "L": 2.4, "H": 1.45, "W": 1.6, "fy": 0.55, "cols": 7, "rows": 4, "weight": 0.06, "comfort": 1,
		"cost": {"scrap": 80}, "d": "小小的露营车，里面能摆家具；舒适 +1"},
	"container": {"name": "集装箱挂车", "L": 3.6, "H": 2.1, "W": 2.1, "fy": 0.7, "cols": 11, "rows": 6, "weight": 0.12,
		"cost": {"scrap": 120}, "d": "空间大，能摆很多家具"},
	"rv2": {"name": "双层房车", "L": 4.2, "H": 2.5, "W": 2.2, "fy": 0.65, "cols": 13, "rows": 6, "weight": 0.15, "comfort": 2,
		"cost": {"scrap": 200}, "d": "像个真正的家：空间最大，舒适 +2"},
	"apc": {"name": "装甲运兵挂车", "L": 3.2, "H": 1.7, "W": 2.1, "fy": 0.7, "cols": 10, "rows": 6, "weight": 0.14, "hp": 60.0, "gun": true,
		"cost": {"scrap": 250, "ammo": 40}, "d": "车耐久 +60，车顶多一个武器挂点"},
	"xpod": {"name": "外星悬浮舱", "L": 3.4, "H": 1.8, "W": 2.0, "fy": 0.95, "cols": 10, "rows": 6, "weight": 0.0, "comfort": 2, "hover": true,
		"cost": {"scrap": 80, "alien": 15}, "d": "飘在半空，拖着不减速；舒适 +2"},
}
const TRAILER_ORDER := ["cart", "teardrop", "container", "rv2", "apc", "xpod"]
const HITCH := 0.45   # 挂车离车尾多远

# 挂车中心在车上的位置
static func trailer_x(car_id: String, tid: String) -> float:
	return VEH[car_id].rear - HITCH - TRAILERS[tid].L / 2.0

# 造挂车：返回 {"node": 挂车整体, "cargo": 有车厢的话是车厢节点}
static func build_trailer(car: Node3D, tid: String) -> Dictionary:
	var t: Dictionary = TRAILERS[tid]
	var n := Node3D.new()
	n.position = Vector3(trailer_x(car.veh_id, tid), 0, 0)
	car.body.add_child(n)
	var w0: int = car.wheels.size()
	if not t.get("hover", false):   # 悬浮舱没有轮子
		for x in ([0.0] if t.L < 3.0 else [-0.4, 0.4]):
			for z in [-1, 1]:
				Art.wheel(car, n.position.x + x, z * (t.W / 2 - 0.1), 0.38, 0.3)
	var cargo := Node3D.new()
	cargo.position = Vector3(0, t.fy, 0)
	n.add_child(cargo)
	Art.trailer(car, n, cargo, tid, t, HITCH)
	return {"node": n, "cargo": cargo, "wheels": car.wheels.slice(w0)}
