# 副本（照网页版 roaddungeon.js / roaddunthemes.js）：
# 每开 4.5~6 公里拉响传送警报 → 倒计时 12 秒后和聊天室里 3~5 个人一起被传进限时副本 →
# 一边往前开一边打怪抢分（S 刹车 / 前进 / W 冲刺）→ 按名次发奖 → 传回公路原处。
# 副本里不耗油、公路时间不走；车被打瘫 = 淘汰。副本里不存档（存档 = 进副本前的样子）。
# 主题：试炼场（第一次）、矿洞、鬼城、军阀基地（三阶段 boss）、外星人基地
extends Node3D

const LP = preload("res://scripts/lp.gd")
const Scenery = preload("res://scripts/scenery.gd")
const ShowCar = preload("res://scripts/show_car.gd")
const D = preload("res://scripts/data.gd")
const Monster = preload("res://scripts/monster.gd")
const Vehicles = preload("res://scripts/vehicles.gd")
const FS = preload("res://scripts/furniture.gd")
const Regions = preload("res://scripts/regions.gd")
const Rival = preload("res://scripts/rival.gd")
const Clothes = preload("res://scripts/clothes.gd")
const CHUNK := 40.0

# hour = 进副本时几点（不写 = 不变）；pool = 刷哪些怪（空 = 跟公路上一样）；wave = 每波间隔（秒）
# hp / dmg = 怪物血量、伤害倍数；npc_goal = 其他参赛者完成目标的速度（每秒几分）
# regions = 在哪些地区会遇到（0 荒漠 1 废墟 2 森林 3 辐射 4 冰原 5 外星）
const THEMES := {
	"trial": {"name": "试炼场", "dur": 150.0, "col": "e04a3a", "test": true, "npc_goal": 0.0,
		"desc": ["系统的入门试炼：一条封锁起来的竞技公路", "一边往前开一边打怪，比谁的分高", "车被打瘫就淘汰"],
		"goals": "杀敌、跑得远、活到最后", "pool": [], "wave": [5.0, 8.0], "hp": 0.8, "dmg": 0.6,
		"res": {"gold": {"scrap": 40, "ammo": 40, "food": 6, "water": 6}, "silver": {"scrap": 25, "ammo": 20}, "bronze": {"scrap": 14, "ammo": 10}, "fail": {"scrap": 4}},
		"reward": "武器、装甲"},
	"mine": {"name": "矿洞", "dur": 180.0, "col": "e8a040", "hour": 19.3, "regions": [0, 1, 4], "npc_goal": 1.9,
		"desc": ["一条废弃的地下矿道，铁轨一路通向深处", "路边有矿点：按「刹车」停在它旁边就会自动开采", "矿车要换到它那条车道顶着推；地上闪红 = 要塌方，刹车或冲刺躲开"],
		"goals": "挖矿（每处 +50）、推矿车（每辆 +100）、杀敌、活到最后",
		"pool": ["cavebug", "digworm", "roach", "spider", "cavebug"], "wave": [5.0, 8.0], "hp": 0.85, "dmg": 0.55,
		"res": {"gold": {"scrap": 60, "ammo": 20, "power": 20}, "silver": {"scrap": 35, "ammo": 10}, "bronze": {"scrap": 20}, "fail": {"scrap": 5}},
		"reward": "引擎、轮胎、底盘"},
	"ghost": {"name": "鬼城", "dur": 180.0, "col": "90ffc0", "hour": 0.0, "regions": [1, 2, 3], "npc_goal": 1.0,
		"desc": ["一座永远是午夜的废城，雾里飘着幽灵", "幽灵只有被车灯照到时才吃满伤害", "撞上路上飘着的魂灯收集它；冲出城门，撑到天亮"],
		"goals": "冲出城门（+300）、收集魂灯（每盏 +30）、撑到天亮",
		"pool": ["ghost", "banshee", "ghoul", "ghost", "wraith"], "wave": [5.5, 8.5], "hp": 0.8, "dmg": 0.42,
		"res": {"gold": {"food": 14, "water": 14, "med": 5, "scrap": 20}, "silver": {"food": 9, "water": 9, "med": 2}, "bronze": {"food": 6, "water": 6}, "fail": {"food": 2}},
		"reward": "家具"},
	"fort": {"name": "军阀基地", "dur": 210.0, "col": "ef7d57", "hour": 18.4, "regions": [2, 3, 4], "npc_goal": 2.0,
		"desc": ["铁颅军阀的废铁堡垒，墙头架着探照灯", "先撞开大门（顶上去按「冲刺」猛撞），再顶住打手和枪手", "最后军阀亲自上场：三个阶段，地上出现红圈要躲开"],
		"goals": "撞开大门（+120）、打倒军阀（+400）、杀敌、活到最后",
		"pool": ["raider", "gunner", "raider", "dog"], "wave": [6.5, 9.5], "hp": 0.75, "dmg": 0.45,
		"res": {"gold": {"ammo": 70, "scrap": 35, "med": 4}, "silver": {"ammo": 40, "scrap": 18}, "bronze": {"ammo": 22}, "fail": {}},
		"reward": "武器"},
	"abase": {"name": "外星人基地", "dur": 210.0, "col": "73eff7", "hour": 21.5, "regions": [4, 5], "npc_goal": 2.3,
		"desc": ["外星人在这里造了一门「灭星炮」，正在充能", "路上有 4 个能量核心挡路——全部打爆才能阻止它", "核心每隔几秒开一次护盾（几乎打不动），抓住护盾关掉的时候"],
		"goals": "摧毁能量核心（每个 +150）、全部摧毁阻止发射（+300）、杀敌、活到最后",
		"pool": ["crawler", "adrone", "adrone", "crawler", "sentinel", "adrone"], "wave": [6.0, 9.0], "hp": 0.6, "dmg": 0.3,
		"res": {"gold": {"alien": 12, "power": 40, "scrap": 30}, "silver": {"alien": 6, "power": 20}, "bronze": {"alien": 3, "power": 10}, "fail": {"alien": 1}},
		"reward": "外星改装件"},
}
# 对战（arena.gd）：借用试炼场的赛道，一对一打另一辆车
const DUEL := {"name": "车手对战", "dur": 120.0, "col": "ffb050", "hour": 10.0,
	"desc": ["系统按对方留下的数据，复制出了他的车", "武器自动开火；A / D 换车道，躲开地上的红圈", "按「冲刺」从后面顶它能撞伤对方，装了撞角更疼"],
	"goals": "把对方的车打瘫；时间到了看谁剩的耐久多", "wave": [9.0, 9.0], "pool": [], "npc_goal": 0.0}
const ORDER := ["trial", "mine", "ghost", "fort", "abase"]

const LINES := {
	"start": ["冲冲冲！", "别抢我的怪啊", "这次第一是我的", "又来？我车还没修好……", "保佑别遇到大家伙", "都小心点", "开干！", "谁跟我组队？", "我先走一步了", "紧张死了"],
	"win": ["恭喜恭喜", "大佬带带我", "下次我一定赢", "运气好而已吧", "羡慕了", "这分数有点东西", "服了"],
	"out": ["我车废了……", "先走一步，你们加油", "救命！", "这怪太猛了", "淘汰了，气死"],
	"steal": ["这个人头我收下了", "谢谢你帮我打残血 😏", "手慢了吧", "不好意思，顺手的事", "抢怪？这叫配合"],
	"rescue": ["撑住！我拉你一把", "别死啊，我来了", "你欠我一次", "一起活着出去"],
	"thanks": ["谢了兄弟！", "救命之恩！", "欠你一次", "回头请你吃罐头"],
	"pass": ["超过你了哦", "让一让～", "第一我来了", "追上来了！"],
	"mine": ["挖到一块好矿！", "矿车送到了", "差点被落石砸到"],
	"ghost": ["又收了一盏灯", "这幽灵怎么打不动", "城门在哪？"],
	"fort": ["军阀那门炮好凶", "打手太多了", "大门快开了"],
	"abase": ["打爆一个核心！", "护盾又开了……", "那门炮在充能，快点！"],
	"trial": ["这波怪不少", "稳住"],
}
const NPC_COLS := ["8ab4d8", "e8a060", "a8d070", "d890c0", "e8d070", "90d0c8"]

var main: Node
# ---- 存档里的 ----
var next_km := -1.0     # 下一次传送警报在多少公里
var count := 0          # 打过几场
# ---- 警报 ----
var alarm := -1.0       # 倒计时（秒），< 0 = 没有警报
var alarm_wait := false # 主角在车外：等他回来
# ---- 这一场 ----
var active := false
var theme := ""
var T: Dictionary = {}
var phase := ""         # warp_in / intro / run / result / warp_out
var pt := 0.0           # 这个阶段过了多久
var t := 0.0            # 比赛过了多久
var dur := 0.0
var x0 := 0.0           # 副本起点（世界坐标 x）
var stash := {}         # 进副本前的公路状态
var npcs: Array = []
var kill := 0.0
var kill_n := 0
var goal := 0.0
var out := false
var out_t := 0.0
var rescued := false
var done := false
var done_t := 0.0
var drive := "go"
var note := ""
var creep := false
var wave_t := 3.0
var ram_t := 0.0
var block: Node = null
var objs: Array = []
var marks: Array = []
var lead := ""
var lead_t := 0.0
var my_rank := -1
var pass_t := 0.0
var say_t := 0.0
var chat_t := 0.0
var last30 := false
var result := {}
var duel := {}          # 对战对手的数据（空 = 普通副本）
var duel_src := ""      # 对手哪来的：net / code / bot / me
var duel_k := 1.0       # 对战伤害倍数（双方一样；拖太久会越来越大）
var duel_k0 := 1.0
var duel_win := false
var duel_note := ""
var note_t := 0.0
var flash := 0.0        # 屏幕闪白（灭星炮发射）
var fast := false       # 测试：比赛只有 40 秒、结算后自动回公路
# 主题自己的
var ore := 0
var carts := 0
var cave_t := 14.0
var lan := 0
var dawn_said := false
var boss: Node = null
var boss_done := false
var boss_t := 105.0
var boss_ph := 1
var sum_t := 8.0
var rk_t := 3.0
var cores: Array = []
var saved := false
var fired := false
var robbed := false
var cannon: Node3D = null
var beam: MeshInstance3D = null
var motes: CPUParticles3D = null
# 场景
var scen: Node3D = null
var chunks := {}
var npc_nodes: Array = []
var spinners: Array = []

# ================= 警报 =================
func ensure_next() -> void:
	if next_km < 0.0:
		var km: float = main.car.dist / 1000.0
		next_km = maxf(km, 0.5) + (randf_range(2.0, 3.0) if count == 0 else randf_range(4.5, 6.0))

func tick_alarm(dt: float) -> void:
	ensure_next()
	var car: Node3D = main.car
	if alarm < 0.0:
		if car.dist / 1000.0 >= next_km and not car.broken:
			alarm = 12.0
			main.say("空间波动！检测到副本传送信号，倒计时结束后强制传送")
			main.chat.sys("【空间波动】检测到副本传送信号，坐标锁定中……", 0.0)
			main.chat.event("hello", {"who": main.chat.me}, 2, 0.3)
		return
	alarm_wait = car.hero.outside or not main.pending_search.is_empty()
	if alarm_wait:
		return
	alarm -= dt
	if alarm <= 0.0:
		enter()

func pick_theme() -> String:
	if count == 0:
		return "trial"
	var ri := Regions.index_at(main.car.position.x / 1000.0)
	var a: Array = []
	for k in ORDER:
		if THEMES[k].has("regions") and ri in THEMES[k].regions:
			a.append(k)
	if a.is_empty():
		a = ["mine", "ghost", "fort", "abase"]
	return a.pick_random()

# ================= 对战 =================
func dueling() -> bool:
	return active and not duel.is_empty()

# 开打；不能打就返回原因
func start_duel(foe: Dictionary, src: String) -> String:
	var car: Node3D = main.car
	if active or alarm >= 0.0:
		return "副本传送中，等打完再对战"
	if car.hero.outside or not main.pending_search.is_empty() or not main.arm_b.is_empty():
		return "正在搜索建筑，等搜完回到车上再对战"
	duel = foe
	duel_src = src
	enter("trial")
	return ""

func _duel_enter() -> void:
	var car: Node3D = main.car
	car.hp = car.max_hp
	car.shield = car.shield_max
	duel_k0 = main.arena.pace(main.arena.est(main.arena.snap()), main.arena.est(duel))
	duel_k = duel_k0
	note_t = 0.0
	var g: Node3D = main.Car.new()
	g.main = main
	g.ghost = true
	g.veh_id = duel.veh
	g.foe = car
	g.position = Vector3(car.position.x + 2.0, 0, -3.5 if car.target_lane > 0.0 else 3.5)
	scen.add_child(g)
	g.load_snap(duel)
	_label3d(g, duel.name, g.V.fy + g.V.H + 2.2, Color("ffb050"))
	var r := Rival.new()
	r.kind = "rival"
	r.main = main
	r.dun = self
	r.g = g
	r.lane = g.position.z
	r.position = g.position
	main.monsters.add_child(r)
	r.begin()
	boss = r
	g.reset_physics_interpolation()

func _run_duel(dt: float) -> void:
	var car: Node3D = main.car
	note_t -= dt
	note = duel_note if note_t > 0.0 else ""
	duel_k = duel_k0 * (1.0 + maxf(0.0, t - 60.0) / 20.0)
	if t > 60.0 and not last30 and not done:
		last30 = true
		main.say("加时：双方伤害越来越高！")
	if main.test_dodge:
		if boss.get("ram_run") and absf(boss.lane - car.target_lane) < 1.0:
			car.target_lane = 0.0 if absf(car.target_lane) > 1.0 else 3.5
		for mk in marks:
			if not mk.hit and absf(mk.z - car.target_lane) < 2.9:
				for z in [-3.5, 0.0, 3.5]:
					if marks.all(func(q): return q.hit or absf(q.z - z) >= 2.9):
						car.target_lane = z
	_marks(dt)
	car.dun_drive = "stop" if done else drive
	if not done and (car.broken or boss.dead or t >= dur):
		done = true
		done_t = t
		duel_win = boss.dead or (not car.broken and car.hp / car.max_hp >= boss.g.hp / boss.g.max_hp)
		out = car.broken
		if car.broken:
			LP.burst(main.fx, car.global_position + Vector3(0, 1.2, 0), Color("ff8a30"), 40, 7.0, 0.22)
			main.snd.play("boom", car.global_position)
	if done and t - done_t > 2.2:
		result = {"win": duel_win, "hp": [car.hp / car.max_hp, boss.g.hp / boss.g.max_hp], "time": int(done_t), "rewards": main.arena.settle(duel, duel_src, duel_win)}
		phase = "result"
		pt = 0.0
		main.snd.play("win" if duel_win else "bad")

# ================= 进 / 出 =================
func enter(id := "") -> void:
	if active:
		return
	var car: Node3D = main.car
	theme = id if THEMES.has(id) else pick_theme()
	T = THEMES[theme] if duel.is_empty() else DUEL
	alarm = -1.0
	stash = {"hp": car.hp, "shield": car.shield, "broken": car.broken, "x": car.position.x, "z": car.position.z, "dist": car.dist, "time": main.time_of_day,
		"wk": main.weather.kind, "wa": main.weather.amount, "wd": main.weather.dur, "ww": main.weather.wait, "auto": car.auto}
	# 天气收起来；路收起来；怪清掉
	main.weather.kind = ""
	main.weather.amount = 0.0
	main.weather.wait = 99999.0
	main.road.visible = false
	main.road.process_mode = Node.PROCESS_MODE_DISABLED
	_clear_world()
	# 公平起见：传送时把车修到 60% 以上
	if car.broken or car.hp < car.max_hp * 0.6:
		car.hp = car.max_hp * 0.6
		car.broken = false
	car.locked = false
	car.auto = true
	car.target_lane = clampf(round(car.position.z / 3.5) * 3.5, -3.5, 3.5)
	car.dun_drive = "stop"
	x0 = car.position.x
	if T.has("hour"):
		main.time_of_day = float(T.hour) / 24.0
	# 参赛者：从聊天室抽 3~5 个活着的人（有时有一个重要角色）
	npcs.clear()
	var used := {}
	var n := randi_range(3, 5) if duel.is_empty() else 0
	for k in 60:
		if npcs.size() >= n:
			break
		var p: Dictionary = main.chat.vip() if (npcs.is_empty() and randf() < 0.35) else main.chat.pick_speaker()
		if p.is_empty() or used.has(p.id):
			continue
		used[p.id] = true
		var vip: bool = p.get("vip", false)
		npcs.append({"id": p.id, "name": p.name, "p": p, "col": String(p.get("color", "#c8d6e5")).trim_prefix("#") if vip else NPC_COLS[npcs.size() % 6],
			"skill": (1.1 if vip else 0.6) + randf() * 0.4, "veh": Vehicles.ORDER.pick_random(),
			"kill": 0.0, "kill_n": 0, "dist": 0.0, "goal": 0.0, "out": false, "acc": 0.0, "lag": randf_range(-0.3, 0.3), "saved": false})
	# 这一场的状态
	active = true
	phase = "warp_in"
	pt = 0.0
	t = 0.0
	dur = 40.0 if fast else float(T.dur)
	kill = 0.0
	kill_n = 0
	goal = 0.0
	out = false
	rescued = false
	done = false
	drive = "go"
	note = ""
	wave_t = 3.0
	objs.clear()
	marks.clear()
	lead = ""
	lead_t = 0.0
	my_rank = -1
	last30 = false
	result = {}
	ore = 0
	carts = 0
	cave_t = 14.0
	lan = 0
	dawn_said = false
	boss = null
	boss_done = false
	boss_t = 20.0 if fast else 105.0
	boss_ph = 1
	cores.clear()
	saved = false
	fired = false
	robbed = false
	scen = Node3D.new()
	add_child(scen)
	chunks.clear()
	spinners.clear()
	_update_chunks()
	_build_npc_cars()
	if not duel.is_empty():
		_duel_enter()
		main.say("对战：%s，%s" % [duel.name, main.arena.car_text(duel)])
		return
	_theme_enter()
	main.chat.sys("【副本】「%s」开启！参赛者：%s、%s" % [T.name, main.chat.me, "、".join(npcs.map(func(x): return x.name))], 0.5)
	for i in npcs.size():
		main.chat.queue(npcs[i].p, "hello", {}, 2.0 + i * 1.7, {"text": LINES.start.pick_random()})
	main.say("被传送进了副本「%s」" % T.name)

func _clear_world() -> void:
	main.events.clear_all()
	for m in main.monsters.get_children():
		m.queue_free()
	for f in main.fx.get_children():
		f.queue_free()

# 结算完点「返回公路」
func leave() -> void:
	if phase == "result":
		phase = "warp_out"
		pt = 0.0

func _exit() -> void:
	var car: Node3D = main.car
	_clear_world()
	scen.queue_free()
	scen = null
	cannon = null
	beam = null
	npc_nodes.clear()
	chunks.clear()
	car.position.x = stash.x
	car.position.z = stash.z
	car.dist = stash.dist
	car.dun_drive = ""
	car.dun_creep = false
	car.block_x = INF
	car.auto = stash.auto
	car.target_lane = clampf(round(car.position.z / 3.5) * 3.5, -3.5, 3.5)
	car.speed = 0.0
	if not duel.is_empty():   # 对战是虚拟的：车还是打之前的样子
		car.hp = minf(stash.hp, car.max_hp)
		car.shield = minf(stash.shield, car.shield_max)
		car.broken = stash.broken
		boss = null
	else:
		if out or robbed:
			car.hp = maxf(car.hp, car.max_hp * 0.2)
		car.broken = false
	main.time_of_day = stash.time
	main.weather.kind = stash.wk
	main.weather.amount = stash.wa
	main.weather.dur = stash.wd
	main.weather.wait = stash.ww
	main.road.visible = true
	main.road.process_mode = Node.PROCESS_MODE_INHERIT
	car.reset_physics_interpolation()   # 传送回原处：不要从副本里「滑」回来
	main.cam.snap()
	active = false
	phase = ""
	if not duel.is_empty():
		duel = {}
		main.say("对战结束，回到公路：耐久和弹药都还是打之前的样子")
		main.save_game()
		return
	next_km = car.dist / 1000.0 + randf_range(4.5, 6.0)
	if robbed:
		main.say("回到了公路：车只剩两成耐久，物资被军阀抢走了一大块")
	else:
		main.say("回到了公路，一切还是离开时的样子")
	main.save_game()

# ================= 每帧 =================
func _physics_process(dt: float) -> void:
	flash = maxf(0.0, flash - dt)
	if not active:
		return
	pt += dt
	_update_chunks()
	_npc_cars()
	for s in spinners:
		if is_instance_valid(s):
			s.rotation.y = sin(pt * 0.6 + s.get_meta("ph", 0.0)) * 0.9
	if cannon != null:
		cannon.position = Vector3(main.car.position.x + 150.0, 0, -80.0)
	match phase:
		"warp_in":
			main.car.dun_drive = "stop"
			if pt > 2.2:
				phase = "intro"
				pt = 0.0
		"intro":
			main.car.dun_drive = "stop"
			if pt > (1.5 if fast else 4.5):
				phase = "run"
				pt = 0.0
				main.say("开始！" + T.goals)
		"run":
			_run(dt)
		"result":
			main.car.dun_drive = "stop"
			if (fast and pt > 3.0) or (main.afk and pt > 4.0):
				leave()
		"warp_out":
			if pt > 2.0:
				_exit()

func _run(dt: float) -> void:
	t += dt
	var car: Node3D = main.car
	if Input.is_action_just_pressed("accel"):
		drive = "go" if drive == "boost" else "boost"
	if Input.is_action_just_pressed("brake"):
		drive = "go" if drive == "stop" else "stop"
	if not duel.is_empty():
		_run_duel(dt)
		return
	note = ""
	creep = false
	_blockers(dt)
	# 一波一波的怪
	wave_t -= dt
	if wave_t <= 0.0 and not out and t < dur - 6.0:
		var w: Array = T.wave
		wave_t = randf_range(w[0], w[1]) * (1.7 if block != null else 1.0)
		_wave()
		if t > 60.0 and randf() < 0.4:
			_wave()
	match theme:
		"mine":
			_tick_mine(dt)
		"ghost":
			_tick_ghost(dt)
		"fort":
			_tick_fort(dt)
		"abase":
			_tick_abase(dt)
	_marks(dt)
	if block != null and not out:
		note = "%s挡住了路——按「冲刺」(W) 猛撞它，武器也会帮着打" % block.info().name
	car.dun_drive = "stop" if out else drive
	car.dun_creep = creep
	_npc_tick(dt)
	# 快被淘汰时，可能有人来救（每场最多一次）
	if car.broken and not out and not rescued:
		var alive: Array = npcs.filter(func(x): return not x.out)
		if not alive.is_empty():
			var friend: Array = alive.filter(func(x): return x.p.get("vip", false) and x.p.get("role", "") == "friend")
			if randf() < (0.65 if not friend.is_empty() else 0.4):
				var nn: Dictionary = friend[0] if not friend.is_empty() else alive.pick_random()
				rescued = true
				car.broken = false
				car.hp = car.max_hp * 0.3
				nn.goal += 60.0
				for m in main.monsters.get_children():
					if not m.info().get("block", false) and not m.info().get("boss", false) and absf(m.position.x - car.position.x) < 25.0:
						m.hurt(9999.0)
				main.say("%s 救了你！车修回 30%%，附近的怪被清掉了" % nn.name)
				main.chat.sys("【副本播报】%s 冲过来救下了 %s！" % [nn.name, main.chat.me], 0.2)
				_say(nn, "rescue", 0.6)
				main.chat.q.append({"at": main.chat.clk + 2.4, "mine": true, "t": LINES.thanks.pick_random()})
		rescued = true
	if car.broken and not out:
		out = true
		out_t = t
		for m in main.monsters.get_children():
			m.queue_free()
		main.say("你被淘汰了：车被打瘫了，等待本场结束")
		main.chat.sys("【副本播报】%s 被淘汰！" % main.chat.me, 0.3)
	# 播报：当前第一、有人超过你、最后 30 秒
	lead_t -= dt
	var list := ranking(false)
	if t > 12.0 and lead_t <= 0.0 and list[0].name != lead:
		lead = list[0].name
		lead_t = 25.0
		main.chat.sys("【副本播报】当前第一：%s（%d 分）" % [list[0].name, int(list[0].score)], 0.0)
	var mr := -1
	for i in list.size():
		if list[i].get("me", false):
			mr = i
	if my_rank >= 0 and mr > my_rank and pass_t < t and mr > 0 and not list[mr - 1].get("me", false):
		pass_t = t + 20.0
		_say(list[mr - 1].n, "pass")
	my_rank = mr
	if not last30 and dur - t < 30.0 and not done:
		last30 = true
		main.chat.sys("【副本播报】最后 30 秒！前三：%s" % "、".join(list.slice(0, 3).map(func(x): return x.name)), 0.0)
		main.say("最后 30 秒！")
	if t >= dur or (out and t - out_t > 4.0) or (done and t - done_t > 4.0):
		finish()

# 一波怪（副本专用：血量和伤害按主题倍率、开过的路程算）
func _wave() -> void:
	var car: Node3D = main.car
	var pool: Array = T.pool
	var kind: String = main._pick_kind(stash.dist / 1000.0) if pool.is_empty() else pool.pick_random()
	if Monster.KINDS[kind].get("heavy", false) and randf() < 0.6:
		kind = main._pick_kind(stash.dist / 1000.0) if pool.is_empty() else pool.pick_random()
	var inf: Dictionary = Monster.KINDS[kind]
	var behind: bool = randf() < 0.25 and (inf.spd >= 9.0 or inf.has("fly"))
	var nn: Array = inf.n
	var n := randi_range(nn[0], nn[1])
	var bx: float = car.position.x + (-22.0 if behind else randf_range(45.0, 65.0))
	var bz: float = randf_range(-4.0, 4.0) if randf() < 0.65 else randf_range(7.0, 11.0) * (1.0 if randf() < 0.5 else -1.0)
	for i in n:
		spawn(kind, Vector3(bx + randf_range(-3.0, 3.0) + i * (-1.5 if behind else 1.5), 0, bz + randf_range(-2.0, 2.0)))

func spawn(kind: String, pos: Vector3) -> Node:
	var m := Monster.new()
	m.setup(main, kind)
	var km: float = stash.dist / 1000.0
	m.hp *= float(T.get("hp", 1.0)) * (1.0 + km * 0.06)
	m.hp_max = m.hp
	m.dmg_mul = float(T.get("dmg", 1.0)) * (1.0 + km * 0.03)
	m.position = pos
	main.monsters.add_child(m)
	return m

# 挡路的东西（大门、能量核心）：没打掉前过不去；顶着它会一直慢慢撞，按「冲刺」猛撞
func _blockers(dt: float) -> void:
	var car: Node3D = main.car
	var bx := INF
	var bm: Node = null
	for m in main.monsters.get_children():
		if m.dead or not m.info().get("block", false):
			continue
		var lim: float = m.position.x - 1.0 - car.V.front - 0.5
		if m.position.x > car.position.x - 1.0 and lim < bx:
			bx = lim
			bm = m
	car.block_x = bx
	block = null
	if bm != null and car.position.x >= bx - 0.5 and not out:
		block = bm
		ram_t -= dt
		if ram_t <= 0.0:
			var hard := drive == "boost"
			ram_t = 0.5 if hard else 1.4
			bm.hurt((18.0 + car.ram_bonus * 30.0) * (2.0 if hard else 1.0) * (1.0 + stash.dist / 1000.0 * 0.05))
			car.shake = 0.3 if hard else 0.12
			LP.burst(main.fx, Vector3(bm.position.x - 1.2, 1.0, car.position.z), Color("ffcd75"), 8, 4.0, 0.08)
			if bm.kind == "core" and hard:
				car.take_damage(3.0)   # 撞能量核心会被电回来

# ================= 主题：进场摆东西 =================
func _theme_enter() -> void:
	var car: Node3D = main.car
	var far: float = float(T.dur) * car.V.cruise * 1.2 + 200.0
	match theme:
		"mine":
			var d := 70.0
			while d < far:
				var side := 1.0 if randf() < 0.5 else -1.0
				var o := {"k": "ore", "x": x0 + d, "z": side * 6.9, "prog": 0.0, "done": false, "kind": randi() % 3}
				o.node = _ore_node(o)
				objs.append(o)
				d += randf_range(130.0, 210.0)
			d = 260.0
			while d < far:
				var o := {"k": "cart", "x": x0 + d, "z": [-3.5, 0.0, 3.5].pick_random(), "pushed": 0.0, "done": false}
				o.node = _cart_node(o)
				objs.append(o)
				d += randf_range(380.0, 480.0)
		"ghost":
			var d := 60.0
			while d < far:
				var o := {"k": "lantern", "x": x0 + d, "z": [-3.5, 0.0, 3.5].pick_random(), "done": false}
				o.node = _lantern_node(o)
				objs.append(o)
				d += randf_range(55.0, 100.0)
			var g := {"k": "gate", "x": x0 + float(T.dur) * car.V.cruise * 0.55 * (0.3 if fast else 1.0), "done": false}
			g.node = _city_gate(g.x)
			objs.append(g)
		"fort":
			spawn("gate", Vector3(x0 + 150.0, 0, 0))
		"abase":
			var gap := 380.0 * (0.4 if fast else 1.0)
			for i in 4:
				var c := spawn("core", Vector3(x0 + 180.0 + i * gap, 0, 0))
				c.set_meta("ph", i * 1.5)
				cores.append(c)
			_build_cannon()

# ================= 主题：每帧 =================
func _tick_mine(dt: float) -> void:
	var car: Node3D = main.car
	var cx: float = car.position.x
	var stopped: bool = car.speed < 1.0
	for o in objs:
		if o.done:
			continue
		if o.k == "ore":
			var dx: float = o.x - cx
			var lbl: Label3D = o.node.get_meta("lbl")
			if dx > -5.0 and dx < 45.0:
				if dx > 4.0:
					if note == "":
						note = "前方有矿点：按「刹车」(S)，车会停在它旁边开采"
					if drive == "stop":
						creep = true
				elif stopped:
					o.prog += dt / 2.5
					if randf() < 0.3:
						LP.burst(main.fx, Vector3(o.x, 0.8, o.z), Color(["f0d070", "8ae8f8", "f09070"][o.kind]), 3, 3.0, 0.07)
					if o.prog >= 1.0:
						o.done = true
						goal += 50.0
						ore += 1
						lbl.text = "矿石 +50 分"
						lbl.modulate = Color("f0d070")
						for ch in o.node.get_meta("gems"):
							ch.visible = false
						main.say("挖到矿石：+50 分")
						continue
				elif note == "":
					note = "矿点就在旁边：「刹车」(S) 停下开采"
			if o.prog > 0.0:
				lbl.text = "开采 %d%%" % int(o.prog * 100.0)
		elif o.k == "cart":
			var front: float = cx + car.V.front + 1.3
			var lbl: Label3D = o.node.get_meta("lbl")
			if absf(car.position.z - o.z) < 1.7 and o.x > cx and o.x < front:
				o.pushed += front - o.x
				o.x = front
				o.node.position.x = o.x
				if o.pushed >= 150.0:
					o.done = true
					goal += 100.0
					carts += 1
					lbl.text = "矿车送达 +100"
					main.say("矿车送到了：+100 分")
				else:
					lbl.text = "还要推 %d 米" % int(150.0 - o.pushed)
					if note == "":
						note = "推着矿车走：再推 %d 米" % int(150.0 - o.pushed)
			elif o.x > cx and o.x - cx < 45.0 and note == "":
				note = "前方有矿车：换到它那条车道（A / D）顶着推"
	cave_t -= dt
	if cave_t <= 0.0 and t < dur - 8.0:
		cave_t = randf_range(16.0, 26.0)
		_mark(cx + car.speed * 3.2 + randf_range(6.0, 14.0), 0.0, 5.0, 3.2, "cave")

func _tick_ghost(dt: float) -> void:
	var car: Node3D = main.car
	var cx: float = car.position.x
	main.time_of_day = fmod(t / dur * 0.27, 1.0)   # 半夜 → 天亮
	for o in objs:
		if o.done:
			continue
		if o.k == "lantern":
			o.node.position.y = 1.6 + sin(pt * 2.0 + o.x) * 0.2
			if absf(o.x - cx) < car.V.front + 0.6 and absf(o.z - car.position.z) < 1.9:
				o.done = true
				goal += 30.0
				lan += 1
				LP.burst(main.fx, o.node.global_position, Color("ffd890"), 14, 4.0, 0.1)
				o.node.queue_free()
		elif o.k == "gate":
			if cx > o.x:
				o.done = true
				goal += 300.0
				main.say("冲出城门！+300 分，再撑到天亮")
				main.chat.sys("【副本播报】%s 冲出了城门！" % main.chat.me, 0.3)
			elif o.x - cx < 150.0 and note == "":
				note = "城门就在前面——冲过去！"
	if t > dur - 20.0 and not dawn_said:
		dawn_said = true
		main.say("天快亮了，再撑 20 秒")

func _tick_fort(dt: float) -> void:
	var car: Node3D = main.car
	if note == "" and t < 40.0:
		for m in main.monsters.get_children():
			if m.kind == "gate" and not m.dead and m.position.x - car.position.x < 70.0:
				note = "前面是堡垒大门：顶上去按「冲刺」(W) 猛撞"
	# 军阀登场
	if boss == null and not boss_done and t > boss_t and not out:
		boss = spawn("warlord", Vector3(car.position.x + 45.0, 0, 0))
		boss.pace = true
		boss.px = 18.0
		boss_ph = 1
		sum_t = 6.0
		main.say("铁颅军阀登场！三个阶段：召唤打手 → 火箭弹齐射 → 狂暴")
		main.chat.sys("【副本播报】铁颅军阀亲自出手了！", 0.3)
		main.chat.queue(main.chat.vip(), "hello", {}, 1.5, {"text": "不自量力。"})
	if boss != null and is_instance_valid(boss) and not boss.dead:
		var f: float = boss.hp / boss.hp_max
		var ph := 1 if f > 0.66 else (2 if f > 0.33 else 3)
		if ph != boss_ph:
			boss_ph = ph
			main.say("军阀架起火箭炮！地上出现红圈就快躲开（刹车 / 冲刺）" if ph == 2 else "军阀狂暴了！速度和伤害都变高了")
		if ph == 1:
			sum_t -= dt
			if sum_t <= 0.0:
				sum_t = 14.0
				for k in 2:
					spawn("raider", boss.position + Vector3(3.0 + k * 1.5, 0, randf_range(-3.0, 3.0)))
		elif ph == 2:
			boss.px = 24.0
			rk_t -= dt
			if rk_t <= 0.0:
				rk_t = 5.5
				for k in 3:
					_mark(car.position.x + car.speed * 1.7 + (k - 1) * 5.5 + randf_range(-2.0, 2.0), clampf(car.position.z + randf_range(-2.5, 2.5), -4.5, 4.5), 2.6, 1.7, "rocket")
		elif not boss.get_meta("rage", false):
			boss.set_meta("rage", true)
			boss.px = 10.0
			boss.dmg_mul *= 1.4
			boss.cd_mul = 0.55
		if note == "":
			note = "军阀 %d%%" % int(ceil(f * 100.0))

func _tick_abase(dt: float) -> void:
	var car: Node3D = main.car
	var left := 0
	for c in cores:
		if not is_instance_valid(c) or c.dead:
			continue
		left += 1
		c.shield_up = fmod(t + float(c.get_meta("ph", 0.0)), 6.0) < 2.0
		if c.position.x - car.position.x < 80.0 and note == "":
			note = "核心开着护盾！等护盾关掉" if c.shield_up else "护盾关了——快打！"
	if left == 0 and not saved:
		saved = true
		goal += 300.0
		done = true
		done_t = t
		main.car.shake = 0.8
		main.say("灭星炮被摧毁了！+300 分，大家得救了")
		main.chat.sys("【副本播报】%s 打爆了最后一个能量核心，灭星炮瘫痪了！" % main.chat.me, 0.3)
	if beam != null:
		var ch := clampf(t / dur, 0.0, 1.0)
		beam.visible = not saved
		beam.scale = Vector3(0.3 + ch * 2.5, 1.0, 0.3 + ch * 2.5)
	if t > dur - 0.2 and not saved and not fired:
		fired = true
		flash = 1.5
		main.car.shake = 1.0
		main.say("灭星炮发射了……没能阻止它，奖励减半")
		main.chat.sys("【副本播报】灭星炮发射了！整个区域被光吞没……", 0.3)

# 打死怪：算分（普通怪偶尔被旁边的人抢人头）
func on_kill(m: Node) -> void:
	if not active or phase != "run":
		return
	var inf: Dictionary = m.info()
	match m.kind:
		"gate":
			goal += 120.0
			main.say("大门被撞开了！+120 分，冲进去")
			main.chat.sys("【副本播报】%s 撞开了堡垒大门！" % main.chat.me, 0.3)
			return
		"warlord":
			goal += 400.0
			boss = null
			boss_done = true
			done = true
			done_t = t
			main.say("军阀倒下了！+400 分")
			main.chat.sys("【副本播报】铁颅军阀被打倒了！", 0.3)
			return
		"core":
			goal += 150.0
			main.say("打爆一个能量核心！+150 分")
			return
	var val: float = 10.0 + float(inf.hp) / 5.0
	var alive: Array = npcs.filter(func(x): return not x.out)
	var heavy: bool = inf.get("heavy", false)
	if not alive.is_empty() and randf() < (0.25 if heavy else 0.07):
		var th: Dictionary = alive.pick_random()
		th.kill += val
		th.kill_n += 1
		main.say("被 %s 抢了人头！" % th.name)
		if say_t < t:
			say_t = t + 12.0
			_say(th, "steal")
	else:
		kill += val
		kill_n += 1

# ================= 地上的红圈（塌方、火箭弹） =================
func _mark(x: float, z: float, r: float, life: float, kind: String) -> void:
	var n := Node3D.new()
	n.position = Vector3(x, 0.07, z)
	scen.add_child(n)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.2, 0.15, 0.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ring: MeshInstance3D
	if kind == "cave":
		ring = LP.box(n, Vector3(r * 2.0, 0.04, 11.0), Vector3.ZERO, Color("e04a3a"))
		for k in 5:   # 头顶往下掉的碎石
			var rk := LP.box(n, Vector3(0.5, 0.5, 0.5), Vector3(randf_range(-r, r), 12.0 + k, randf_range(-5.0, 5.0)), Color("7a6a58"))
			rk.set_meta("fall", true)
	else:
		ring = LP.cyl(n, r, 0.04, Vector3.ZERO, Color("e04a3a"), Vector3.ZERO, 20)
		var rocket := Node3D.new()
		rocket.position.y = 16.0
		rocket.set_meta("fall", true)
		n.add_child(rocket)
		LP.cyl(rocket, 0.16, 1.0, Vector3.ZERO, Color("c8c4bc"), Vector3.ZERO, 6)
		LP.ball(rocket, 0.16, Vector3(0, 0.6, 0), Color("ff9040"), Vector3(1, 1.6, 1), 3.0, 5)
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marks.append({"x": x, "z": z, "r": r, "t": life, "life": life, "k": kind, "node": n, "mat": mat, "hit": false})

func _marks(dt: float) -> void:
	var car: Node3D = main.car
	var keep: Array = []
	for mk in marks:
		mk.t -= dt
		var n: Node3D = mk.node
		if not mk.hit:
			mk.mat.albedo_color.a = 0.3 + 0.25 * sin(pt * 18.0)
			var p: float = clampf(1.0 - mk.t / mk.life, 0.0, 1.0)
			for ch in n.get_children():
				if ch.has_meta("fall"):
					ch.position.y = lerpf(12.0 if mk.k == "cave" else 16.0, 0.3, p * p)
			if mk.t <= 0.0:
				mk.hit = true
				mk.t = 6.0 if mk.k == "cave" else 0.3
				mk.mat.albedo_color.a = 0.0
				var big: bool = mk.k == "cave"
				LP.burst(main.fx, Vector3(mk.x, 0.6, mk.z), Color("7a6a58") if big else Color("ff9040"), 40 if big else 20, 6.0, 0.16)
				car.shake = maxf(car.shake, 0.4 if big else 0.25)
				var ccx: float = car.position.x + (car.V.front + car.V.rear) / 2.0
				var half: float = (car.V.front - car.V.rear) / 2.0
				var hit: bool
				if big:
					hit = absf(ccx - mk.x) < mk.r + half
				else:
					hit = absf(ccx - mk.x) < mk.r + half and absf(car.position.z - mk.z) < mk.r + 1.0
				if hit and not out:
					car.take_damage(car.max_hp * 0.07 if dueling() else (16.0 if big else 12.0) * (1.0 + stash.dist / 1000.0 * 0.03))
					main.say("被炸中了！" if dueling() else "被落石砸中！" if big else "被火箭弹炸中！")
				for m in main.monsters.get_children():
					if m.info().get("block", false) or m.info().get("boss", false):
						continue
					if absf(m.position.x - mk.x) < mk.r and (big or absf(m.position.z - mk.z) < mk.r):
						m.hurt(200.0)
				if big:   # 塌下来的石头堆在路上一会儿
					for ch in n.get_children():
						if ch.has_meta("fall"):
							ch.position.y = 0.25
							ch.rotation = Vector3(randf(), randf(), randf())
				else:
					for ch in n.get_children():
						if ch.has_meta("fall"):
							ch.visible = false
		if mk.t > -0.01 or not mk.hit:
			keep.append(mk)
		else:
			n.queue_free()
	marks = keep

# ================= 其他参赛者 =================
func _npc_tick(dt: float) -> void:
	for n in npcs:
		if n.out:
			continue
		n.dist += (14.0 + n.skill * 4.0) * dt * (1.0 + n.lag * 0.1)
		n.acc += dt * (0.1 + 0.2 * n.skill) * minf(1.6, 0.5 + t / 90.0)
		while n.acc >= 1.0:
			n.acc -= 1.0
			n.kill_n += 1
			n.kill += 10.0 + randf_range(20.0, 80.0) / 5.0
		n.goal += dt * float(T.npc_goal) * n.skill * (0.5 + randf())
		if randf() < dt * 0.012 and chat_t < t:
			chat_t = t + 14.0
			_say(n, theme)
		if randf() < dt * 0.0016 * (2.2 - n.skill) * (t / dur + 0.3):
			# 别人也会互相救
			var helper: Dictionary = {}
			if not n.saved and randf() < 0.25:
				for o in npcs:
					if o != n and not o.out:
						helper = o
						break
			if not helper.is_empty():
				n.saved = true
				helper.goal += 40.0
				main.chat.sys("【副本播报】%s 救下了 %s" % [helper.name, n.name], 0.2)
				_say(helper, "rescue", 0.8)
				_say(n, "thanks", 2.2)
				continue
			n.out = true
			main.chat.sys("【副本播报】%s 被淘汰！" % n.name, 0.2)
			main.chat.queue(n.p, "hello", {}, 1.5, {"text": LINES.out.pick_random()})

func _say(n: Dictionary, kind: String, delay := 0.8) -> void:
	var l: Array = LINES.get(kind, LINES.trial)
	main.chat.queue(n.p, "hello", {}, delay, {"text": l.pick_random()})

# 分数：击杀 + 路程（每 10 米 1 分）+ 目标 + 活到最后（结算时才加）
func ranking(final: bool) -> Array:
	var car: Node3D = main.car
	var d: float = maxf(0.0, car.position.x - x0)
	var me := {"me": true, "name": main.chat.me, "col": "ffcd75", "kill_n": kill_n, "kill": kill, "dist": d, "out": out, "goal": goal}
	me.score = kill + d * 0.1 + goal + ((150.0 + 50.0 * car.hp / car.max_hp) if final and not out else 0.0)
	var list: Array = [me]
	for n in npcs:
		n.score = n.kill + n.dist * 0.1 + n.goal + ((150.0 + 50.0 * (0.3 + n.skill * 0.4)) if final and not n.out else 0.0)
		list.append({"name": n.name, "col": n.col, "kill_n": n.kill_n, "dist": n.dist, "out": n.out, "score": n.score, "n": n})
	list.sort_custom(func(a, b): return a.score > b.score)
	return list

# ================= 结算 + 发奖 =================
func finish() -> void:
	var car: Node3D = main.car
	var list := ranking(true)
	var rank := 1
	for i in list.size():
		if list[i].get("me", false):
			rank = i + 1
	var tier := "fail" if out else ("gold" if rank == 1 else ("silver" if rank <= 3 else "bronze"))
	var rewards: Array = []   # 文字
	var mul := 1.0
	if theme == "abase" and not saved:
		mul = 0.5
	var rs: Dictionary = T.res[tier]
	for k in rs:
		var n := maxi(1, roundi(float(rs[k]) * mul))
		if k == "fuel":
			n = mini(n, int(car.fuel_cap - main.res.fuel))
		if k == "power":
			n = mini(n, int(car.power_cap() - main.res.power))
		if n > 0:
			main.res[k] += n
			rewards.append(["%s +%d" % [D.RES[k].name, n], "f4f4f4"])
	if theme == "mine" and ore > 0 and tier != "fail":
		main.res.scrap += ore * 5
		rewards.append(["零件 +%d（矿石）" % (ore * 5), "f0d070"])
	if theme == "ghost" and tier != "fail":
		car.hero.needs.fun = minf(100.0, car.hero.needs.fun + 10.0 + lan)
		rewards.append(["心情 +%d（撑到天亮）" % (10 + lan), "90ffc0"])
	if theme == "fort" and tier == "fail":
		robbed = true
		var cut := {"scrap": 0.35, "ammo": 0.3, "food": 0.2, "water": 0.2}
		for k in cut:
			var n := int(floor(main.res[k] * cut[k]))
			if n > 0:
				main.res[k] -= n
				rewards.append(["%s -%d（被抢）" % [D.RES[k].name, n], "ef7d57"])
		main.chat.sys("【副本播报】铁颅帮洗劫了 %s 的车！" % main.chat.me, 0.4)
	# 主题奖励：冠军必得一件高 2 品阶的，前三一半机会得高 1 品阶的
	var want := 2 if tier == "gold" else (1 if tier == "silver" and randf() < 0.5 else -1)
	if want > 0:
		if theme == "ghost":
			for k in (2 if tier == "gold" else 1):
				var fid := _pick_furn()
				if fid != "":
					car.furn_inv.append(fid)
					rewards.append(["家具【%s】" % FS.FURN[fid].name, "f4e6c8"])
		else:
			var it := _pick_part(want)
			if not it.is_empty():
				car.inv.append(it)
				rewards.append(["改装件【%s】" % D.item_name(it), D.TIERS[it.t].col])
	if theme == "abase" and tier == "gold" and randf() < 0.5:
		car.fold_items += 1
		rewards.append(["空间折叠货舱模块", "73eff7"])
	# 衣服：冠军 60%、前三 25%（品阶高一档）
	if randf() < {"gold": 0.6, "silver": 0.25}.get(tier, 0.0):
		var cid := Clothes.roll(["market", "military", "lab", "electro", "furnstore"].pick_random(), stash.dist / 1000.0, 1)
		if cid != "":
			car.hero.add_cloth(cid)
			rewards.append(["衣服【%s】" % Clothes.get_item(cid).name, D.TIERS[Clothes.get_item(cid).tier].col])
	var vx: float = main.VPath.dungeon_xp(tier, stash.dist / 1000.0)
	car.add_vxp(vx)
	rewards.append(["车辆经验 +%d" % int(vx), "e2b8ff"])
	result = {"list": list, "rank": rank, "tier": tier, "rewards": rewards}
	phase = "result"
	pt = 0.0
	count += 1
	for m in main.monsters.get_children():
		m.queue_free()
	var top: Array = []
	for i in mini(3, list.size()):
		top.append("%d. %s（%d）" % [i + 1, list[i].name, int(list[i].score)])
	main.chat.sys("【副本结束】「%s」排名：%s" % [T.name, "　".join(top)], 0.5)
	for k in 3:
		var p: Dictionary = main.chat.pick_speaker()
		if not p.is_empty():
			main.chat.queue(p, "hello", {}, 2.0 + k * 2.2, {"text": ("@%s " % list[0].name if k == 0 and list[0].get("me", false) else "") + LINES.win.pick_random()})

func _avg_tier() -> float:
	var s := 0.0
	var n := 0
	for k in main.car.mounts:
		s += float(main.car.mounts[k].get("t", 2))
		n += 1
	return s / n if n > 0 else 2.0

func _part_ok(id: String) -> bool:
	var p: Dictionary = D.PARTS[id]
	var kinds: Array = p.get("kinds", [])
	match theme:
		"mine":
			return "engine" in kinds or "tires" in kinds or "chassis" in kinds
		"fort":
			return p.has("weapon")
		"abase":
			return int(p.get("tmin", 1)) >= 6 or "space" in kinds
		_:
			return p.has("weapon") or p.has("dr") or p.has("armor")

func _pick_part(want: int) -> Dictionary:
	var tt := clampi(roundi(_avg_tier()) + want, 1, 6)
	if theme == "abase":
		tt = 6
	var pool: Array = []
	for id in D.PARTS:
		if not _part_ok(id) or D.PARTS[id].has("path"):
			continue
		var r := D.tier_range(id)
		if tt >= r.x and tt <= r.y:
			pool.append(id)
	if pool.is_empty():
		for id in D.PARTS:
			if _part_ok(id):
				pool.append(id)
	if pool.is_empty():
		return {}
	var pid: String = pool.pick_random()
	return {"id": pid, "t": D.clamp_tier(pid, tt)}

func _pick_furn() -> String:
	var a: Array = []
	for id in FS.ORDER:
		if FS.FURN[id].get("alien", 0) == 0 and not FS.FURN[id].has("need_path") and FS.FURN[id].cost >= 8:
			a.append(id)
	return "" if a.is_empty() else a.pick_random()

# ================= 天空、雾（主题气氛） =================
func apply_env(env: Environment, sun: DirectionalLight3D, sky: ProceduralSkyMaterial) -> void:
	if not active:
		return
	match theme:
		"trial":
			env.fog_light_color = env.fog_light_color.lerp(Color("a04030"), 0.25)
		"mine":
			sky.sky_top_color = Color("120c08")
			sky.sky_horizon_color = Color("2a1e14")
			sky.ground_horizon_color = Color("2a1e14")
			env.fog_light_color = Color("1e1610")
			env.fog_density = 0.007
			env.ambient_light_color = Color("c89a6a")
			env.ambient_light_energy = 0.5
			sun.light_energy = 0.3
			sun.light_color = Color("ffc890")
		"ghost":
			var dawn := clampf((t / maxf(dur, 1.0) - 0.72) / 0.28, 0.0, 1.0)
			env.fog_light_color = Color("1c2a30").lerp(Color("c07a68"), dawn)
			env.fog_density = 0.005 * (1.0 - dawn) + 0.002
			env.ambient_light_color = Color("8ab0c0")
			sun.light_energy = maxf(sun.light_energy, 0.55)
		"fort":
			env.fog_light_color = Color("a85a48")
			env.fog_density = 0.0022
			env.ambient_light_color = Color("9a94b8")
			sun.light_energy = 1.1
			sun.light_color = Color("ffb078")
		"abase":
			var ch := clampf(t / maxf(dur, 1.0), 0.0, 1.0)
			sky.sky_top_color = Color("0e0820")
			sky.sky_horizon_color = Color("3a2058").lerp(Color("7a3a8a"), ch)
			env.fog_light_color = Color("4a2a6a")
			env.fog_density = 0.0025
			env.ambient_light_color = Color("9a82c8")
			sun.light_energy = maxf(sun.light_energy, 0.6)
			sun.light_color = Color("b0a0ff")

# ================= 场景（每 40 米一段，跟着车造） =================
func _update_chunks() -> void:
	if scen == null:
		return
	if not is_instance_valid(motes):
		_build_motes()
	motes.position = main.car.position + Vector3(14, 3, 0)
	var ci := floori((main.car.position.x - x0) / CHUNK)
	for i in range(ci - 2, ci + 7):
		if not chunks.has(i):
			chunks[i] = _chunk(i)
	for k in chunks.keys():
		if k < ci - 2 or k > ci + 6:
			chunks[k].queue_free()
			chunks.erase(k)

func _chunk(i: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = i * 4513 + theme.hash()
	var n := Node3D.new()
	n.position.x = x0 + i * CHUNK
	scen.add_child(n)
	var pal: Array = {
		"trial": ["3a3a40", "2e2e34", "4a4a52"], "mine": ["5a4838", "6a5642", "4a3a2c"], "ghost": ["3a4048", "5c606e", "3a3e4c"],
		"fort": ["86705a", "6e6052", "78664e"], "abase": ["3a3056", "4a4668", "342c50"]}[theme]
	var c := CHUNK / 2.0
	var g0 := Color(pal[0])
	Scenery.ground(n, n.position.x, CHUNK, 0.0, 0.0, g0, g0.lightened(0.08), g0.darkened(0.18))
	# 路面：一块一块颜色略有深浅的石板 / 钢板 / 压实的土
	var tile: Array = {"trial": [4.0, 0.03], "mine": [1.6, 0.0], "ghost": [1.0, 0.05], "fort": [2.2, 0.0], "abase": [2.5, 0.05]}[theme]
	Scenery.paving(n, rng, CHUNK, 0.0, 11.0, tile[0], tile[1], Color(pal[1]), 0.03)
	for s in [-1, 1]:   # 其他参赛者的跑道
		Scenery.paving(n, rng, CHUNK, s * 9.0, 3.2, tile[0], tile[1], Color(pal[2]), 0.01)
	if theme != "trial":
		Scenery.cover(n, rng, n.position.x, CHUNK, "d_" + theme, 0.0, 0.0, [])
	match theme:
		"trial":
			_ch_trial(n, rng)
		"mine":
			_ch_mine(n, rng)
		"ghost":
			_ch_ghost(n, rng)
		"fort":
			_ch_fort(n, rng, i)
		"abase":
			_ch_abase(n, rng)
	return n

func _ch_trial(n: Node3D, rng: RandomNumberGenerator) -> void:
	for x in range(0, 40, 2):   # 红白路沿
		for s in [-1, 1]:
			LP.box(n, Vector3(2.0, 0.25, 0.4), Vector3(x + 1.0, 0.1, s * 5.7), Color("e04a3a") if (x / 2) % 2 == 0 else Color("f0f0f0"))
	for x in range(2, 40, 8):
		LP.box(n, Vector3(3.2, 0.03, 0.14), Vector3(x + 1.6, 0.045, 1.75), Color("e6e6e6"))
		LP.box(n, Vector3(3.2, 0.03, 0.14), Vector3(x + 1.6, 0.045, -1.75), Color("e6e6e6"))
	for s in [-1, 1]:
		for x in range(0, 40, 4):   # 铁丝网
			LP.box(n, Vector3(0.1, 2.2, 0.1), Vector3(x, 1.1, s * 12.0), Color("8a8a82"))
		LP.box(n, Vector3(40.0, 0.08, 0.05), Vector3(20, 2.1, s * 12.0), Color("8a8a82"))
		LP.box(n, Vector3(40.0, 1.6, 0.02), Vector3(20, 1.2, s * 12.0), Color(0.6, 0.6, 0.6))
		# 看台和观众
		for r in 4:
			LP.box(n, Vector3(40.0, 0.6 + r * 0.6, 1.4), Vector3(20, (0.6 + r * 0.6) / 2.0, s * (15.0 + r * 1.4)), Color("5a5a62").darkened(r * 0.08))
			for k in 10:
				if rng.randf() < 0.6:
					LP.box(n, Vector3(0.45, 0.6, 0.45), Vector3(rng.randf_range(1, 39), 0.9 + r * 0.6, s * (15.0 + r * 1.4)), Color.from_hsv(rng.randf(), 0.5, 0.85))
		LP.box(n, Vector3(3.0, 1.2, 0.05), Vector3(rng.randf_range(5, 35), 1.4, s * 11.9), Color("b02a20"))   # 横幅
	var s2 := 1.0 if rng.randf() < 0.5 and duel.is_empty() else -1.0   # 灯塔（对战时只放在远的一边，别挡镜头）
	LP.cyl(n, 0.2, 10.0, Vector3(20, 5, s2 * 13.5), Color("6a6a72"))
	LP.box(n, Vector3(1.6, 0.8, 0.5), Vector3(20, 10.2, s2 * 13.2), Color("fff4d0"), Vector3.ZERO, 3.0)

func _ch_mine(n: Node3D, rng: RandomNumberGenerator) -> void:
	for z in [-3.5, 0.0, 3.5]:   # 铁轨
		for s in [-0.6, 0.6]:
			LP.box(n, Vector3(CHUNK, 0.1, 0.1), Vector3(20, 0.08, z + s), Color("a8a49a"))
		for x in range(0, 40, 2):
			LP.box(n, Vector3(0.35, 0.06, 1.7), Vector3(x + 0.5, 0.03, z), Color("6a4a2c"))
	for s in [-1, 1]:
		var x := 0.0
		while x < CHUNK:   # 岩壁
			var w := rng.randf_range(3.0, 7.0)
			var h := rng.randf_range(5.0, 10.0)
			var rc := Color(["7a6a58", "625444", "4c4034"][rng.randi() % 3])
			LP.box(n, Vector3(w, h, rng.randf_range(3.0, 6.0)), Vector3(x + w / 2.0, h / 2.0, s * rng.randf_range(13.0, 15.5)), rc, Vector3(0, rng.randf_range(-0.2, 0.2), 0))
			if rng.randf() < 0.35:   # 墙里闪光的矿脉
				LP.box(n, Vector3(0.3, 0.3, 0.3), Vector3(x + rng.randf_range(0, w), rng.randf_range(1.0, 4.0), s * 11.6), Color(["f0c050", "73e0f0"][rng.randi() % 2]), Vector3(0.5, 0.5, 0), 3.0)
			x += w * 0.85
		for px in [8.0, 28.0]:   # 木支架 + 吊灯
			LP.box(n, Vector3(0.4, 5.5, 0.4), Vector3(px, 2.75, s * 11.2), Color("8a6440"))
			LP.box(n, Vector3(0.4, 0.4, 2.0), Vector3(px, 5.4, s * 10.4), Color("8a6440"))
			LP.box(n, Vector3(0.35, 0.3, 0.35), Vector3(px, 4.6, s * 9.6), Color("ffd890"), Vector3.ZERO, 4.0)
		for k in 2:   # 木箱、油桶
			var bx := rng.randf_range(2, 38)
			if rng.randf() < 0.5:
				LP.box(n, Vector3(1.0, 1.0, 1.0), Vector3(bx, 0.5, s * 11.3), Color("8a6440"))
			else:
				LP.cyl(n, 0.4, 1.1, Vector3(bx, 0.55, s * 11.3), Color("8a4a2a"))
	var l := OmniLight3D.new()
	l.position = Vector3(28, 4.5, 8.0)
	l.light_color = Color("ffc070")
	l.light_energy = 4.5
	l.omni_range = 17.0
	n.add_child(l)
	var l2: OmniLight3D = l.duplicate()
	l2.position = Vector3(8, 4.5, -8.0)
	n.add_child(l2)

func _ch_ghost(n: Node3D, rng: RandomNumberGenerator) -> void:
	for k in 10:   # 石板路的补丁、积水
		LP.box(n, Vector3(rng.randf_range(0.8, 2.0), 0.03, rng.randf_range(0.6, 1.4)), Vector3(rng.randf_range(0, 40), 0.04, rng.randf_range(-5, 5)), Color("5a5c68") if k % 3 else Color("3a4460"))
	for s in [-1, 1]:
		var x := rng.randf_range(0, 6)
		while x < CHUNK:   # 塌了一半的房子
			var w := rng.randf_range(6.0, 10.0)
			var h := rng.randf_range(4.0, 9.0)
			var z: float = s * rng.randf_range(15.0, 19.0)
			var wc := Color(["4a5068", "3a4058", "565062"][rng.randi() % 3])
			LP.box(n, Vector3(w, h, 5.0), Vector3(x + w / 2.0, h / 2.0, z), wc)
			if rng.randf() < 0.6:
				LP.box(n, Vector3(w * 0.7, 0.4, 5.6), Vector3(x + w * 0.4, h + 0.6, z), wc.darkened(0.3), Vector3(0, 0, rng.randf_range(-0.4, 0.4)))
			for wk in 3:
				var lit := rng.randf() < 0.3
				LP.box(n, Vector3(0.9, 1.1, 0.1), Vector3(x + 1.2 + wk * (w - 2.0) / 2.0, h * 0.6, z - s * 2.55), Color("90ffc0") if lit else Color("0c0e16"), Vector3.ZERO, 2.5 if lit else 0.0)
			x += w + rng.randf_range(2.0, 6.0)
		if rng.randf() < 0.7:   # 枯树
			var tx := rng.randf_range(2, 38)
			var tz: float = s * rng.randf_range(11.5, 13.0)
			LP.cyl(n, 0.22, 4.0, Vector3(tx, 2.0, tz), Color("443e34"), Vector3(0, 0, rng.randf_range(-0.15, 0.15)), 5, 0.12)
			for b in 3:
				LP.box(n, Vector3(0.1, 1.6, 0.1), Vector3(tx + rng.randf_range(-0.6, 0.6), 3.2 + b * 0.4, tz), Color("443e34"), Vector3(0, rng.randf() * 3.0, rng.randf_range(-1.0, 1.0)))
		for k in 3:   # 墓碑
			LP.box(n, Vector3(0.3, rng.randf_range(0.6, 1.0), 0.7), Vector3(rng.randf_range(1, 39), 0.4, s * rng.randf_range(11.0, 13.5)), Color("6a6a74"), Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2)))
	for px in [10.0, 30.0]:   # 歪路灯（青绿色）
		var s := 1.0 if px < 20.0 else -1.0
		LP.box(n, Vector3(0.15, 5.0, 0.15), Vector3(px, 2.5, s * 6.6), Color("4e4e58"), Vector3(rng.randf_range(-0.15, 0.15), 0, 0))
		LP.box(n, Vector3(0.6, 0.25, 0.5), Vector3(px, 5.0, s * 6.2), Color("d8ffe8"), Vector3.ZERO, 3.0)
	var l := OmniLight3D.new()
	l.position = Vector3(10, 4.5, 6.0)
	l.light_color = Color("a0ffc8")
	l.light_energy = 4.0
	l.omni_range = 15.0
	n.add_child(l)
	var l2: OmniLight3D = l.duplicate()
	l2.position = Vector3(30, 4.5, -6.0)
	n.add_child(l2)

func _ch_fort(n: Node3D, rng: RandomNumberGenerator, i: int) -> void:
	for s in [-1, 1]:
		var x := 0.0
		while x < CHUNK:   # 废铁皮 + 水泥的高墙，墙头尖刺
			var w := rng.randf_range(2.5, 4.0)
			var h := rng.randf_range(4.5, 6.0)
			var wc := Color(["8a5a3a", "7a8088", "a49a88", "6a4a32"][rng.randi() % 4])
			LP.box(n, Vector3(w, h, 0.6), Vector3(x + w / 2.0, h / 2.0, s * 13.0), wc)
			for k in int(w / 0.8):
				LP.cyl(n, 0.06, 0.6, Vector3(x + 0.4 + k * 0.8, h + 0.3, s * 13.0), Color("a8a49a"), Vector3.ZERO, 4, 0.0)
			x += w
		if rng.randf() < 0.6:   # 沙袋
			var bx := rng.randf_range(3, 37)
			for r in 2:
				for k in 4 - r:
					LP.box(n, Vector3(0.9, 0.4, 0.6), Vector3(bx + k * 0.9 + r * 0.45, 0.2 + r * 0.4, s * 11.3), Color("b8a070"))
		# 火盆
		var fx := rng.randf_range(4, 36)
		LP.cyl(n, 0.4, 1.0, Vector3(fx, 0.5, s * 11.5), Color("8a5a3a"))
		LP.ball(n, 0.35, Vector3(fx, 1.2, s * 11.5), Color("ff9a30"), Vector3(1, 1.5, 1), 4.0, 5)
		var fl := OmniLight3D.new()
		fl.position = Vector3(fx, 1.8, s * 11.0)
		fl.light_color = Color("ff8a30")
		fl.light_energy = 3.5
		fl.omni_range = 10.0
		n.add_child(fl)
		# 车辙、轮胎堆、锈车壳
		for k in 2:
			LP.box(n, Vector3(rng.randf_range(6, 16), 0.02, 0.28), Vector3(rng.randf_range(8, 32), 0.045, s * (1.2 + k * 1.5)), Color("58442f"))
		var tx := rng.randf_range(3, 37)
		for k in 5:
			LP.cyl(n, 0.5, 0.28, Vector3(tx + (k % 2) * 1.05, 0.16 + (k / 2) * 0.29, s * 11.8), Color("2a2622"), Vector3(0, k, 0), 10)
		if rng.randf() < 0.5:
			var wx := rng.randf_range(5, 35)
			LP.box(n, Vector3(3.6, 0.9, 1.6), Vector3(wx, 0.6, s * 12.0), Color("8a4a2a"), Vector3(0, 0.2, 0.05))
			LP.box(n, Vector3(1.7, 0.7, 1.5), Vector3(wx - 0.2, 1.35, s * 12.0), Color("6a3a24"), Vector3(0, 0.2, 0.05))
		# 骷髅旗
		var gx := rng.randf_range(4, 36)
		LP.box(n, Vector3(0.1, 4.0, 0.1), Vector3(gx, 2.0, s * 12.5), Color("3a3a3a"))
		LP.box(n, Vector3(1.4, 0.9, 0.05), Vector3(gx + 0.75, 3.5, s * 12.5), Color("a83a2a"))
		LP.box(n, Vector3(0.3, 0.3, 0.06), Vector3(gx + 0.75, 3.5, s * 12.5), Color("e8d8b0"))
	if i % 2 == 0:   # 瞭望塔 + 探照灯
		var s := 1.0 if (i / 2) % 2 == 0 else -1.0
		for dx in [-1.0, 1.0]:
			for dz in [-1.0, 1.0]:
				LP.box(n, Vector3(0.3, 8.0, 0.3), Vector3(20 + dx, 4.0, s * 15.0 + dz), Color("66462c"))
		LP.box(n, Vector3(3.0, 0.3, 3.0), Vector3(20, 8.0, s * 15.0), Color("86603e"))
		LP.box(n, Vector3(3.2, 0.3, 3.2), Vector3(20, 10.0, s * 15.0), Color("8a5a3a"), Vector3(0, 0, 0.1))
		var head := Node3D.new()
		head.position = Vector3(20, 8.8, s * 15.0)
		head.set_meta("ph", float(i))
		n.add_child(head)
		LP.box(head, Vector3(0.6, 0.5, 0.6), Vector3.ZERO, Color("4a4a42"))
		var sl := SpotLight3D.new()
		sl.rotation = Vector3(-0.6, PI / 2.0 if s > 0 else -PI / 2.0, 0)
		sl.spot_range = 40.0
		sl.spot_angle = 14.0
		sl.light_energy = 4.0
		sl.light_color = Color("fff4c8")
		head.add_child(sl)
		spinners.append(head)

func _ch_abase(n: Node3D, rng: RandomNumberGenerator) -> void:
	for s in [-1, 1]:
		LP.box(n, Vector3(CHUNK, 0.04, 0.12), Vector3(20, 0.05, s * 5.4), Color("73eff7"), Vector3.ZERO, 3.0)   # 发光路边线
		LP.cyl(n, 0.35, CHUNK, Vector3(20, 0.5, s * 11.0), Color("4e486a"), Vector3(0, 0, PI / 2.0), 8)   # 能量导管
		for k in 4:
			LP.cyl(n, 0.38, 0.5, Vector3(5 + k * 10, 0.5, s * 11.0), Color("73eff7"), Vector3(0, 0, PI / 2.0), 8, -1.0, 2.5)
		for k in rng.randi_range(2, 4):   # 水晶簇
			var cx := rng.randf_range(1, 39)
			var cz: float = s * rng.randf_range(13.0, 22.0)
			for j in 3:
				LP.cyl(n, rng.randf_range(0.3, 0.6), rng.randf_range(1.5, 4.0), Vector3(cx + j * 0.6, 1.0, cz), Color("f070ff") if j == 1 else Color("73eff7"), Vector3(0, 0, (j - 1) * 0.35), 5, 0.0, 1.5)
		if rng.randf() < 0.5:   # 远处的尖塔
			var h := rng.randf_range(15.0, 30.0)
			var sx := rng.randf_range(5, 35)
			var sz: float = s * rng.randf_range(30.0, 55.0)
			LP.cyl(n, 2.0, h, Vector3(sx, h / 2.0, sz), Color("463872"), Vector3.ZERO, 6, 0.3)
			LP.ball(n, 0.8, Vector3(sx, h + 0.6, sz), Color("73eff7"), Vector3.ONE, 3.0, 6)
	for x in range(3, 40, 6):   # 板缝里流着青光
		LP.box(n, Vector3(0.1, 0.03, rng.randf_range(2.0, 8.0)), Vector3(x, 0.045, rng.randf_range(-3, 3)), Color("73eff7"), Vector3.ZERO, 2.0)
	LP.box(n, Vector3(0.3, 7.0, 0.3), Vector3(20, 3.5, 7.0), Color("6a6488"))   # 灯塔
	LP.ball(n, 0.6, Vector3(20, 7.3, 7.0), Color("d8fdff"), Vector3.ONE, 3.0, 8)
	var l := OmniLight3D.new()
	l.position = Vector3(20, 6.5, 6.0)
	l.light_color = Color("73eff7")
	l.light_energy = 4.0
	l.omni_range = 18.0
	n.add_child(l)

# 空中飘的东西：矿尘、鬼火、火星、荧光尘（跟着车走）
func _build_motes() -> void:
	var M: Array = {"mine": ["d8b080", 0.05, 0.3, 0.6], "ghost": ["90ffc0", 0.07, 0.5, 2.2], "fort": ["ff9a40", 0.06, 1.6, 2.5], "abase": ["73eff7", 0.06, 0.6, 2.2], "trial": ["fff0c0", 0.03, 0.3, 0.5]}[theme]
	motes = CPUParticles3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * float(M[1])
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(M[0])
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if M[3] > 1.0:
		m.emission_enabled = true
		m.emission = Color(M[0])
		m.emission_energy_multiplier = M[3]
	bm.material = m
	motes.mesh = bm
	motes.amount = 90
	motes.lifetime = 5.0
	motes.preprocess = 5.0
	motes.local_coords = false
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(34, 3, 13)
	motes.direction = Vector3.UP
	motes.spread = 60.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = float(M[2]) * 0.5
	motes.initial_velocity_max = M[2]
	motes.scale_amount_min = 0.5
	motes.scale_amount_max = 1.5
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scen.add_child(motes)

# 灭星炮：远处的大炮，越接近发射炮口的光柱越粗
func _build_cannon() -> void:
	cannon = Node3D.new()
	scen.add_child(cannon)
	var mt := Color("4e486a")
	LP.box(cannon, Vector3(24, 6, 24), Vector3(0, 3, 0), mt)
	LP.cyl(cannon, 6.0, 12.0, Vector3(0, 12, 0), mt.lightened(0.1), Vector3.ZERO, 8, 4.0)
	LP.cyl(cannon, 2.2, 22.0, Vector3(-6, 26, 0), Color("36324c"), Vector3(0, 0, 0.5), 8, 1.6)
	LP.ball(cannon, 3.5, Vector3(0, 19, 0), Color("73eff7"), Vector3.ONE, 3.0, 10)
	for k in 6:
		LP.box(cannon, Vector3(0.4, 10, 0.4), Vector3(cos(k * 1.05) * 6.5, 11, sin(k * 1.05) * 6.5), Color("73eff7"), Vector3.ZERO, 2.0)
	beam = LP.cyl(cannon, 0.6, 200.0, Vector3(-16, 130, 0), Color("a8f8ff"), Vector3(0, 0, 0.5), 8, -1.0, 4.0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ---- 目标物的样子 ----
func _label3d(parent: Node3D, text: String, y: float, col: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = main.ui_font
	l.font_size = 40
	l.outline_size = 10
	l.pixel_size = 0.012
	l.modulate = col
	l.outline_modulate = Color("1a1008")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position.y = y
	parent.add_child(l)
	return l

func _ore_node(o: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(o.x, 0, o.z)
	scen.add_child(n)
	LP.ball(n, 1.1, Vector3(0, 0.5, 0), Color("625444"), Vector3(1.3, 0.8, 1.0), 0.0, 6)
	var gems: Array = []
	var gc := Color(["f0d070", "8ae8f8", "f09070"][o.kind])
	for k in 5:
		gems.append(LP.cyl(n, 0.16, 0.7, Vector3(randf_range(-0.8, 0.8), 1.0, randf_range(-0.5, 0.5)), gc, Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4)), 5, 0.0, 2.5))
	n.set_meta("gems", gems)
	n.set_meta("lbl", _label3d(n, "矿点", 2.4, gc))
	return n

func _cart_node(o: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(o.x, 0, o.z)
	scen.add_child(n)
	LP.box(n, Vector3(1.8, 0.9, 1.3), Vector3(0, 0.85, 0), Color("8a5a3a"))
	LP.box(n, Vector3(1.9, 0.1, 1.4), Vector3(0, 1.32, 0), Color("8a867c"))
	for k in 6:
		LP.ball(n, 0.22, Vector3(randf_range(-0.6, 0.6), 1.4, randf_range(-0.4, 0.4)), Color("f0d070") if k % 3 else Color("8a8070"), Vector3.ONE, 0.0, 5)
	for x in [-0.6, 0.6]:
		for z in [-0.6, 0.6]:
			LP.cyl(n, 0.28, 0.15, Vector3(x, 0.3, z), Color("4a443e"), Vector3(PI / 2.0, 0, 0), 8)
	n.set_meta("lbl", _label3d(n, "矿车", 2.6, Color("e8a040")))
	return n

func _lantern_node(o: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(o.x, 1.6, o.z)
	scen.add_child(n)
	LP.box(n, Vector3(0.1, 0.3, 0.1), Vector3(0, 0.45, 0), Color("3a3430"))
	LP.cyl(n, 0.32, 0.6, Vector3.ZERO, Color("ffc860"), Vector3.ZERO, 6, 0.26, 3.0)
	LP.box(n, Vector3(0.5, 0.08, 0.5), Vector3(0, -0.32, 0), Color("a85a1a"))
	return n

func _city_gate(x: float) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(x, 0, 0)
	scen.add_child(n)
	var st := Color("5e586c")
	for s in [-1, 1]:
		LP.box(n, Vector3(2.5, 11.0, 2.5), Vector3(0, 5.5, s * 7.2), st)
		LP.box(n, Vector3(2.9, 0.6, 2.9), Vector3(0, 11.2, s * 7.2), st.darkened(0.2))
	LP.box(n, Vector3(2.5, 2.0, 17.0), Vector3(0, 10.0, 0), st)
	LP.box(n, Vector3(1.0, 1.0, 2.0), Vector3(-1.3, 10.0, 0), Color("ffe8a0"), Vector3.ZERO, 3.0)
	_label3d(n, "城门", 12.5, Color("90ffc0"))
	return n

# ---- 其他参赛者的车（在旁边的跑道上，半透明的影子） ----
func _build_npc_cars() -> void:
	npc_nodes.clear()
	for i in npcs.size():
		var nd: Dictionary = npcs[i]
		var c := Node3D.new()
		scen.add_child(c)
		var col := Color(nd.col)
		var sc := ShowCar.new()   # 和玩家一样的五种车，车顶一挺机枪、车尾一面自己颜色的小旗
		sc.veh_id = nd.veh
		c.add_child(sc)
		Vehicles.build(sc, nd.veh)
		var v: Dictionary = Vehicles.VEH[nd.veh]
		var top: float = v.fy + v.H + 0.1
		LP.cyl(c, 0.22, 0.25, Vector3(v.cx, top + 0.12, 0), Color("3a3a34"))
		LP.box(c, Vector3(0.5, 0.25, 0.3), Vector3(v.cx, top + 0.35, 0), Color("5a6248"))
		LP.cyl(c, 0.05, 0.9, Vector3(v.cx + 0.6, top + 0.38, 0), Color("2a2a28"), Vector3(0, 0, PI / 2.0), 6)
		LP.box(c, Vector3(0.04, 1.5, 0.04), Vector3(v.rear + 0.25, top + 0.7, 0.5), Color("8a8a82"))
		LP.box(c, Vector3(0.7, 0.4, 0.03), Vector3(v.rear - 0.12, top + 1.22, 0.5), col, Vector3.ZERO, 0.4)
		c.scale = Vector3.ONE * 0.92   # 旁边跑道窄一点
		var l := _label3d(c, nd.name, top + 2.1, col)
		c.set_meta("lbl", l)
		c.set_meta("z", (9.0 if i % 2 == 0 else -9.0) + (0.8 if (i / 2) % 2 == 1 else -0.2))
		npc_nodes.append(c)

func _npc_cars() -> void:
	var cx: float = main.car.position.x
	for i in npc_nodes.size():
		var c: Node3D = npc_nodes[i]
		var nd: Dictionary = npcs[i]
		var wx: float = x0 + nd.dist
		var vx := clampf(wx, cx - 30.0, cx + 50.0)
		c.position = Vector3(vx, 0, c.get_meta("z"))
		var l: Label3D = c.get_meta("lbl")
		l.text = ("◀ " if wx < vx - 1.0 else "") + nd.name + ("（淘汰）" if nd.out else "") + (" ▶" if wx > vx + 1.0 else "")
		l.modulate = Color("94b0c2") if nd.out else Color(nd.col)

# 测试用：截图时打印副本状态
func debug_text() -> String:
	if dueling():
		return "duel/%s t=%.1f k=%.2f me=%d/%d foe=%d/%d win=%s res=%s" % [phase, t, duel_k, int(main.car.hp), int(main.car.max_hp), int(boss.g.hp), int(boss.g.max_hp), duel_win, result]
	if not active and not result.has("list") and not result.is_empty():
		return "duel over %s" % result
	if not active and result.is_empty():
		return "off next=%.2f count=%d alarm=%.1f" % [next_km, count, alarm]
	var me: Dictionary = {}
	var list: Array = result.list if not result.is_empty() else ranking(false)
	for i in list.size():
		if list[i].get("me", false):
			me = list[i]
			me.rank = i + 1
	return "%s/%s t=%d kill=%d(%d) goal=%d dist=%d score=%d rank=%d/%d hp=%d out=%s tier=%s npc=%s" % [theme, phase, int(t), kill_n, int(kill), int(goal), int(me.get("dist", 0)), int(me.get("score", 0)), me.get("rank", 0), list.size(), int(main.car.hp), out, result.get("tier", "-"), str(list.map(func(x): return int(x.score)))]

# ================= 存档 =================
func to_dict() -> Dictionary:
	return {"next": next_km, "count": count}

func from_dict(d: Dictionary) -> void:
	next_km = float(d.get("next", -1.0))
	count = int(d.get("count", 0))
