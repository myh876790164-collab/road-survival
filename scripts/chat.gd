# 聊天室（照网页版 roadchat.js）：「全民穿越」公共频道
# 500 个普通幸存者（14 种性格 × 17 种事件，每人每个事件固定 3~5 句）+ 20 个重要角色（商人、友好、外星学者、敌人、铁颅帮）
# 台词数据从网页版导出在 data/chat.json。聊天时钟跟着游戏时间走。
extends Node

const D = preload("res://scripts/data.gd")
const Regions = preload("res://scripts/regions.gd")
const Monster = preload("res://scripts/monster.gd")
const MAX_MSGS := 150

var main: Node
var data: Dictionary = {}
var npcs: Array = []
var vips: Array = []
var by_id := {}
var channel := ""

var msgs: Array = []        # 最新的在前面 [{h, n, tag, c, t, sys, mine, act}]
var q: Array = []           # 排队要说的话
var clk := 0.0
var next_idle := 2.0
var next_ev := 40.0
var dead := {}
var story := {}
var me := ""
var unread := 0
var heat := 0.0             # 你越高调（炫耀、开出好东西），铁颅帮越盯你
var best := ""
var cd := {}
var gift_day := -1
var need := ""
var last_h := -1.0
var extort_on := false     # 铁颅帮正在勒索
var gang_at := -1.0        # 铁颅帮什么时候找上门（聊天时钟）

func _ready() -> void:
	var f := FileAccess.open("res://data/chat.json", FileAccess.READ)
	data = JSON.parse_string(f.get_as_text())
	channel = data.channel
	npcs = data.npcs
	for n in npcs:
		by_id[n.id] = n
	for v in data.vips:
		var o: Dictionary = v.duplicate(true)
		o.vip = true
		var lines := {}
		for k in v.lines:
			lines[k] = Array(String(v.lines[k]).split("|"))
		o.lines = lines
		vips.append(o)
		by_id[o.id] = o
	if me == "":
		me = "幸存者No.%d" % (10000 + randi() % 90000)

# 新开局：欢迎消息 + 几个人打招呼
func welcome() -> void:
	sys("欢迎来到无尽公路。所有被传送者已被分配到平行的公路上，公共频道已开启。你的编号：" + me, 0.0)
	sys("提示：频道内可以交易，物品由系统传送；请谨防诈骗，任何「先付款」都要三思。", 0.5)
	for i in 4:
		queue(pick_speaker(), "hello", {"who": me}, 1.5 + i * 1.6)

func alive() -> int:
	return npcs.size() + vips.size() - dead.size()

func total() -> int:
	return npcs.size() + vips.size()

func stamp() -> String:
	var h: float = main.time_of_day * 24.0
	return "%02d:%02d" % [int(h), int(fmod(h, 1.0) * 60.0)]

# ---------------- 说话 ----------------
func fill(t: String, p, ctx: Dictionary) -> String:
	var re := RegEx.new()
	re.compile("\\{(\\w+)\\}")
	var out := t
	for m in re.search_all(t):
		var k := m.get_string(1)
		var v := ""
		match k:
			"me":
				v = me
			"who":
				v = ctx.get("who", "有人")
			"item":
				v = ctx.get("item", "好东西")
			"n":
				v = str(ctx.get("n", int(main.car.dist / 1000.0 * randf_range(0.6, 1.4)) + 20))
			_:
				if p is Dictionary and p.has(k):
					v = str(p[k])
		out = out.replace(m.get_string(0), v)
	return out

func line(p: Dictionary, ev: String, ctx: Dictionary) -> String:
	if p.get("vip", false):
		# 重要角色：闲聊时有时按顺序讲自己的故事
		if ev == "idle" and p.lines.has("story") and randf() < 0.3:
			var i: int = story.get(p.id, 0)
			if i < p.lines.story.size():
				story[p.id] = i + 1
				return fill(p.lines.story[i], p, ctx)
		var pool: Array = p.lines.get(ev, p.lines.idle)
		return fill(pool.pick_random(), p, ctx)
	var A: Dictionary = data.arch[p.arch].lines
	var t := ""
	var r := randf()
	if ev == "idle":
		# 闲聊：一半是用游戏内容拼出来的动态台词，其余是职业闲聊和性格台词
		if r < 0.5:
			t = dyn_text("idle", p)
		elif r < 0.65:
			t = String(data.job_idle[p.job]).split("|")[randi() % String(data.job_idle[p.job]).split("|").size()]
		else:
			t = Array(String(A.idle).split("|")).pick_random()
	elif data.dyn.has(ev) and r < 0.2:
		t = dyn_text(ev, p)
	else:
		var pool := String(A[ev]).split("|")
		var idx: Array = p.lines[ev]
		t = pool[int(idx.pick_random())]
	return fill(t, p, ctx)

# 用游戏里的建筑、怪物、改装件、地区拼出来的台词
func dyn_text(ev: String, p: Dictionary) -> String:
	var pool: Array = data.dyn.get(ev, [])
	if pool.is_empty():
		return ""
	var t: String = pool.pick_random()
	var res := ["fuel", "food", "water", "med", "ammo", "scrap"]
	var units := {"fuel": "升燃油", "food": "份食物", "water": "桶水", "med": "盒药", "ammo": "发子弹", "scrap": "块零件"}
	var km := maxi(5, int(main.car.dist / 1000.0 * randf_range(0.5, 1.5) + randf() * 30.0))
	var re := RegEx.new()
	re.compile("\\{(\\w+)\\}")
	for m in re.search_all(t):
		var k := m.get_string(1)
		var v := ""
		match k:
			"site":
				v = D.BUILDINGS[D.BUILDINGS.keys().pick_random()].name
			"mon":
				v = Monster.KINDS[Monster.KINDS.keys().pick_random()].name
			"part":
				v = D.PARTS[D.random_part()].name
			"loot":
				var rk: String = res.pick_random()
				v = "%d %s" % [randi_range(10, 50) if rk == "ammo" else randi_range(2, 16), units[rk]]
			"res":
				v = D.RES[res.pick_random()].name
			"biome":
				v = Regions.LIST.pick_random().name
			"km":
				v = str(km)
			"n":
				v = str(randi_range(2, 8))
			_:
				v = str(p.get(k, ""))
		t = t.replace(m.get_string(0), v)
	return t

func push(m: Dictionary) -> void:
	m.h = stamp()
	m.at = clk
	msgs.push_front(m)
	if msgs.size() > MAX_MSGS:
		msgs.resize(MAX_MSGS)
	if not main.chat_open():
		unread = mini(99, unread + 1)

func sys(text: String, delay: float, act := {}) -> void:
	q.append({"at": clk + delay, "sys": true, "t": text, "act": act})

func queue(p, ev, ctx: Dictionary, delay: float, extra := {}) -> void:
	if p == null or (p is Dictionary and p.is_empty()):
		return
	var it := {"at": clk + delay, "pid": p.id, "ev": ev, "ctx": ctx}
	it.merge(extra)
	q.append(it)

func _deliver(it: Dictionary) -> void:
	if it.get("sys", false):
		var sa: Dictionary = it.get("act", {}).duplicate()
		if not sa.is_empty():
			sa.until = clk + 120.0   # 空投 2 分钟内有效
		push({"sys": true, "t": it.t, "act": sa})
		return
	if it.get("mine", false):
		push({"n": me, "c": "f4f4f4", "t": it.t, "mine": true})
		return
	var p: Dictionary = by_id.get(it.pid, {})
	if p.is_empty() or dead.has(p.id):
		return
	var text: String = it.get("text", "")
	if text == "":
		if it.get("special", false) and p.lines.has("special"):
			text = fill(p.lines.special.pick_random(), p, it.ctx)
		else:
			text = line(p, it.ev if it.ev != null else "idle", it.ctx)
	var m := {"n": p.name, "tag": p.get("tag", "") if p.get("vip", false) else "", "c": String(p.get("color", "#c8d6e5")).trim_prefix("#"),
		"t": text, "pid": p.id, "vip": p.get("vip", false)}
	if it.has("act") and not it.act.is_empty():
		m.act = it.act.duplicate()
		m.act.until = clk + 150.0
	push(m)
	if it.get("gift", false):
		_gift(p)
	if m.has("act") and m.act.type == "extort":
		act(m)   # 勒索：马上弹出来让你选

# ---------------- 挑人 ----------------
func pick_speaker(filter := Callable()) -> Dictionary:
	for k in 30:
		var p: Dictionary = npcs.pick_random()
		if dead.has(p.id) or (filter.is_valid() and not filter.call(p)):
			continue
		if randf() > float(p.talk) / 1.7:
			continue
		return p
	return {}

func vip(role := "", not_id := "") -> Dictionary:
	var a: Array = []
	for v in vips:
		if (role == "" or v.role == role) and v.id != not_id and not dead.has(v.id):
			a.append(v)
	return {} if a.is_empty() else a.pick_random()

# 事件：安排几个人讨论 + 重要角色插一句
func event(ev: String, ctx := {}, count := -1, vip_chance := 0.55, vip_role := "") -> void:
	var d := randf_range(2.0, 4.0)
	var n := count if count > 0 else randi_range(2, 4)
	var used := {}
	for i in n:
		var p := pick_speaker(func(x): return not used.has(x.id) and x.name != ctx.get("who", ""))
		if p.is_empty():
			continue
		used[p.id] = true
		queue(p, ev, ctx, d)
		d += randf_range(3.0, 8.0)
	if randf() < vip_chance:
		var v := vip(vip_role)
		if not v.is_empty() and v.name != ctx.get("who", ""):
			queue(v, ev, ctx, randf_range(0.8, d))

# ---------------- 外部事件（天气、你开出好东西） ----------------
const WEATHER_SYS := {"dust": "【气象】沙尘暴正在影响本区域，能见度极低。", "rad": "【气象】辐射风暴来袭！辐射指数急剧上升，请待在车内。",
	"rain": "【气象】暴雨覆盖本区域，可以收集雨水。"}

func on_weather(kind: String) -> void:
	var ev: String = {"sand": "dust", "rad": "rad", "rain": "rain", "snow": "rain"}.get(kind, "")
	if ev == "":
		return
	sys(WEATHER_SYS[ev] if kind != "snow" else "【气象】暴风雪覆盖冰封高原，请注意保暖。", 0.3)
	event(ev, {}, randi_range(2, 4), 0.3)

func on_player_rare(item: String) -> void:
	best = item
	sys("【全服公告】恭喜幸存者「%s」获得 %s！" % [me, item], 0.5)
	event("rare", {"who": me, "item": item}, randi_range(3, 5))
	heat += 1.0
	if randf() < 0.5:
		queue(by_id.get(["v_lei", "v_jiu", "v_he", "v_she"].pick_random()), "rare", {"who": me, "item": item}, randf_range(6.0, 10.0))

# ---------------- 世界事件（平均两分半一次） ----------------
func _world_event() -> void:
	var km: float = main.car.dist / 1000.0
	var evs := [["horde", 2.0], ["drop", 1.6], ["death", 1.4], ["rare", 1.6], ["alien", 1.4 if km > 5.0 else 0.5], ["raid", 1.5], ["rank", 1.0], ["trader", 2.2 * (1.0 + main.car.trade_bonus * 4.0)], ["scam", 0.8]]
	if km > 2.0 and not extort_on and gang_at < 0.0:
		evs.append(["extort", 0.5 + heat * 0.4])
	var tot := 0.0
	for e in evs:
		tot += e[1]
	var r := randf() * tot
	var ev: String = evs[0][0]
	for e in evs:
		r -= e[1]
		if r <= 0.0:
			ev = e[0]
			break
	var someone := func() -> String:
		var p := pick_speaker()
		return "无名氏" if p.is_empty() else p.name
	match ev:
		"horde":
			sys("【系统警报】一股辐射兽潮正在穿越公路，沿线幸存者请注意！", 0.0)
			event("horde")
			if randf() < 0.45:
				sys("【系统】兽潮的一部分正在向你靠近！", 4.0)
				main.get_tree().create_timer(4.0).timeout.connect(main.horde_burst)
		"drop":
			sys("【全服空投】系统向所有公路投放了补给空投，你附近也有一个。先到先得！", 0.0, {"type": "drop", "label": "抢空投"})
			event("drop")
		"death":
			var v := pick_speaker()
			if v.is_empty():
				return
			queue(v, null, {}, 0.0, {"text": ["救命！车被围住了！谁来帮帮我！", "油没了……怪物在撞门……", "有人吗……我受伤了，药也没了", "车翻了，我出不去……", "它们进来了，进来了……"].pick_random()})
			q.append({"at": clk + 5.0, "die": v.id})
			sys("【系统】幸存者「%s」的生命信号已消失。" % v.name, 6.0)
			event("death", {"who": v.name})
		"rare":
			var who: String = vip().name if randf() < 0.2 else someone.call()
			var pid: String = D.random_part()
			var item := "【%s】%s" % [D.TIERS[clampi(randi_range(4, 6), D.tier_range(pid).x, D.tier_range(pid).y)].name, D.PARTS[pid].name]
			sys("【全服公告】恭喜幸存者「%s」获得 %s！" % [who, item], 0.0)
			event("rare", {"who": who, "item": item})
		"alien":
			sys("【系统】检测到来源不明的脉冲信号……信号特征与外星坠落舱一致。", 0.0)
			var v := vip("alien")
			var dkm := randi_range(1, 3)
			if not v.is_empty():
				queue(v, null, {"n": dkm}, 2.5, {"special": true, "act": {"type": "coord", "label": "前往", "km": dkm}})
			event("alien", {}, -1, 0.6)
		"raid":
			var who: String = someone.call()
			sys("【快讯】「%s」的车遭到铁颅帮洗劫，物资被抢光了。" % who, 0.0)
			queue(vip("warlord"), "raid", {"who": who}, randf_range(2.0, 4.0))
			event("raid", {"who": who}, -1, 0.5)
		"rank":
			var top: String = vip().name if randf() < 0.35 else someone.call()
			var n := int(km * randf_range(1.3, 2.1) + 12.0)
			var rank := maxi(1, int(alive() * (1.0 - minf(0.995, km / (km + 40.0)))))
			sys("【里程榜】第一名：「%s」%d 公里 · 你：%.1f 公里，第 %d 名" % [top, n, km, rank], 0.0)
			event("rank", {"who": top, "n": int(km * randf_range(0.5, 1.5))})
		"trader":
			var v := vip("merchant")
			if v.is_empty():
				return
			queue(v, null, {}, 0.0, {"special": true, "act": {"type": "trade", "label": "交易"}})
			event("trader", {"who": v.name}, randi_range(2, 4), 0.3)
		"scam":
			var n := randi_range(15, 40)
			queue(by_id.get("v_huang"), null, {"n": n}, 0.0, {"special": true, "act": {"type": "scam", "label": "付款", "n": n}})
			if randf() < 0.6:
				queue(pick_speaker(), null, {}, 4.0, {"text": ["别信他，黄金眼是骗子", "又来了，上次骗了我二十个零件", "先付款的都是骗子，新人注意"].pick_random()})
		"extort":
			var n := 20 + int(km * 3.0) + randi_range(0, 15)
			extort_on = true
			queue(by_id.get("v_jiu"), null, {}, 0.0, {"text": me + "，你的车我拍到了，嘿嘿。老大，目标确认"})
			queue(by_id.get("v_lei"), null, {"n": n}, 3.0, {"special": true, "act": {"type": "extort", "label": "回应", "n": n}})
			if randf() < 0.5:
				queue(by_id.get("v_hou"), null, {}, 8.0, {"text": me + "……我偷偷说，交了吧，他们真的会来的"})

# ---------------- 时钟 ----------------
func _process(dt: float) -> void:
	if not main.started:
		return
	clk += dt
	if not q.is_empty():
		q.sort_custom(func(a, b): return a.at < b.at)
		while not q.is_empty() and q[0].at <= clk:
			var it: Dictionary = q.pop_front()
			if it.has("die"):
				dead[it.die] = true
				continue
			_deliver(it)
	# 闲聊（平均 20 秒一条）
	if clk >= next_idle:
		next_idle = clk + randf_range(12.0, 28.0)
		var p: Dictionary = vip() if randf() < 0.08 else pick_speaker()
		if not p.is_empty():
			queue(p, "idle", {}, 0.0)
			if randf() < 0.12:
				var p2 := pick_speaker()
				if not p2.is_empty():
					queue(p2, null, {}, randf_range(3.0, 7.0), {"text": "@" + p.name + " " + String(data.reply.pick_random())})
	if main.dun != null and main.dun.active:   # 在副本里：世界事件、铁颅帮都等出来再说
		next_ev = maxf(next_ev, clk + 20.0)
		if gang_at >= 0.0:
			gang_at = maxf(gang_at, clk + 20.0)
	if gang_at >= 0.0 and clk >= gang_at and not main.over:
		gang_attack()
	if clk >= next_ev:
		next_ev = clk + randf_range(150.0, 270.0)
		_world_event()
	# 天亮 / 入夜
	var h: float = main.time_of_day * 24.0
	if last_h >= 0.0:
		if last_h < 6.0 and h >= 6.0:
			sys("【系统】第 %d 天。频道存活 %d / %d 人。" % [main.day, alive(), total()], 0.0)
			if randf() < 0.6:
				event("dawn", {}, randi_range(1, 2), 0.2)
		if last_h < 20.0 and h >= 20.0:
			sys("【系统】夜幕降临，夜间怪物活跃度上升。", 0.0)
			if randf() < 0.6:
				event("night", {}, randi_range(1, 2), 0.1)
	last_h = h

# ---------------- 你在频道里发言 ----------------
func send(kind: String) -> bool:
	if cd.has(kind) and clk < cd[kind]:
		return false
	cd[kind] = clk + 25.0
	var text := ""
	var ctx := {"who": me}
	var r: Dictionary = main.res
	match kind:
		"hello":
			text = fill(Array(data.my_lines.hello).pick_random(), null, ctx)
		"help":
			var ks := ["food", "water", "med", "ammo", "fuel"]
			ks.sort_custom(func(a, b): return r[a] < r[b])
			need = ks[0]
			text = ["求助！%s快没了，谁能帮帮我……" % D.RES[need].name, "有没有好心人，%s只剩 %d 了" % [D.RES[need].name, int(r[need])], "救急！缺%s，在线等" % D.RES[need].name].pick_random()
		"brag":
			var item := best if best != "" else _best_owned()
			ctx.item = item
			ctx.n = int(main.car.dist / 1000.0)
			var lines: Array = data.my_lines.brag
			text = fill(([lines[0], lines[1], lines[3]].pick_random() if item != "" and randf() < 0.7 else lines[2]), null, ctx)
			heat += 0.5
	q.append({"at": clk, "mine": true, "t": text})
	event(kind, ctx, randi_range(3, 5), 0.0 if kind == "help" else 0.5)
	if kind == "help":
		# 友好角色送物资（每天最多一次）
		if gift_day != main.day and randf() < 0.75:
			gift_day = main.day
			queue(vip("friend"), null, {}, randf_range(3.0, 6.0), {"special": true, "gift": true})
		else:
			queue(vip("friend"), "help", ctx, 3.0)
		# 骗子也盯上了求助的人
		if randf() < 0.35:
			var sn := randi_range(15, 35)
			queue(by_id.get("v_huang"), null, {"n": sn}, 7.0, {"special": true, "act": {"type": "scam", "label": "付款", "n": sn}})
	if kind == "brag" and randf() < 0.5:
		queue(by_id.get(["v_lei", "v_jiu", "v_he", "v_she", "v_qian", "v_hong"].pick_random()), "brag", ctx, 5.0)
	return true

func _best_owned() -> String:
	var car: Node3D = main.car
	var best_t := 0
	var s := ""
	for it in car.inv + car.mounts.values():
		if it.t > best_t:
			best_t = it.t
			s = "【%s】%s" % [D.TIERS[it.t].name, D.PARTS[it.id].name]
	return s if best_t >= 3 else ""

func _gift(p: Dictionary) -> void:
	var r: Dictionary = main.res
	var k := need
	if k == "":
		var ks := ["food", "water", "med", "ammo", "fuel"]
		ks.sort_custom(func(a, b): return r[a] < r[b])
		k = ks[0]
	var n := (12 if k == "ammo" else 4) + randi() % 6
	r[k] += n
	main.car.hero.needs.fun = minf(100.0, main.car.hero.needs.fun + 10.0)
	main.say("%s通过系统传送送来了 %s +%d" % [p.name, D.RES[k].name, n])

# 点消息上的按钮（抢空投、前往坐标）
func act(m: Dictionary) -> void:
	var a: Dictionary = m.get("act", {})
	if a.is_empty() or a.get("used", false):
		return
	if clk > a.get("until", 1e9):
		main.say("来晚了，已经过期了")
		return
	var r: Dictionary = main.res
	match a.type:
		"trade":
			a.used = true
			main.open_trade(m.n)
			return
		"scam":
			main.ask("%s说只要先付 %d 零件，马上通过系统传送发货。" % [m.n, a.n], [
				["付款 %d 零件" % a.n, func():
					if r.scrap < a.n:
						main.say("零件不够")
						return
					a.used = true
					r.scrap -= a.n
					_scammed(m, a.n)],
				["不信，算了", func(): a.used = true],
			])
			return
		"extort":
			_extort_dialog(m)
			return
	a.used = true
	match a.type:
		"drop":
			if randf() < 0.3:
				sys("【系统】空投已被其他幸存者抢走。", 0.5)
				main.say("晚了一步，空投被别人抢走了")
				return
			var got: Array = []
			for k in ["food", "water", "med", "ammo", "fuel"]:
				if randf() < 0.6:
					var n := randi_range(15, 40) if k == "ammo" else randi_range(2, 6)
					r[k] += n
					got.append("%s +%d" % [D.RES[k].name, n])
			if randf() < 0.4:
				var pid: String = D.random_part()
				var it := {"id": pid, "t": D.clamp_tier(pid, D.roll_tier(main.car.dist / 1000.0, 1, false))}
				main.car.inv.append(it)
				got.append("改装件【%s】" % D.item_name(it))
			main.say("抢到空投！" + "、".join(got))
			sys("【系统】「%s」抢到了空投。" % me, 0.5)
		"coord":
			# 按坐标找到外星坠落舱残骸
			var n := randi_range(2, 6)
			r.alien += n
			r.scrap += randi_range(5, 15)
			main.say("按坐标找到了一块坠落舱残骸：外星晶体 +%d" % n)
			if randf() < 0.5:
				queue(by_id.get(m.get("pid", "")), null, {}, 3.0, {"text": "找到了吧？我就说坐标没错"})

# ---------------- 骗子、铁颅帮 ----------------
func _scammed(m: Dictionary, n: int) -> void:
	var v: Dictionary = by_id.get("v_huang", {})
	main.say("付给%s %d 零件……" % [m.n, n])
	queue(v, null, {}, 1.0, {"text": "收到！马上发货～亲，稍等哦"})
	sys("【系统】「%s」已将你拉黑。" % v.get("name", "黄金眼"), 9.0)
	var exposed: Array = v.lines.get("exposed", ["又一个上当的"])
	for i in 3:
		queue(pick_speaker(), null, {}, 11.0 + i * 2.5, {"text": fill(exposed.pick_random(), v, {})})
	queue(by_id.get("v_qian"), null, {}, 15.0, {"text": me + "，被黄金眼骗了吧？下次来多多杂货铺，童叟无欺"})

# 火拼能不能赢：看车上的火力和开了多远
func _firepower() -> float:
	var p := 0.0
	for w in main.car.weapons:
		p += float(w.def.dmg) * float(w.def.get("count", 1)) / maxf(0.05, float(w.def.gap))
	return p

func _extort_dialog(m: Dictionary) -> void:
	var a: Dictionary = m.act
	if a.get("used", false):
		return
	var r: Dictionary = main.res
	var car: Node3D = main.car
	var km: float = car.dist / 1000.0
	main.ask("雷霸天在频道里点了你的名：交 %d 零件保护费。\n不交的话，铁颅帮的车队会找上门来。" % a.n, [
		["交 %d 零件" % a.n, func():
			if r.scrap < a.n:
				main.say("零件不够 %d" % a.n)
				a.used = true
				_extort_refuse(false)
				return
			a.used = true
			r.scrap -= a.n
			extort_on = false
			heat = 0.0
			main.say("交了 %d 零件保护费给铁颅帮" % a.n)
			queue(by_id.get("v_he"), null, {}, 1.0, {"text": me + "，理性的选择。已登记，本周你是安全的"})
			queue(by_id.get("v_lei"), null, {}, 3.0, {"text": "识相。" + me + "，铁颅帮罩你"})],
		["拒绝", func():
			a.used = true
			_extort_refuse(false)],
		["火拼（消耗 25 弹药）", func():
			if r.ammo < 25 or car.weapons.is_empty():
				main.say("弹药不够或者车上没有武器，打不了")
				a.used = true
				_extort_refuse(false)
				return
			a.used = true
			r.ammo -= 25
			extort_on = false
			var win := randf() < minf(0.85, 0.35 + _firepower() / 300.0 + km / 60.0)
			if win:
				var n := randi_range(25, 55)
				r.scrap += n
				main.say("跟铁颅帮的人火拼，打赢了！缴获零件 +%d" % n)
				queue(by_id.get("v_pao"), null, {}, 1.0, {"text": "……大炮输了？不可能！"})
				queue(by_id.get("v_lei"), null, {}, 3.0, {"text": me + "，你有种。这笔账，铁颅帮记下了"})
				queue(by_id.get("v_zhao"), null, {}, 6.0, {"text": "好样的" + me + "！铁颅帮也不是打不过的！"})
				event("brag", {"who": me}, 3, 0.0)
				heat += 1.0
			else:
				car.take_damage(car.max_hp * 0.3)
				r.scrap = maxf(0.0, r.scrap - 20.0)
				main.say("火拼失败，车被打得千疮百孔，还被抢走了 20 零件")
				queue(by_id.get("v_lei"), null, {}, 1.0, {"text": "不自量力。" + me + "，下次记得交钱"})
				queue(by_id.get("v_lin"), null, {}, 5.0, {"text": me + "，你受伤了吗？有需要跟我说！"})],
	])

func _extort_refuse(silent: bool) -> void:
	extort_on = false
	gang_at = clk + randf_range(20.0, 40.0)   # 过一会儿铁颅帮的车队就到
	queue(by_id.get("v_lei"), null, {}, 1.0, {"text": (me + "，不回话？好，铁颅帮亲自上门") if silent else ("好，" + me + "，你会后悔的")})
	queue(by_id.get("v_pao"), null, {}, 3.0, {"text": "老大，我去！"})
	if randf() < 0.6:
		queue(by_id.get("v_hong"), null, {}, 6.0, {"text": me + "……跑快点，第一车队已经出发了"})
	queue(by_id.get("v_zhao"), null, {}, 8.0, {"text": me + "，别怕！他们来了就打回去，我在频道里给你撑腰"})

func gang_attack() -> void:
	gang_at = -1.0
	heat = 0.0
	main.gang_attack()
	sys("【快讯】铁颅帮的车队袭击了「%s」！" % me, 0.5)
	queue(by_id.get("v_lei"), "raid", {"who": me}, 2.0)

# ---------------- 存档 ----------------
func to_dict() -> Dictionary:
	return {"me": me, "dead": dead, "story": story, "heat": heat, "best": best, "gift_day": gift_day, "msgs": msgs.slice(0, 40), "clk": clk, "gang_at": gang_at}

func from_dict(d: Dictionary) -> void:
	me = d.get("me", me)
	dead = d.get("dead", {})
	story = d.get("story", {})
	heat = d.get("heat", 0.0)
	best = d.get("best", "")
	gift_day = int(d.get("gift_day", -1))
	clk = d.get("clk", 0.0)
	gang_at = d.get("gang_at", -1.0)
	next_idle = clk + 2.0
	next_ev = clk + 40.0
	msgs = Array(d.get("msgs", []))
	for m in msgs:
		if m.has("act"):
			m.act.until = -1.0   # 读档后旧按钮都过期
