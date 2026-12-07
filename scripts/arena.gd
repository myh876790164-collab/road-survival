# 半联机对战：把车存成一小段「对战码」（几百个字），别人拿到后在自己电脑上和这辆车的副本打。
# 不同步、不实时：联网只在「上传」「找对手」时传一次文字，战斗全在本地算。
# 对战码 = "RS1." + base64(压缩过的 JSON)。别人的数据都不可信：进来先过 clean()（不认识的改装件扔掉、品阶等级夹到合理范围）
extends Node

const D = preload("res://scripts/data.gd")
const Vehicles = preload("res://scripts/vehicles.gd")
const VPath = preload("res://scripts/vpath.gd")
const Consist = preload("res://scripts/consist.gd")
const Looks = preload("res://scripts/looks.gd")

const SERVER := "https://road-arena.myh876790164.workers.dev"   # 对战服务器（Cloudflare，2026-12-07 开通）；空 = 只能用对战码。接口说明见 tasks/半联机对战.md
const PATH := "user://arena.json"
const MAX_CODE := 4000        # 对战码最长多少字
const REWARD_PER_DAY := 5     # 每天（现实日期）前几场胜利有物资奖励

# 系统车手：没网、没朋友的对战码时也能打。m = 挂载点: [改装件, 品阶]
const BOTS := [
	{"name": "新手阿宽", "veh": "courier", "look": "m2", "vlv": 1, "m": {"roof_f": ["mg", 1], "front": ["plow", 1]}, "rt": 850},
	{"name": "钉子户老郑", "veh": "pickup", "look": "m5", "vlv": 1, "m": {"roof_f": ["mg", 2], "roof_b": ["nailgun", 2], "front": ["plow", 2]}, "rt": 950},
	{"name": "甜筒小姐", "veh": "icecream", "look": "f3", "vlv": 2, "vpath": "tech", "m": {"roof_f": ["twinmg", 2], "roof_b": ["shotgun", 3], "side_l": ["plate", 2], "side_r": ["plate", 2]}, "rt": 1050},
	{"name": "闪电骑手", "veh": "ebike", "look": "f6", "vlv": 4, "vpath": "tech", "m": {"roof_f": ["tesla", 4], "roof_b": ["mg", 4], "side_l": ["plate", 3], "side_r": ["plate", 3]}, "rt": 1150},
	{"name": "铁胃", "veh": "garbage", "look": "m8", "vlv": 5, "vpath": "bio", "m": {"roof_f": ["acidgland", 4], "roof_m": ["cannon", 3], "side_l": ["plate", 3], "side_r": ["plate", 3], "front": ["plow", 4]}, "rt": 1300},
	{"name": "列车长老周", "veh": "courier", "look": "m10", "vlv": 6, "vpath": "train", "c": [[1, "gun"], [2, "armor"], [3, "pass"]], "m": {"gun1a": ["h_rocket", 4], "gun1b": ["h_aa", 4], "front": ["plow", 4], "roof_f": ["twinmg", 4]}, "rt": 1500},
	{"name": "虫母", "veh": "garbage", "look": "f9", "vlv": 8, "vpath": "bio", "m": {"roof_f": ["bonecannon", 5], "roof_m": ["acidgland", 5], "roof_b": ["acidgland", 5], "side_l": ["plate", 5], "side_r": ["plate", 5], "front": ["plow", 5]}, "rt": 1700},
	{"name": "观星者", "veh": "courier", "look": "f11", "vlv": 10, "vpath": "tech", "m": {"roof_f": ["gravcannon", 6], "roof_m": ["photon", 6], "roof_b": ["photon", 6], "side_l": ["reactive", 5], "side_r": ["reactive", 5]}, "rt": 1950},
]

var main: Node
var url := SERVER
var busy := ""        # 正在等服务器的什么（空 = 没有）
var note := ""        # 界面上显示的最新提示
# 存在本机（不跟存档走：重新开局也在）。uid / key 随机生成，只用来认「这辆车是我上传的」，和真人身份无关
var st := {"uid": "", "key": "", "rt": 1000, "win": 0, "lose": 0, "day": "", "day_n": 0, "foes": [], "net": [], "up": ""}
signal changed

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if main.save_path != main.SAVE_PATH:
		return   # 测试：不读不写正式数据
	if FileAccess.file_exists(PATH):
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary:
			for k in st:
				if not d.has(k):
					continue
				if st[k] is int:
					st[k] = _int(d[k], 0, 1000000, st[k])
				elif typeof(d[k]) == typeof(st[k]):
					st[k] = d[k]

func save() -> void:
	if main.save_path == main.SAVE_PATH:
		var f := FileAccess.open(PATH, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(st))
	changed.emit()

# ================= 车 → 数据 =================
func snap() -> Dictionary:
	var car: Node3D = main.car
	var m := {}
	for k in car.mounts:
		m[k] = [car.mounts[k].id, int(car.mounts[k].t)]
	var c: Array = []
	for x in car.consist:
		c.append([int(x.uid), String(x.type)])
	return clean({"v": 1, "name": main.chat.me, "veh": car.veh_id, "look": car.hero.look, "vlv": car.vlv, "vpath": car.vpath, "m": m, "c": c,
		"trl": car.trailer, "aim": car.aim_bonus(), "rt": st.rt})

static func clean_name(s: String) -> String:
	var o := ""
	for ch in s.strip_edges():
		if ch.unicode_at(0) >= 32 and not (ch in "[]<>{}\\\"") and o.length() < 12:
			o += ch
	return o if o != "" else "无名车手"

static func _int(x, lo: int, hi: int, def: int) -> int:
	return int(clampf(x, lo, hi)) if (x is int or (x is float and is_finite(x))) else def

# 检查 + 修正一份车辆数据；不能用就返回空
static func clean(d) -> Dictionary:
	if not (d is Dictionary) or not (d.get("veh") is String) or not Vehicles.VEH.has(d.veh):
		return {}
	var o := {"v": 1, "name": clean_name(str(d.get("name", ""))), "veh": d.veh, "look": "m1", "vlv": _int(d.get("vlv"), 1, VPath.MAX_LV, 1), "vpath": "",
		"m": {}, "c": [], "trl": "", "aim": 1.0, "rt": _int(d.get("rt"), 0, 4000, 1000)}
	for L in Looks.LOOKS:
		if str(d.get("look", "")) == L.id:
			o.look = L.id
	if o.vlv > 1 and str(d.get("vpath", "")) in VPath.ORDER:
		o.vpath = str(d.vpath)
	else:
		o.vlv = 1
	var a = d.get("aim", 1.0)
	if (a is float or a is int) and is_finite(a):
		o.aim = snappedf(clampf(a, 1.0, 1.69), 0.01)
	var ok: Array = Vehicles.slots(o.veh).keys() + ["engine", "tires", "chassis", "space"]
	if o.vpath == "train" and d.get("c") is Array:
		var used := {}
		for x in d.c:
			if o.c.size() >= Consist.cap(o.vlv):
				break
			if not (x is Array) or x.size() != 2 or not Consist.TYPES.has(str(x[1])):
				continue
			var u := _int(x[0], 0, Consist.MAX, 0)
			var ty := str(x[1])
			if u < 1 or used.has(u) or o.vlv < int(Consist.TYPES[ty].lv):
				continue
			used[u] = true
			o.c.append([u, ty])
			if ty == "gun":
				ok += ["gun%da" % u, "gun%db" % u]
	if o.c.is_empty() and Vehicles.TRAILERS.has(str(d.get("trl", ""))):
		o.trl = str(d.trl)
		if Vehicles.TRAILERS[o.trl].get("gun", false):
			ok.append("trl_roof")
	if d.get("m") is Dictionary:
		for k in d.m:
			var it = d.m[k]
			if not (k in ok) or not (it is Array) or it.size() != 2 or not D.PARTS.has(str(it[0])):
				continue
			var id := str(it[0])
			var p: Dictionary = D.PARTS[id]
			if not D.fits(id, D.SLOTS[k].kind) or (p.has("path") and (p.path != o.vpath or int(p.get("plv", 1)) > o.vlv)):
				continue
			o.m[k] = [id, D.clamp_tier(id, _int(it[1], 1, 6, 1))]
	return o

static func encode(d: Dictionary) -> String:
	return "RS1." + Marshalls.raw_to_base64(JSON.stringify(d).to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE))

static func decode(code: String) -> Dictionary:
	code = code.left(MAX_CODE + 500).strip_edges().replace("\n", "").replace("\r", "").replace(" ", "")
	if not code.begins_with("RS1.") or code.length() > MAX_CODE:
		return {}
	var b64 := code.substr(4)
	if b64.length() % 4 != 0 or RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$").search(b64) == null:
		return {}
	var raw := Marshalls.base64_to_raw(b64)
	if raw.size() < 8 or raw[0] != 0x78:   # 不是压缩数据
		return {}
	raw = raw.decompress_dynamic(20000, FileAccess.COMPRESSION_DEFLATE)
	var js := JSON.new()
	if raw.is_empty() or js.parse(raw.get_string_from_utf8()) != OK:
		return {}
	return clean(js.data)

# ================= 估算实力（和 car.gd 的 apply_mounts 算法一致）=================
# ehp = 算上减伤和护盾能挨多少伤害；dps = 每秒伤害；pw = 战力
static func est(d: Dictionary) -> Dictionary:
	var v: Dictionary = Vehicles.VEH[d.veh]
	var hp: float = v.hp + Vehicles.TRAILERS.get(d.trl, {}).get("hp", 0.0)
	var dr := 0.0
	var sh := 0.0
	var dps := 0.0
	var guns: Array = []
	for k in d.m:
		var p: Dictionary = D.PARTS[d.m[k][0]]
		var mul: float = D.TIERS[d.m[k][1]].mul
		hp += p.get("armor", 0.0) * mul
		dr += p.get("dr", 0.0) * mul
		sh += p.get("shield", 0.0) * mul
		if p.has("weapon"):
			var w: Dictionary = p.weapon
			dps += w.dmg * mul * d.aim * (int(w.get("count", 2)) * 0.7 if w.type == "rocket" else 1.0) / (ceilf(w.gap * 60.0) / 60.0)   # 每秒最多 60 帧，射速按整帧算
			guns.append(p.name)
	var b: Dictionary = VPath.bonus(d.vpath, d.vlv) if d.vpath != "" else {}
	hp *= 1.0 + b.get("hp", 0.0)
	dr += b.get("dr", 0.0)
	sh += b.get("shield", 0.0)
	for c in d.c:
		if c[1] == "armor":
			hp *= 1.1
			dr += 0.04
	var ehp: float = (hp + sh) / maxf(0.3, 1.0 - v.get("armor", 0.0) - minf(dr, 0.6))
	return {"hp": hp, "ehp": ehp, "dps": dps, "guns": guns, "pw": roundi(sqrt(ehp * maxf(dps, 4.0)) * 5.0)}

# 一场大约打 45 秒：双方伤害乘同一个数，强弱对比不变
static func pace(a: Dictionary, b: Dictionary) -> float:
	return clampf((a.ehp + b.ehp) / maxf(8.0, a.dps + b.dps) / 45.0, 0.01, 3.0)

static func car_text(d: Dictionary) -> String:
	var s: String = Vehicles.VEH[d.veh].name
	if d.vpath != "":
		s += " · %s Lv%d" % [VPath.PATHS[d.vpath].nick, d.vlv]
	if not d.c.is_empty():
		s += " · %d 节车厢" % d.c.size()
	elif d.trl != "":
		s += " · " + Vehicles.TRAILERS[d.trl].name
	return s

static func rank_name(rt: int) -> String:
	var n := "见习"
	for e in [[950, "青铜"], [1100, "白银"], [1300, "黄金"], [1500, "铂金"], [1750, "传说"], [2000, "公路之王"]]:
		if rt >= e[0]:
			n = e[1]
	return n

# ================= 对手名单 =================
# [{d 数据, src: code 对战码 / net 联网 / me 自己 / bot 系统车手, i}]
func list() -> Array:
	var a: Array = []
	for i in st.foes.size():
		a.append({"d": decode(str(st.foes[i])), "src": "code", "i": i})
	for i in st.net.size():
		a.append({"d": decode(str(st.net[i])), "src": "net", "i": i})
	for i in BOTS.size():
		a.append({"d": clean(BOTS[i]), "src": "bot", "i": i})
	a.append({"d": mirror(), "src": "me", "i": 0})
	return a.filter(func(x): return not x.d.is_empty())

func mirror() -> Dictionary:
	var me := snap()
	me.name = clean_name("镜像·" + String(me.name))
	return me

func add_code(code: String) -> String:
	var d := decode(code)
	if d.is_empty():
		return "这不是有效的对战码（要以 RS1. 开头，完整复制）"
	var c := encode(d)
	if c in st.foes:
		return "%s 的这辆车已经在名单里了" % d.name
	st.foes.push_front(c)
	if st.foes.size() > 30:
		st.foes.resize(30)
	save()
	return "加入名单：%s 的%s" % [d.name, car_text(d)]

func remove_code(i: int) -> void:
	st.foes.remove_at(i)
	save()

# ================= 打完 =================
# 积分（和下棋的等级分一样）+ 奖励；返回 [[文字, 颜色]]
func settle(foe: Dictionary, src: String, win: bool) -> Array:
	var out: Array = []
	if src == "me":
		return [["和自己的镜像练习：不算积分、没有奖励", "94b0c2"]]
	var fr := clampi(int(foe.rt), st.rt - 400, st.rt + 400)
	var ex := 1.0 / (1.0 + pow(10.0, (fr - st.rt) / 400.0))
	var dl := roundi(32.0 * ((1.0 if win else 0.0) - ex))
	if win:
		dl = maxi(1, dl)
		st.win += 1
	else:
		st.lose += 1
	var r0 := rank_name(st.rt)
	st.rt = maxi(0, st.rt + dl)
	out.append(["积分 %s%d（现在 %d · %s）" % ["+" if dl >= 0 else "", dl, st.rt, rank_name(st.rt)], "ffcd75" if dl >= 0 else "ef7d57"])
	if win and rank_name(st.rt) != r0:
		out.append(["升段：%s！" % rank_name(st.rt), "ffcd75"])
	var today := Time.get_date_string_from_system()
	if st.day != today:
		st.day = today
		st.day_n = 0
	if win and st.day_n < REWARD_PER_DAY:
		st.day_n += 1
		var n := clampi(10 + int(est(foe).pw / 60.0), 10, 60)
		main.res.scrap += n
		main.res.ammo += n
		main.car.add_vxp(30.0 + n)
		out.append(["零件 +%d、弹药 +%d、车辆经验 +%d" % [n, n, 30 + n], "a7f070"])
		out.append(["今天有奖励的胜利：%d / %d" % [st.day_n, REWARD_PER_DAY], "94b0c2"])
	elif win:
		out.append(["今天的物资奖励领完了，明天再来（积分照算）", "94b0c2"])
	save()
	return out

# ================= 联网（只有点按钮时才发请求）=================
func online() -> bool:
	return url != ""

func _ids() -> void:
	if st.uid == "":
		var cr := Crypto.new()
		st.uid = cr.generate_random_bytes(8).hex_encode()
		st.key = cr.generate_random_bytes(16).hex_encode()
		save()

# Windows 的「系统代理」：浏览器会自动用，Godot 不会，所以自己读一下（手机的 VPN 管整个系统，不用管）
# 返回 [地址, 端口]，没开就是空的。每次都重新读：玩家可能中途开关
static func _proxy() -> Array:
	if OS.get_name() != "Windows":
		return []
	var out: Array = []
	if OS.execute("reg", ["query", "HKCU/Software/Microsoft/Windows/CurrentVersion/Internet Settings".replace("/", char(92))], out) != 0 or out.is_empty():
		return []
	return parse_proxy(String(out[0]))

static func parse_proxy(text: String) -> Array:
	var on := RegEx.create_from_string("ProxyEnable[ ]+REG_DWORD[ ]+0x1(?![0-9a-f])").search(text)
	var m := RegEx.create_from_string("ProxyServer[ ]+REG_SZ[ ]+([^ \r\n]+)").search(text)
	if on == null or m == null:
		return []
	var s := m.get_string(1)
	if s.contains("="):   # 各种协议分开写：http=a:1;https=b:2;socks=c:3
		var got := ""
		for e in s.split(";", false):
			if e.begins_with("https="):
				got = e.substr(6)
			elif e.begins_with("http=") and got == "":
				got = e.substr(5)
		s = got
	s = s.trim_prefix("http://").trim_suffix("/")
	var i := s.rfind(":")
	if i < 1 or not s.substr(i + 1).is_valid_int():
		return []
	return [s.left(i), int(s.substr(i + 1))]

func _req(what: String, path: String, body, done: Callable) -> void:
	if busy != "" or not online():
		return
	busy = what
	changed.emit()
	var h := HTTPRequest.new()
	h.timeout = 15.0
	h.body_size_limit = 200000
	add_child(h)
	var px := _proxy()
	if not px.is_empty() and url.begins_with("https://"):
		h.set_https_proxy(px[0], px[1])
	h.request_completed.connect(func(r: int, code: int, _hd: PackedStringArray, data: PackedByteArray):
		busy = ""
		h.queue_free()
		var js := JSON.new()
		if r == HTTPRequest.RESULT_SUCCESS and code == 200 and js.parse(data.get_string_from_utf8()) == OK and js.data is Dictionary:
			done.call(js.data)
		elif code == 429:
			note = "操作太频繁了，过一会儿再试"
		else:
			note = "连不上服务器，请稍后再试（不影响单机和对战码）"
		changed.emit())
	var e := OK
	if body == null:
		e = h.request(url + path)
	else:
		e = h.request(url + path, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body))
	if e != OK:
		busy = ""
		note = "连不上服务器"
		h.queue_free()
		changed.emit()

func upload() -> void:
	_ids()
	var d := snap()
	_req("上传中…", "/car", {"uid": st.uid, "key": st.key, "pw": est(d).pw, "code": encode(d)}, func(_r):
		st.up = Time.get_datetime_string_from_system(false, true).left(16)
		note = "上传好了！别人现在能和你的车对战"
		save())

func take_down() -> void:
	_req("删除中…", "/del", {"uid": st.uid, "key": st.key}, func(_r):
		st.up = ""
		note = "已经从服务器删掉你的车"
		save())

func fetch() -> void:
	_req("找对手…", "/cars?pw=%d&uid=%s" % [est(snap()).pw, st.uid], null, func(r):
		var a: Array = []
		if r.get("cars") is Array:
			for c in r.cars:
				if a.size() < 10 and c is String and not decode(c).is_empty():
					a.append(c)
		st.net = a
		note = "找到 %d 个对手" % a.size() if not a.is_empty() else "还没有别的玩家上传，先和系统车手打吧"
		save())
