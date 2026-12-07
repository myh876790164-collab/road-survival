# 服装（像车辆改装件一样「收集」）：搜建筑、副本、商人那里得到；在衣柜（按 L）里穿上 / 脱下 / 拆掉多余的。
# 人物本身（性别、肤色、长相、发型、胡子、名字）开局定好；身上穿的全是收集来的衣服。
# 图鉴从 24 款人物身上的衣服 + 一些别的颜色自动生成（id 固定，不随存档变）。
# 每件有品阶（颜色同改装件）和 eff（效果）：款式决定加什么，品阶越高加得越多；同一种风格穿够 4 件还有套装效果。
extends RefCounted

const Looks = preload("res://scripts/looks.gd")
const D = preload("res://scripts/data.gd")

# 穿的位置
const SLOTS := ["top", "bot", "shoes", "head", "face", "neck", "ear", "hand"]
const SLOT_NAMES := {"top": "上衣", "bot": "下装", "shoes": "鞋子", "head": "头饰", "face": "眼部", "neck": "颈部", "ear": "耳饰", "hand": "手部"}
const ACC_SLOT := {"goggles": "head", "beret": "head", "cap": "head", "strawhat": "head", "headband": "head", "bandana": "head", "headphones": "head",
	"ribbon": "head", "flower": "head", "hairpin": "head", "sunglasses": "face", "glasses": "face", "visor": "face", "eyepatch": "face",
	"scarf": "neck", "choker": "neck", "tie": "neck", "earring": "ear", "gloves": "hand", "armband": "hand"}
# 品阶（越少见越高）
const STYLE_TIER := {"tee": 1, "tank": 1, "jacket": 2, "hoodie": 2, "coat": 2, "suit": 3, "labcoat": 3, "sailor": 3, "robe": 3, "qipao": 4, "idol": 4, "armor": 4,
	"pants": 1, "shorts": 1, "overalls": 2, "skirt": 2, "longskirt": 3,
	"scarf": 1, "cap": 1, "headband": 1, "bandana": 1, "glasses": 1, "sunglasses": 2, "beret": 2, "gloves": 2, "armband": 2, "tie": 2, "earring": 2,
	"goggles": 3, "headphones": 3, "eyepatch": 3, "choker": 3, "ribbon": 3, "flower": 3, "strawhat": 2, "visor": 4, "hairpin": 4}
# 风格标签：决定在哪种建筑里能找到
const STYLE_TAGS := {"tee": ["casual"], "tank": ["casual"], "jacket": ["casual", "work"], "hoodie": ["casual", "stage"], "coat": ["casual", "mil"],
	"suit": ["fancy"], "labcoat": ["med", "sci"], "sailor": ["stage", "fancy"], "robe": ["fancy"], "qipao": ["fancy"], "idol": ["stage"], "armor": ["mil"],
	"pants": ["casual", "work", "mil"], "shorts": ["casual"], "overalls": ["work"], "skirt": ["fancy", "casual"], "longskirt": ["fancy"],
	"shoes": ["casual", "work", "mil", "fancy", "stage", "med", "sci"],   # 鞋子哪种套装都能凑
	"goggles": ["work", "sci"], "sunglasses": ["casual", "stage"], "glasses": ["med", "sci", "casual"], "visor": ["sci", "stage"], "eyepatch": ["mil"],
	"beret": ["mil"], "cap": ["casual", "work"], "strawhat": ["work"], "headband": ["casual"], "bandana": ["casual", "mil"], "headphones": ["stage", "sci"],
	"earring": ["fancy"], "ribbon": ["fancy", "stage"], "flower": ["fancy"], "hairpin": ["fancy"], "scarf": ["casual"], "choker": ["stage"], "tie": ["fancy"],
	"gloves": ["work", "mil", "sci"], "armband": ["mil", "med"]}
# 建筑里能找到哪些风格的衣服
const BUILDING_TAGS := {"gas": ["casual"], "shack": ["casual"], "market": ["casual", "fancy", "stage"], "pharmacy": ["med"], "garage": ["work"],
	"farm": ["work", "casual"], "rv": ["casual"], "furnstore": ["fancy"], "electro": ["stage", "sci"], "junkyard": ["work"], "police": ["mil"],
	"factory": ["work"], "camp": ["casual", "mil"], "military": ["mil"], "lab": ["med", "sci"], "pod": ["sci"]}
const CHANCE := 0.3   # 搜一次建筑找到衣服的概率
const COLOR_NAMES := {"f4f4f4": "白", "c8c4bc": "灰白", "566c86": "灰蓝", "333c57": "深灰蓝", "1a1c2c": "黑", "29366f": "藏青", "3b5dc9": "宝蓝",
	"41a6f6": "天蓝", "73eff7": "荧光青", "2f7f6a": "墨绿", "4c5a36": "军绿", "a7f070": "荧光绿", "ffcd75": "奶黄", "e8c25a": "金", "c4a27a": "卡其",
	"8f6a42": "棕", "5a4a3a": "深棕", "ef7d57": "橙", "b13e53": "酒红", "e04f8f": "玫红", "c27bd6": "紫", "5d275d": "深紫", "e23b3b": "大红"}

# ---------------- 效果 ----------------
# 款式 → 加什么（可以加两样）
const EFF_STYLE := {"tee": ["fun"], "tank": ["walk"], "jacket": ["armor"], "hoodie": ["energy"], "coat": ["rad"], "suit": ["luck"],
	"labcoat": ["regen"], "sailor": ["fun"], "robe": ["energy"], "qipao": ["luck"], "idol": ["fun"], "armor": ["armor", "hp"],
	"pants": ["armor"], "shorts": ["walk"], "overalls": ["search"], "skirt": ["fun"], "longskirt": ["luck"],
	"shoes": ["walk"],
	"goggles": ["rad"], "beret": ["dmg"], "cap": ["search"], "strawhat": ["hunger"], "headband": ["atk"], "bandana": ["rad"],
	"headphones": ["fun"], "ribbon": ["fun"], "flower": ["fun"], "hairpin": ["luck"], "sunglasses": ["dmg"], "glasses": ["search"],
	"visor": ["dmg", "atk"], "eyepatch": ["dmg"], "scarf": ["rad"], "choker": ["atk"], "tie": ["luck"], "earring": ["luck"],
	"gloves": ["atk"], "armband": ["armor"]}
# 每一品阶加多少（上衣是主件，再 ×1.5）
const EFF_UNIT := {"armor": 0.02, "hp": 5.0, "walk": 0.03, "rad": 0.05, "regen": 0.5, "dmg": 0.04, "atk": 0.04,
	"search": 0.03, "luck": 0.03, "hunger": 0.04, "energy": 0.04, "fun": 0.04, "research": 0.0}
# 名字、显示方式（pct = 百分比；less = 「掉得慢」；num = 数字）
const EFF_NAMES := {"armor": ["减伤", "pct"], "hp": ["血量上限", "num"], "walk": ["走路速度", "pct"], "rad": ["防辐射 / 冻伤", "pct"],
	"regen": ["每分钟回血", "num"], "dmg": ["随身武器伤害", "pct"], "atk": ["攻击速度", "pct"], "search": ["搜建筑速度", "pct"],
	"luck": ["搜到的东西", "pct"], "hunger": ["饿得慢", "less"], "energy": ["困得慢", "less"], "fun": ["心情掉得慢", "less"],
	"research": ["研究速度", "pct"]}
const EFF_ORDER := ["armor", "hp", "regen", "rad", "dmg", "atk", "walk", "search", "luck", "research", "hunger", "energy", "fun"]
# 上限（衣服加起来最多这么多）
const EFF_CAP := {"armor": 0.3, "rad": 0.6, "walk": 0.6, "search": 0.5, "luck": 0.5, "hunger": 0.6, "energy": 0.6, "fun": 0.6, "dmg": 1.0, "atk": 1.0}
# 套装：同一种风格穿够 SET_NEED 件
const SET_NEED := 4
const SETS := {"casual": {"n": "休闲套装", "eff": {"fun": 0.15, "energy": 0.1}},
	"work": {"n": "工装套装", "eff": {"search": 0.15, "luck": 0.1}},
	"mil": {"n": "战术套装", "eff": {"armor": 0.08, "dmg": 0.15}},
	"fancy": {"n": "体面套装", "eff": {"luck": 0.2}},
	"stage": {"n": "舞台套装", "eff": {"fun": 0.25}},
	"med": {"n": "医护套装", "eff": {"regen": 3.0}},
	"sci": {"n": "科研套装", "eff": {"research": 0.25}}}
const SET_ORDER := ["casual", "work", "mil", "fancy", "stage", "med", "sci"]

static func _item_eff(it: Dictionary) -> Dictionary:
	var key: String = "shoes" if it.slot == "shoes" else String(it.get("style", it.get("kind", "")))
	var e := {}
	for k in EFF_STYLE.get(key, []):
		e[k] = EFF_UNIT[k] * float(it.tier) * (1.5 if it.slot == "top" else 1.0)
	return e

# 身上这些衣服加起来的效果（含套装），另外 "_sets" = 凑齐的套装名字
static func effects(wear: Dictionary) -> Dictionary:
	_build()
	var e := {}
	var cnt := {}
	for s in wear:
		var it := get_item(String(wear[s]))
		if it.is_empty():
			continue
		for k in it.eff:
			e[k] = float(e.get(k, 0.0)) + float(it.eff[k])
		for tg in it.tags:
			cnt[tg] = int(cnt.get(tg, 0)) + 1
	var sets: Array = []
	for tg in SET_ORDER:
		if int(cnt.get(tg, 0)) >= SET_NEED:
			sets.append(SETS[tg].n)
			for k in SETS[tg].eff:
				e[k] = float(e.get(k, 0.0)) + float(SETS[tg].eff[k])
	for k in EFF_CAP:
		if e.has(k):
			e[k] = minf(float(e[k]), float(EFF_CAP[k]))
	e["_sets"] = sets
	e["_count"] = cnt
	return e

static func eff_text(e: Dictionary) -> String:
	var a: Array = []
	for k in EFF_ORDER:
		var v: float = float(e.get(k, 0.0))
		if v <= 0.0:
			continue
		var nm: Array = EFF_NAMES[k]
		match nm[1]:
			"pct":
				a.append("%s +%d%%" % [nm[0], roundi(v * 100.0)])
			"less":
				a.append("%s %d%%" % [nm[0], roundi(v * 100.0)])
			_:
				a.append("%s +%s" % [nm[0], ("%.1f" % v) if v < 10.0 and absf(v - roundf(v)) > 0.01 else str(roundi(v))])
	return "、".join(a)

# 套装进度（给衣柜显示）：每种风格现在穿了几件
static func set_text(wear: Dictionary) -> String:
	var cnt: Dictionary = effects(wear)._count
	var a: Array = []
	var order: Array = SET_ORDER.duplicate()
	order.sort_custom(func(x, y): return int(cnt.get(x, 0)) > int(cnt.get(y, 0)))   # 凑得最多的排前面
	for tg in order:
		var n: int = int(cnt.get(tg, 0))
		if n <= 0:
			continue
		var S: Dictionary = SETS[tg]
		a.append("%s %s %d/%d（%s）" % ["✔" if n >= SET_NEED else "·", S.n, mini(n, SET_NEED), SET_NEED, eff_text(S.eff)])
	return "\n".join(a)

static var _all := {}
static var _order: Array = []

static func _cname(hex: String) -> String:
	if COLOR_NAMES.has(hex):
		return COLOR_NAMES[hex]
	var c := Color(hex)
	var best := ""
	var bd := 99.0
	for k in COLOR_NAMES:
		var o := Color(k)
		var d := Vector3(c.r - o.r, c.g - o.g, c.b - o.b).length()
		if d < bd:
			bd = d
			best = COLOR_NAMES[k]
	return best

static func _pair_name(list: Array, key: String) -> String:
	for p in list:
		if p[0] == key:
			return p[1]
	return key

static func _add(it: Dictionary) -> void:
	if _all.has(it.id):
		return
	it.eff = _item_eff(it)
	_all[it.id] = it
	_order.append(it.id)

static func _top(style: String, tc: String, t2: String, bump := 0) -> String:
	var id := "top_%s_%s" % [style, tc]
	_add({"id": id, "slot": "top", "style": style, "tc": tc, "t2": t2, "tier": mini(5, STYLE_TIER.get(style, 1) + bump),
		"name": _cname(tc) + _pair_name(Looks.TOPS, style), "tags": STYLE_TAGS.get(style, ["casual"])})
	return id

static func _bot(style: String, bc: String, bump := 0) -> String:
	var id := "bot_%s_%s" % [style, bc]
	_add({"id": id, "slot": "bot", "style": style, "bc": bc, "tier": mini(5, STYLE_TIER.get(style, 1) + bump),
		"name": _cname(bc) + _pair_name(Looks.BOTS, style), "tags": STYLE_TAGS.get(style, ["casual"])})
	return id

static func _shoes(sc: String, bump := 0) -> String:
	var id := "shoes_%s" % sc
	_add({"id": id, "slot": "shoes", "sc": sc, "tier": 1 + bump, "name": _cname(sc) + "色鞋子", "tags": STYLE_TAGS.shoes})
	return id

static func _acc(kind: String, col: String, bump := 0) -> String:
	var id := "acc_%s_%s" % [kind, col]
	var nm := ""
	for a in Looks.ACCS:
		if a[0] == kind:
			nm = a[1]
	_add({"id": id, "slot": ACC_SLOT[kind], "kind": kind, "col": col, "tier": mini(5, STYLE_TIER.get(kind, 1) + bump),
		"name": _cname(col) + nm, "tags": STYLE_TAGS.get(kind, ["casual"])})
	return id

static func _build() -> void:
	if not _all.is_empty():
		return
	for L in Looks.LOOKS:
		_top(L.top, L.tc, L.t2)
		_bot(L.bot, L.bc)
		_shoes(L.sc)
		for a in L.acc:
			if ACC_SLOT.has(a[0]):
				_acc(a[0], a[1])
	# 再加一些别的颜色（稍微少见一点）
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261204
	var cols: Array = Looks.COLORS
	for p in Looks.TOPS:
		for k in 2:
			_top(p[0], cols[rng.randi() % cols.size()], cols[rng.randi() % cols.size()], 1)
	for p in Looks.BOTS:
		for k in 2:
			_bot(p[0], cols[rng.randi() % cols.size()], 1)
	for k in 5:
		_shoes(cols[rng.randi() % cols.size()], 1)
	for a in Looks.ACCS:
		if ACC_SLOT.has(a[0]):
			_acc(a[0], cols[rng.randi() % cols.size()], 1)

static func all_ids() -> Array:
	_build()
	return _order

static func get_item(id: String) -> Dictionary:
	_build()
	return _all.get(id, {})

static func has(id: String) -> bool:
	_build()
	return _all.has(id)

# 一个人物开局身上穿的
static func default_wear(look_id: String) -> Dictionary:
	_build()
	var L := Looks.get_look(look_id)
	var w := {"top": "top_%s_%s" % [L.top, L.tc], "bot": "bot_%s_%s" % [L.bot, L.bc], "shoes": "shoes_%s" % L.sc}
	for a in L.acc:
		if ACC_SLOT.has(a[0]):
			w[ACC_SLOT[a[0]]] = "acc_%s_%s" % [a[0], a[1]]
	return w

# 人物穿上这些衣服后的样子（给 looks.build 用）；没穿的位置用最朴素的旧衣服
static func dress(look_id: String, wear: Dictionary) -> Dictionary:
	_build()
	var L: Dictionary = Looks.get_look(look_id).duplicate(true)
	L.top = "tee"
	L.tc = "a09888"
	L.t2 = "a09888"
	L.bot = "pants"
	L.bc = "5a4a3a"
	L.sc = "3a2a22"
	var acc: Array = []
	for a in Looks.get_look(look_id).acc:
		if not ACC_SLOT.has(a[0]):   # 胡子是人物自己的，不是衣服
			acc.append(a.duplicate())
	for s in wear:
		var it := get_item(String(wear[s]))
		if it.is_empty():
			continue
		match it.slot:
			"top":
				L.top = it.style
				L.tc = it.tc
				L.t2 = it.t2
			"bot":
				L.bot = it.style
				L.bc = it.bc
			"shoes":
				L.sc = it.sc
			_:
				acc.append([it.kind, it.col])
	L.acc = acc
	return L

# 在某种建筑里搜到一件衣服（品阶按里程随机，和改装件一样越往后越好）；没有就返回 ""
static func roll(building: String, km: float, bonus := 0) -> String:
	_build()
	var tags: Array = BUILDING_TAGS.get(building, ["casual"])
	var t := clampi(D.roll_tier(km, bonus, false), 1, 5)
	var pool: Array = []
	for dt in [0, 1, -1, 2, -2, 3, -3, 4]:
		for id in _order:
			var it: Dictionary = _all[id]
			if it.tier != t + dt:
				continue
			for tg in it.tags:
				if tg in tags:
					pool.append(id)
					break
		if not pool.is_empty():
			break
	return "" if pool.is_empty() else pool.pick_random()

static func scrap_value(id: String) -> int:
	return 2 + int(get_item(id).get("tier", 1)) * 2

static func desc(id: String) -> String:
	var it := get_item(id)
	if it.is_empty():
		return ""
	var tg: Array = []
	for t in it.tags:
		tg.append(String(SETS[t].n).substr(0, 2))
	return "%s · %s · %s\n风格：%s" % [D.TIERS[it.tier].name, SLOT_NAMES[it.slot], eff_text(it.eff), "、".join(tg)]
