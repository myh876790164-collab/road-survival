# 主角：车内自主生活（按车里摆的家具来：饿了去灶台做饭、困了上床、无聊弹吉他 / 看电视），停车时下车去搜建筑
# 车里缺家具时：没灶就啃冷罐头，没床就蜷在地上睡，没娱乐就发呆
extends Node3D

const LP = preload("res://scripts/lp.gd")
const F = preload("res://scripts/furniture.gd")
const D = preload("res://scripts/data.gd")
const Regions = preload("res://scripts/regions.gd")
const Looks = preload("res://scripts/looks.gd")
const Clothes = preload("res://scripts/clothes.gd")

var main: Node
var car: Node3D
var hp := 100.0
const MAX_HP := 100.0
var needs := {"hunger": 80.0, "energy": 75.0, "fun": 60.0}
# 每秒下降多少（一天 = 5 分钟；大约 4 分钟饿一次）
const DECAY := {"hunger": 0.33, "energy": 0.2, "fun": 0.28}

var act := "idle"
var act_t := 0.0
var rate := 1.0          # 现在用的家具效果倍数
var use_e: Dictionary = {}
var walk_to := Vector3.ZERO
var walk_next := ""
var t := 0.0
var outside := false
var search_b: Dictionary = {}
var search_total := 1.0
var flash := 0.0
var hand := "crowbar"     # 随身武器
var suit := "jacket"      # 防护服
var atk_cd := 0.0
var swing := 0.0
var hand_node: Node3D
var suit_node: Node3D
var look := "m1"          # 人物（looks.gd；开局选定，游戏里不能换）
var wear := {}            # 身上穿的衣服：位置 -> 衣服 id（clothes.gd）
var closet := {}          # 收集到的衣服：id -> 件数
var figure: Node3D
var _ce := {}             # 身上衣服的效果（clothes.gd effects；换衣服时重算）
var _ce_key := "-"
var at_pc := false        # 坐在电脑前（研究）
var sitting := false      # 坐着（电脑凳子、椅子）：腿往前伸
var prop: Node3D          # 手上拿的东西（咖啡杯、逗猫棒）
var ball: Node3D          # 扔给狗的球（放在车厢里）
var ball_from := Vector3.ZERO
var ball_to := Vector3.ZERO
var ball_fly := 9.0       # 球飞了多久（>= 0.7 = 落地了）
var ball_carried := false # 狗把球叼着
var throw_t := 0.0
var game_screen: MeshInstance3D   # 正在打游戏的电脑屏幕
var screen_mat: Material          # 屏幕原来的材质（打完游戏换回去）
var seated := false       # 坐在驾驶座上（这时挂在车身上，不在车厢里）
var stop_t := 0.0         # 车停了多久（停稳一会儿才站起来）
var snack_t := 0.0
var just_boarded := 0.0   # 刚回到车上（宠物会跑来迎接）

var body: Node3D
var legs: Array = []
var arms: Array = []
var thought: Label3D
var bar: Node3D
var bar_fill: MeshInstance3D
var sack: Node3D

func _ready() -> void:
	body = Node3D.new()
	add_child(body)
	_build_figure()
	sack = Node3D.new()
	LP.ball(sack, 0.3, Vector3(-0.25, 1.05, 0), Color("a08a5a"), Vector3(1, 1.1, 1), 0.0, 6)
	sack.visible = false
	body.add_child(sack)
	_apply_look()
	thought = Label3D.new()
	thought.position = Vector3(0, 2.0, 0)
	thought.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	thought.no_depth_test = true
	thought.font = main.ui_font
	thought.font_size = 40
	thought.outline_size = 10
	thought.pixel_size = 0.006
	thought.modulate = Color("fff4d8")
	thought.outline_modulate = Color("3a2a20")
	add_child(thought)
	# 搜索进度条（头顶）
	bar = Node3D.new()
	bar.position = Vector3(0, 2.3, 0)
	add_child(bar)
	var bg := LP.box(bar, Vector3(1.0, 0.12, 0.02), Vector3.ZERO, Color("2a1a10"))
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar_fill = LP.box(bar, Vector3(0.96, 0.08, 0.03), Vector3.ZERO, Color("ffd860"), Vector3.ZERO, 2.0)
	bar_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar.visible = false

# ---------------- 状态 ----------------
# 被怪打：防护服减伤
func take_damage(d: float) -> void:
	lose_hp(d * (1.0 - minf(0.8, float(D.SUIT[suit].get("armor", 0.0)) + float(ce().get("armor", 0.0)))))

# 辐射、冻伤：防护服挡
func env_damage(d: float) -> void:
	lose_hp(d * (1.0 - minf(0.5, car.furn_sum("norad"))) * (1.0 - minf(1.0, float(D.SUIT[suit].get("rad", 0.0)) + float(ce().get("rad", 0.0)))))

func lose_hp(d: float) -> void:
	if d <= 0.0:
		return
	hp = maxf(0.0, hp - d)
	flash = 1.0
	if hp <= 0.0:
		main.game_over("主角倒下了")

func max_hp() -> float:
	return MAX_HP + float(D.SUIT[suit].get("hp", 0.0)) + float(ce().get("hp", 0.0)) + (car.furn_sum("fit") if car else 0.0)

# 身上衣服的效果（见 clothes.gd）
func ce() -> Dictionary:
	var k := str(wear)
	if k != _ce_key:
		_ce_key = k
		_ce = Clothes.effects(wear)
	return _ce

func to_dict() -> Dictionary:
	return {"hp": hp, "needs": needs, "hand": hand, "suit": suit, "look": look, "wear": wear, "closet": closet}

func from_dict(d: Dictionary) -> void:
	hand = d.get("hand", D.START_HAND)
	suit = d.get("suit", D.START_SUIT)
	if not D.HAND.has(hand):
		hand = D.START_HAND
	if not D.SUIT.has(suit):
		suit = D.START_SUIT
	look = String(d.get("look", look))
	wear = d.get("wear", {})
	closet = d.get("closet", {})
	for k in closet.keys():   # 存档里的数字读回来是小数
		closet[k] = int(closet[k])
	if closet.is_empty():     # 旧存档：送一套人物本来的衣服
		_init_clothes()
	if body != null:
		_build_figure()
	_apply_look()
	hp = d.get("hp", 100.0)
	for k in needs:
		needs[k] = d.get("needs", {}).get(k, needs[k])

func mood_text() -> String:
	if needs.hunger < 20.0:
		return "很饿"
	if needs.energy < 20.0:
		return "很困"
	if needs.fun < 20.0:
		return "无聊"
	if hp < 40.0:
		return "受伤"
	return "不错"

# 舒适度 → 心情掉多快（前 8 点每点慢 6%，后面每点慢 1.5%，最多慢 70%）
static func cozy_mul(c: int) -> float:
	return maxf(0.3, 1.0 - 0.06 * minf(c, 8.0) - 0.015 * maxf(0.0, c - 8.0))

# ---------------- 每帧 ----------------
func _physics_process(dt: float) -> void:
	t += dt
	flash = maxf(0.0, flash - dt * 3.0)
	# 外星共生服：慢慢回血
	var rg: float = float(D.SUIT[suit].get("regen", 0.0)) + float(ce().get("regen", 0.0))   # 衣服也能回血（白大褂、医护套装）
	if rg > 0.0:
		hp = minf(max_hp(), hp + rg / 60.0 * dt)
	if outside:
		_fight(dt)
		# 辐射荒原、外星坠落区的空气有辐射
		var rk: String = Regions.at(car.position.x / 1000.0).key
		if rk == "rad":
			env_damage(0.5 * dt)
		elif rk == "alien":
			env_damage(0.3 * dt)
	# 车里越舒适，心情掉得越慢
	var cozy := cozy_mul(car.comfort())
	if car.pet:
		cozy *= 0.85   # 有宠物陪着，心情掉得更慢
	just_boarded = maxf(0.0, just_boarded - dt)
	for k in needs:
		var r: float = DECAY[k]
		if k == "energy" and (act == "sleep"):
			r = 0.0
		if k == "fun":
			r *= cozy
		if k == "energy" and car.furn_sum("warm") > 0.0 and car.powered():
			r *= 0.88   # 暖风机 / 空调：车里不冷，困得慢
		r *= 1.0 - float(ce().get(k, 0.0))   # 衣服：饿得慢 / 困得慢 / 心情掉得慢
		if act == "sleep" and not use_e.is_empty() and use_e.id == "cryo" and k != "energy":
			r *= 0.5   # 冬眠舱里饿得慢
		needs[k] = maxf(0.0, needs[k] - r * dt)
	if needs.hunger <= 0.0:
		lose_hp(0.8 * dt)
	if needs.energy <= 0.0:
		lose_hp(0.3 * dt)
	if hp < 45.0 and main.res.med >= 1.0 and act != "search":
		main.res.med -= 1.0
		hp = minf(max_hp(), hp + 40.0)
		thought.text = "吃了药，好多了"
	var walking := false
	if _drive_logic(dt):
		_drive_pose()
		thought.visible = car.is_roof_open() or car.has_meta("bike")
		return
	match act:
		"idle":
			_pick()
		"walk":
			var to: Vector3 = (walk_to if outside else car.portal_goal(self, walk_to)) - position   # 空间门：先走到门口穿过去
			to.y = 0.0
			var spd := 3.2 * (1.0 + float(D.SUIT[suit].get("walk", 0.0)) + float(ce().get("walk", 0.0))) if outside else 0.9
			if to.length() < 0.08:
				_start(walk_next)
			else:
				var step := to.normalized() * spd * dt
				position += step if step.length() < to.length() else to
				if not outside:
					position.y = car.floor_y_at(position.x)   # 走进挂车，地板高度不一样
				rotation.y = lerp_angle(rotation.y, atan2(-to.z, to.x), 1.0 - exp(-12.0 * dt))
				walking = true
		"cook":
			act_t -= dt
			if act_t <= 0.0:
				car.steam.emitting = false
				var gain := 60.0 * ((1.3 if car.has_effect("fridge") else 1.0) + minf(0.3, car.furn_sum("cool")))
				needs.fun = minf(100.0, needs.fun + minf(25.0, car.furn_sum("joy")))   # 餐桌、烧烤架：吃得开心
				var diner: bool = car.vpath == "train" and car.vlv >= 6
				if diner:   # 火车头 Lv6 餐车
					gain *= 1.4
					needs.fun = minf(100.0, needs.fun + 15.0)
				needs.hunger = minf(100.0, needs.hunger + gain)
				thought.text = "餐车做的饭真香！" if diner else "真香！"
				act = "idle"
		"sleep":
			act_t -= dt
			needs.energy = minf(100.0, needs.energy + 14.0 * rate * dt)
			if car.has_effect("med"):
				hp = minf(max_hp(), hp + 0.6 * dt)
			thought.text = "Zzz" + ".".repeat(int(t * 2.0) % 3)
			if act_t <= 0.0 or needs.energy >= 100.0:
				_stand_up()
				thought.text = "睡饱了！" if rate >= 0.8 else "睡得腰酸背痛…"
				act = "idle"
		"work":
			var js: Dictionary = car.job_spot()
			if not _furn_ok() or js.is_empty() or js.node != use_e.node:
				thought.text = "活干完了！" if js.is_empty() else "换个地方接着干"
				_leave_work()
			else:
				car.work(dt, use_e)
				thought.text = car.job_text()
				# 饿了困了就先停下
				if needs.hunger < 30.0 or needs.energy < 30.0 or needs.fun < 25.0:
					_leave_work()
		"heal":
			act_t -= dt
			hp = minf(max_hp(), hp + 7.5 * rate * dt)
			thought.text = "躺着养伤…" if (not use_e.is_empty() and use_e.id == "medbed") else "纳米机器人修复中…"
			if act_t <= 0.0:
				_stand_up()
				thought.text = "好多了！"
				act = "idle"
		"feed":
			act_t -= dt
			if act_t <= 0.0:
				thought.text = "开饭啦，" + car.pet.pet_name + "！"
				act = "idle"
		"pat":
			act_t -= dt
			needs.fun = minf(100.0, needs.fun + 4.0 * dt)
			if act_t <= 0.0:
				body.position = Vector3.ZERO
				act = "idle"
		"playpet":
			act_t -= dt
			needs.fun = minf(100.0, needs.fun + 30.0 * dt)
			if car.pet:
				_face(car.pet.position)
				if car.pet.kind == "dog":
					_ball_tick(dt)
				thought.text = "去捡！" if car.pet.kind == "dog" else "来抓逗猫棒~"
			if act_t <= 0.0 or car.pet == null:
				_clear_props()
				thought.text = "和" + (car.pet.pet_name if car.pet else "它") + "玩得好开心"
				act = "idle"
		"coffee":
			act_t -= dt
			if act_t <= 0.0:
				# 接好了：端去椅子 / 桌边坐着喝
				var seat: Dictionary = car.find_furn("windowseat")   # 最喜欢坐窗边软垫看风景
				if seat.is_empty():
					seat = car.find_furn("chair")
				if seat.is_empty():
					seat = car.find_furn("table")
				use_e = seat
				_go(car.use_spot(seat) if not seat.is_empty() else car.free_floor_spot(), "sip")
				if not car.find_furn("coffee").is_empty():
					needs.energy = minf(100.0, needs.energy + 15.0)   # 咖啡机的咖啡更提神
				thought.text = "端去坐着慢慢喝"
		"sip":
			act_t -= dt
			needs.fun = minf(100.0, needs.fun + 6.0 * dt)
			needs.energy = minf(100.0, needs.energy + 2.5 * dt)
			thought.text = "坐在窗边喝咖啡看风景…" if (not use_e.is_empty() and use_e.id == "windowseat") else "慢慢喝咖啡…"
			if act_t <= 0.0:
				_stand_up()
				thought.text = "提神！"
				act = "idle"
		"game":
			act_t -= dt
			needs.fun = minf(100.0, needs.fun + 22.0 * rate * dt)
			thought.text = "打游戏中…" if int(t) % 4 != 0 else "再来一局！"
			if game_screen:
				var gc := Color.from_hsv(fmod(t * 0.6, 1.0), 0.55, 1.0)
				var gm := game_screen.material_override as StandardMaterial3D
				gm.albedo_color = gc
				gm.emission = gc
			if act_t <= 0.0 or main.res.power <= 0.0:
				_stand_up()
				thought.text = "赢了！好爽" if randf() < 0.5 else "又输了……"
				act = "idle"
		"guitar", "tv", "daze":
			act_t -= dt
			needs.fun = minf(100.0, needs.fun + 20.0 * rate * dt)
			thought.text = {"guitar": "♪ ♫ ♪", "tv": "看电视…哈哈", "daze": "发呆…"}[act]
			if act_t <= 0.0:
				_stand_up()
				thought.text = "开心~" if act != "daze" else "要是有点娱乐就好了"
				act = "idle"
		"leis":   # 第二批家具里各种好玩的
			act_t -= dt
			needs.fun = minf(100.0, needs.fun + 20.0 * rate * dt)
			_leis_tick()
			if act_t <= 0.0 or not _furn_ok():
				var home := _furn_ok() and leis in ["run", "sofa"]
				var spot: Vector3 = car.use_spot(use_e) if home else position
				_stand_up()
				position = spot
				thought.text = "开心~"
				act = "idle"
		"shower":
			act_t -= dt
			needs.fun = minf(100.0, needs.fun + 6.0 * rate * dt)
			hp = minf(max_hp(), hp + 3.5 * rate * dt)
			thought.text = "♪ 洗澡澡~ ♪" if int(t) % 4 < 2 else "哗啦啦…"
			if act_t <= 0.0 or not _furn_ok():
				car.steam.emitting = false
				var sp: Vector3 = car.use_spot(use_e) if _furn_ok() else car.free_floor_spot()
				_stand_up()
				position = sp
				thought.text = "清清爽爽！"
				act = "idle"
		"look":
			act_t -= dt
			if act_t <= 0.0:
				act = "idle"
		"search":
			act_t -= dt
			var k := clampf(1.0 - act_t / search_total, 0.0, 1.0)
			bar_fill.scale.x = maxf(k, 0.01)
			bar_fill.position.x = -0.48 * (1.0 - k)
			thought.text = "和幸存者们聊天…" if search_b.type == "camp" else "搜索" + search_b.name + "…"
			if act_t <= 0.0:
				bar.visible = false
				sack.visible = true
				thought.text = "搜到东西了！"
				_go(_car_door(), "board")
	# 动作动画
	for i in legs.size():
		legs[i].rotation.z = sin(t * (14.0 if outside else 9.0) + i * PI) * 0.5 if (walking or (act == "leis" and leis == "run")) else (1.45 if sitting else 0.0)
	for i in arms.size():
		var a: Node3D = arms[i]
		match act:
			"leis":
				a.rotation.z = _leis_arm(i)
			"shower":
				a.rotation.z = 2.5 + sin(t * 9.0 + i * PI) * 0.35   # 搓头发
			"cook", "work":
				a.rotation.z = (1.25 + sin(t * 16.0 + i * 2.0) * 0.08) if at_pc else (1.1 + sin(t * 10.0 + i) * 0.25)   # 电脑前：打字
			"guitar":
				a.rotation.z = 0.9 + (sin(t * 14.0) * 0.3 if i == 0 else 0.0)
			"sip", "coffee":
				a.rotation.z = (2.1 if fmod(t, 3.0) < 0.9 else 0.9) if i == 1 else 0.0   # 端起来喝一口
			"game":
				a.rotation.z = 1.25 + sin(t * 22.0 + i * 1.7) * 0.12   # 狂按手柄
			"playpet":
				if i == 0:
					a.rotation.z = (2.3 - (throw_t - 2.7) * 4.0 if throw_t > 2.7 else 0.6) if (car.pet and car.pet.kind == "dog") else 1.3 + sin(t * 7.0) * 0.5
			"search":
				a.rotation.z = 0.8 + sin(t * 8.0 + i * PI) * 0.6
				if i == 0 and swing > 0.0:
					a.rotation.z = 1.6 - swing * 4.0
			_:
				a.rotation.z = sin(t * 9.0 + i * PI) * -0.4 if walking else 0.0
				if i == 0 and outside:
					a.rotation.z = 1.3 if not D.HAND[hand].range < 3.0 else (1.6 - swing * 4.0 if swing > 0.0 else 0.4)   # 下车时举着武器
	thought.visible = outside or car.is_roof_open()

# ---------------- 下车时打怪 ----------------
func _fight(dt: float) -> void:
	atk_cd -= dt
	swing = maxf(0.0, swing - dt)
	var w: Dictionary = D.HAND[hand]
	var dm: float = float(w.dmg) * (1.0 + float(ce().get("dmg", 0.0)))   # 衣服加伤害
	var reach: float = w.range + (0.6 if w.range < 3.0 else 0.0)
	var best: Node3D = null
	var bd := reach
	for m in main.monsters.get_children():
		if m.dead:
			continue
		var d: float = m.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = m
	if best == null or atk_cd > 0.0:
		return
	if w.has("ammo") and main.res[w.ammo] < w.use:
		return
	if w.has("ammo"):
		main.res[w.ammo] -= w.use
	atk_cd = 1.0 / (w.rate * (1.0 + float(ce().get("atk", 0.0))))
	var aim: Vector3 = best.global_position + Vector3(0, 0.6, 0)
	if act != "walk":
		var d := aim - global_position
		rotation.y = atan2(-d.z, d.x)
	if w.range < 3.0:
		# 近战：挥一下
		swing = 0.25
		best.hurt(dm)
		var c := Color("73eff7") if hand == "xblade" else Color("ffd860")
		LP.burst(main.fx, aim, c, 6, 3.0, 0.06)
		return
	var muzzle: Vector3 = global_position + Vector3(0, 1.1, 0)
	var tc := Color("c27bd6") if hand == "xpistol" else Color("ffe08a")
	if w.has("splash"):
		car._tracer(muzzle, aim, Color("ff9a40"), 0.1)
		for m in main.monsters.get_children():
			if not m.dead and m.global_position.distance_to(best.global_position) < w.splash:
				m.hurt(dm)
		LP.burst(main.fx, aim, Color("ff8a30"), 24, 7.0, 0.18)
	elif w.has("count"):
		for m in main.monsters.get_children():
			if not m.dead and m.global_position.distance_to(best.global_position) < 2.5:
				car._tracer(muzzle, m.global_position + Vector3(0, 0.6, 0), tc, 0.03)
				m.hurt(dm * 2.0)
	else:
		car._tracer(muzzle, aim, tc, 0.04)
		best.hurt(dm)

# ---------------- 装备外观 ----------------
func equip(id: String) -> void:
	if D.HAND.has(id):
		hand = id
	else:
		var old := max_hp()
		suit = id
		hp = minf(hp + maxf(0.0, max_hp() - old), max_hp())
		hp = minf(hp, max_hp())
	_apply_look()

# 按形象搭小人（换形象时整个重搭）
func _build_figure() -> void:
	hand_node = null   # 武器挂在旧胳膊上，跟着一起删
	if figure:
		figure.queue_free()
	figure = Node3D.new()
	body.add_child(figure)
	var r: Dictionary = Looks.build(figure, dressed())
	legs = r.legs
	arms = r.arms

# 人物穿上装扮以后的样子
func dressed() -> Dictionary:
	return Clothes.dress(look, wear)

# 开局：人物本来穿的那套衣服，放进衣柜并穿上
func _init_clothes() -> void:
	wear = Clothes.default_wear(look)
	closet = {}
	for s in wear:
		closet[wear[s]] = 1

# 收集到一件衣服
func add_cloth(id: String) -> void:
	closet[id] = int(closet.get(id, 0)) + 1

# 拆掉一件（穿着的最后一件不会被拆）
func remove_cloth(id: String) -> void:
	var n: int = int(closet.get(id, 0)) - 1
	if n <= 0:
		closet.erase(id)
		for s in wear.keys():
			if wear[s] == id:
				wear.erase(s)
		_rebuild()
	else:
		closet[id] = n

# 穿上 / 脱下（id 为空 = 脱下）
func set_wear(slot: String, id: String) -> void:
	if id == "":
		wear.erase(slot)
	elif closet.has(id):
		wear[slot] = id
	hp = minf(hp, max_hp())
	_rebuild()

func _rebuild() -> void:
	if body == null:
		return
	_build_figure()
	_apply_look()

# 选人物（只在开新游戏时用）：换人物同时换上他本来的衣服
func set_look(id: String) -> void:
	look = id
	_init_clothes()
	if body == null:
		return
	_build_figure()
	_apply_look()

func _apply_look() -> void:
	if body == null:
		return
	if suit_node:
		suit_node.queue_free()
	if hand_node:
		hand_node.queue_free()
	var s: Dictionary = D.SUIT[suit]
	var c := Color(s.col)
	suit_node = Node3D.new()
	body.add_child(suit_node)
	suit_node.visible = suit != "jacket"   # 旧皮夹克不盖住形象的衣服
	LP.box(suit_node, Vector3(0.27, 0.57, 0.43), Vector3(0, 0.9, 0), c)
	for z in [0.26, -0.26]:
		LP.box(suit_node, Vector3(0.13, 0.12, 0.13), Vector3(0, 1.1, z), c.darkened(0.1))   # 肩膀
	if s.get("helmet", false):
		LP.box(suit_node, Vector3(0.34, 0.34, 0.34), Vector3(0, 1.38, 0), c.lightened(0.1))
		LP.box(suit_node, Vector3(0.02, 0.12, 0.26), Vector3(0.17, 1.4, 0), Color("73eff7") if suit == "xsuit" else Color("5a7a8a"), Vector3.ZERO, 1.5)   # 面罩
	if s.get("frame", false):
		for z in [0.09, -0.09]:
			LP.box(suit_node, Vector3(0.04, 0.6, 0.18), Vector3(0.08, 0.32, z), Color("3a3a3a"))   # 腿上的外骨骼支架
	# 右手拿的武器（挂在右胳膊末端）
	hand_node = Node3D.new()
	hand_node.position = Vector3(0, -0.5, 0)
	arms[0].add_child(hand_node)
	var gun := Color("2e2a26")
	match D.HAND[hand].look:
		"bar":
			LP.box(hand_node, Vector3(0.04, 0.6, 0.04), Vector3(0, -0.2, 0), Color("8a5a3a"))
		"bat":
			LP.cyl(hand_node, 0.05, 0.6, Vector3(0, -0.25, 0), Color("c8a070"), Vector3.ZERO, 6, 0.025)
		"axe":
			LP.box(hand_node, Vector3(0.04, 0.6, 0.04), Vector3(0, -0.2, 0), Color("7a5a3c"))
			LP.box(hand_node, Vector3(0.18, 0.14, 0.03), Vector3(0.08, -0.46, 0), Color("c8433a"))
		"saw":
			LP.box(hand_node, Vector3(0.14, 0.18, 0.1), Vector3(0, -0.05, 0), Color("e08a30"))
			LP.box(hand_node, Vector3(0.06, 0.45, 0.03), Vector3(0, -0.35, 0), Color("a8a8a0"))
		"fist":
			LP.box(hand_node, Vector3(0.2, 0.2, 0.2), Vector3(0, -0.02, 0), Color("8a6a3a"))
		"blade":
			LP.box(hand_node, Vector3(0.05, 0.12, 0.05), Vector3(0, -0.02, 0), Color("4a3a6e"))
			LP.box(hand_node, Vector3(0.03, 0.7, 0.06), Vector3(0, -0.45, 0), Color("73eff7"), Vector3.ZERO, 3.0)
		"pistol", "xgun":
			LP.box(hand_node, Vector3(0.22, 0.08, 0.05), Vector3(0.08, -0.02, 0), Color("c27bd6") if D.HAND[hand].look == "xgun" else gun)
		"bow":
			LP.box(hand_node, Vector3(0.3, 0.05, 0.05), Vector3(0.1, -0.02, 0), Color("7a5a3c"))
			LP.box(hand_node, Vector3(0.04, 0.04, 0.4), Vector3(0.2, -0.02, 0), Color("7a5a3c"))
		"rifle", "long":
			var ln := 0.75 if D.HAND[hand].look == "long" else 0.55
			LP.box(hand_node, Vector3(ln, 0.08, 0.06), Vector3(ln * 0.3, -0.02, 0), gun)
			LP.box(hand_node, Vector3(0.06, 0.12, 0.04), Vector3(0.05, -0.08, 0), Color("6a4a32"))
		"tube":
			LP.cyl(hand_node, 0.07, 0.8, Vector3(0.15, 0.05, 0), Color("4a5a3a"), Vector3(0, 0, PI / 2), 8)
	hand_node.visible = outside

func _pick() -> void:
	if outside:
		return
	var low := "hunger"
	for k in needs:
		if needs[k] < needs[low]:
			low = k
	# 受伤了、车里有纳米修复舱：先去躺一会
	if hp < 60.0:
		var pod: Dictionary = car.find_use("heal")
		if not pod.is_empty():
			use_e = pod
			_go(car.use_spot(pod), "heal")
			thought.text = "受伤了，去躺一会养伤"
			return
	# 有宠物：食盆空了先去添粮
	if car.pet and car.bowl < 1.0 and main.res.food >= 0.5:
		var bw: Dictionary = car.find_furn("petbowl")
		if not bw.is_empty():
			use_e = bw
			_go(car.use_spot(bw), "feed")
			thought.text = "给" + car.pet.pet_name + "添点粮"
			return
	# 有研究 / 制作要做、肚子不饿也不困：去电脑前研究 / 去工作台干活
	if needs[low] >= 45.0 and car.has_job():
		var sp: Dictionary = car.job_spot()
		use_e = sp
		_go(car.use_spot(sp), "work")
		thought.text = "去电脑前研究" if F.FURN[sp.id].has("pc") else "去工作台干活"
		return
	if needs[low] >= 55.0:
		# 隔一阵洗个澡
		var sh: Dictionary = car.find_use("shower")
		if not sh.is_empty() and t - shower_at > 150.0 and main.res.water >= 1.5:
			shower_at = t
			use_e = sh
			_go(car.use_spot(sh), "shower")
			thought.text = "去冲个澡"
			return
		# 冲杯咖啡，端去坐着慢慢喝（有咖啡机就更爱喝）
		var stove: Dictionary = car.find_furn("coffee")
		var cm: bool = not stove.is_empty()
		if not cm:
			stove = car.find_use("cook")
		if randf() < (0.35 if cm else 0.2) and not stove.is_empty() and main.res.water >= 0.3:
			use_e = stove
			_go(car.use_spot(stove), "coffee")
			thought.text = "来杯咖啡"
			return
		if car.pet and randf() < 0.3:
			_go(car.pet.position + Vector3(0.35, 0, 0), "pat")
			thought.text = "摸摸" + car.pet.pet_name
			return
		_go(car.free_floor_spot(), "look")
		thought.text = ["看看窗外", "今天开到哪了？", "车里真舒服", "听，发动机声", "下一站搜哪儿？"][randi() % 5]
		return
	match low:
		"hunger":
			if main.res.food < 1.0:
				thought.text = "没吃的了…得去搜点吃的"
				_go(car.free_floor_spot(), "look")
				return
			var st: Dictionary = car.find_use("cook")
			if st.is_empty() or main.res.water < 1.0:
				# 没灶（或没水）：直接啃冷罐头
				main.res.food -= 1.0
				needs.hunger = minf(100.0, needs.hunger + 35.0)
				thought.text = ("没有灶…" if st.is_empty() else "没水做饭…") + "啃了个冷罐头"
				act = "look"
				act_t = 2.0
				return
			use_e = st
			_go(car.use_spot(st), "cook")
			thought.text = "饿了…去做饭"
		"energy":
			var bed: Dictionary = car.find_use("sleep")
			if bed.is_empty():
				use_e = {}
				_go(car.free_floor_spot(), "floor")
				thought.text = "困了…车里连张床都没有"
			else:
				use_e = bed
				_go(car.use_spot(bed), "bed")
				thought.text = "困了…"
		"fun":
			# 有宠物和玩具篮：一半时候陪宠物玩
			if car.pet and not car.find_furn("pettoy").is_empty() and randf() < 0.5:
				_go(car.pet.position + Vector3(0.4, 0, 0), "playpet")
				thought.text = "陪" + car.pet.pet_name + "玩一会儿"
				return
			# 车里有电脑又有电：有时去打会儿游戏
			var pc: Dictionary = car.best_pc()
			if not pc.is_empty() and main.res.power > 1.0 and randf() < 0.4:
				use_e = pc
				_go(car.use_spot(pc), "game")
				thought.text = "打会儿游戏"
				return
			var f: Dictionary = car.find_use("fun")
			if f.is_empty():
				use_e = {}
				_go(car.free_floor_spot(), "daze")
			else:
				use_e = f
				_go(car.use_spot(f), F.FURN[f.id].act)
			thought.text = "好无聊…"

func _go(p: Vector3, next: String) -> void:
	walk_to = p
	walk_next = next
	act = "walk"

# 家具被搬走了就不用了
func _furn_ok() -> bool:
	return not use_e.is_empty() and use_e in car.furn

func _face(p: Vector3) -> void:
	var d := p - position
	rotation.y = atan2(-d.z, d.x)

func _start(a: String) -> void:
	match a:
		"seat":
			_sit_drive()
			return
		"cook":
			if not _furn_ok() or main.res.food < 1.0 or main.res.water < 1.0:
				act = "idle"
				return
			main.res.food -= 1.0
			main.res.water -= 1.0
			rate = F.FURN[use_e.id].rate
			act = "cook"
			act_t = 4.0 / rate
			_face(car.furn_pos(use_e))
			car.steam.position = car.furn_pos(use_e) + Vector3(0, 1.0, 0)
			car.steam.emitting = true
			thought.text = "做饭中…（食物 -1，水 -1）"
		"bed":
			if not _furn_ok():
				act = "idle"
				return
			rate = F.FURN[use_e.id].rate
			var f: Dictionary = F.FURN[use_e.id]
			var ang: float = use_e.r * PI / 2.0
			# 躺下：脚在床尾，头朝枕头（家具的 -X 那头）
			position = car.furn_pos(use_e) + Vector3(f.w * F.CELL / 2.0 - 0.2, 0, 0).rotated(Vector3.UP, ang)
			rotation.y = ang
			body.rotation = Vector3(0, 0, PI / 2)
			body.position = Vector3(0, f.top + 0.12, 0)
			act = "sleep"
			act_t = 9.0
		"floor":
			rate = 0.45
			body.rotation = Vector3(0, 0, PI / 2)
			body.position = Vector3(0, 0.16, 0)
			act = "sleep"
			act_t = 9.0
			thought.text = "只能蜷在地上睡了…"
		"guitar":
			if not _furn_ok():
				act = "idle"
				return
			rate = F.FURN[use_e.id].rate
			var front := Vector3(0, 0, 1).rotated(Vector3.UP, use_e.r * PI / 2.0)
			position = car.furn_pos(use_e)
			rotation.y = atan2(-front.z, front.x)
			body.position = Vector3(0, -0.15, 0)
			act = "guitar"
			act_t = 5.0
		"tv":
			if not _furn_ok():
				act = "idle"
				return
			rate = F.FURN[use_e.id].rate
			_face(car.furn_pos(use_e))
			body.position = Vector3(0, -0.35, 0)   # 坐在地上看
			act = "tv"
			act_t = 5.0
		"leis":
			_start_leis()
		"shower":
			if not _furn_ok() or main.res.water < 0.5:
				act = "idle"
				return
			main.res.water -= 0.5
			rate = F.FURN[use_e.id].rate
			position = car.furn_pos(use_e)
			position.y = car.floor_y_at(position.x) + 0.06
			rotation.y = -PI / 2 + use_e.r * PI / 2.0
			car.steam.position = position + Vector3(0, 0.9, 0)
			car.steam.emitting = true
			act = "shower"
			act_t = 6.0
		"heal":
			if not _furn_ok():
				act = "idle"
				return
			var f: Dictionary = F.FURN[use_e.id]
			position = car.furn_pos(use_e)
			rotation.y = use_e.r * PI / 2.0
			body.rotation = Vector3(0, 0, PI / 2)
			body.position = Vector3(0, 0.45, 0)
			rate = f.rate
			act = "heal"
			act_t = 4.0 / rate
		"work":
			if not _furn_ok():
				act = "idle"
				return
			if F.FURN[use_e.id].has("pc"):
				_sit_at_pc()
			else:
				_face(car.furn_pos(use_e))
			act = "work"
		"feed":
			if not _furn_ok() or main.res.food < 0.5:
				act = "idle"
				return
			main.res.food -= 0.5
			car.bowl = 3.0   # 半份食物 = 宠物三顿
			_face(car.furn_pos(use_e))
			act = "feed"
			act_t = 2.0
		"pat":
			if car.pet:
				_face(car.pet.position)
				car.pet.bubble.text = "♥"
			body.position = Vector3(0, -0.3, 0)   # 蹲下来摸
			act = "pat"
			act_t = 2.5
		"playpet":
			if car.pet == null:
				act = "idle"
				return
			_face(car.pet.position)
			act = "playpet"
			act_t = 8.0
			_clear_props()
			if car.pet.kind == "dog":
				# 扔球：球先在手上
				ball = Node3D.new()
				get_parent().add_child(ball)
				LP.ball(ball, 0.06, Vector3.ZERO, Color("e8d040"), Vector3.ONE, 0.0, 6)
				ball_fly = 9.0
				ball_carried = false
				throw_t = 0.6
				ball.position = position + Vector3(0, 1.0, 0)
			else:
				# 逗猫棒：一根小棍 + 羽毛
				prop = Node3D.new()
				prop.position = Vector3(0, -0.5, 0)
				arms[0].add_child(prop)
				LP.box(prop, Vector3(0.02, 0.6, 0.02), Vector3(0.0, -0.3, 0), Color("8a6a48"))
				var fe := LP.box(prop, Vector3(0.06, 0.12, 0.06), Vector3(0.0, -0.62, 0), Color("e04f8f"))
				fe.set_meta("feather", true)
		"coffee":
			if not _furn_ok() or main.res.water < 0.3:
				act = "idle"
				return
			main.res.water -= 0.3
			_face(car.furn_pos(use_e))
			act = "coffee"
			act_t = 2.0
			thought.text = "接一杯咖啡…（水 -0.3）"
			_clear_props()
			prop = Node3D.new()
			prop.position = Vector3(0, -0.52, 0)
			arms[1].add_child(prop)
			LP.cyl(prop, 0.045, 0.1, Vector3(0.04, 0, 0), Color("f4f4f4"), Vector3.ZERO, 8)
			LP.cyl(prop, 0.04, 0.01, Vector3(0.04, 0.05, 0), Color("5a3418"), Vector3.ZERO, 8)
		"sip":
			act = "sip"
			act_t = 7.0
			if not use_e.is_empty() and use_e in car.furn:
				# 坐到软垫 / 椅子上，脸朝家具正面（朝车厢里）
				var front := Vector3(0, 0, 1).rotated(Vector3.UP, use_e.r * PI / 2.0)
				position = car.furn_pos(use_e) + front * 0.05
				position.y = car.floor_y_at(position.x)
				rotation.y = atan2(-front.z, front.x)
				body.position = Vector3(0, -0.2, 0)
				sitting = true
		"game":
			if not _furn_ok() or main.res.power <= 0.0:
				act = "idle"
				return
			_sit_at_pc()
			at_pc = false
			act = "game"
			act_t = 8.0
			rate = float(F.FURN[use_e.id].pc) * 0.9 + 0.2
			var sc = use_e.node.get_meta("screen") if use_e.node.has_meta("screen") else null
			if sc:
				game_screen = sc
				screen_mat = sc.material_override
				var gm := StandardMaterial3D.new()
				gm.emission_enabled = true
				gm.emission_energy_multiplier = 1.8
				game_screen.material_override = gm
		"daze":
			rate = 0.4
			act = "daze"
			act_t = 4.0
		"door":
			act = "search"
			act_t = search_total
			bar.visible = true
		"board":
			_board()
		_:
			act = "look"
			act_t = randf_range(1.5, 3.0)

# 测试用：马上去做某件事
func test_do(what: String) -> void:
	_stand_up()
	match what:
		"playpet", "pat":
			if car.pet:
				_go(car.pet.position + Vector3(0.4, 0, 0), what)
		"coffee":
			use_e = car.find_use("cook")
			if not use_e.is_empty():
				_go(car.use_spot(use_e), "coffee")
		"game":
			use_e = car.best_pc()
			if not use_e.is_empty():
				_go(car.use_spot(use_e), "game")
		"shower":
			use_e = car.find_use("shower")
			if not use_e.is_empty():
				_go(car.use_spot(use_e), "shower")
		_ when F.FURN.has(what) and F.FURN[what].get("act", "") == "leis":
			use_e = car.find_furn(what)
			if not use_e.is_empty():
				_go(car.use_spot(use_e), "leis")
		"tv", "sleep":
			use_e = car.find_furn("tv") if what == "tv" else car.find_use("sleep")
			if not use_e.is_empty():
				_go(car.use_spot(use_e), "tv" if what == "tv" else "bed")

# ---------------- 第二批家具的玩法（furniture2.gd 的 anim） ----------------
var leis := ""          # 正在怎么玩
var shower_at := 0.0    # 上次洗澡的时间

func _start_leis() -> void:
	if not _furn_ok():
		act = "idle"
		return
	var f: Dictionary = F.FURN[use_e.id]
	leis = f.anim
	rate = f.rate
	act = "leis"
	act_t = 7.0
	_face(car.furn_pos(use_e))
	var front := Vector3(0, 0, 1).rotated(Vector3.UP, use_e.r * PI / 2.0)
	_clear_props()
	match leis:
		"sofa":   # 坐上去，脸朝外
			position = car.furn_pos(use_e) + front * 0.06
			position.y = car.floor_y_at(position.x)
			rotation.y = atan2(-front.z, front.x)
			body.position = Vector3(0, -0.2, 0)
			sitting = true
		"run":    # 踩在跑带上，朝着屏幕那头（家具的 +X）
			var side := Vector3(1, 0, 0).rotated(Vector3.UP, use_e.r * PI / 2.0)
			position = car.furn_pos(use_e) - side * 0.12
			position.y = car.floor_y_at(position.x) + 0.15
			rotation.y = atan2(-side.z, side.x)
		"floor":
			body.position = Vector3(0, -0.42, 0)
			sitting = true
		"watch", "game":
			body.position = Vector3(0, -0.35, 0)
			sitting = true
		"read":
			prop = Node3D.new()
			prop.position = Vector3(0, -0.5, 0)
			arms[0].add_child(prop)
			LP.box(prop, Vector3(0.16, 0.03, 0.22), Vector3(0.02, -0.02, 0.1), Color("a8432e"))
			LP.box(prop, Vector3(0.14, 0.032, 0.2), Vector3(0.02, -0.005, 0.1), Color("f4ecd8"))
		"lift":
			for i in 2:
				var p := Node3D.new()
				p.position = Vector3(0, -0.5, 0)
				arms[i].add_child(p)
				LP.cyl(p, 0.015, 0.2, Vector3.ZERO, Color("a8a8a8"), Vector3(PI / 2, 0, 0), 6)
				for z in [-0.09, 0.09]:
					LP.cyl(p, 0.06, 0.05, Vector3(0, 0, z), Color("2a2a2a"), Vector3(PI / 2, 0, 0), 8)
				if i == 0:
					prop = p
				else:
					prop2 = p
		"paint", "sing", "music", "pool":
			prop = Node3D.new()
			prop.position = Vector3(0, -0.52, 0)
			arms[0].add_child(prop)
			match leis:
				"paint":
					LP.box(prop, Vector3(0.02, 0.2, 0.02), Vector3(0, -0.06, 0), Color("8a6a48"))
					LP.box(prop, Vector3(0.03, 0.05, 0.03), Vector3(0, -0.17, 0), Color("e8703a"))
				"sing":
					LP.cyl(prop, 0.02, 0.14, Vector3(0, -0.04, 0), Color("2a2a2a"), Vector3.ZERO, 6)
					LP.ball(prop, 0.035, Vector3(0, -0.13, 0), Color("a8a8b0"), Vector3.ONE, 0.0, 6)
				"music":
					LP.box(prop, Vector3(0.05, 0.04, 0.16), Vector3(0, -0.02, 0.06), Color("d0d4dc"))
				"pool":
					LP.cyl(prop, 0.012, 1.1, Vector3(0, -0.3, 0), Color("c89a5a"), Vector3.ZERO, 5)

func _leis_tick() -> void:
	if not _furn_ok():
		return
	var lines: Array = F.FURN[use_e.id].get("say", ["…"])
	thought.text = lines[int(t / 2.5) % lines.size()]
	match leis:
		"dance":
			body.position.y = absf(sin(t * 6.0)) * 0.07
			body.rotation.y = sin(t * 3.0) * 0.5
		"sing":
			body.rotation.y = sin(t * 2.0) * 0.3
		"run":
			body.position.y = absf(sin(t * 9.0)) * 0.05
		"sofa":
			if use_e.id == "massage":
				body.position.x = sin(t * 40.0) * 0.008
	if use_e.node.has_meta("screen") and leis in ["game", "watch"]:   # 屏幕有画面
		var sc: MeshInstance3D = use_e.node.get_meta("screen")
		if game_screen == null:
			game_screen = sc
			screen_mat = sc.material_override
			var gm := StandardMaterial3D.new()
			gm.emission_enabled = true
			gm.emission_energy_multiplier = 1.5
			sc.material_override = gm
		var c := Color.from_hsv(fmod(floorf(t * (3.0 if leis == "game" else 0.7)) * 0.137, 1.0), 0.45, 0.95)
		game_screen.material_override.albedo_color = c
		game_screen.material_override.emission = c

func _leis_arm(i: int) -> float:
	match leis:
		"read":
			return 1.15
		"dance":
			return 1.2 + sin(t * 6.0 + i * PI) * 0.9
		"music":
			return 2.1 + sin(t * 5.0) * 0.08
		"lift":
			return 1.1 + maxf(0.0, sin(t * 3.0)) * 1.2
		"run":
			return 0.4 + sin(t * 9.0 + i * PI) * 0.7
		"paint":
			return 1.5 + sin(t * 4.0) * 0.3 if i == 0 else 0.3
		"sing":
			return 2.2 if i == 0 else 1.0 + sin(t * 2.5) * 0.7
		"pool":
			return 1.0 + (sin(t * 2.5) * 0.3 if i == 0 else 0.0)
		"game":
			return 1.25 + sin(t * 22.0 + i * 1.7) * 0.12
		"floor":
			return 0.9 + sin(t * 2.0 + i) * 0.3
	return 0.35

# 坐到电脑前的凳子上（研究、打游戏）
func _sit_at_pc() -> void:
	var front := Vector3(0, 0, 1).rotated(Vector3.UP, use_e.r * PI / 2.0)
	position = car.furn_pos(use_e) + front * (F.FURN[use_e.id].d * F.CELL * 0.3)
	position.y = car.floor_y_at(position.x)
	_face(car.furn_pos(use_e))
	body.position = Vector3(0, -0.2, 0)
	at_pc = true
	sitting = true

# 扔球给狗：球飞出去落地 → 狗跑去叼回来 → 再扔
func _ball_tick(dt: float) -> void:
	if ball == null or not is_instance_valid(ball):
		return
	throw_t -= dt
	var pet: Node3D = car.pet
	if throw_t <= 0.0 and (ball_carried or ball_fly >= 9.0):
		throw_t = 3.0
		ball_carried = false
		ball_from = position + Vector3(0, 1.0, 0)
		ball_to = car.free_floor_spot()
		ball_fly = 0.0
		thought.text = "去捡！"
	if ball_fly < 0.7:
		ball_fly += dt
		var k := minf(1.0, ball_fly / 0.7)
		ball.position = ball_from.lerp(ball_to + Vector3(0, 0.06, 0), k) + Vector3(0, sin(k * PI) * 0.7, 0)
	elif ball_carried:
		ball.position = pet.position + Vector3(0.25, 0.32, 0).rotated(Vector3.UP, pet.rotation.y)
	elif ball_fly >= 9.0:
		ball.position = position + Vector3(0, 1.0, 0)   # 还在手上

# 把手上的东西都收起来（咖啡杯、逗猫棒、球、游戏画面）
var prop2: Node3D = null   # 另一只手拿的

func _clear_props() -> void:
	if prop2 and is_instance_valid(prop2):
		prop2.queue_free()
	prop2 = null
	if prop and is_instance_valid(prop):
		prop.queue_free()
	prop = null
	if ball and is_instance_valid(ball):
		ball.queue_free()
	ball = null
	if game_screen and is_instance_valid(game_screen):
		game_screen.material_override = screen_mat
	game_screen = null

# 干完活 / 停下：从电脑凳子上站起来
func _leave_work() -> void:
	if at_pc:
		_stand_up()
	act = "idle"

# 研究页「让主角去研究」：放下手上的事马上去；做不到返回原因
func go_research() -> String:
	if car.researching.is_empty():
		return "先选一个研究项目"
	if outside:
		return "主角在车外，回到车上才能去"
	if seated:
		return "正在开车：停车或开自动驾驶后主角才能过去；电脑会自己慢慢算"
	var sp: Dictionary = car.research_spot()
	if sp.is_empty():
		return "车里没有电脑也没有工作台"
	car.steam.emitting = false
	_stand_up()
	use_e = sp
	_go(car.use_spot(sp), "work")
	thought.text = "去研究！"
	return ""

func _stand_up() -> void:
	at_pc = false
	sitting = false
	_clear_props()
	body.rotation = Vector3.ZERO
	body.position = Vector3.ZERO
	position = car.free_floor_spot() if act == "sleep" else position
	rate = 1.0

# 摆家具时调用：主角正在用的家具被拿走了 → 起来
func interrupt() -> void:
	if outside:
		return
	car.steam.emitting = false
	_stand_up()
	position = car.free_floor_spot()
	act = "idle"

# ---------------- 驾驶座 ----------------
# 自己开车时：走到驾驶室坐下；车停稳一会儿：站起来走回车厢。返回 true = 正坐着开车（这一帧不做别的）
func _drive_logic(dt: float) -> bool:
	if outside:
		return false
	var want: bool = car.must_drive()
	if car.speed < 0.3:
		stop_t += dt
	else:
		stop_t = 0.0
	var need: bool = want and (car.speed > 0.5 or Input.is_action_pressed("accel") or (seated and stop_t < 1.2))
	if need:
		if seated:
			_drive_tick(dt)
			return true
		if not (act == "walk" and walk_next == "seat"):
			car.steam.emitting = false
			_stand_up()
			_go(car.cab_door_inner(), "seat")
			thought.text = "我来开车"
		return false
	if seated:
		_unseat()
		thought.text = "停车了，回车厢歇会儿"
	elif act == "walk" and walk_next == "seat":
		act = "idle"
	return false

func _sit_drive() -> void:
	seated = true
	get_parent().remove_child(self)
	car.body.add_child(self)
	position = car.get_meta("seat")
	rotation = Vector3.ZERO
	body.rotation = Vector3.ZERO
	body.position = Vector3(0, -0.38 if not car.has_meta("bike") else -0.3, 0)
	act = "drive"
	reset_physics_interpolation()

func _unseat() -> void:
	seated = false
	get_parent().remove_child(self)
	car.inner.add_child(self)
	position = car.cab_door_inner()
	rotation = Vector3(0, PI, 0)
	body.rotation = Vector3.ZERO
	body.position = Vector3.ZERO
	act = "idle"
	reset_physics_interpolation()

# 坐着开车：饿了边开边吃（照网页版），困了提醒停车
func _drive_tick(dt: float) -> void:
	snack_t -= dt
	if needs.hunger < 35.0 and main.res.food >= 1.0:
		main.res.food -= 1.0
		needs.hunger = minf(100.0, needs.hunger + 22.0)
		thought.text = "边开车边啃了个罐头"
		snack_t = 3.0
	elif snack_t <= 0.0:
		snack_t = 6.0
		thought.text = "好困…该停车歇会儿了" if needs.energy < 25.0 else ("好无聊…" if needs.fun < 25.0 else ["专心开车", "前面路况还行", "♪ 哼着小曲", "油门踩稳"][randi() % 4])

func _drive_pose() -> void:
	var bike := car.has_meta("bike")
	for l in legs:
		l.rotation.z = 0.9 if bike else 1.45
	for i in arms.size():
		arms[i].rotation.z = (1.35 if bike else 1.2) + sin(t * 1.3 + i) * 0.05

# ---------------- 下车搜索 ----------------
func _car_door() -> Vector3:
	return car.door_pos()

func start_search(b: Dictionary, time: float) -> void:
	seated = false
	_reset_pose()
	car.steam.emitting = false
	search_b = b
	search_total = time
	var gp := _car_door()
	get_parent().remove_child(self)
	main.add_child(self)
	global_position = gp
	rotation = Vector3.ZERO
	outside = true
	hand_node.visible = true
	_go(b.door, "door")
	thought.text = "去搜" + b.name

func _board() -> void:
	sack.visible = false
	outside = false
	hand_node.visible = false
	get_parent().remove_child(self)
	car.inner.add_child(self)
	position = car.free_floor_spot()
	rotation = Vector3.ZERO
	act = "idle"
	just_boarded = 3.0
	main.finish_search(search_b)

func _reset_pose() -> void:
	sitting = false
	_clear_props()
	body.rotation = Vector3.ZERO
	body.position = Vector3.ZERO
	bar.visible = false
