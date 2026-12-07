# 第二批家具（补齐网页版 RD_PARTS 里 3D 版原来没有的那些）：数据 + 外观。furniture.gd 会把两张表合在一起用。
# 比 furniture.gd 多的字段：
#   wall   挂在墙上（不占地板，只能贴着车壁；"paper" = 墙纸，别的墙上东西可以盖在它上面）
#   anim   主角怎么玩：read 看书 / dance 跳舞 / music 吹口琴 / lift 举哑铃 / run 跑步 / paint 画画 / sing 唱歌 / pool 台球 / sofa 坐着 / watch 看 / floor 坐地上
#   gen    每分钟产出 {资源: 数量}；batt 多存多少电；loot 搜索收获加成；fit 主角血量上限；cool 食物更顶饱
#   craft  工作台：制作速度倍数；fix 修车要多少零件
extends RefCounted

const LP = preload("res://scripts/lp.gd")
const CELL := 0.3

const FURN := {
	# ---- 床 ----
	"cardboard": {"name": "纸箱地铺", "w": 6, "d": 2, "cost": 1, "use": "sleep", "rate": 0.5, "top": 0.06, "desc": "铺几层纸板，凑合睡"},
	"mattress": {"name": "弹簧床垫", "w": 6, "d": 3, "cost": 10, "use": "sleep", "rate": 0.95, "top": 0.28, "comfort": 1, "desc": "直接放地上的床垫，舒适 +1"},
	"bunk": {"name": "双层床", "w": 6, "d": 2, "cost": 16, "use": "sleep", "rate": 1.0, "top": 0.4, "loot": 0.03, "desc": "很窄，睡得和木床一样好；上铺放东西（搜索收获 +3%）"},
	"hammock": {"name": "吊床", "w": 6, "d": 2, "cost": 12, "wall": "wall", "use": "sleep", "rate": 0.9, "top": 0.78, "comfort": 1, "desc": "挂在墙边，下面还能摆东西；舒适 +1"},
	"bigbed": {"name": "记忆棉大床", "w": 6, "d": 4, "cost": 30, "use": "sleep", "rate": 1.3, "top": 0.5, "comfort": 2, "desc": "又大又软，睡得快 30%，舒适 +2"},
	"waterbed": {"name": "水床", "w": 6, "d": 4, "cost": 45, "need": "precise", "use": "sleep", "rate": 1.45, "top": 0.45, "comfort": 3, "desc": "晃晃悠悠像睡在湖上，舒适 +3"},
	"capsule": {"name": "胶囊睡眠舱", "w": 6, "d": 2, "cost": 40, "need": "precise", "use": "sleep", "rate": 1.35, "top": 0.45, "power": 0.01, "desc": "又窄又好睡，隔音；耗电"},
	# ---- 厨房 ----
	"campstove": {"name": "野营燃气灶", "w": 2, "d": 2, "cost": 7, "use": "cook", "rate": 0.85, "desc": "比酒精炉快一点"},
	"induction": {"name": "电磁炉", "w": 2, "d": 2, "cost": 14, "use": "cook", "rate": 1.25, "power": 0.03, "desc": "做饭快、占地小；耗电"},
	"grill": {"name": "烧烤架", "w": 2, "d": 2, "cost": 14, "use": "cook", "rate": 1.1, "joy": 12.0, "desc": "烤肉真香：每次做饭心情 +12"},
	"chef": {"name": "智能料理机", "w": 2, "d": 2, "cost": 40, "need": "precise", "use": "cook", "rate": 1.7, "joy": 8.0, "cool": 0.15, "power": 0.04, "desc": "自己会做大餐：快 70%、更顶饱、心情 +8；耗电"},
	"coffee": {"name": "咖啡机", "w": 2, "d": 1, "cost": 14, "wall": "wall", "power": 0.01, "desc": "主角更爱喝咖啡，喝完精力多回 15；耗电"},
	"cooler": {"name": "泡沫保温箱", "w": 2, "d": 1, "cost": 4, "cool": 0.12, "desc": "不用电：做的饭更顶饱（+12%）"},
	"minifridge": {"name": "车载小冰箱", "w": 1, "d": 2, "cost": 8, "effect": "fridge", "power": 0.008, "desc": "小小的也一样管用：饭更顶饱 30%；耗电"},
	"bigfridge": {"name": "双门冰箱", "w": 3, "d": 2, "cost": 24, "effect": "fridge", "power": 0.014, "cool": 0.15, "loot": 0.04, "desc": "饭更顶饱（共 +45%），还能多塞东西（收获 +4%）；耗电"},
	"freezer": {"name": "冷冻柜", "w": 3, "d": 2, "cost": 20, "effect": "fridge", "power": 0.014, "cool": 0.2, "desc": "卧式冰柜，饭更顶饱（共 +50%）；耗电"},
	"dining": {"name": "餐桌椅", "w": 4, "d": 2, "cost": 12, "joy": 8.0, "comfort": 1, "desc": "坐下来好好吃饭：每顿饭心情 +8，舒适 +1"},
	# ---- 水、种植、医疗 ----
	"barrel": {"name": "雨水过滤桶", "w": 2, "d": 2, "cost": 5, "gen": {"water": 0.4}, "desc": "不用电，每分钟 +0.4 水"},
	"wallfilter": {"name": "便携净水器", "w": 1, "d": 1, "cost": 10, "wall": "wall", "gen": {"water": 0.6}, "desc": "挂墙上，不用电，每分钟 +0.6 水"},
	"ro": {"name": "反渗透净水机", "w": 2, "d": 1, "cost": 22, "wall": "wall", "need": "hydro", "power": 0.02, "gen": {"water": 1.3}, "desc": "挂墙上，每分钟 +1.3 水；耗电"},
	"aquagen": {"name": "大气制水机", "w": 2, "d": 2, "cost": 40, "need": "precise", "power": 0.03, "gen": {"water": 2.2}, "desc": "从空气里抽水：每分钟 +2.2 水；耗电"},
	"growbox": {"name": "蔬菜种植箱", "w": 3, "d": 1, "cost": 14, "need": "hydro", "power": 0.008, "gen": {"food": 0.5}, "comfort": 1, "desc": "带补光灯：每分钟 +0.5 食物，舒适 +1；耗电"},
	"hydrocab": {"name": "水培蔬菜柜", "w": 2, "d": 2, "cost": 26, "need": "hydro", "power": 0.02, "gen": {"food": 0.8}, "comfort": 1, "desc": "一整柜蔬菜：每分钟 +0.8 食物，舒适 +1；耗电"},
	"genelab": {"name": "基因药剂工坊", "w": 3, "d": 2, "cost": 25, "alien": 6, "need": "xbio", "power": 0.03, "gen": {"med": 0.3}, "effect": "med", "desc": "每 3 分多钟产 1 份药品，睡觉时回血；耗电"},
	"firstaid": {"name": "急救箱", "w": 1, "d": 1, "cost": 6, "wall": "wall", "effect": "med", "desc": "挂墙上的小医药箱：睡觉时慢慢回血"},
	"medbed": {"name": "医疗床", "w": 6, "d": 2, "cost": 28, "use": "heal", "rate": 0.5, "top": 0.5, "desc": "受伤时躺上去，慢慢回 30 血；不耗电"},
	"shower": {"name": "简易淋浴间", "w": 3, "d": 3, "cost": 14, "use": "shower", "rate": 0.7, "desc": "隔一阵冲个澡：心情、血量都回一点（用 0.5 水）"},
	"bath": {"name": "豪华浴室", "w": 5, "d": 3, "cost": 40, "need": "precise", "use": "shower", "rate": 1.5, "power": 0.01, "comfort": 2, "desc": "泡个热水澡，心情大涨、回血更多（用 0.5 水）；舒适 +2；耗电"},
	"decon": {"name": "辐射净化舱", "w": 3, "d": 3, "cost": 45, "need": "milspec", "use": "shower", "rate": 1.2, "norad": 0.5, "power": 0.01, "desc": "冲掉辐射尘：在辐射区下车受的伤害减半；还能当淋浴用；耗电"},
	"washer": {"name": "洗衣机", "w": 2, "d": 2, "cost": 18, "comfort": 2, "power": 0.004, "desc": "终于有干净衣服穿了，舒适 +2；耗电"},
	# ---- 电力、电脑、工作台 ----
	"leadbat": {"name": "铅酸电池组", "w": 2, "d": 1, "cost": 5, "batt": 30.0, "desc": "旧车电瓶串起来：多存 30 电"},
	"capwall": {"name": "超级电容墙", "w": 3, "d": 1, "cost": 32, "wall": "wall", "need": "elec", "batt": 60.0, "desc": "贴在墙上不占地：多存 60 电"},
	"terminal": {"name": "军用战术终端", "w": 3, "d": 3, "cost": 40, "need": "milspec", "pc": 2.0, "pcw": 0.03, "aim": 0.08, "desc": "研究速度 ×2，车载武器伤害 +8%；算的时候耗电"},
	"quantum": {"name": "量子计算机", "w": 4, "d": 3, "cost": 80, "need": "legend", "pc": 3.0, "pcw": 0.08, "aim": 0.12, "desc": "研究速度 ×3，车载武器伤害 +12%；算的时候很耗电"},
	"toolwall": {"name": "简易工具箱", "w": 2, "d": 1, "cost": 6, "wall": "wall", "craft": 0.6, "fix": 8, "desc": "挂墙上的小工作台：能制作（慢一点），修车 8 零件"},
	"workshop": {"name": "机械车间", "w": 5, "d": 2, "cost": 34, "craft": 1.6, "fix": 6, "desc": "制作快 60%，修车只要 6 零件"},
	"printer": {"name": "3D打印机", "w": 3, "d": 2, "cost": 55, "need": "milspec", "craft": 2.2, "fix": 6, "desc": "制作快 1.2 倍，修车只要 6 零件"},
	"recomb": {"name": "外星物质重组器", "w": 3, "d": 2, "cost": 40, "alien": 10, "need": "xmat", "craft": 3.2, "fix": 4, "desc": "拆成原子再拼起来：制作快 2.2 倍，修车只要 4 零件"},
	# ---- 娱乐 ----
	"radio": {"name": "旧收音机", "w": 1, "d": 1, "cost": 4, "wall": "wall", "use": "fun", "act": "leis", "anim": "dance", "rate": 0.8, "say": ["♪ 沙沙… ♫", "还有电台在放歌！"], "desc": "挂墙上，跟着音乐扭一扭"},
	"harmonica": {"name": "口琴", "w": 1, "d": 1, "cost": 2, "wall": "wall", "use": "fun", "act": "leis", "anim": "music", "rate": 0.7, "say": ["♪ 呜~ ♫"], "desc": "挂墙上，无聊时吹一段"},
	"books": {"name": "书架", "w": 3, "d": 1, "cost": 7, "wall": "wall", "use": "fun", "act": "leis", "anim": "read", "rate": 0.95, "comfort": 1, "say": ["看书中…", "原来如此", "再看一章"], "desc": "挂在墙上的书架，看书解闷；舒适 +1"},
	"puzzle": {"name": "拼图", "w": 2, "d": 2, "cost": 4, "use": "fun", "act": "leis", "anim": "floor", "rate": 0.8, "say": ["这块放哪儿呢", "只差天空了"], "desc": "坐在地上慢慢拼"},
	"desk": {"name": "小型书桌", "w": 3, "d": 2, "cost": 6, "use": "fun", "act": "leis", "anim": "read", "rate": 0.85, "comfort": 1, "say": ["写日记…", "今天开了好远"], "desc": "写写日记，舒适 +1"},
	"easel": {"name": "画架", "w": 2, "d": 2, "cost": 10, "use": "fun", "act": "leis", "anim": "paint", "rate": 1.3, "say": ["画一张夕阳", "这里再来点蓝"], "desc": "把路上的风景画下来"},
	"dumbbell": {"name": "哑铃架", "w": 3, "d": 1, "cost": 10, "use": "fun", "act": "leis", "anim": "lift", "rate": 0.8, "fit": 5.0, "say": ["九十八…九十九…", "再来一组！"], "desc": "锻炼身体：主角血量上限 +5"},
	"treadmill": {"name": "跑步机", "w": 4, "d": 2, "cost": 24, "use": "fun", "act": "leis", "anim": "run", "rate": 0.95, "fit": 10.0, "power": 0.02, "say": ["呼…呼…", "车在跑，我也在跑"], "desc": "主角血量上限 +10；跑的时候耗电"},
	"beanbag": {"name": "懒人沙发", "w": 2, "d": 2, "cost": 9, "use": "fun", "act": "leis", "anim": "sofa", "rate": 1.0, "comfort": 1, "say": ["陷进去了…", "不想起来"], "desc": "软软一坨，舒适 +1"},
	"sofa": {"name": "布艺沙发", "w": 5, "d": 2, "cost": 22, "use": "fun", "act": "leis", "anim": "sofa", "rate": 1.15, "comfort": 2, "say": ["还是沙发舒服", "瘫一会儿"], "desc": "舒适 +2"},
	"massage": {"name": "按摩椅", "w": 3, "d": 3, "cost": 40, "need": "precise", "use": "fun", "act": "leis", "anim": "sofa", "rate": 1.7, "comfort": 1, "power": 0.02, "say": ["啊…就是那里", "腰不酸了"], "desc": "解闷很快，舒适 +1；用的时候耗电"},
	"console": {"name": "游戏机", "w": 3, "d": 1, "cost": 22, "wall": "wall", "use": "fun", "act": "leis", "anim": "game", "rate": 1.5, "power": 0.03, "say": ["打游戏中…", "再来一局！", "Boss 好难"], "desc": "墙上的屏幕 + 手柄；玩的时候耗电"},
	"record": {"name": "黑胶唱机", "w": 2, "d": 1, "cost": 20, "use": "fun", "act": "leis", "anim": "dance", "rate": 1.4, "comfort": 1, "power": 0.01, "say": ["♪ 老歌真好听 ♫", "♫ ♪ ♫"], "desc": "放一张老唱片，跟着跳舞；舒适 +1"},
	"speaker": {"name": "音响套装", "w": 3, "d": 1, "cost": 22, "use": "fun", "act": "leis", "anim": "dance", "rate": 1.3, "comfort": 1, "power": 0.02, "say": ["动次打次！", "♫ ♫ ♫"], "desc": "低音很足；舒适 +1；用的时候耗电"},
	"karaoke": {"name": "卡拉OK机", "w": 2, "d": 2, "cost": 36, "need": "precise", "use": "fun", "act": "leis", "anim": "sing", "rate": 1.8, "power": 0.03, "say": ["♪ 啦啦啦~ ♪", "下一首！", "♫ 死了都要~ 算了"], "desc": "一个人的演唱会；用的时候耗电"},
	"aquarium": {"name": "鱼缸", "w": 3, "d": 1, "cost": 22, "use": "fun", "act": "leis", "anim": "watch", "rate": 0.95, "comfort": 2, "power": 0.004, "say": ["鱼游来游去…", "你们倒是悠闲"], "desc": "末日里的一缸小鱼，舒适 +2；耗一点电"},
	"projector": {"name": "投影家庭影院", "w": 5, "d": 1, "cost": 45, "wall": "wall", "need": "precise", "use": "fun", "act": "leis", "anim": "watch", "rate": 2.0, "comfort": 2, "power": 0.05, "say": ["这片子经典", "哈哈哈哈", "快跑啊主角！"], "desc": "半面墙的大银幕，舒适 +2；看的时候耗电"},
	"pool": {"name": "台球桌", "w": 6, "d": 3, "cost": 38, "use": "fun", "act": "leis", "anim": "pool", "rate": 1.7, "say": ["黑八进底袋", "漂亮！", "车别晃啊"], "desc": "很占地方，很好玩"},
	# ---- 装饰 ----
	"poster": {"name": "旧海报", "w": 2, "d": 1, "cost": 2, "wall": "wall", "comfort": 1, "desc": "贴墙上，舒适 +1"},
	"photo": {"name": "全家福相框", "w": 1, "d": 1, "cost": 3, "wall": "wall", "comfort": 1, "desc": "废墟里捡到的，不知道是谁家的；舒适 +1"},
	"curtain": {"name": "窗帘", "w": 3, "d": 1, "cost": 3, "wall": "wall", "comfort": 1, "desc": "一扇小窗配上窗帘，舒适 +1"},
	"lights": {"name": "串灯", "w": 5, "d": 1, "cost": 8, "wall": "wall", "comfort": 2, "power": 0.002, "desc": "一串暖黄小灯，舒适 +2；耗一点点电"},
	"wallpaper": {"name": "墙纸", "w": 6, "d": 1, "cost": 8, "wall": "paper", "comfort": 1, "desc": "贴一段温馨的墙纸（别的东西还能挂在上面），舒适 +1"},
	"woodfloor": {"name": "木地板", "w": 6, "d": 4, "cost": 14, "floor": true, "comfort": 2, "desc": "铺一片木地板（上面照样摆家具），舒适 +2"},
	"heater": {"name": "暖风机", "w": 1, "d": 1, "cost": 10, "comfort": 1, "warm": true, "power": 0.01, "desc": "雪原和夜里不冷：困得慢一些；舒适 +1；耗电"},
	"ac": {"name": "空调", "w": 3, "d": 1, "cost": 26, "wall": "wall", "comfort": 3, "warm": true, "power": 0.02, "desc": "冬暖夏凉：困得慢一些；舒适 +3；耗电"},
	"diffuser": {"name": "香薰机", "w": 1, "d": 1, "cost": 12, "wall": "wall", "comfort": 1, "power": 0.002, "desc": "车里香香的，舒适 +1"},
	# ---- 储物（3D 版没有货舱上限，改成搜索收获加成） ----
	"boxes": {"name": "纸箱堆", "w": 2, "d": 2, "cost": 3, "loot": 0.04, "desc": "能多装点东西：搜索收获 +4%"},
	"locker": {"name": "储物柜", "w": 3, "d": 1, "cost": 8, "wall": "wall", "loot": 0.05, "desc": "挂墙上的柜子：搜索收获 +5%"},
	"rack": {"name": "金属货架", "w": 3, "d": 1, "cost": 14, "loot": 0.08, "desc": "搜索收获 +8%"},
	"ammorack": {"name": "弹药箱架", "w": 3, "d": 1, "cost": 14, "wall": "wall", "loot": 0.03, "aim": 0.05, "desc": "子弹放手边：车载武器伤害 +5%，搜索收获 +3%"},
	"xstore": {"name": "外星压缩储物格", "w": 2, "d": 1, "cost": 20, "alien": 8, "wall": "wall", "need": "xspace2", "loot": 0.25, "desc": "里面比外面大得多：搜索收获 +25%"},
}

# 布置界面的分类
const CATS := ["全部", "睡觉", "厨房", "娱乐", "装饰", "生活", "水电", "工作", "宠物", "外星", "车辆专属"]
const CAT_OF := {
	"睡觉": ["bag", "cot", "bed", "cardboard", "mattress", "bunk", "hammock", "bigbed", "waterbed", "capsule", "cryo", "alienbed", "fleshbed"],
	"厨房": ["burner", "campstove", "kitchen", "induction", "grill", "chef", "coffee", "cooler", "minifridge", "fridge", "bigfridge", "freezer", "dining", "stasis"],
	"娱乐": ["chair", "tv", "radio", "harmonica", "books", "puzzle", "desk", "easel", "dumbbell", "treadmill", "beanbag", "sofa", "massage", "console", "record", "speaker", "karaoke", "aquarium", "projector", "pool", "holo", "windowseat"],
	"装饰": ["table", "shelf", "rug", "plant", "lamp", "poster", "photo", "curtain", "lights", "wallpaper", "woodfloor", "heater", "ac", "diffuser", "windowseat", "ecowall"],
	"生活": ["shower", "bath", "decon", "washer", "medcab", "firstaid", "medbed", "nanopod", "boxes", "locker", "rack", "ammorack", "xstore"],
	"水电": ["filter", "barrel", "wallfilter", "ro", "aquagen", "condenser", "watersynth", "planter", "growbox", "hydrocab", "protein", "genesynth", "clonepod", "genelab", "leadbat", "battery", "hibattery", "ssbattery", "capwall", "chargectl", "generator", "diesel", "fusion", "emc"],
	"工作": ["laptop", "carpc", "terminal", "quantum", "aicore", "toolwall", "bench", "workshop", "printer", "recomb"],
	"宠物": ["petbed", "cattree", "petbowl", "pettoy", "windowseat"],
}

# 墙上的东西：中心高度（矮车厢也放得下）
const WY := 1.0

static func build(id: String) -> Node3D:
	var r := Node3D.new()
	var f: Dictionary = FURN[id]
	var W: float = f.w * CELL
	var D: float = f.d * CELL
	var bz := -D / 2 - 0.01          # 墙面
	var wood := Color("6e4a36")
	var wood2 := Color("8a6a48")
	var metal := Color("8a8e94")
	var dark := Color("2e2c2a")
	var white := Color("d4cebe")
	match id:
		"cardboard":
			LP.box(r, Vector3(W - 0.1, 0.04, D - 0.08), Vector3(0, 0.02, 0), Color("b08a5a"))
			LP.box(r, Vector3(W * 0.5, 0.03, D - 0.02), Vector3(-0.2, 0.045, 0), Color("c49c6a"), Vector3(0, 0.06, 0))
			LP.box(r, Vector3(0.28, 0.08, 0.35), Vector3(-W / 2 + 0.25, 0.1, 0), Color("8a9a8a"))
			LP.box(r, Vector3(W * 0.45, 0.04, D - 0.15), Vector3(W * 0.2, 0.08, 0), Color("7a6a5a"))
		"mattress":
			LP.box(r, Vector3(W - 0.06, 0.22, D - 0.06), Vector3(0, 0.11, 0), white)
			LP.box(r, Vector3(W - 0.05, 0.03, D - 0.05), Vector3(0, 0.11, 0), Color("8ab0c8"))
			LP.box(r, Vector3(W * 0.55, 0.06, D - 0.04), Vector3(W * 0.18, 0.24, 0), Color("c87a5a"))
			LP.box(r, Vector3(0.34, 0.1, D * 0.6), Vector3(-W / 2 + 0.28, 0.27, 0), Color("dcd4c0"))
		"bunk":
			for x in [-W / 2 + 0.05, W / 2 - 0.05]:
				for z in [-D / 2 + 0.05, D / 2 - 0.05]:
					LP.box(r, Vector3(0.05, 1.2, 0.05), Vector3(x, 0.6, z), metal)
			for y in [0.3, 1.0]:
				LP.box(r, Vector3(W - 0.06, 0.05, D - 0.06), Vector3(0, y - 0.05, 0), metal.darkened(0.2))
				LP.box(r, Vector3(W - 0.1, 0.1, D - 0.1), Vector3(0, y + 0.02, 0), white)
			LP.box(r, Vector3(W * 0.5, 0.05, D - 0.08), Vector3(0.25, 0.38, 0), Color("6a8a5a"))
			LP.box(r, Vector3(0.3, 0.08, D * 0.6), Vector3(-W / 2 + 0.25, 0.4, 0), Color("dcd4c0"))
			LP.box(r, Vector3(0.5, 0.18, 0.35), Vector3(0.3, 1.16, 0), Color("a88858"))   # 上铺放的箱子
			LP.box(r, Vector3(0.35, 0.14, 0.3), Vector3(-0.35, 1.14, 0), Color("5a6a7a"))
			for y in [0.45, 0.65, 0.85]:
				LP.box(r, Vector3(0.22, 0.03, 0.03), Vector3(W / 2 - 0.2, y, D / 2 - 0.02), metal)
		"hammock":
			for k in 7:   # 中间下垂的布
				var x := -W / 2 + 0.22 + k * (W - 0.44) / 6.0
				var sag := 0.16 * (1.0 - pow(absf(k - 3.0) / 3.0, 2.0))
				LP.box(r, Vector3((W - 0.4) / 6.0 + 0.02, 0.03, 0.42), Vector3(x, 0.92 - sag, 0), Color("d8764a") if k % 2 == 0 else Color("e8c070"), Vector3(0, 0, (k - 3.0) * 0.07))
			for x in [-W / 2 + 0.04, W / 2 - 0.04]:
				LP.box(r, Vector3(0.06, 0.12, 0.06), Vector3(x, 1.06, bz + 0.05), metal)
				LP.box(r, Vector3(0.22, 0.02, 0.02), Vector3(x * 0.95, 0.98, -0.1), Color("d8c8a0"), Vector3(0, signf(x) * 0.9, 0))
		"bigbed":
			LP.box(r, Vector3(W - 0.05, 0.24, D - 0.05), Vector3(0, 0.14, 0), wood)
			LP.box(r, Vector3(W - 0.1, 0.2, D - 0.1), Vector3(0, 0.36, 0), white)
			LP.box(r, Vector3(W * 0.62, 0.08, D - 0.06), Vector3(W * 0.17, 0.46, 0), Color("4a6a8a"))
			LP.box(r, Vector3(0.16, 0.09, D - 0.05), Vector3(-W * 0.1, 0.47, 0), Color("e8dcc0"))
			for z in [-D / 4, D / 4]:
				LP.box(r, Vector3(0.34, 0.12, D * 0.38), Vector3(-W / 2 + 0.3, 0.51, z), Color("dcd4c0"))
			LP.box(r, Vector3(0.08, 0.85, D - 0.03), Vector3(-W / 2 + 0.04, 0.43, 0), wood.darkened(0.2))
		"waterbed":
			LP.box(r, Vector3(W - 0.05, 0.3, D - 0.05), Vector3(0, 0.15, 0), Color("3a4a5a"))
			LP.box(r, Vector3(W - 0.14, 0.14, D - 0.14), Vector3(0, 0.34, 0), Color("5ab0e0"), Vector3.ZERO, 0.35)
			for k in 4:
				LP.box(r, Vector3(0.05, 0.01, D - 0.25), Vector3(-0.4 + k * 0.3, 0.415, 0), Color("a0dcf4"), Vector3(0, 0.12, 0))
			LP.box(r, Vector3(0.32, 0.1, D * 0.7), Vector3(-W / 2 + 0.28, 0.44, 0), white)
		"capsule":
			LP.box(r, Vector3(W - 0.04, 0.4, D - 0.04), Vector3(0, 0.2, 0), white)
			LP.box(r, Vector3(W - 0.12, 0.06, D - 0.12), Vector3(0, 0.42, 0), Color("8ab8d8"))
			LP.box(r, Vector3(0.3, 0.1, D * 0.6), Vector3(-W / 2 + 0.3, 0.47, 0), Color("dcd8ce"))
			for x in [-W / 2 + 0.06, W / 2 - 0.06]:
				LP.box(r, Vector3(0.08, 0.55, D - 0.04), Vector3(x, 0.65, 0), white)
			LP.box(r, Vector3(W - 0.05, 0.06, D * 0.4), Vector3(0, 0.95, -D * 0.28), white)   # 掀开的上盖
			LP.box(r, Vector3(W - 0.3, 0.03, 0.03), Vector3(0, 0.9, -D * 0.08), Color("73d8f7"), Vector3.ZERO, 2.5)
		"campstove":
			LP.box(r, Vector3(W - 0.08, 0.5, D - 0.1), Vector3(0, 0.25, 0), wood2)
			LP.box(r, Vector3(W - 0.12, 0.1, D - 0.2), Vector3(0, 0.55, 0), Color("4a7a4a"))
			for x in [-0.12, 0.12]:
				LP.cyl(r, 0.08, 0.03, Vector3(x, 0.61, 0), dark, Vector3.ZERO, 8)
			LP.cyl(r, 0.1, 0.12, Vector3(-0.12, 0.69, 0), Color("a83a2a"), Vector3.ZERO, 8)
			LP.cyl(r, 0.07, 0.25, Vector3(0.2, 0.13, D / 2 - 0.04), Color("4a8ac0"), Vector3.ZERO, 8)
		"induction":
			LP.box(r, Vector3(W - 0.06, 0.78, D - 0.06), Vector3(0, 0.39, 0), Color("e0dcd0"))
			LP.box(r, Vector3(W - 0.04, 0.04, D - 0.04), Vector3(0, 0.8, 0), dark)
			LP.cyl(r, 0.13, 0.01, Vector3(0, 0.825, 0), Color("ff5a30"), Vector3.ZERO, 12, -1.0, 1.5)
			LP.cyl(r, 0.14, 0.1, Vector3(0, 0.88, 0), metal, Vector3.ZERO, 10)
			LP.box(r, Vector3(0.3, 0.02, 0.03), Vector3(0.2, 0.92, 0.06), dark)
			LP.box(r, Vector3(0.12, 0.04, 0.01), Vector3(0, 0.7, D / 2 - 0.02), Color("73eff7"), Vector3.ZERO, 2.0)
		"grill":
			for p in [Vector3(-0.2, 0.3, -0.15), Vector3(0.2, 0.3, -0.15), Vector3(0, 0.3, 0.2)]:
				LP.box(r, Vector3(0.04, 0.6, 0.04), p, dark)
			LP.cyl(r, 0.16, 0.2, Vector3(0, 0.62, 0), Color("3a3432"), Vector3.ZERO, 12, 0.27)
			LP.cyl(r, 0.24, 0.02, Vector3(0, 0.72, 0), Color("ff7a30"), Vector3.ZERO, 12, -1.0, 2.2)
			for k in 5:
				LP.box(r, Vector3(0.48, 0.012, 0.012), Vector3(0, 0.745, -0.16 + k * 0.08), metal)
			for k in 3:
				LP.box(r, Vector3(0.12, 0.04, 0.08), Vector3(-0.12 + k * 0.12, 0.77, -0.05 + (k % 2) * 0.1), Color("8a4a2a"))
		"chef":
			LP.box(r, Vector3(W - 0.06, 0.8, D - 0.06), Vector3(0, 0.4, 0), Color("3a3e46"))
			LP.box(r, Vector3(W - 0.1, 0.5, D - 0.16), Vector3(0, 1.05, -0.04), Color("c8ccd2"))
			LP.box(r, Vector3(W - 0.22, 0.3, 0.02), Vector3(0, 1.05, D / 2 - 0.11), Color("ffb060"), Vector3.ZERO, 1.4)
			LP.box(r, Vector3(0.2, 0.06, 0.01), Vector3(0, 0.7, D / 2 - 0.02), Color("a7f070"), Vector3.ZERO, 2.0)
		"coffee":
			LP.box(r, Vector3(0.5, 0.04, 0.26), Vector3(0, WY - 0.18, bz + 0.13), wood2)
			LP.box(r, Vector3(0.26, 0.32, 0.2), Vector3(-0.06, WY, bz + 0.11), Color("a83a32"))
			LP.box(r, Vector3(0.16, 0.12, 0.02), Vector3(-0.06, WY - 0.06, bz + 0.22), dark)
			LP.cyl(r, 0.035, 0.07, Vector3(0.16, WY - 0.12, bz + 0.13), white, Vector3.ZERO, 8)
			LP.box(r, Vector3(0.03, 0.03, 0.01), Vector3(0.0, WY + 0.1, bz + 0.215), Color("a7f070"), Vector3.ZERO, 3.0)
		"cooler":
			LP.box(r, Vector3(W - 0.06, 0.34, D - 0.04), Vector3(0, 0.17, 0), Color("4a90c8"))
			LP.box(r, Vector3(W - 0.04, 0.08, D - 0.02), Vector3(0, 0.38, 0), white)
			LP.box(r, Vector3(0.2, 0.03, 0.03), Vector3(0, 0.44, 0), metal)
		"minifridge":
			LP.box(r, Vector3(W - 0.03, 0.6, D - 0.08), Vector3(0, 0.3, 0), Color("c8463a"))
			LP.box(r, Vector3(W - 0.06, 0.02, 0.02), Vector3(0, 0.42, D / 2 - 0.03), white)
			LP.box(r, Vector3(0.03, 0.14, 0.03), Vector3(0.08, 0.5, D / 2 - 0.02), white)
			LP.cyl(r, 0.04, 0.14, Vector3(0, 0.67, 0.05), Color("4a8a4a"), Vector3.ZERO, 6)
		"bigfridge":
			LP.box(r, Vector3(W - 0.06, 1.45, D - 0.08), Vector3(0, 0.73, 0), Color("b8bec6"))
			LP.box(r, Vector3(0.015, 1.4, 0.02), Vector3(0, 0.73, D / 2 - 0.035), Color("6a7078"))
			for x in [-0.06, 0.06]:
				LP.box(r, Vector3(0.03, 0.5, 0.04), Vector3(x, 0.85, D / 2 - 0.015), Color("5a6068"))
			LP.box(r, Vector3(0.14, 0.2, 0.01), Vector3(-0.22, 1.0, D / 2 - 0.035), Color("2a3038"))
			for k in 4:
				LP.box(r, Vector3(0.06, 0.06, 0.01), Vector3(0.14 + (k % 2) * 0.12, 1.1 - (k / 2) * 0.14, D / 2 - 0.035), [Color("e85a4a"), Color("f0c040"), Color("5ab0e0"), Color("a7f070")][k])
		"freezer":
			LP.box(r, Vector3(W - 0.06, 0.62, D - 0.08), Vector3(0, 0.31, 0), white)
			LP.box(r, Vector3(W - 0.04, 0.07, D - 0.06), Vector3(0, 0.66, 0), Color("a8d8ec"))
			LP.box(r, Vector3(0.25, 0.04, 0.03), Vector3(0, 0.64, D / 2 - 0.02), metal)
			LP.box(r, Vector3(0.3, 0.12, 0.01), Vector3(0, 0.35, D / 2 - 0.035), Color("4a90c8"))
		"dining":
			LP.box(r, Vector3(0.6, 0.05, D - 0.08), Vector3(0, 0.66, 0), wood2)
			LP.box(r, Vector3(0.08, 0.66, 0.3), Vector3(0, 0.33, 0), wood)
			LP.box(r, Vector3(0.6, 0.01, 0.2), Vector3(0, 0.69, 0), Color("c84a3a"))   # 桌旗
			for x in [-0.14, 0.14]:
				LP.cyl(r, 0.08, 0.02, Vector3(x, 0.71, 0), white, Vector3.ZERO, 10)
			LP.cyl(r, 0.02, 0.12, Vector3(0, 0.76, 0), Color("f4f0e0"), Vector3.ZERO, 6)
			LP.ball(r, 0.02, Vector3(0, 0.84, 0), Color("ffb040"), Vector3(1, 1.6, 1), 4.0, 5)
			for s in [-1, 1]:
				LP.box(r, Vector3(0.28, 0.05, 0.32), Vector3(s * (W / 2 - 0.16), 0.4, 0), wood)
				LP.box(r, Vector3(0.05, 0.42, 0.32), Vector3(s * (W / 2 - 0.04), 0.6, 0), wood)
				LP.box(r, Vector3(0.22, 0.4, 0.26), Vector3(s * (W / 2 - 0.16), 0.2, 0), wood.darkened(0.25))
		"barrel":
			LP.cyl(r, 0.25, 0.75, Vector3(0, 0.45, 0), Color("3a7ab0"), Vector3.ZERO, 12)
			for y in [0.25, 0.65]:
				LP.cyl(r, 0.26, 0.04, Vector3(0, y, 0), Color("2a5a88"), Vector3.ZERO, 12)
			LP.cyl(r, 0.24, 0.12, Vector3(0, 0.88, 0), Color("c8b88a"), Vector3.ZERO, 12, 0.28)
			LP.box(r, Vector3(0.05, 0.05, 0.12), Vector3(0, 0.22, 0.27), metal)
		"wallfilter":
			LP.cyl(r, 0.09, 0.36, Vector3(0, WY, bz + 0.1), Color("8ac8e8"), Vector3.ZERO, 10, -1.0, 0.4)
			LP.cyl(r, 0.1, 0.06, Vector3(0, WY + 0.2, bz + 0.1), Color("3a5a78"), Vector3.ZERO, 10)
			LP.cyl(r, 0.1, 0.06, Vector3(0, WY - 0.2, bz + 0.1), Color("3a5a78"), Vector3.ZERO, 10)
		"ro":
			LP.box(r, Vector3(0.52, 0.06, 0.16), Vector3(0, WY + 0.2, bz + 0.08), metal)
			for k in 3:
				LP.cyl(r, 0.07, 0.34, Vector3(-0.17 + k * 0.17, WY, bz + 0.09), [white, Color("8ac8e8"), Color("5a9ad0")][k], Vector3.ZERO, 10)
			LP.box(r, Vector3(0.06, 0.04, 0.01), Vector3(0.18, WY + 0.2, bz + 0.165), Color("73eff7"), Vector3.ZERO, 3.0)
		"aquagen":
			LP.box(r, Vector3(W - 0.08, 1.05, D - 0.08), Vector3(0, 0.53, 0), Color("d8dee4"))
			for k in 5:
				LP.box(r, Vector3(W - 0.18, 0.03, 0.02), Vector3(0, 0.7 + k * 0.06, D / 2 - 0.035), Color("5a6a78"))
			LP.box(r, Vector3(0.26, 0.26, 0.02), Vector3(0, 0.4, D / 2 - 0.035), Color("4ab0f0"), Vector3.ZERO, 1.0)
			LP.cyl(r, 0.12, 0.05, Vector3(0, 1.08, 0), dark, Vector3.ZERO, 10)
		"growbox":
			LP.box(r, Vector3(W - 0.04, 0.3, D - 0.03), Vector3(0, 0.15, 0), wood2)
			LP.box(r, Vector3(W - 0.1, 0.03, D - 0.09), Vector3(0, 0.3, 0), Color("4a3424"))
			for k in 6:
				LP.ball(r, 0.07, Vector3(-W / 2 + 0.12 + k * (W - 0.24) / 5.0, 0.37, (k % 2) * 0.05 - 0.02), Color("6ab04a") if k % 3 else Color("8ad05a"), Vector3(1, 1.1, 1), 0.0, 6)
				if k % 2 == 0:
					LP.ball(r, 0.03, Vector3(-W / 2 + 0.16 + k * (W - 0.24) / 5.0, 0.38, 0.08), Color("e8483a"), Vector3.ONE, 0.0, 5)
			for x in [-W / 2 + 0.05, W / 2 - 0.05]:
				LP.box(r, Vector3(0.03, 0.5, 0.03), Vector3(x, 0.55, -0.08), metal)
			LP.box(r, Vector3(W - 0.08, 0.04, 0.12), Vector3(0, 0.8, -0.04), Color("f0a0ff"), Vector3.ZERO, 2.2)   # 补光灯
		"hydrocab":
			LP.box(r, Vector3(W - 0.06, 0.06, D - 0.08), Vector3(0, 0.03, 0), dark)
			for x in [-W / 2 + 0.05, W / 2 - 0.05]:
				LP.box(r, Vector3(0.04, 1.3, D - 0.1), Vector3(x, 0.65, 0), white)
			LP.box(r, Vector3(W - 0.06, 1.3, 0.04), Vector3(0, 0.65, -D / 2 + 0.06), white)
			for y in [0.2, 0.6, 1.0]:
				LP.box(r, Vector3(W - 0.1, 0.06, D - 0.14), Vector3(0, y, 0), Color("8ac8e8"))
				LP.box(r, Vector3(W - 0.14, 0.02, 0.05), Vector3(0, y + 0.32, 0), Color("f4a8ff"), Vector3.ZERO, 2.0)
				for k in 4:
					LP.ball(r, 0.07, Vector3(-0.15 + k * 0.1, y + 0.1, 0.03 * (k % 2)), Color("7ac85a"), Vector3.ONE, 0.0, 5)
		"genelab":
			LP.box(r, Vector3(W - 0.06, 0.7, D - 0.08), Vector3(0, 0.35, 0), Color("4a3a6a"))
			for k in 4:
				LP.cyl(r, 0.06, 0.35, Vector3(-0.28 + k * 0.19, 0.9, -0.05), [Color("f070c0"), Color("73eff7"), Color("a7f070"), Color("c27bd6")][k], Vector3.ZERO, 8, -1.0, 1.8)
			LP.box(r, Vector3(W - 0.1, 0.05, 0.2), Vector3(0, 1.1, -0.05), Color("6a5a8a"))
			LP.box(r, Vector3(0.3, 0.14, 0.01), Vector3(0, 0.45, D / 2 - 0.035), Color("f070c0"), Vector3.ZERO, 1.5)
		"firstaid":
			LP.box(r, Vector3(0.26, 0.24, 0.1), Vector3(0, WY, bz + 0.05), Color("d84038"))
			LP.box(r, Vector3(0.14, 0.04, 0.01), Vector3(0, WY, bz + 0.105), white)
			LP.box(r, Vector3(0.04, 0.14, 0.01), Vector3(0, WY, bz + 0.105), white)
		"medbed":
			for x in [-W / 2 + 0.2, W / 2 - 0.2]:
				LP.box(r, Vector3(0.05, 0.36, D - 0.15), Vector3(x, 0.2, 0), metal)
			LP.box(r, Vector3(W - 0.06, 0.06, D - 0.06), Vector3(0, 0.38, 0), metal)
			LP.box(r, Vector3(W - 0.1, 0.1, D - 0.1), Vector3(0, 0.45, 0), Color("9ad8c8"))
			LP.box(r, Vector3(0.3, 0.08, D * 0.6), Vector3(-W / 2 + 0.25, 0.53, 0), white)
			LP.cyl(r, 0.015, 1.1, Vector3(-W / 2 + 0.1, 0.6, -D / 2 + 0.06), metal, Vector3.ZERO, 6)   # 吊瓶
			LP.box(r, Vector3(0.1, 0.16, 0.05), Vector3(-W / 2 + 0.14, 1.08, -D / 2 + 0.06), Color("a8e0f0"), Vector3.ZERO, 0.5)
		"shower", "decon":
			var dc: bool = id == "decon"
			LP.box(r, Vector3(W - 0.06, 0.08, D - 0.06), Vector3(0, 0.04, 0), white if not dc else Color("d8b830"))
			for x in [-W / 2 + 0.06, W / 2 - 0.06]:
				for z in [-D / 2 + 0.06, D / 2 - 0.06]:
					LP.box(r, Vector3(0.04, 1.3, 0.04), Vector3(x, 0.7, z), metal if not dc else Color("d8b830"))
			LP.box(r, Vector3(W - 0.1, 1.2, 0.02), Vector3(0, 0.7, -D / 2 + 0.06), Color("a8d4e8"))
			LP.box(r, Vector3(0.02, 1.2, D - 0.1), Vector3(-W / 2 + 0.06, 0.7, 0), Color("a8d4e8"))
			for k in 4:   # 半拉开的帘子
				LP.box(r, Vector3(0.07, 1.05, 0.05), Vector3(W / 2 - 0.12 - k * 0.07, 0.75, D / 2 - 0.06 - (k % 2) * 0.03), Color("e8a0b0") if not dc else Color("3a3a3a") if k % 2 else Color("d8b830"))
			LP.box(r, Vector3(0.03, 0.03, 0.22), Vector3(0, 1.3, -D / 2 + 0.16), metal)
			LP.cyl(r, 0.05, 0.04, Vector3(0, 1.27, -0.12), metal, Vector3.ZERO, 8, 0.02)
			if dc:
				LP.box(r, Vector3(W - 0.12, 0.04, 0.04), Vector3(0, 1.32, D / 2 - 0.06), Color("a7f070"), Vector3.ZERO, 3.0)
		"bath":
			LP.box(r, Vector3(W - 0.04, 0.03, D - 0.04), Vector3(0, 0.015, 0), Color("b8d4d8"))
			LP.box(r, Vector3(W * 0.62, 0.42, D - 0.2), Vector3(-W * 0.16, 0.22, 0), Color("dcd8ce"))
			LP.box(r, Vector3(W * 0.62 - 0.14, 0.04, D - 0.34), Vector3(-W * 0.16, 0.42, 0), Color("6ac8e8"), Vector3.ZERO, 0.3)
			for k in 5:
				LP.ball(r, 0.06, Vector3(-W * 0.3 + k * 0.1, 0.46, -0.1 + (k % 3) * 0.1), Color("ffffff"), Vector3.ONE, 0.0, 6)
			LP.box(r, Vector3(0.05, 0.22, 0.05), Vector3(-W / 2 + 0.1, 0.55, 0), Color("d8b860"))
			LP.box(r, Vector3(0.4, 0.5, 0.35), Vector3(W / 2 - 0.24, 0.25, -D / 2 + 0.22), wood2)   # 洗手台 + 镜子
			LP.cyl(r, 0.13, 0.06, Vector3(W / 2 - 0.24, 0.53, -D / 2 + 0.22), white, Vector3.ZERO, 10)
			LP.box(r, Vector3(0.34, 0.45, 0.02), Vector3(W / 2 - 0.24, 1.0, -D / 2 + 0.05), Color("c0e4f0"), Vector3.ZERO, 0.4)
			LP.box(r, Vector3(0.35, 0.02, 0.28), Vector3(W / 2 - 0.25, 0.04, D / 2 - 0.2), Color("e8a0b0"))
		"washer":
			LP.box(r, Vector3(W - 0.07, 0.78, D - 0.08), Vector3(0, 0.39, 0), white)
			LP.cyl(r, 0.17, 0.03, Vector3(0, 0.38, D / 2 - 0.03), metal, Vector3(PI / 2, 0, 0), 14)
			LP.cyl(r, 0.13, 0.04, Vector3(0, 0.38, D / 2 - 0.025), Color("4a80a8"), Vector3(PI / 2, 0, 0), 14)
			LP.box(r, Vector3(W - 0.12, 0.07, 0.01), Vector3(0, 0.7, D / 2 - 0.035), Color("a8acb4"))
			LP.box(r, Vector3(0.3, 0.1, 0.22), Vector3(0, 0.84, 0), Color("6a8ac0"))   # 叠好的衣服
		"leadbat":
			for k in 3:
				LP.box(r, Vector3(0.16, 0.2, 0.2), Vector3(-0.18 + k * 0.18, 0.1, 0), dark)
				LP.cyl(r, 0.02, 0.04, Vector3(-0.22 + k * 0.18, 0.22, 0), Color("e04a3a"), Vector3.ZERO, 6)
				LP.cyl(r, 0.02, 0.04, Vector3(-0.14 + k * 0.18, 0.22, 0), Color("4a7ae0"), Vector3.ZERO, 6)
			LP.box(r, Vector3(0.45, 0.02, 0.02), Vector3(0, 0.25, 0), Color("e04a3a"))
		"capwall":
			LP.box(r, Vector3(W - 0.06, 0.44, 0.08), Vector3(0, WY, bz + 0.04), Color("3a4250"))
			for k in 10:
				LP.cyl(r, 0.035, 0.16, Vector3(-W / 2 + 0.12 + (k % 5) * 0.165, WY - 0.1 + (k / 5) * 0.2, bz + 0.12), Color("4a80d0"), Vector3.ZERO, 8)
			LP.box(r, Vector3(W - 0.2, 0.02, 0.02), Vector3(0, WY, bz + 0.09), Color("73eff7"), Vector3.ZERO, 3.0)
		"terminal", "quantum":
			var qt: bool = id == "quantum"
			var dz := -D * 0.2
			LP.box(r, Vector3(W - 0.08, 0.72, D * 0.42), Vector3(0, 0.36, dz), Color("4a5540") if not qt else Color("2a2e40"))
			LP.cyl(r, 0.15, 0.06, Vector3(0, 0.42, D * 0.26), dark, Vector3.ZERO, 10)   # 凳子
			LP.cyl(r, 0.04, 0.4, Vector3(0, 0.2, D * 0.26), dark, Vector3.ZERO, 6)
			var n := 3 if not qt else 2
			for k in n:   # 一排屏幕
				var x := (k - (n - 1) / 2.0) * 0.3
				LP.box(r, Vector3(0.28, 0.24, 0.04), Vector3(x, 0.98, dz - 0.08), dark)
				var sc := LP.box(r, Vector3(0.24, 0.19, 0.01), Vector3(x, 0.98, dz - 0.055), [Color("a7f070"), Color("6ab0e8"), Color("f0a050")][k] if not qt else Color("b090ff"), Vector3.ZERO, 1.7)
				if k == n / 2:
					r.set_meta("screen", sc)
			LP.box(r, Vector3(0.45, 0.03, 0.14), Vector3(0, 0.74, dz + 0.1), Color("1e1e1e"))
			if qt:   # 金色吊灯一样的量子芯
				var qx := W / 2 - 0.2
				for k in 4:
					LP.cyl(r, 0.17 - k * 0.035, 0.025, Vector3(qx, 1.3 - k * 0.13, dz), Color("e8c060"), Vector3.ZERO, 12)
					LP.cyl(r, 0.012, 0.13, Vector3(qx, 1.24 - k * 0.13, dz), Color("e8c060"), Vector3.ZERO, 5)
				LP.ball(r, 0.05, Vector3(qx, 0.82, dz), Color("b090ff"), Vector3.ONE, 4.0, 8)
			else:
				LP.cyl(r, 0.01, 0.35, Vector3(W / 2 - 0.1, 1.0, dz - 0.1), dark, Vector3.ZERO, 5)   # 天线
		"toolwall":
			LP.box(r, Vector3(0.56, 0.44, 0.03), Vector3(0, WY, bz + 0.015), Color("b08a5a"))
			LP.box(r, Vector3(0.04, 0.28, 0.03), Vector3(-0.2, WY, bz + 0.045), metal)
			LP.box(r, Vector3(0.12, 0.06, 0.04), Vector3(-0.2, WY + 0.14, bz + 0.05), Color("5a5a5a"))   # 锤子
			LP.box(r, Vector3(0.04, 0.26, 0.03), Vector3(-0.04, WY, bz + 0.045), Color("c84a3a"), Vector3(0, 0, 0.1))
			LP.box(r, Vector3(0.22, 0.1, 0.02), Vector3(0.14, WY + 0.08, bz + 0.04), Color("c8ccd0"), Vector3(0, 0, -0.15))   # 锯子
			LP.box(r, Vector3(0.5, 0.04, 0.2), Vector3(0, WY - 0.26, bz + 0.1), wood)
		"workshop":
			LP.box(r, Vector3(W - 0.05, 0.08, D - 0.05), Vector3(0, 0.78, 0), Color("6a7078"))
			LP.box(r, Vector3(0.45, 0.72, D - 0.12), Vector3(-W / 2 + 0.28, 0.37, 0), Color("c84a3a"))   # 红色工具柜
			for k in 4:
				LP.box(r, Vector3(0.38, 0.02, 0.02), Vector3(-W / 2 + 0.28, 0.15 + k * 0.16, D / 2 - 0.05), white)
			LP.box(r, Vector3(0.08, 0.75, D - 0.12), Vector3(W / 2 - 0.08, 0.38, 0), Color("4a4e56"))
			LP.box(r, Vector3(0.2, 0.06, 0.26), Vector3(0.35, 0.85, 0), dark)   # 台钻
			LP.cyl(r, 0.025, 0.5, Vector3(0.35, 1.08, -0.1), metal, Vector3.ZERO, 6)
			LP.box(r, Vector3(0.16, 0.16, 0.26), Vector3(0.35, 1.28, -0.02), Color("3a7a4a"))
			LP.cyl(r, 0.015, 0.18, Vector3(0.35, 1.12, 0.06), metal, Vector3.ZERO, 6)
			LP.box(r, Vector3(0.18, 0.12, 0.12), Vector3(-0.1, 0.88, 0.12), Color("3a5a8a"))   # 台钳
			LP.box(r, Vector3(W - 0.1, 0.45, 0.03), Vector3(0, 1.12, -D / 2 + 0.03), Color("b08a5a"))
		"printer":
			LP.box(r, Vector3(W - 0.08, 0.5, D - 0.08), Vector3(0, 0.25, 0), dark)
			for x in [-W / 2 + 0.08, W / 2 - 0.08]:
				for z in [-D / 2 + 0.08, D / 2 - 0.08]:
					LP.box(r, Vector3(0.04, 0.6, 0.04), Vector3(x, 0.8, z), Color("e87a30"))
			LP.box(r, Vector3(W - 0.1, 0.05, D - 0.1), Vector3(0, 1.1, 0), Color("e87a30"))
			LP.box(r, Vector3(W - 0.16, 0.03, 0.03), Vector3(0, 0.88, 0), metal)
			LP.box(r, Vector3(0.1, 0.12, 0.1), Vector3(0.08, 0.85, 0.02), Color("3a3e46"))
			LP.cyl(r, 0.12, 0.16, Vector3(0.04, 0.6, 0), Color("73d8f7"), Vector3.ZERO, 8, 0.06, 0.8)   # 打了一半的零件
			LP.cyl(r, 0.12, 0.06, Vector3(-0.2, 1.18, 0), Color("a7f070"), Vector3(PI / 2, 0, 0), 10)
		"recomb":
			LP.cyl(r, 0.28, 0.5, Vector3(-0.1, 0.25, 0), Color("3a3460"), Vector3.ZERO, 8)
			LP.cyl(r, 0.22, 0.06, Vector3(-0.1, 0.52, 0), Color("73eff7"), Vector3.ZERO, 8, -1.0, 2.5)
			for k in 3:
				var a := k * TAU / 3.0
				LP.box(r, Vector3(0.05, 0.6, 0.05), Vector3(-0.1 + cos(a) * 0.24, 0.85, sin(a) * 0.24), Color("6a5a9a"), Vector3(sin(a) * 0.25, 0, -cos(a) * -0.25))
			LP.ball(r, 0.1, Vector3(-0.1, 0.9, 0), Color("c27bd6"), Vector3.ONE, 3.0, 6)
			LP.box(r, Vector3(0.24, 0.7, 0.35), Vector3(W / 2 - 0.16, 0.35, 0), Color("4a4278"))
			LP.box(r, Vector3(0.18, 0.12, 0.01), Vector3(W / 2 - 0.16, 0.55, 0.18), Color("73eff7"), Vector3.ZERO, 2.0)
		"radio":
			LP.box(r, Vector3(0.28, 0.03, 0.14), Vector3(0, WY - 0.1, bz + 0.07), wood)
			LP.box(r, Vector3(0.25, 0.16, 0.1), Vector3(0, WY, bz + 0.07), Color("a8603a"))
			LP.cyl(r, 0.05, 0.02, Vector3(-0.05, WY, bz + 0.125), Color("e8d8a8"), Vector3(PI / 2, 0, 0), 10)
			LP.box(r, Vector3(0.07, 0.03, 0.01), Vector3(0.07, WY + 0.03, bz + 0.125), Color("ffb040"), Vector3.ZERO, 2.0)
			LP.box(r, Vector3(0.01, 0.2, 0.01), Vector3(0.1, WY + 0.16, bz + 0.07), metal, Vector3(0, 0, -0.4))
		"harmonica":
			LP.box(r, Vector3(0.24, 0.16, 0.02), Vector3(0, WY, bz + 0.01), wood2)
			LP.box(r, Vector3(0.18, 0.05, 0.04), Vector3(0, WY, bz + 0.035), Color("d0d4dc"), Vector3(0, 0, 0.15))
			LP.box(r, Vector3(0.14, 0.02, 0.045), Vector3(0, WY, bz + 0.036), Color("8a2a2a"), Vector3(0, 0, 0.15))
		"books":
			for y in [WY - 0.2, WY + 0.06]:
				LP.box(r, Vector3(W - 0.04, 0.03, 0.18), Vector3(0, y, bz + 0.09), wood)
				var x := -W / 2 + 0.07
				var k := 0
				while x < W / 2 - 0.08:
					var bw := 0.035 + (k * 7 % 4) * 0.01
					var bh := 0.15 + (k * 5 % 4) * 0.015
					LP.box(r, Vector3(bw, bh, 0.12), Vector3(x, y + 0.015 + bh / 2, bz + 0.08), [Color("a8432e"), Color("d8a23c"), Color("4a7a8a"), Color("5a7a4a"), Color("7a4a7a")][(k * 3 + int(y * 10)) % 5], Vector3(0, 0, 0.18 if k == 7 else 0.0))
					x += bw + 0.008
					k += 1
		"puzzle":
			LP.box(r, Vector3(0.5, 0.02, 0.4), Vector3(0, 0.02, 0), wood2)
			for k in 12:
				LP.box(r, Vector3(0.09, 0.015, 0.09), Vector3(-0.16 + (k % 4) * 0.1, 0.035, -0.1 + (k / 4) * 0.1), [Color("7ac0e8"), Color("e8a050"), Color("6ab04a")][k / 4].lightened((k % 3) * 0.08), Vector3(0, 0.5 if k == 11 else 0.0, 0))
			LP.box(r, Vector3(0.2, 0.06, 0.14), Vector3(0.14, 0.04, 0.2), Color("c84a3a"))
		"desk":
			LP.box(r, Vector3(W - 0.06, 0.05, D - 0.12), Vector3(0, 0.7, -0.04), wood2)
			LP.box(r, Vector3(0.28, 0.66, D - 0.16), Vector3(-W / 2 + 0.19, 0.34, -0.04), wood)
			LP.box(r, Vector3(0.05, 0.68, D - 0.16), Vector3(W / 2 - 0.08, 0.34, -0.04), wood)
			for k in 3:
				LP.box(r, Vector3(0.22, 0.02, 0.02), Vector3(-W / 2 + 0.19, 0.18 + k * 0.2, D / 2 - 0.11), Color("d8b860"))
			LP.box(r, Vector3(0.24, 0.02, 0.17), Vector3(0.05, 0.735, 0), white, Vector3(0, 0.15, 0))
			LP.cyl(r, 0.05, 0.02, Vector3(0.3, 0.735, -0.1), Color("3a6a4a"), Vector3.ZERO, 8)
			LP.box(r, Vector3(0.02, 0.25, 0.02), Vector3(0.3, 0.86, -0.1), Color("3a6a4a"))
			LP.cyl(r, 0.08, 0.08, Vector3(0.26, 0.99, -0.07), Color("ffe0a0"), Vector3(0.3, 0, 0.4), 8, 0.03, 1.6)
		"easel":
			for x in [-0.17, 0.17]:
				LP.box(r, Vector3(0.03, 1.15, 0.03), Vector3(x, 0.56, 0), wood2, Vector3(-0.12, 0, -x * 0.4))
			LP.box(r, Vector3(0.03, 1.1, 0.03), Vector3(0, 0.54, -0.17), wood2, Vector3(0.2, 0, 0))
			LP.box(r, Vector3(0.5, 0.42, 0.03), Vector3(0, 0.88, 0.02), white, Vector3(-0.12, 0, 0))
			LP.box(r, Vector3(0.44, 0.14, 0.01), Vector3(0, 0.97, 0.03), Color("f0a860"), Vector3(-0.12, 0, 0))   # 画的是公路夕阳
			LP.box(r, Vector3(0.44, 0.12, 0.01), Vector3(0, 0.85, 0.045), Color("c88a5a"), Vector3(-0.12, 0, 0))
			LP.box(r, Vector3(0.06, 0.12, 0.012), Vector3(0, 0.85, 0.05), Color("4a4440"), Vector3(-0.12, 0, 0))
			LP.ball(r, 0.04, Vector3(0.1, 0.97, 0.035), Color("ffe080"), Vector3(1, 1, 0.3), 0.6, 8)
			LP.box(r, Vector3(0.45, 0.03, 0.08), Vector3(0, 0.65, 0.07), wood)
		"dumbbell":
			LP.box(r, Vector3(W - 0.06, 0.05, 0.2), Vector3(0, 0.4, 0), dark)
			for x in [-W / 2 + 0.08, W / 2 - 0.08]:
				LP.box(r, Vector3(0.05, 0.4, 0.22), Vector3(x, 0.2, 0), dark)
			for k in 3:
				var x := -0.24 + k * 0.24
				LP.cyl(r, 0.018, 0.18, Vector3(x, 0.5, 0), metal, Vector3(PI / 2, 0, 0), 6)
				for z in [-0.08, 0.08]:
					LP.cyl(r, 0.06 + k * 0.012, 0.05, Vector3(x, 0.5, z), [Color("c84a3a"), Color("4a6ab0"), dark][k], Vector3(PI / 2, 0, 0), 8)
		"treadmill":
			LP.box(r, Vector3(W - 0.1, 0.12, D - 0.1), Vector3(0, 0.08, 0), Color("4a4e56"))
			LP.box(r, Vector3(W - 0.2, 0.02, D - 0.22), Vector3(-0.04, 0.15, 0), dark)
			for z in [-D / 2 + 0.07, D / 2 - 0.07]:
				LP.box(r, Vector3(0.05, 0.9, 0.04), Vector3(W / 2 - 0.14, 0.55, z), metal, Vector3(0, 0, -0.12))
			LP.box(r, Vector3(0.08, 0.2, D - 0.08), Vector3(W / 2 - 0.08, 1.02, 0), Color("3a3e46"), Vector3(0, 0, 0.3))
			LP.box(r, Vector3(0.01, 0.1, 0.24), Vector3(W / 2 - 0.13, 1.04, 0), Color("a7f070"), Vector3(0, 0, 0.3), 2.0)
		"beanbag":
			LP.ball(r, 0.28, Vector3(0, 0.18, 0), Color("e0803a"), Vector3(1.0, 0.66, 1.0), 0.0, 10)
			LP.ball(r, 0.2, Vector3(0, 0.34, -0.12), Color("e89050"), Vector3(1.15, 0.8, 0.7), 0.0, 10)
		"sofa":
			LP.box(r, Vector3(W - 0.08, 0.26, D - 0.1), Vector3(0, 0.17, 0), Color("4a7a78"))
			LP.box(r, Vector3(W - 0.08, 0.5, 0.16), Vector3(0, 0.5, -D / 2 + 0.12), Color("4a7a78"))
			for x in [-W / 2 + 0.1, W / 2 - 0.1]:
				LP.box(r, Vector3(0.14, 0.45, D - 0.08), Vector3(x, 0.27, 0), Color("3e6a68"))
			for s in [-1, 1]:
				LP.box(r, Vector3(W / 2 - 0.2, 0.1, D - 0.24), Vector3(s * (W / 4 - 0.08), 0.35, 0.05), Color("5a9490"))
				LP.box(r, Vector3(0.24, 0.22, 0.1), Vector3(s * (W / 2 - 0.3), 0.5, -0.1), Color("e8b050") if s > 0 else Color("d86a4a"), Vector3(-0.3, 0, s * 0.2))
		"massage":
			LP.box(r, Vector3(W - 0.2, 0.3, D - 0.25), Vector3(0, 0.2, 0), dark)
			LP.box(r, Vector3(W - 0.36, 0.12, D - 0.3), Vector3(0, 0.38, 0.04), Color("8a3a32"))
			LP.box(r, Vector3(W - 0.3, 0.7, 0.16), Vector3(0, 0.72, -D / 2 + 0.2), Color("8a3a32"), Vector3(-0.25, 0, 0))
			for x in [-W / 2 + 0.14, W / 2 - 0.14]:
				LP.box(r, Vector3(0.14, 0.32, D - 0.3), Vector3(x, 0.4, 0), Color("3a3432"))
			LP.box(r, Vector3(W - 0.4, 0.1, 0.22), Vector3(0, 0.26, D / 2 - 0.1), Color("8a3a32"), Vector3(0.4, 0, 0))
			LP.box(r, Vector3(0.02, 0.06, 0.1), Vector3(W / 2 - 0.06, 0.5, 0.1), Color("73eff7"), Vector3.ZERO, 2.0)
		"console":
			LP.box(r, Vector3(0.74, 0.42, 0.05), Vector3(0, WY + 0.04, bz + 0.03), dark)
			var gs := LP.box(r, Vector3(0.68, 0.36, 0.01), Vector3(0, WY + 0.04, bz + 0.06), Color("5a8ae8"), Vector3.ZERO, 1.6)
			r.set_meta("screen", gs)
			LP.box(r, Vector3(0.3, 0.06, 0.14), Vector3(0, WY - 0.24, bz + 0.08), white)
			LP.box(r, Vector3(0.06, 0.02, 0.01), Vector3(0.08, WY - 0.24, bz + 0.155), Color("73eff7"), Vector3.ZERO, 3.0)
		"record":
			LP.box(r, Vector3(W - 0.06, 0.55, D - 0.03), Vector3(0, 0.28, 0), wood)
			LP.box(r, Vector3(W - 0.14, 0.3, 0.02), Vector3(0, 0.26, D / 2 - 0.01), Color("3a2a20"))
			for k in 8:
				LP.box(r, Vector3(0.02, 0.26, 0.02), Vector3(-0.18 + k * 0.05, 0.26, D / 2), Color.from_hsv(k / 8.0, 0.5, 0.8))   # 一排唱片
			LP.box(r, Vector3(0.4, 0.05, 0.26), Vector3(0, 0.58, 0), wood2)
			var disc := LP.cyl(r, 0.12, 0.015, Vector3(-0.04, 0.615, 0), Color("1a1a1a"), Vector3.ZERO, 16)
			LP.cyl(disc, 0.04, 0.02, Vector3(0, 0.002, 0), Color("e0503a"), Vector3.ZERO, 10)
			LP.box(r, Vector3(0.02, 0.02, 0.16), Vector3(0.12, 0.64, 0), metal, Vector3(0, 0.4, 0))
		"speaker":
			for s in [-1, 1]:
				LP.box(r, Vector3(0.24, 0.8, D - 0.04), Vector3(s * (W / 2 - 0.14), 0.4, 0), dark)
				LP.cyl(r, 0.09, 0.02, Vector3(s * (W / 2 - 0.14), 0.25, D / 2 - 0.01), Color("5a5a62"), Vector3(PI / 2, 0, 0), 12)
				LP.cyl(r, 0.05, 0.03, Vector3(s * (W / 2 - 0.14), 0.25, D / 2 - 0.005), Color("c8a040"), Vector3(PI / 2, 0, 0), 10)
				LP.cyl(r, 0.06, 0.02, Vector3(s * (W / 2 - 0.14), 0.56, D / 2 - 0.01), Color("5a5a62"), Vector3(PI / 2, 0, 0), 10)
			LP.box(r, Vector3(0.34, 0.3, D - 0.08), Vector3(0, 0.15, 0), Color("3a3e46"))
			for k in 6:
				LP.box(r, Vector3(0.03, 0.04 + (k * 5 % 4) * 0.03, 0.01), Vector3(-0.1 + k * 0.04, 0.18, D / 2 - 0.035), Color("a7f070") if k < 4 else Color("f0a040"), Vector3.ZERO, 2.5)
		"karaoke":
			LP.box(r, Vector3(W - 0.1, 0.9, D - 0.2), Vector3(0, 0.45, -0.04), Color("6a3a8a"))
			LP.box(r, Vector3(W - 0.2, 0.3, 0.02), Vector3(0, 0.7, D / 2 - 0.13), Color("f070c0"), Vector3.ZERO, 1.8)
			LP.box(r, Vector3(W - 0.16, 0.26, 0.02), Vector3(0, 0.28, D / 2 - 0.13), dark)
			for k in 6:
				LP.ball(r, 0.025, Vector3(-0.2 + k * 0.08, 0.93, D / 2 - 0.15), [Color("ffd040"), Color("73eff7"), Color("f070c0")][k % 3], Vector3.ONE, 3.0, 5)
			LP.cyl(r, 0.012, 0.9, Vector3(0.22, 0.45, D / 2 - 0.05), metal, Vector3.ZERO, 5)
			LP.ball(r, 0.04, Vector3(0.22, 0.93, D / 2 - 0.05), dark, Vector3.ONE, 0.0, 6)
		"aquarium":
			LP.box(r, Vector3(W - 0.06, 0.5, D - 0.03), Vector3(0, 0.25, 0), wood)
			LP.box(r, Vector3(W - 0.1, 0.4, D - 0.07), Vector3(0, 0.72, 0), Color("3a90c8"), Vector3.ZERO, 0.7)
			LP.box(r, Vector3(W - 0.08, 0.05, D - 0.05), Vector3(0, 0.95, 0), dark)
			LP.box(r, Vector3(W - 0.1, 0.05, D - 0.06), Vector3(0, 0.54, 0), Color("e0c890"))
			for k in 4:
				LP.ball(r, 0.035, Vector3(-0.3 + k * 0.2, 0.65 + (k * 3 % 4) * 0.06, D / 2 - 0.025), [Color("ff8a30"), Color("ffd040"), Color("ff6a6a"), Color("f4f4f4")][k], Vector3(1.6, 1, 0.4), 0.6, 6)
			for x in [-0.34, 0.1, 0.34]:
				LP.box(r, Vector3(0.02, 0.2, 0.01), Vector3(x, 0.65, D / 2 - 0.028), Color("5ac86a"), Vector3(0, 0, 0.15), 0.4)
		"projector":
			LP.box(r, Vector3(W - 0.06, 0.04, 0.06), Vector3(0, WY + 0.28, bz + 0.04), dark)
			LP.box(r, Vector3(W - 0.1, 0.5, 0.015), Vector3(0, WY + 0.02, bz + 0.03), white)
			var ps := LP.box(r, Vector3(W - 0.18, 0.43, 0.01), Vector3(0, WY + 0.02, bz + 0.042), Color("8ab8e0"), Vector3.ZERO, 1.3)
			r.set_meta("screen", ps)
			LP.box(r, Vector3(W - 0.18, 0.1, 0.012), Vector3(0, WY - 0.14, bz + 0.043), Color("3a5a4a"), Vector3.ZERO, 0.6)
			LP.ball(r, 0.05, Vector3(0.35, WY + 0.1, bz + 0.045), Color("ffe8a0"), Vector3(1, 1, 0.2), 2.0, 8)
		"pool":
			for x in [-W / 2 + 0.16, W / 2 - 0.16]:
				for z in [-D / 2 + 0.14, D / 2 - 0.14]:
					LP.box(r, Vector3(0.1, 0.5, 0.1), Vector3(x, 0.25, z), wood)
			LP.box(r, Vector3(W - 0.08, 0.16, D - 0.08), Vector3(0, 0.55, 0), wood)
			LP.box(r, Vector3(W - 0.22, 0.02, D - 0.22), Vector3(0, 0.635, 0), Color("2a8a5a"))
			for k in 6:
				LP.cyl(r, 0.04, 0.01, Vector3((k % 3 - 1) * (W / 2 - 0.12), 0.645, (D / 2 - 0.12) * (1 if k < 3 else -1)), Color("101010"), Vector3.ZERO, 8)
			for k in 7:
				LP.ball(r, 0.028, Vector3(-0.35 + (k * 5 % 7) * 0.12, 0.672, -0.15 + (k * 3 % 5) * 0.08), [Color("f4f4f4"), Color("f0c040"), Color("e04a3a"), Color("3a60c0"), Color("2a2a2a"), Color("8a3a8a"), Color("e87a30")][k], Vector3.ONE, 0.0, 6)
		"poster":
			LP.box(r, Vector3(0.4, 0.5, 0.012), Vector3(0, WY, bz + 0.01), Color("e8d8b0"), Vector3(0, 0, 0.03))
			LP.box(r, Vector3(0.34, 0.3, 0.012), Vector3(0, WY + 0.05, bz + 0.014), Color("3a7a9a"), Vector3(0, 0, 0.03))
			LP.ball(r, 0.07, Vector3(0.06, WY + 0.08, bz + 0.016), Color("f0903a"), Vector3(1, 1, 0.15), 0.0, 10)
			LP.box(r, Vector3(0.34, 0.07, 0.012), Vector3(0, WY - 0.08, bz + 0.018), Color("2a4a3a"), Vector3(0, 0, 0.03))
			LP.box(r, Vector3(0.28, 0.05, 0.012), Vector3(0, WY - 0.18, bz + 0.014), Color("c84a3a"), Vector3(0, 0, 0.03))
		"photo":
			LP.box(r, Vector3(0.26, 0.2, 0.025), Vector3(0, WY, bz + 0.012), Color("c8a050"))
			LP.box(r, Vector3(0.21, 0.15, 0.01), Vector3(0, WY, bz + 0.028), Color("d8ccb0"))
			for k in 3:
				LP.ball(r, 0.022 - int(k == 1) * 0.006, Vector3(-0.055 + k * 0.055, WY + 0.02 - int(k == 1) * 0.02, bz + 0.034), Color("e8b890"), Vector3(1, 1, 0.4), 0.0, 6)
				LP.box(r, Vector3(0.045, 0.05, 0.008), Vector3(-0.055 + k * 0.055, WY - 0.035, bz + 0.034), [Color("4a6a9a"), Color("e8b050"), Color("b84a5a")][k])
		"curtain":
			LP.box(r, Vector3(0.6, 0.42, 0.02), Vector3(0, WY, bz + 0.01), Color("a8d8f0"), Vector3.ZERO, 0.5)
			LP.box(r, Vector3(0.02, 0.42, 0.03), Vector3(0, WY, bz + 0.015), white)
			LP.box(r, Vector3(W - 0.04, 0.03, 0.04), Vector3(0, WY + 0.25, bz + 0.05), wood)
			for s in [-1, 1]:
				for k in 3:
					LP.box(r, Vector3(0.075, 0.5, 0.04), Vector3(s * (0.4 - k * 0.07), WY - 0.01, bz + 0.04 + (k % 2) * 0.015), Color("d8705a") if k % 2 else Color("e08a70"))
		"lights":
			for k in 12:
				var x := -W / 2 + 0.08 + k * (W - 0.16) / 11.0
				var y := WY + 0.24 - absf(sin(k * PI / 5.5)) * 0.1
				LP.ball(r, 0.028, Vector3(x, y, bz + 0.04), Color("ffd070"), Vector3.ONE, 4.0, 5)
				LP.box(r, Vector3((W - 0.16) / 11.0, 0.008, 0.008), Vector3(x + 0.05, y + 0.03, bz + 0.03), dark)
			var l := OmniLight3D.new()
			l.position = Vector3(0, WY + 0.1, 0.1)
			l.light_color = Color("ffc070")
			l.omni_range = 1.8
			l.light_energy = 0.45
			r.add_child(l)
		"wallpaper":
			LP.box(r, Vector3(W, 1.15, 0.008), Vector3(0, 0.62, bz + 0.002), Color("e8d4b0"))
			for k in 9:
				LP.box(r, Vector3(0.05, 1.15, 0.009), Vector3(-W / 2 + 0.1 + k * 0.2, 0.62, bz + 0.003), Color("d8b088"))
			LP.box(r, Vector3(W, 0.05, 0.015), Vector3(0, 0.45, bz + 0.006), Color("8a5a3c"))
		"woodfloor":
			for k in int(f.d) * 2:
				var z := -D / 2 + 0.075 + k * 0.15
				for j in 2:
					var sp := 0.5 if k % 2 == 0 else 0.3
					var ln := W * (sp if j == 0 else 1.0 - sp)
					LP.box(r, Vector3(ln - 0.008, 0.012, 0.142), Vector3(-W / 2 + ln / 2 if j == 0 else W / 2 - ln / 2, 0.008, z), [Color("b07a4a"), Color("a06c3e"), Color("bc8856")][(k + j) % 3])
		"heater":
			LP.box(r, Vector3(0.24, 0.5, 0.18), Vector3(0, 0.27, 0), white)
			for k in 4:
				LP.box(r, Vector3(0.18, 0.025, 0.01), Vector3(0, 0.2 + k * 0.08, 0.095), Color("ff7a30"), Vector3.ZERO, 2.5)
		"ac":
			LP.box(r, Vector3(W - 0.1, 0.26, 0.2), Vector3(0, WY + 0.14, bz + 0.1), white)
			LP.box(r, Vector3(W - 0.2, 0.04, 0.02), Vector3(0, WY + 0.05, bz + 0.2), Color("8a9098"))
			LP.box(r, Vector3(0.1, 0.04, 0.01), Vector3(W / 2 - 0.2, WY + 0.2, bz + 0.205), Color("73eff7"), Vector3.ZERO, 2.5)
		"diffuser":
			LP.box(r, Vector3(0.2, 0.025, 0.14), Vector3(0, WY - 0.1, bz + 0.07), wood)
			LP.cyl(r, 0.055, 0.14, Vector3(0, WY - 0.02, bz + 0.07), Color("c8a0d8"), Vector3.ZERO, 10, 0.03, 0.9)
		"boxes":
			LP.box(r, Vector3(0.34, 0.3, 0.34), Vector3(-0.1, 0.15, -0.06), Color("b8905c"))
			LP.box(r, Vector3(0.26, 0.24, 0.28), Vector3(0.16, 0.12, 0.12), Color("a88050"), Vector3(0, 0.2, 0))
			LP.box(r, Vector3(0.28, 0.24, 0.28), Vector3(-0.08, 0.42, -0.05), Color("c49c68"), Vector3(0, 0.3, 0))
			LP.box(r, Vector3(0.06, 0.005, 0.28), Vector3(-0.08, 0.545, -0.05), Color("e0d0a0"), Vector3(0, 0.3, 0))
		"locker":
			LP.box(r, Vector3(W - 0.06, 0.42, 0.24), Vector3(0, WY + 0.02, bz + 0.12), Color("5a7a8a"))
			for x in [-0.14, 0.14]:
				LP.box(r, Vector3(0.012, 0.4, 0.01), Vector3(x, WY + 0.02, bz + 0.243), Color("3a525e"))
			for k in 3:
				LP.box(r, Vector3(0.03, 0.06, 0.02), Vector3(-0.2 + k * 0.28, WY, bz + 0.25), metal)
		"rack":
			for x in [-W / 2 + 0.04, W / 2 - 0.04]:
				for z in [-0.11, 0.11]:
					LP.box(r, Vector3(0.03, 1.3, 0.03), Vector3(x, 0.65, z), metal)
			for k in 4:
				var y := 0.12 + k * 0.36
				LP.box(r, Vector3(W - 0.04, 0.025, D - 0.04), Vector3(0, y, 0), metal.darkened(0.2))
				for j in 3:
					LP.box(r, Vector3(0.2, 0.14 + (k + j) % 2 * 0.06, 0.18), Vector3(-0.26 + j * 0.26, y + 0.1 + (k + j) % 2 * 0.03, 0), [Color("b8905c"), Color("4a7a4a"), Color("a83a2a"), Color("4a6a9a")][(k * 2 + j) % 4])
		"ammorack":
			for y in [WY - 0.2, WY + 0.08]:
				LP.box(r, Vector3(W - 0.06, 0.025, 0.2), Vector3(0, y, bz + 0.1), dark)
				for k in 3:
					LP.box(r, Vector3(0.22, 0.15, 0.15), Vector3(-0.26 + k * 0.26, y + 0.09, bz + 0.1), Color("5a6a3e"))
					LP.box(r, Vector3(0.1, 0.03, 0.01), Vector3(-0.26 + k * 0.26, y + 0.09, bz + 0.18), Color("f0c850"))
		"xstore":
			LP.box(r, Vector3(W - 0.06, 0.46, 0.12), Vector3(0, WY, bz + 0.06), Color("4a4278"))
			LP.box(r, Vector3(W - 0.16, 0.34, 0.02), Vector3(0, WY, bz + 0.125), Color("1a1030"))
			for k in 5:
				LP.ball(r, 0.02, Vector3(-0.16 + (k * 3 % 5) * 0.08, WY - 0.1 + (k * 2 % 5) * 0.05, bz + 0.14), Color("f4e8ff"), Vector3.ONE, 3.0, 4)
			LP.box(r, Vector3(W - 0.1, 0.02, 0.02), Vector3(0, WY + 0.19, bz + 0.13), Color("73eff7"), Vector3.ZERO, 3.0)
			LP.box(r, Vector3(W - 0.1, 0.02, 0.02), Vector3(0, WY - 0.19, bz + 0.13), Color("73eff7"), Vector3.ZERO, 3.0)
	return r
