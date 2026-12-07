# 左上角的汽车仪表盘（照网页版 js/roaddash.js）：速度表、里程、油量 / 电量表、耐久条、弹药 / 零件、时钟、警示灯。
# 风格跟着车的配置自动变：
#   老式指针仪表（边框是车漆颜色）→ 电单车是绿色液晶码表
#   研究过 3 项以上、或改装件平均「精良」以上 → 车载电脑（青色）
#   装了 3 件以上「军用」以上的改装件 → 军用战术终端（琥珀色）
#   反重力悬浮、外星 AI 核心、或装了「外星」品阶改装件 → 外星全息（紫色）
extends Control

var main: Node
var force := ""     # 测试：强制某种风格
var t := 0.0
var icons := {}

const H := 150.0
const NAMES := {"analog": "老式指针仪表", "lcd": "液晶码表", "tech": "车载电脑", "mil": "军用战术终端", "holo": "外星全息面板"}
const PAL := {
	"tech": {"bg": "071425", "grid": "0d2238", "frame": "2fd2ff", "on": "73eff7", "off": "12324d", "hot": "ff5f7a", "text": "9ff6ff", "dim": "3e7896"},
	"mil": {"bg": "1c2414", "grid": "2a3520", "frame": "c8a640", "on": "ffcd75", "off": "3b4626", "hot": "ff6b3d", "text": "ffe0a0", "dim": "8a8a5a"},
	"holo": {"bg": "170b2b", "grid": "2b1650", "frame": "c27bd6", "on": "e2b8ff", "off": "3a2160", "hot": "73eff7", "text": "f2dcff", "dim": "8d6ab0"},
	"analog": {"text": "f4f4f4", "dim": "c8b89a", "hot": "ff6a3d", "on": "a7c060", "off": "3a2c22"},
	"lcd": {"text": "1d2a14", "dim": "4c5e3a", "hot": "1d2a14", "on": "1d2a14", "off": "8a9e75"},
}
# 车漆颜色 + 装饰条（老式仪表的边框）
const BODY := {"courier": ["e8dcc0", "e07a3a"], "garbage": ["6a8a4a", "e8c040"], "ebike": ["3a4a5a", "73eff7"], "trike": ["d8dce4", "73eff7"], "pickup": ["a83a2a", "e8dcc0"], "icecream": ["f0a0c0", "8ad8e8"]}

# 12×12 像素图标（每个字母一种颜色）
const ICON_PAL := {"k": "0d0d14", "D": "2b2b33", "G": "4a4a55", "L": "6b6b78", "Y": "ffcd75", "B": "2f7fd8", "b": "6fc0ff", "W": "bfe6ff",
	"S": "8a97a8", "H": "c3cfdc", "R": "b5713f", "r": "7a4526", "T": "b8c2cc", "N": "c0392b", "w": "f4f4f4", "O": "f0a040", "X": "e23b3b", "g": "c9ced6",
	"P": "8a5a2b", "C": "e8c25a", "c": "b0902a", "u": "d08a3a", "V": "3a4466", "Z": "ffe066", "M": "9b5fd0", "m": "e2b8ff", "n": "5b2f8a", "E": "ffb02e", "e": "a8661a"}
const ICON_MAP := {
	"fuel": ["..kkkkkkkk..", ".kGLGGGGGGk.", ".kDLDDDDDDk.", ".kDLDDDDDDk.", ".kGLGGGGGGk.", ".kDLYYYYDDk.", ".kDLYDDYDDk.", ".kGLYYYYGGk.", ".kDLDDDDDDk.", ".kDLDDDDDDk.", ".kGLGGGGGGk.", "..kkkkkkkk.."],
	"water": ["...kkkkkk...", "..k......k..", ".k........k.", "kkkkkkkkkkkk", "kWWWWWWWWWWk", "kBbBBBBBBBBk", ".kBbBBBBBBk.", ".kBbBBBBBBk.", ".kBbBBBBBBk.", "..kBbBBBBk..", "..kBBBBBBk..", "...kkkkkk..."],
	"scrap": ["kkkkkkk.....", "kSHHHSkRr.Rr", "kkkSkkkrR.rR", "..kSk..Rr.Rr", "..kHk..rR.rR", "..kHk..Rr.Rr", "..kSk..rR.rR", "..kSk..Rr.Rr", "..kSk..rR.rR", "kkkSkkkRr.Rr", "kSSSSSkrR.rR", "kkkkkkk....."],
	"food": ["..kkkkkkkk..", ".kTTTTTTTTk.", ".kkkkkkkkkk.", ".kNNNNNNNNk.", ".kNwwwwwwNk.", ".kNwOOOOwNk.", ".kNwOOOOwNk.", ".kNwwwwwwNk.", ".kNNNNNNNNk.", ".kkkkkkkkkk.", ".kTTTTTTTTk.", "..kkkkkkkk.."],
	"med": ["....kkkk....", "....k..k....", "kkkkkkkkkkkk", "kwwwwwwwwwwk", "kwwwwXXwwwwk", "kwwwwXXwwwwk", "kwwXXXXXXwwk", "kwwXXXXXXwwk", "kwwwwXXwwwwk", "kwwwwXXwwwwk", "kggggggggggk", "kkkkkkkkkkkk"],
	"ammo": ["..P...P...P.", ".PuP.PuP.PuP", ".uuP.uuP.uuP", ".kkk.kkk.kkk", ".CCc.CCc.CCc", ".CCc.CCc.CCc", ".CCc.CCc.CCc", ".CCc.CCc.CCc", ".CCc.CCc.CCc", ".CCc.CCc.CCc", ".kkk.kkk.kkk", "............"],
	"power": ["....kkkk....", ".kkkkkkkkkk.", ".kVVVVVVVVk.", ".kVVVVZZVVk.", ".kVVVZZVVVk.", ".kVVZZZZZVk.", ".kVVVVZZVVk.", ".kVVVZZVVVk.", ".kVVZZVVVVk.", ".kVVVVVVVVk.", ".kkkkkkkkkk.", "............"],
	"alien": [".....kk.....", "....kmMk....", "....kmMk..k.", "...kmMMk.kmk", "...kmMMnkmMk", "..kmMMMnkmMk", "..kmMMMnkMk.", "..kmMMnkMnk.", ".kmkmMnkMk..", "kmMkmMnkk...", ".kMnkMnk....", "..kkkkkk...."],
	"engine": ["............", "...EEEE.....", "....EE......", ".EEEEEEEE.E.", "EeeeeeeeEEE.", "EeE....eE.E.", "EeE....eE...", "EeE....eEEE.", "EeeeeeeeE.E.", ".EEEEEEEE...", "............", "............"],
}

func _ready() -> void:
	custom_minimum_size = Vector2(560, H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in ICON_MAP:
		var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var rows: Array = ICON_MAP[k]
		for y in 12:
			var row: String = rows[y]
			for x in row.length():
				var ch := row[x]
				if ICON_PAL.has(ch):
					img.set_pixel(x, y, Color(ICON_PAL[ch]))
		img.resize(48, 48, Image.INTERPOLATE_NEAREST)
		icons[k] = ImageTexture.create_from_image(img)

# 现在用哪种风格
func style() -> String:
	if force != "":
		return force
	var car: Node3D = main.car
	var n := 0
	var n4 := 0
	var sum := 0.0
	var alien := false
	for k in car.mounts:
		var tt := int(car.mounts[k].get("t", 2))
		n += 1
		sum += tt
		if tt >= 4:
			n4 += 1
		if tt >= 6:
			alien = true
	if car.hover > 0.0 or car.has_effect("ai") or alien:
		return "holo"
	if n4 >= 3:
		return "mil"
	if car.learned.size() >= 3 or (n >= 3 and sum / n >= 3.0):
		return "tech"
	return "lcd" if car.veh_id in ["ebike", "trike"] else "analog"

func _process(dt: float) -> void:
	t += dt
	queue_redraw()

func _txt(s: String, p: Vector2, sz: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER, w := 120.0) -> void:
	var x := p.x - w / 2.0 if align == HORIZONTAL_ALIGNMENT_CENTER else (p.x - w if align == HORIZONTAL_ALIGNMENT_RIGHT else p.x)
	draw_string(main.ui_font, Vector2(x, p.y + sz * 0.36), s, align, w, sz, col)

func _icon(k: String, r: Rect2, a := 1.0) -> void:
	draw_texture_rect(icons[k], r, false, Color(1, 1, 1, a))

func _draw() -> void:
	var car: Node3D = main.car
	if car == null:
		return
	var st := style()
	var W := size.x
	var res: Dictionary = main.res
	var sp: float = car.speed * 3.6
	var vmax: float = maxf(60.0, ceil(car.V.vmax * 3.6 * maxf(1.0, 1.0 + car.speed_pct) * 1.2 / 20.0) * 20.0)
	var sf := clampf(sp / vmax, 0.0, 1.0)
	var p: Dictionary = PAL[st]
	var text := Color(p.text)
	var dim := Color(p.dim)
	var hot := Color(p.hot)
	var on := Color(p.on)
	var off := Color(p.off)
	var gs := [["fuel", res.fuel / maxf(1.0, car.fuel_cap), int(res.fuel), res.fuel < car.fuel_cap * 0.15],
		["power", res.power / maxf(1.0, car.power_cap()), int(res.power), res.power < car.power_cap() * 0.15]]
	var c := Vector2(72, H / 2.0)
	var r := 60.0
	var a0 := PI * 0.75
	var a1 := PI * 2.25
	# ---------- 底板 + 速度表 + 小表 ----------
	match st:
		"analog":
			var bd: Array = BODY.get(car.veh_id, BODY.courier)
			var body := Color(bd[0]).lerp(Color("8a7a62"), 0.3)
			draw_rect(Rect2(0, 0, W, H), Color("24160f"))
			draw_rect(Rect2(2, 2, W - 4, H - 4), body)
			draw_rect(Rect2(2, 2, W - 4, 2), body.lightened(0.3))
			for i in 40:   # 锈点、划痕
				var x := fmod(i * 97.3, W - 8) + 4
				var y := 4.0 + (i % 3) * 0.0 + (2.0 if i % 2 else H - 8.0)
				draw_rect(Rect2(x, y, 3, 2), Color("a85a2a") if i % 3 else Color("6a3a1c"))
			draw_rect(Rect2(7, 7, W - 14, H - 14), Color("1e1712"))
			draw_rect(Rect2(7, 7, W - 14, 4), Color(bd[1]))   # 装饰条
			for q in [Vector2(4, 4), Vector2(W - 5, 4), Vector2(4, H - 5), Vector2(W - 5, H - 5)]:
				draw_circle(q, 2.0, Color("d8d0c0"))
			draw_circle(c, r + 3, Color("c8a060"))
			draw_circle(c, r, Color("14100c"))
			draw_arc(c, r + 2, PI * 1.1, PI * 1.6, 12, Color("f0d8a0"), 2.0)
			for i in 13:
				var a := a0 + (a1 - a0) * i / 12.0
				var big := i % 2 == 0
				draw_line(c + Vector2.from_angle(a) * (r - (10.0 if big else 6.0)), c + Vector2.from_angle(a) * (r - 2), Color("e23b3b") if i >= 10 else Color("e9e1c8"), 3.0 if big else 2.0)
			var na := a0 + (a1 - a0) * sf + sin(t * 30.0) * 0.012 * (1.0 if sp > 1.0 else 0.0)
			draw_line(c, c + Vector2.from_angle(na) * (r - 10), Color("ff6a3d"), 3.0)
			draw_circle(c, 4.0, Color("c8ccd2"))
			for i in 2:
				var gc := Vector2(178 + i * 70, 64)
				var gr := 26.0
				draw_circle(gc, gr + 2, Color("c8a060"))
				draw_circle(gc, gr, Color("14100c"))
				draw_rect(Rect2(gc.x - gr - 3, gc.y + 4, gr * 2 + 6, gr), Color("1e1712"))
				draw_line(Vector2(gc.x - gr, gc.y + 3), Vector2(gc.x + gr, gc.y + 3), Color("c8a060"), 2.0)
				for k in 5:
					var a := PI * 1.1 + PI * 0.8 * k / 4.0
					draw_circle(gc + Vector2.from_angle(a) * (gr - 4), 1.6, Color("e23b3b") if k == 0 else Color("e9e1c8"))
				var ga := PI * 1.1 + PI * 0.8 * clampf(gs[i][1], 0.0, 1.0)
				draw_line(gc, gc + Vector2.from_angle(ga) * (gr - 6), Color("ff6a3d"), 2.5)
		"lcd":
			draw_rect(Rect2(0, 0, W, H), Color("2a2f38"))
			draw_rect(Rect2(3, 3, W - 6, H - 6), Color("3c4a2c"))
			draw_rect(Rect2(6, 6, W - 12, H - 12), Color("9fb38a"))
			for y in range(8, int(H) - 8, 4):
				draw_rect(Rect2(8, y, W - 16, 1), Color("98ad83"))
			for i in 20:
				var a := a0 + (a1 - a0) * i / 19.0
				var lit := sf > 0.0 and i / 19.0 <= sf
				draw_rect(Rect2(c + Vector2.from_angle(a) * (r - 4) - Vector2(4, 4), Vector2(8, 8)), Color("1d2a14") if lit else Color("8a9e75"))
			for i in 2:
				var gc := Vector2(178 + i * 70, 64)
				for k in 8:
					draw_rect(Rect2(gc.x - 18, gc.y - 26 + (7 - k) * 6, 36, 4), Color("1d2a14") if k / 8.0 < gs[i][1] else Color("8a9e75"))
		_:
			draw_rect(Rect2(0, 0, W, H), Color(p.frame))
			draw_rect(Rect2(2, 2, W - 4, H - 4), Color(p.bg))
			if st == "holo":
				for y in range(6, int(H) - 4, 8):
					for x in range(6 + (4 if (y / 8) % 2 else 0), int(W) - 4, 8):
						if (x * 7 + y * 3 + int(t * 4.0)) % 9 != 0:
							draw_rect(Rect2(x, y, 2, 2), Color(p.grid))
			else:
				for x in range(8, int(W) - 4, 12):
					draw_rect(Rect2(x, 4, 1, H - 8), Color(p.grid))
				for y in range(8, int(H) - 4, 12):
					draw_rect(Rect2(4, y, W - 8, 1), Color(p.grid))
			for i in 26:
				var f := i / 25.0
				var a := a0 + (a1 - a0) * f
				var lit := sf > 0.0 and f <= sf
				draw_line(c + Vector2.from_angle(a) * (r - 8), c + Vector2.from_angle(a) * r, (hot if f > 0.8 else on) if lit else off, 3.0)
			draw_arc(c, r - 12, a0, a1, 40, off, 2.0)
			draw_circle(c + Vector2.from_angle(t * 1.6) * (r - 14), 2.5, on)   # 转圈的扫描点
			for i in 2:
				var gc := Vector2(178 + i * 70, 64)
				draw_rect(Rect2(gc.x - 22, 8, 2, H - 16), off)
				draw_rect(Rect2(gc.x + 20, 8, 2, H - 16), off)
				for k in 10:
					var lit: bool = k / 10.0 < gs[i][1]
					var col: Color = (hot if gs[i][3] else on) if lit else off
					draw_rect(Rect2(gc.x - 16, gc.y - 30 + (9 - k) * 5, 10, 3), col)
					draw_rect(Rect2(gc.x + 6, gc.y - 30 + (9 - k) * 5, 10, 3), col)
			var sy := fmod(t * 40.0, H - 8) + 4
			draw_rect(Rect2(4, sy, W - 8, 2), Color(1, 1, 1, 0.06))
	# ---------- 文字：速度、里程 ----------
	_txt(str(roundi(sp)), c + Vector2(0, 12), 30 if st == "lcd" else 26, text)
	_txt("km/h", c + Vector2(0, 36), 12, dim)
	_txt("%07.2f" % (car.dist / 1000.0), c + Vector2(0, -22), 14, Color("ffcd75") if st == "analog" else dim)
	# 油量 / 电量：图标 + 数字
	for i in 2:
		var gc := Vector2(178 + i * 70, 64)
		var low: bool = gs[i][3]
		var blink := low and int(t * 3.0) % 2 == 1
		_icon(gs[i][0], Rect2(gc.x - 28, gc.y + 26, 24, 24), 0.35 if blink else 1.0)
		_txt(str(gs[i][2]), Vector2(gc.x + 12, gc.y + 38), 17, hot if low else text, HORIZONTAL_ALIGNMENT_CENTER, 50)
		if i == 1:   # 电：每分钟净发电（绿 = 在充电，红 = 在掉电）
			var net: float = car.pow_net * 60.0
			_txt("%+.1f/分" % net, Vector2(gc.x, gc.y + 62), 13, (Color("a7f070") if st != "lcd" else text) if net >= 0.0 else hot, HORIZONTAL_ALIGNMENT_CENTER, 70)
	# ---------- 右边：弹药、零件、时钟、耐久、警示灯 ----------
	var rx := 300.0
	if st != "analog" and st != "lcd":
		draw_rect(Rect2(rx - 6, 8, 2, H - 16), Color(p.frame))
	_icon("ammo", Rect2(rx, 12, 26, 26))
	_txt(str(int(res.ammo)), Vector2(rx + 32, 25), 18, hot if res.ammo < 10 else text, HORIZONTAL_ALIGNMENT_LEFT, 70)
	_icon("scrap", Rect2(rx + 96, 12, 26, 26))
	_txt(str(int(res.scrap)), Vector2(rx + 128, 25), 18, Color("ffcd75") if st != "lcd" else text, HORIZONTAL_ALIGNMENT_LEFT, 70)
	var hours := int(main.time_of_day * 24.0)
	var mins := int(fmod(main.time_of_day * 24.0, 1.0) * 60.0)
	_txt("%02d:%02d" % [hours, mins], Vector2(W - 12, 25), 20, Color("ffcd75") if st == "analog" else text, HORIZONTAL_ALIGNMENT_RIGHT, 80)
	# 耐久条
	var hpf: float = car.hp / maxf(1.0, car.max_hp)
	var bw := W - rx - 14
	_txt("车耐久 %d / %d" % [int(car.hp), int(car.max_hp)], Vector2(rx, 54), 15, hot if hpf < 0.3 else text, HORIZONTAL_ALIGNMENT_LEFT, 200)
	_txt("击杀 %d · 撞飞 %d" % [main.kills, main.bumps], Vector2(W - 12, 54), 14, dim, HORIZONTAL_ALIGNMENT_RIGHT, 160)
	draw_rect(Rect2(rx, 66, bw, 10), Color(0, 0, 0, 0.45) if st != "lcd" else Color("8a9e75"))
	var bc: Color = Color("a7c060") if st == "analog" else on
	if hpf < 0.3:
		bc = hot if int(t * 3.0) % 2 == 0 else bc
	draw_rect(Rect2(rx, 66, bw * clampf(hpf, 0.0, 1.0), 10), bc)
	if car.shield_max > 0.0:   # 护盾：耐久条上面一条细的
		draw_rect(Rect2(rx, 62, bw * clampf(car.shield / car.shield_max, 0.0, 1.0), 3), Color("73eff7"))
	# 警示灯：缺食物、缺水、缺药、车快坏了
	var lights := [["food", res.food < 3.0], ["water", res.water < 3.0], ["med", res.med < 1.0], ["engine", hpf < 0.3 or car.broken]]
	for i in lights.size():
		var lr := Rect2(rx + i * 36, 88, 28, 28)
		var lit: bool = lights[i][1]
		if lit:
			draw_rect(lr.grow(2), Color(0.94, 0.24, 0.24, 0.75 if int(t * 2.5) % 2 == 0 else 0.35))
		_icon(lights[i][0], lr, 1.0 if lit else 0.22)
	_txt("%s Lv%d · %s" % [car.V.name, car.vlv, NAMES[st]], Vector2(W - 12, 134), 14, dim, HORIZONTAL_ALIGNMENT_RIGHT, 240)
	# 车辆经验条（耐久条下面一条细的紫色）；能升级时闪
	var nd: float = float(main.VPath.need(car.vlv))
	var xf: float = 1.0 if car.vlv >= main.VPath.MAX_LV else clampf(car.vxp / nd, 0.0, 1.0)
	draw_rect(Rect2(rx, 79, bw, 3), Color(0, 0, 0, 0.4))
	draw_rect(Rect2(rx, 79, bw * xf, 3), Color("e2b8ff") if not (car.can_upgrade() and int(t * 3.0) % 2 == 0) else Color("ffd860"))
	_txt("挂机中" if main.afk else ("自动驾驶" if car.auto else "手动驾驶"), Vector2(W - 12, 104), 14, on if car.auto else dim, HORIZONTAL_ALIGNMENT_RIGHT, 160)
