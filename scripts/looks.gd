# 角色形象（照网页版 js/avatar.js 的 AV_LOOKS）：男女各 12 款。开局在开始界面选好人物；游戏里只能换收集到的衣服（clothes.gd）。
# build() 把一款形象搭成低多边形小人（主角用；朝 +X，脚底在原点，身高约 1.6 米）
# icon() 画一个像素头像（聊天室、选形象界面用），按形象缓存
extends RefCounted

const LP = preload("res://scripts/lp.gd")

const SKIN := {"light": "f8dcc4", "fair": "f2d0a9", "tan": "d9a77c", "brown": "b07a52", "dark": "7a4e35"}
# hair 发型 · hc 发色 · top 上衣 · tc / t2 上衣主色 / 副色 · bot 下装 · bc 下装色 · sc 鞋色 · acc 配饰 [种类, 颜色]
const LOOKS := [
	{"id": "m1", "n": "废土拾荒者", "sex": "m", "skin": "fair", "hair": "messy", "hc": "3a2a22", "top": "jacket", "tc": "8f6a42", "t2": "566c86", "bot": "pants", "bc": "4a4a55", "sc": "3a2a22", "acc": [["goggles", "73eff7"], ["scarf", "b13e53"]]},
	{"id": "m2", "n": "机车骑手", "sex": "m", "skin": "fair", "hair": "slick", "hc": "1a1c2c", "top": "jacket", "tc": "262b44", "t2": "b13e53", "bot": "pants", "bc": "333c57", "sc": "1a1c2c", "acc": [["sunglasses", "1a1c2c"], ["gloves", "1a1c2c"]]},
	{"id": "m3", "n": "特种兵", "sex": "m", "skin": "tan", "hair": "buzz", "hc": "4a2f1d", "top": "armor", "tc": "4c5a36", "t2": "6e7d4a", "bot": "pants", "bc": "4c5a36", "sc": "2a2a33", "acc": [["beret", "3b4a2a"], ["gloves", "3b3b2a"]]},
	{"id": "m4", "n": "外科医生", "sex": "m", "skin": "light", "hair": "short", "hc": "2a1d14", "top": "labcoat", "tc": "f4f4f4", "t2": "41a6f6", "bot": "pants", "bc": "29366f", "sc": "e8e4d8", "acc": [["glasses", "333c57"]]},
	{"id": "m5", "n": "高中生", "sex": "m", "skin": "fair", "hair": "short", "hc": "1a1c2c", "top": "suit", "tc": "29366f", "t2": "f4f4f4", "bot": "pants", "bc": "29366f", "sc": "3a2a22", "acc": [["tie", "b13e53"]]},
	{"id": "m6", "n": "朋克乐手", "sex": "m", "skin": "fair", "hair": "mohawk", "hc": "e04f8f", "top": "jacket", "tc": "1a1c2c", "t2": "f4f4f4", "bot": "pants", "bc": "3b5dc9", "sc": "1a1c2c", "acc": [["earring", "ffcd75"], ["choker", "94b0c2"]]},
	{"id": "m7", "n": "西装精英", "sex": "m", "skin": "light", "hair": "slick", "hc": "2a1d14", "top": "suit", "tc": "333c57", "t2": "f4f4f4", "bot": "pants", "bc": "333c57", "sc": "1a1c2c", "acc": [["tie", "ffcd75"], ["glasses", "1a1c2c"]]},
	{"id": "m8", "n": "农场主", "sex": "m", "skin": "tan", "hair": "short", "hc": "6e4a2e", "top": "tee", "tc": "b13e53", "t2": "f4f4f4", "bot": "overalls", "bc": "3b5dc9", "sc": "6e4a2e", "acc": [["strawhat", "e4c9a0"], ["beard", "6e4a2e"]]},
	{"id": "m9", "n": "赛博黑客", "sex": "m", "skin": "fair", "hair": "messy", "hc": "73eff7", "top": "hoodie", "tc": "262b44", "t2": "73eff7", "bot": "pants", "bc": "1a1c2c", "sc": "73eff7", "acc": [["visor", "73eff7"]]},
	{"id": "m10", "n": "江湖侠客", "sex": "m", "skin": "fair", "hair": "topknot", "hc": "1a1c2c", "top": "robe", "tc": "3e5a8a", "t2": "ffcd75", "bot": "pants", "bc": "2a3a5a", "sc": "1a1c2c", "acc": [["headband", "b13e53"]]},
	{"id": "m11", "n": "独眼老兵", "sex": "m", "skin": "tan", "hair": "buzz", "hc": "d8d8d8", "top": "coat", "tc": "5a4a3a", "t2": "94b0c2", "bot": "pants", "bc": "3b3b44", "sc": "2a2a33", "acc": [["beard", "d8d8d8"], ["eyepatch", "1a1c2c"]]},
	{"id": "m12", "n": "篮球少年", "sex": "m", "skin": "brown", "hair": "curly", "hc": "1a1c2c", "top": "tank", "tc": "ef7d57", "t2": "f4f4f4", "bot": "shorts", "bc": "ef7d57", "sc": "f4f4f4", "acc": [["headband", "f4f4f4"]]},
	{"id": "f1", "n": "废土游侠", "sex": "f", "skin": "fair", "hair": "ponytail", "hc": "6e4a2e", "top": "jacket", "tc": "a8794f", "t2": "333c57", "bot": "pants", "bc": "4a4a55", "sc": "3a2a22", "acc": [["bandana", "b13e53"], ["gloves", "6e4a2e"]]},
	{"id": "f2", "n": "机车甜心", "sex": "f", "skin": "light", "hair": "long", "hc": "e8c25a", "top": "jacket", "tc": "b13e53", "t2": "1a1c2c", "bot": "pants", "bc": "1a1c2c", "sc": "1a1c2c", "acc": [["sunglasses", "1a1c2c"], ["earring", "ffcd75"]]},
	{"id": "f3", "n": "战地军医", "sex": "f", "skin": "fair", "hair": "bun", "hc": "3a2a22", "top": "armor", "tc": "4c5a36", "t2": "e8e4d8", "bot": "pants", "bc": "4c5a36", "sc": "2a2a33", "acc": [["armband", "e23b3b"]]},
	{"id": "f4", "n": "白衣医生", "sex": "f", "skin": "light", "hair": "bob", "hc": "2a1d14", "top": "labcoat", "tc": "f4f4f4", "t2": "73b8d8", "bot": "skirt", "bc": "333c57", "sc": "1a1c2c", "acc": [["glasses", "5d275d"]]},
	{"id": "f5", "n": "水手服少女", "sex": "f", "skin": "fair", "hair": "twintail", "hc": "1a1c2c", "top": "sailor", "tc": "f4f4f4", "t2": "29366f", "bot": "skirt", "bc": "29366f", "sc": "3a2a22", "acc": [["ribbon", "b13e53"]]},
	{"id": "f6", "n": "朋克少女", "sex": "f", "skin": "fair", "hair": "bob", "hc": "c27bd6", "top": "jacket", "tc": "1a1c2c", "t2": "e04f8f", "bot": "skirt", "bc": "262b44", "sc": "1a1c2c", "acc": [["headphones", "e04f8f"], ["choker", "1a1c2c"]]},
	{"id": "f7", "n": "职场精英", "sex": "f", "skin": "light", "hair": "long", "hc": "3a2a22", "top": "suit", "tc": "566c86", "t2": "f4f4f4", "bot": "skirt", "bc": "566c86", "sc": "1a1c2c", "acc": [["earring", "f4f4f4"]]},
	{"id": "f8", "n": "农场姑娘", "sex": "f", "skin": "tan", "hair": "braid", "hc": "a0603a", "top": "tee", "tc": "f4f4f4", "t2": "f4f4f4", "bot": "overalls", "bc": "3b5dc9", "sc": "6e4a2e", "acc": [["strawhat", "e4c9a0"], ["flower", "ef7d57"]]},
	{"id": "f9", "n": "赛博歌姬", "sex": "f", "skin": "fair", "hair": "twintail", "hc": "73eff7", "top": "idol", "tc": "262b44", "t2": "e04f8f", "bot": "skirt", "bc": "e04f8f", "sc": "f4f4f4", "acc": [["headphones", "73eff7"]]},
	{"id": "f10", "n": "江湖侠女", "sex": "f", "skin": "fair", "hair": "long", "hc": "1a1c2c", "top": "robe", "tc": "b13e53", "t2": "ffcd75", "bot": "longskirt", "bc": "8a2f40", "sc": "1a1c2c", "acc": [["hairpin", "ffcd75"]]},
	{"id": "f11", "n": "民国旗袍", "sex": "f", "skin": "light", "hair": "bun", "hc": "1a1c2c", "top": "qipao", "tc": "2f7f6a", "t2": "ffcd75", "bot": "qipao", "bc": "2f7f6a", "sc": "1a1c2c", "acc": [["flower", "e23b3b"], ["earring", "f4f4f4"]]},
	{"id": "f12", "n": "荒野探险家", "sex": "f", "skin": "tan", "hair": "ponytail", "hc": "3a2a22", "top": "jacket", "tc": "c4a27a", "t2": "f4f4f4", "bot": "shorts", "bc": "8f6a42", "sc": "5a3e28", "acc": [["cap", "a3804f"]]},
]

const NAME_A := ["夜行", "孤狼", "白鸦", "铁锤", "荒原", "烈火", "寒星", "流浪", "黎明", "风暴", "月影", "赤狐", "青山", "北风", "小满", "阿飞", "老K", "橘子"]
const NAME_B := ["", "", "者", "客", "君", "酱", "侠", "号", "哥", "姐", "仔"]

static func random_name() -> String:
	return NAME_A.pick_random() + NAME_B.pick_random() + (str(randi_range(10, 99)) if randf() < 0.4 else "")

# ================= 衣服的种类、名字、颜色（衣服本身是收集来的，见 clothes.gd） =================
const TOPS := [["jacket", "夹克"], ["tee", "T 恤"], ["tank", "背心"], ["hoodie", "卫衣"], ["suit", "西装"], ["labcoat", "白大褂"],
	["coat", "长大衣"], ["armor", "战术背心"], ["robe", "长袍"], ["sailor", "水手服"], ["idol", "演出服"], ["qipao", "旗袍上衣"]]
const BOTS := [["pants", "长裤"], ["shorts", "短裤"], ["skirt", "短裙"], ["longskirt", "长裙"], ["overalls", "背带裤"], ["qipao", "旗袍裙"]]
const HAIRS := [["short", "短发"], ["messy", "乱发"], ["slick", "背头"], ["buzz", "寸头"], ["mohawk", "莫西干"], ["curly", "卷发"], ["topknot", "发髻"],
	["ponytail", "马尾"], ["long", "长发"], ["twintail", "双马尾"], ["bun", "丸子头"], ["bob", "波波头"], ["braid", "麻花辫"]]
# 配饰：种类、名字、默认颜色（最多戴 3 件）
const ACCS := [["goggles", "护目镜", "73eff7"], ["sunglasses", "墨镜", "1a1c2c"], ["glasses", "眼镜", "333c57"], ["visor", "电子目镜", "73eff7"],
	["eyepatch", "眼罩", "1a1c2c"], ["beard", "胡子", "3a2a22"], ["beret", "贝雷帽", "3b4a2a"], ["cap", "鸭舌帽", "a3804f"], ["strawhat", "草帽", "e4c9a0"],
	["headband", "发带", "b13e53"], ["bandana", "头巾", "b13e53"], ["headphones", "耳机", "e04f8f"], ["earring", "耳环", "ffcd75"], ["ribbon", "蝴蝶结", "b13e53"],
	["flower", "头花", "ef7d57"], ["hairpin", "发簪", "ffcd75"], ["scarf", "围巾", "b13e53"], ["choker", "颈圈", "1a1c2c"], ["tie", "领带", "b13e53"],
	["gloves", "手套", "3a2a22"], ["armband", "袖标", "e23b3b"]]
const MAX_ACC := 3
const COLORS := ["f4f4f4", "c8c4bc", "566c86", "333c57", "1a1c2c", "29366f", "3b5dc9", "41a6f6", "73eff7", "2f7f6a", "4c5a36", "a7f070",
	"ffcd75", "e8c25a", "c4a27a", "8f6a42", "5a4a3a", "ef7d57", "b13e53", "e04f8f", "c27bd6", "5d275d"]

static func get_look(id: String) -> Dictionary:
	for l in LOOKS:
		if l.id == id:
			return l
	return LOOKS[0]

# 聊天室里的人：按名字固定分一款（重要角色也一样）
static func for_person(pid: String) -> String:
	return LOOKS[absi(pid.hash()) % LOOKS.size()].id

static func acc(L: Dictionary, k: String) -> String:
	for a in L.acc:
		if a[0] == k:
			return a[1]
	return ""

static func _c(s: String) -> Color:
	return Color(s)

# ================= 3D 小人 =================
# 返回 {legs: [右, 左], arms: [右, 左], head: 头}；骨架和原来主角一样（腿挂在 0.62 高，胳膊挂在 1.12 高）
static func build(root: Node3D, L: Dictionary) -> Dictionary:
	var f: bool = L.sex == "f"
	var skin := _c(SKIN[L.skin])
	var tc := _c(L.tc)
	var t2 := _c(L.t2)
	var bc := _c(L.bc)
	var sc := _c(L.sc)
	var hc := _c(L.hc)
	var top: String = L.top
	var bot: String = L.bot
	var bare_legs: bool = bot in ["skirt", "shorts"]
	# ---- 腿 ----
	var legs: Array = []
	for z in [0.09, -0.09]:
		var lg := LP.limb(root, Vector3(0, 0.62, z), Vector3(0.14, 0.6, 0.14), skin if bot == "skirt" else bc)
		if bot == "shorts":
			LP.box(lg, Vector3(0.13, 0.3, 0.13), Vector3(0, -0.45, 0), skin)
		LP.box(lg, Vector3(0.2, 0.08, 0.15), Vector3(0.03, -0.58, 0), sc)   # 鞋
		legs.append(lg)
	# ---- 下装：裙子、背带裤 ----
	match bot:
		"skirt":
			LP.cyl(root, 0.2, 0.3, Vector3(0, 0.58, 0), bc, Vector3.ZERO, 8, 0.15)
		"longskirt", "qipao":
			LP.cyl(root, 0.22, 0.55, Vector3(0, 0.42, 0), bc, Vector3.ZERO, 8, 0.15)
		"overalls":
			LP.box(root, Vector3(0.05, 0.22, 0.24), Vector3(0.125, 0.98, 0), bc)   # 胸前的背带
			for z in [0.09, -0.09]:
				LP.box(root, Vector3(0.26, 0.04, 0.04), Vector3(0, 1.12, z), bc)
	# ---- 上衣 ----
	var tw := 0.36 if f else 0.4
	LP.box(root, Vector3(0.24, 0.55, tw), Vector3(0, 0.9, 0), tc)
	match top:
		"jacket":
			LP.box(root, Vector3(0.02, 0.5, 0.1), Vector3(0.125, 0.9, 0), t2)   # 里面的衣服
			LP.box(root, Vector3(0.26, 0.06, tw + 0.02), Vector3(0, 1.14, 0), tc.darkened(0.2))   # 领子
		"tee", "tank":
			LP.box(root, Vector3(0.02, 0.08, 0.14), Vector3(0.125, 1.1, 0), skin)   # 领口
		"hoodie":
			LP.box(root, Vector3(0.12, 0.26, 0.3), Vector3(-0.16, 1.28, 0), tc.darkened(0.15))   # 帽兜
			for z in [0.05, -0.05]:
				LP.box(root, Vector3(0.02, 0.18, 0.02), Vector3(0.125, 1.0, z), t2)
		"suit":
			LP.box(root, Vector3(0.02, 0.4, 0.12), Vector3(0.125, 0.95, 0), t2)
		"labcoat", "coat":
			LP.box(root, Vector3(0.25, 0.45, tw + 0.02), Vector3(0, 0.5, 0), tc)   # 长下摆
			LP.box(root, Vector3(0.02, 0.45, 0.1), Vector3(0.125, 0.95, 0), t2)
		"armor":
			LP.box(root, Vector3(0.3, 0.42, tw + 0.04), Vector3(0, 0.92, 0), tc.lightened(0.05))   # 战术背心
			for z in [0.1, -0.1]:
				LP.box(root, Vector3(0.04, 0.1, 0.1), Vector3(0.16, 0.82, z), t2)
		"robe":
			LP.box(root, Vector3(0.25, 0.4, tw + 0.02), Vector3(0, 0.45, 0), tc)
			LP.box(root, Vector3(0.26, 0.06, tw + 0.03), Vector3(0, 0.72, 0), t2)   # 腰带
			LP.box(root, Vector3(0.02, 0.3, 0.06), Vector3(0.125, 1.0, 0.04), t2, Vector3(0.5, 0, 0))   # 交领
		"sailor":
			LP.box(root, Vector3(0.12, 0.08, tw + 0.04), Vector3(-0.08, 1.13, 0), t2)   # 水手领
			LP.box(root, Vector3(0.02, 0.06, tw - 0.1), Vector3(0.125, 1.1, 0), t2)
		"idol":
			LP.box(root, Vector3(0.26, 0.06, tw + 0.04), Vector3(0, 0.66, 0), t2)
			LP.box(root, Vector3(0.02, 0.2, 0.08), Vector3(0.125, 1.0, 0), t2)
		"qipao":
			LP.box(root, Vector3(0.26, 0.05, 0.16), Vector3(0.0, 1.15, 0), t2)
			LP.box(root, Vector3(0.02, 0.06, 0.12), Vector3(0.125, 1.05, 0.06), t2, Vector3(0.6, 0, 0))
	if f and not (top in ["armor"]):
		LP.box(root, Vector3(0.05, 0.1, tw - 0.12), Vector3(0.12, 1.0, 0), tc.lightened(0.05))
	# ---- 胳膊 ----
	var arms: Array = []
	var gl := acc(L, "gloves")
	for z in [0.26 if not f else 0.24, -0.26 if not f else -0.24]:
		var sleeve := skin if top == "tank" else tc
		var a := LP.limb(root, Vector3(0, 1.12, z), Vector3(0.11, 0.5, 0.11), sleeve)
		if top == "tee":
			LP.box(a, Vector3(0.1, 0.32, 0.1), Vector3(0, -0.32, 0), skin)
		LP.box(a, Vector3(0.1, 0.1, 0.1), Vector3(0, -0.52, 0), _c(gl) if gl != "" else skin)   # 手
		if top in ["robe", "labcoat"]:
			LP.box(a, Vector3(0.14, 0.08, 0.14), Vector3(0, -0.44, 0), t2 if top == "robe" else tc.darkened(0.05))   # 袖口
		arms.append(a)
	if acc(L, "armband") != "":
		LP.box(arms[1], Vector3(0.12, 0.08, 0.12), Vector3(0, -0.12, 0), _c(acc(L, "armband")))
	# ---- 头 ----
	var head := Node3D.new()
	head.position = Vector3(0, 1.36, 0)
	root.add_child(head)
	LP.box(root, Vector3(0.1, 0.08, 0.1), Vector3(0, 1.2, 0), skin)   # 脖子
	LP.box(head, Vector3(0.28, 0.3, 0.28), Vector3.ZERO, skin)
	var eye := Color("2a1a10")
	for z in [0.07, -0.07]:
		LP.box(head, Vector3(0.03, 0.04, 0.05), Vector3(0.14, 0.04, z), eye)
	LP.box(head, Vector3(0.02, 0.02, 0.07), Vector3(0.14, -0.08, 0), skin.darkened(0.3))   # 嘴
	_hair(head, L.hair, hc, f)
	_acc(head, root, L, f)
	return {"legs": legs, "arms": arms, "head": head}

static func _hair(h: Node3D, style: String, c: Color, f: bool) -> void:
	var d := c.darkened(0.15)
	match style:
		"short":
			LP.box(h, Vector3(0.3, 0.1, 0.3), Vector3(-0.01, 0.17, 0), c)
			LP.box(h, Vector3(0.08, 0.2, 0.3), Vector3(-0.12, 0.05, 0), c)
		"messy":
			LP.box(h, Vector3(0.3, 0.1, 0.3), Vector3(-0.01, 0.17, 0), c)
			LP.box(h, Vector3(0.08, 0.22, 0.3), Vector3(-0.12, 0.04, 0), c)
			for k in 5:
				LP.box(h, Vector3(0.08, 0.1, 0.08), Vector3(-0.1 + k * 0.05, 0.24, -0.1 + (k % 3) * 0.1), d, Vector3(0, 0, -0.4 + k * 0.2))
		"slick":
			LP.box(h, Vector3(0.31, 0.07, 0.3), Vector3(-0.02, 0.17, 0), c)
			LP.box(h, Vector3(0.08, 0.26, 0.3), Vector3(-0.13, 0.04, 0), c)
		"buzz":
			LP.box(h, Vector3(0.29, 0.04, 0.29), Vector3(-0.005, 0.16, 0), c)
		"mohawk":
			LP.box(h, Vector3(0.3, 0.14, 0.06), Vector3(-0.02, 0.21, 0), c)
		"curly":
			for x in [-0.08, 0.04]:
				for z in [-0.08, 0.0, 0.08]:
					LP.ball(h, 0.08, Vector3(x, 0.17, z), c, Vector3.ONE, 0.0, 5)
			LP.box(h, Vector3(0.08, 0.18, 0.3), Vector3(-0.12, 0.06, 0), c)
		"topknot":
			LP.box(h, Vector3(0.3, 0.08, 0.3), Vector3(-0.01, 0.17, 0), c)
			LP.ball(h, 0.08, Vector3(-0.02, 0.28, 0), c, Vector3.ONE, 0.0, 6)
			LP.box(h, Vector3(0.08, 0.22, 0.3), Vector3(-0.12, 0.04, 0), c)
		"ponytail":
			LP.box(h, Vector3(0.3, 0.1, 0.3), Vector3(-0.01, 0.17, 0), c)
			LP.box(h, Vector3(0.08, 0.24, 0.3), Vector3(-0.12, 0.04, 0), c)
			LP.box(h, Vector3(0.08, 0.34, 0.08), Vector3(-0.2, -0.06, 0), d, Vector3(0, 0, -0.3))
		"long":
			LP.box(h, Vector3(0.3, 0.1, 0.32), Vector3(-0.01, 0.17, 0), c)
			LP.box(h, Vector3(0.12, 0.6, 0.34), Vector3(-0.12, -0.1, 0), d)
			for z in [0.16, -0.16]:
				LP.box(h, Vector3(0.14, 0.4, 0.04), Vector3(0.0, -0.02, z), c)
		"twintail":
			LP.box(h, Vector3(0.3, 0.1, 0.3), Vector3(-0.01, 0.17, 0), c)
			LP.box(h, Vector3(0.08, 0.24, 0.3), Vector3(-0.12, 0.04, 0), c)
			for z in [0.19, -0.19]:
				LP.box(h, Vector3(0.09, 0.45, 0.09), Vector3(-0.06, -0.08, z), d, Vector3(0, 0, -0.2))
		"bun":
			LP.box(h, Vector3(0.3, 0.1, 0.3), Vector3(-0.01, 0.17, 0), c)
			LP.box(h, Vector3(0.08, 0.24, 0.3), Vector3(-0.12, 0.04, 0), c)
			LP.ball(h, 0.09, Vector3(-0.18, 0.12, 0), d, Vector3.ONE, 0.0, 6)
		"bob":
			LP.box(h, Vector3(0.3, 0.1, 0.32), Vector3(-0.01, 0.17, 0), c)
			LP.box(h, Vector3(0.12, 0.3, 0.34), Vector3(-0.1, 0.03, 0), c)
			for z in [0.16, -0.16]:
				LP.box(h, Vector3(0.18, 0.26, 0.04), Vector3(0.0, 0.03, z), c)
		"braid":
			LP.box(h, Vector3(0.3, 0.1, 0.3), Vector3(-0.01, 0.17, 0), c)
			LP.box(h, Vector3(0.08, 0.24, 0.3), Vector3(-0.12, 0.04, 0), c)
			for k in 4:
				LP.ball(h, 0.055, Vector3(-0.18 - k * 0.02, -0.06 - k * 0.09, 0.06), d, Vector3.ONE, 0.0, 5)

static func _acc(h: Node3D, root: Node3D, L: Dictionary, f: bool) -> void:
	for a in L.acc:
		var c := _c(a[1])
		match a[0]:
			"goggles":
				LP.box(h, Vector3(0.06, 0.07, 0.24), Vector3(0.12, 0.14, 0), c, Vector3.ZERO, 1.5)
				LP.box(h, Vector3(0.3, 0.03, 0.3), Vector3(0, 0.14, 0), Color("3a3430"))
			"sunglasses", "visor":
				LP.box(h, Vector3(0.03, 0.06, 0.24), Vector3(0.15, 0.04, 0), c, Vector3.ZERO, 1.5 if a[0] == "visor" else 0.0)
			"glasses":
				for z in [0.07, -0.07]:
					LP.box(h, Vector3(0.02, 0.07, 0.08), Vector3(0.155, 0.04, z), c)
			"eyepatch":
				LP.box(h, Vector3(0.03, 0.07, 0.07), Vector3(0.155, 0.04, 0.07), c)
				LP.box(h, Vector3(0.29, 0.02, 0.29), Vector3(0, 0.08, 0), c, Vector3(0.4, 0, 0))
			"beard":
				LP.box(h, Vector3(0.06, 0.12, 0.24), Vector3(0.13, -0.1, 0), c)
			"beret":
				LP.box(h, Vector3(0.3, 0.06, 0.32), Vector3(-0.02, 0.21, 0.02), c, Vector3(0.12, 0, 0))
			"cap":
				LP.box(h, Vector3(0.3, 0.08, 0.3), Vector3(-0.01, 0.2, 0), c)
				LP.box(h, Vector3(0.16, 0.02, 0.24), Vector3(0.2, 0.17, 0), c.darkened(0.15))
			"strawhat":
				LP.cyl(h, 0.3, 0.03, Vector3(0, 0.19, 0), c, Vector3.ZERO, 10)
				LP.cyl(h, 0.15, 0.12, Vector3(0, 0.25, 0), c, Vector3.ZERO, 10)
				LP.cyl(h, 0.155, 0.03, Vector3(0, 0.21, 0), Color("b13e53"), Vector3.ZERO, 10)
			"headband", "bandana":
				LP.box(h, Vector3(0.3, 0.05, 0.3), Vector3(0, 0.1, 0), c)
				if a[0] == "bandana":
					LP.box(h, Vector3(0.06, 0.12, 0.04), Vector3(-0.17, 0.06, 0.04), c, Vector3(0, 0, 0.5))
			"headphones":
				LP.box(h, Vector3(0.06, 0.04, 0.32), Vector3(-0.02, 0.2, 0), c)
				for z in [0.16, -0.16]:
					LP.box(h, Vector3(0.1, 0.12, 0.05), Vector3(0, 0.02, z), c)
			"earring":
				for z in [0.145, -0.145]:
					LP.box(h, Vector3(0.03, 0.04, 0.02), Vector3(0, -0.06, z), c, Vector3.ZERO, 1.0)
			"ribbon":
				LP.box(h, Vector3(0.04, 0.08, 0.16), Vector3(-0.08, 0.2, 0.08), c)
			"flower":
				LP.ball(h, 0.05, Vector3(0.02, 0.16, 0.14), c, Vector3.ONE, 0.0, 5)
			"hairpin":
				LP.box(h, Vector3(0.18, 0.02, 0.02), Vector3(-0.12, 0.16, 0.06), c, Vector3(0, 0, 0.4))
			"scarf":
				LP.box(root, Vector3(0.27, 0.09, 0.42), Vector3(0, 1.17, 0), c)
				LP.box(root, Vector3(0.04, 0.24, 0.08), Vector3(0.13, 1.03, 0.08), c)
			"choker":
				LP.box(root, Vector3(0.11, 0.03, 0.11), Vector3(0, 1.21, 0), c)
			"tie":
				LP.box(root, Vector3(0.02, 0.3, 0.05), Vector3(0.13, 0.98, 0), c)

# ================= 像素头像 =================
static var _icons := {}

static func icon(id: String) -> ImageTexture:
	return icon_look(get_look(id), id)

# 按一套具体的外观画头像（主角换了装扮也用这个）；key 用来缓存
static func icon_look(L: Dictionary, key: String) -> ImageTexture:
	var id := key
	if _icons.has(id):
		return _icons[id]
	var S := 16
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var skin := _c(SKIN[L.skin])
	var hc := _c(L.hc)
	var hd := hc.darkened(0.2)
	var tc := _c(L.tc)
	var f: bool = L.sex == "f"
	# 身后的长发、双马尾
	match L.hair:
		"long":
			_r(img, 3, 4, 10, 11, hd)
		"twintail":
			_r(img, 1, 5, 2, 8, hd)
			_r(img, 13, 5, 2, 8, hd)
		"bob":
			_r(img, 3, 4, 10, 7, hd)
		"ponytail", "braid":
			_r(img, 12, 6, 2, 7, hd)
	# 肩膀和衣服
	_r(img, 3, 13, 10, 3, tc)
	_r(img, 7, 13, 2, 3, _c(L.t2) if L.top in ["jacket", "suit", "labcoat", "coat", "sailor"] else tc.darkened(0.15))
	if L.top == "tank":
		_r(img, 3, 13, 2, 3, skin)
		_r(img, 11, 13, 2, 3, skin)
	_r(img, 7, 12, 2, 1, skin.darkened(0.1))   # 脖子
	# 脸
	_r(img, 4, 4, 8, 8, skin)
	_r(img, 4, 11, 8, 1, skin.darkened(0.08))
	_r(img, 6, 7, 1, 2, Color("2a1a10"))
	_r(img, 9, 7, 1, 2, Color("2a1a10"))
	_r(img, 7, 10, 2, 1, skin.darkened(0.3))
	# 头发
	match L.hair:
		"buzz":
			_r(img, 4, 3, 8, 2, hc)
		"mohawk":
			_r(img, 7, 1, 2, 4, hc)
		"curly":
			_r(img, 3, 2, 10, 3, hc)
			for x in [3, 6, 9, 12]:
				_r(img, x, 1, 1, 1, hc)
			_r(img, 3, 5, 1, 3, hc)
			_r(img, 12, 5, 1, 3, hc)
		"topknot":
			_r(img, 4, 3, 8, 2, hc)
			_r(img, 7, 1, 2, 2, hc)
		"messy":
			_r(img, 3, 2, 10, 3, hc)
			for x in [3, 5, 8, 11]:
				_r(img, x, 1, 1, 1, hc)
			_r(img, 4, 5, 2, 1, hc)
			_r(img, 10, 5, 2, 1, hc)
		"slick":
			_r(img, 4, 2, 8, 3, hc)
			_r(img, 3, 3, 1, 3, hc)
		_:
			_r(img, 3, 2, 10, 3, hc)
			_r(img, 3, 4, 1, 4 if not f else 7, hc)
			_r(img, 12, 4, 1, 4 if not f else 7, hc)
			if L.hair in ["bun", "topknot"]:
				_r(img, 6, 0, 4, 2, hd)
	# 配饰
	for a in L.acc:
		var c := _c(a[1])
		match a[0]:
			"sunglasses", "visor":
				_r(img, 5, 7, 6, 2, c)
			"glasses":
				_r(img, 5, 7, 2, 2, c)
				_r(img, 9, 7, 2, 2, c)
				_r(img, 7, 7, 2, 1, c)
			"goggles":
				_r(img, 4, 4, 8, 2, c)
			"eyepatch":
				_r(img, 8, 6, 3, 3, c)
			"beard":
				_r(img, 5, 10, 6, 2, c)
			"beret", "cap":
				_r(img, 3, 1, 10, 3, c)
				if a[0] == "cap":
					_r(img, 9, 4, 5, 1, c.darkened(0.2))
			"strawhat":
				_r(img, 1, 3, 14, 1, c)
				_r(img, 4, 0, 8, 3, c)
				_r(img, 4, 2, 8, 1, Color("b13e53"))
			"headband", "bandana":
				_r(img, 4, 4, 8, 1, c)
			"headphones":
				_r(img, 3, 1, 10, 1, c)
				_r(img, 2, 6, 2, 3, c)
				_r(img, 12, 6, 2, 3, c)
			"ribbon", "flower", "hairpin":
				_r(img, 11, 2, 2, 2, c)
			"scarf", "choker", "tie":
				_r(img, 5 if a[0] == "scarf" else 7, 12 if a[0] != "tie" else 13, 6 if a[0] == "scarf" else 2, 1 if a[0] != "tie" else 3, c)
	# 描边
	var out := img.duplicate()
	for y in S:
		for x in S:
			if img.get_pixel(x, y).a > 0.0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < S and q.y < S and img.get_pixelv(q).a > 0.0:
					out.set_pixel(x, y, Color("1a1008"))
					break
	out.resize(64, 64, Image.INTERPOLATE_NEAREST)
	var tex := ImageTexture.create_from_image(out)
	_icons[id] = tex
	return tex

static func _r(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, h), c)
