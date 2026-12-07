# 外星生物路线「异巢」的虫巢（设计见 tasks/车辆路线深化.md）：
# 用「生物质」（打怪掉、孵化池产）在孵化池里孵虫子，虫子常驻跟车；每个品种能进化 5 级。
# 车上记着 brood（品种 -> {n 数量, lv 进化等级}）和 hatch_q（孵化队列）；逻辑在 car.gd 的 _brood_tick。
extends RefCounted

# ready = 已经做好了（没做好的在界面上标「下一步开放」）
const KINDS := {
	"worker": {"name": "工虫", "lv": 3, "cost": 8, "time": 25.0, "hp": 25.0, "dmg": 0.0, "col": "c8a86a", "ready": true,
		"desc": "代替主角下车搜建筑，车不用停；有工虫就算没装机械臂也能挂机"},
	"warrior": {"name": "战虫", "lv": 5, "cost": 12, "time": 30.0, "hp": 40.0, "dmg": 10.0, "col": "6a4a8a", "ready": true,
		"desc": "常驻护卫：跟着车跑，看到怪就扑上去咬；被打死了要重新孵"},
	"acid": {"name": "酸液虫", "lv": 6, "cost": 16, "time": 35.0, "hp": 30.0, "dmg": 8.0, "col": "4a8a3a", "ready": true,
		"desc": "趴在车顶上远程吐酸，腐蚀一小片"},
	"flyer": {"name": "飞虫", "lv": 7, "cost": 20, "time": 40.0, "hp": 20.0, "dmg": 0.0, "col": "5a7aa8", "ready": true,
		"desc": "派出去远征探索几分钟，带回零件、改装件、衣服，偶尔发现隐藏补给；可能回不来"},
	"tank": {"name": "巨甲虫", "lv": 9, "cost": 30, "time": 60.0, "hp": 150.0, "dmg": 14.0, "col": "5a3a2a", "ready": true,
		"desc": "肉盾：又大又硬，冲在车前面顶住大怪"},
}
const ORDER := ["worker", "warrior", "acid", "flyer", "tank"]
const MAX_EVO := 5
const EVO_COST := [0, 30, 60, 100, 160]   # 从进化 n 级升到 n+1 级要多少生物质

# 虫子总数上限（含正在孵的、出去远征的）：Lv3 3 只，之后每 2 级 +1；Lv10 有虫后再 +2 = 9 只
static func cap(vlv: int) -> int:
	return 0 if vlv < 3 else 2 + vlv / 2 + (2 if vlv >= 10 else 0)

# 飞虫远征：去多久、回不来的几率
const EXPED_TIME := 120.0
static func exped_risk(evo: int) -> float:
	return maxf(0.04, 0.2 - 0.04 * (evo - 1))

static func max_hp(kind: String, evo: int) -> float:
	return float(KINDS[kind].hp) * (1.0 + 0.3 * (evo - 1))

static func dmg(kind: String, evo: int) -> float:
	return float(KINDS[kind].dmg) * (1.0 + 0.25 * (evo - 1))

static func speed(evo: int) -> float:
	return 16.0 * (1.0 + 0.06 * (evo - 1))

static func evo_cost(evo: int) -> int:
	return EVO_COST[clampi(evo, 1, MAX_EVO - 1)]

# 打死一只怪得多少生物质
static func kill_bio(hp: float) -> float:
	return maxf(0.2, hp / 60.0)
