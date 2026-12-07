# 副本的界面：传送警报、传送漩涡、开场介绍、倒计时 + 实时排名、刹车 / 前进 / 冲刺按钮、结算
extends Control

const Vehicles = preload("res://scripts/vehicles.gd")

var main: Node
var dun: Node

var alarm_box: PanelContainer
var alarm_lbl: Label
var top_box: PanelContainer
var top_lbl: Label
var top_bar: ProgressBar
var info_lbl: Label
var boss_box: PanelContainer
var boss_lbl: Label
var boss_bar: ProgressBar
var rank_box: PanelContainer
var rank_lbl: RichTextLabel
var bottom: VBoxContainer
var note_box: PanelContainer
var note_lbl: Label
var drive_btns := {}
var intro_box: PanelContainer
var intro_lbl: RichTextLabel
var result_box: PanelContainer
var result_lbl: RichTextLabel
var result_btn: Button
var tk := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 警报
	alarm_box = _panel(Vector2(0.5, 0.0), Vector2(-170, 250), Vector2(170, 320))
	alarm_lbl = _lbl(alarm_box, 18, Color("e0c8ff"))
	alarm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# 顶上：主题 + 倒计时
	top_box = _panel(Vector2(0.5, 0.0), Vector2(-36, 14), Vector2(170, 14))
	var vb := VBoxContainer.new()
	top_box.add_child(vb)
	top_lbl = _lbl(vb, 18, Color("ffcd75"))
	top_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_bar = _bar(vb, Color("e04a3a"))
	info_lbl = _lbl(vb, 15, Color("f4e6c8"))
	info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_lbl.custom_minimum_size = Vector2(200, 0)
	# boss 血条
	boss_box = _panel(Vector2(0.5, 0.0), Vector2(-230, 250), Vector2(230, 250))
	var bv := VBoxContainer.new()
	boss_box.add_child(bv)
	boss_lbl = _lbl(bv, 17, Color("ffcd75"))
	boss_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_bar = _bar(bv, Color("e04a3a"))
	# 右边：实时排名
	rank_box = _panel(Vector2(1.0, 0.0), Vector2(-270, 236), Vector2(-14, 236))
	rank_lbl = RichTextLabel.new()
	rank_lbl.bbcode_enabled = true
	rank_lbl.fit_content = true
	rank_lbl.scroll_active = false
	rank_lbl.custom_minimum_size = Vector2(240, 0)
	rank_lbl.add_theme_font_size_override("normal_font_size", 15)
	rank_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rank_box.add_child(rank_lbl)
	# 底下：提示 + 刹车 / 前进 / 冲刺
	bottom = VBoxContainer.new()
	bottom.anchor_left = 0.5
	bottom.anchor_right = 0.5
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_left = -260
	bottom.offset_right = 260
	bottom.offset_top = -130
	bottom.offset_bottom = -14
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_theme_constant_override("separation", 8)
	add_child(bottom)
	note_box = PanelContainer.new()
	note_box.add_theme_stylebox_override("panel", main.panel_style())
	bottom.add_child(note_box)
	note_lbl = _lbl(note_box, 17, Color("ffcd75"))
	note_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 10)
	bottom.add_child(hb)
	for e in [["stop", "■ 刹车 S"], ["go", "▶ 前进"], ["boost", "»» 冲刺 W"]]:
		var k: String = e[0]
		var b: Button = main._btn(hb, e[1], func(): dun.drive = k)
		b.custom_minimum_size = Vector2(150, 48)
		drive_btns[k] = b
	# 开场介绍
	intro_box = _panel(Vector2(0.5, 0.5), Vector2(-280, 0), Vector2(280, 0))
	intro_lbl = _rich(intro_box, 520)
	# 结算
	result_box = _panel(Vector2(0.5, 0.5), Vector2(-300, 0), Vector2(300, 0))
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	result_box.add_child(rv)
	result_lbl = _rich(rv, 560)
	result_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	result_btn = main._btn(rv, "返回公路", func(): dun.leave())
	result_btn.custom_minimum_size = Vector2(200, 46)
	result_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if main.portrait:
		_layout()

# 竖屏：往下挪，别盖住仪表盘
func _layout() -> void:
	var dy := 330.0 if main.portrait else 0.0
	for b in [alarm_box, boss_box, rank_box, top_box]:
		if not b.has_meta("y0"):
			b.set_meta("y0", b.offset_top)
		var y0: float = b.get_meta("y0")
		b.offset_top = y0 + dy
		b.offset_bottom = y0 + dy + 10.0

func _panel(anchor: Vector2, tl: Vector2, br: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", main.panel_style())
	p.anchor_left = anchor.x
	p.anchor_right = anchor.x
	p.anchor_top = anchor.y
	p.anchor_bottom = anchor.y
	p.offset_left = tl.x
	p.offset_top = tl.y
	p.offset_right = br.x
	p.offset_bottom = br.y
	p.grow_vertical = Control.GROW_DIRECTION_BOTH if anchor.y == 0.5 else Control.GROW_DIRECTION_END
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	return p

func _lbl(parent: Node, size: int, col: Color) -> Label:
	var l: Label = main._label(parent, size, col)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color("1a1008"))
	return l

func _rich(parent: Node, w: float) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.custom_minimum_size = Vector2(w, 0)
	r.add_theme_font_size_override("normal_font_size", 16)
	r.add_theme_font_size_override("bold_font_size", 24)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r

func _bar(parent: Node, col: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(200, 8)
	b.show_percentage = false
	var fg := StyleBoxFlat.new()
	fg.bg_color = col
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	b.add_theme_stylebox_override("fill", fg)
	b.add_theme_stylebox_override("background", bg)
	parent.add_child(b)
	return b

func _c(col: String, s: String) -> String:
	return "[color=#%s]%s[/color]" % [col.trim_prefix("#"), s]

func _process(dt: float) -> void:
	queue_redraw()
	var on: bool = dun.active
	var ph: String = dun.phase
	alarm_box.visible = not on and dun.alarm >= 0.0
	if alarm_box.visible:
		alarm_lbl.text = "⚠ 副本传送警报\n" + ("回到车上后开始传送" if dun.alarm_wait else "倒计时 %d 秒" % int(ceil(dun.alarm)))
	var running: bool = on and (ph == "run" or ph == "result")
	top_box.visible = running
	rank_box.visible = running and dun.duel.is_empty()
	bottom.visible = on and ph == "run" and not dun.out
	boss_box.visible = on and ph == "run" and dun.boss != null and is_instance_valid(dun.boss) and not dun.boss.dead
	intro_box.visible = on and ph == "intro"
	result_box.visible = on and ph == "result"
	if not on:
		return
	# 对战时对手血条放顶上，别挡住两辆车
	var dl: bool = not dun.duel.is_empty()
	boss_box.offset_left = -36.0 if dl and not main.portrait else -230.0
	boss_box.offset_right = 250.0 if dl and not main.portrait else 230.0
	boss_box.offset_top = (420.0 if main.portrait else 106.0) if dl else (580.0 if main.portrait else 250.0)
	boss_box.offset_bottom = boss_box.offset_top + 10.0
	if dl:
		_duel()
		return
	var T: Dictionary = dun.T
	if running:
		var left := maxf(0.0, dun.dur - dun.t)
		top_lbl.text = "「%s」%d:%02d" % [T.name, int(left / 60.0), int(fmod(left, 60.0))]
		(top_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Color(T.col)
		top_bar.max_value = dun.dur
		top_bar.value = left
		var extra := ""
		match dun.theme:
			"mine":
				extra = "矿石 %d · 矿车 %d" % [dun.ore, dun.carts]
			"ghost":
				var passed := false
				for o in dun.objs:
					if o.k == "gate":
						passed = o.done
				extra = "魂灯 %d · %s" % [dun.lan, "已冲出城门" if passed else "城门还没到"]
			"fort":
				var gate_up := false
				for m in main.monsters.get_children():
					if m.kind == "gate" and not m.dead:
						gate_up = true
				extra = ("大门未破" if gate_up and dun.t < 60.0 else "大门已破") + (" · 军阀已倒" if dun.boss_done else ("" if dun.boss != null else " · 军阀 %d 秒后登场" % int(maxf(0.0, dun.boss_t - dun.t))))
			"abase":
				var n := 0
				for c in dun.cores:
					if is_instance_valid(c) and not c.dead:
						n += 1
				extra = "能量核心剩 %d / 4 · 灭星炮充能 %d%%" % [n, mini(100, int(dun.t / dun.dur * 100.0))]
		var me: Dictionary = {}
		for x in (dun.result.list if ph == "result" else dun.ranking(false)):
			if x.get("me", false):
				me = x
		info_lbl.text = "击杀 %d · 路程 %d 米 · 分数 %d" % [dun.kill_n, int(me.get("dist", 0.0)), int(me.get("score", 0.0))] + ("\n" + extra if extra != "" else "")
		tk -= dt
		if tk <= 0.0:
			tk = 0.25
			_rank()
	if bottom.visible:
		note_lbl.text = dun.note
		note_box.visible = dun.note != ""
		for k in drive_btns:
			var b: Button = drive_btns[k]
			var sel: bool = dun.drive == k
			b.modulate = Color(1.3, 1.25, 0.9) if sel else Color(0.75, 0.75, 0.75)
	if boss_box.visible:
		var b: Node = dun.boss
		boss_lbl.text = "铁颅军阀" + ("（狂暴）" if b.get_meta("rage", false) else "")
		boss_bar.max_value = b.hp_max
		boss_bar.value = b.hp
	if intro_box.visible:
		var s := "[center][b]%s[/b]\n" % _c(T.col, "副本「%s」" % T.name)
		for l in T.desc:
			s += _c("c8d6e5", l) + "\n"
		s += _c("ffcd75", "目标：%s · 时限 %d 分钟" % [T.goals, roundi(dun.dur / 60.0)]) + "\n"
		s += _c("c8d6e5", "奖励：冠军必得%s" % T.reward) + "\n\n"
		s += _c("c27bd6", "参赛者") + "\n"
		s += _c("ffcd75", "%s（你）· %s" % [main.chat.me, main.car.V.name]) + "\n"
		for n in dun.npcs:
			s += _c(n.col, "%s · %s" % [n.name, Vehicles.VEH[n.veh].name]) + "\n"
		var left: float = (1.5 if dun.fast else 4.5) - dun.pt
		s += "\n[font_size=34]%s[/font_size]" % ("" if left > 3.0 else (str(int(ceil(left))) if left > 0.4 else "开始！"))
		intro_lbl.text = s + "[/center]"
	if result_box.visible:
		var R: Dictionary = dun.result
		var tn: String = {"gold": "冠军！", "silver": "前三名", "bronze": "完成参与", "fail": "被淘汰"}[R.tier]
		var tc: String = {"gold": "ffcd75", "silver": "c8d6e5", "bronze": "d89a6a", "fail": "ef7d57"}[R.tier]
		var s := "[center][b]%s[/b][/center]\n" % _c(tc, "「%s」结束 · 第 %d 名 · %s" % [T.name, R.rank, tn])
		s += _c("94b0c2", "排名 · 击杀 · 路程 · 分数") + "\n"
		for i in R.list.size():
			var r: Dictionary = R.list[i]
			var col: String = "6a7484" if r.out else ("ffcd75" if r.get("me", false) else r.col)
			s += _c(col, "%d. %s%s　击杀 %d　%d 米　[b]%d[/b] 分" % [i + 1, r.name, "（淘汰）" if r.out else "", r.kill_n, int(r.dist), int(r.score)]) + "\n"
		var lost := false
		for rw in R.rewards:
			if String(rw[1]) == "ef7d57":
				lost = true
		s += "\n" + _c("ef7d57" if lost else "a7f070", "战败损失" if lost else "获得奖励") + "\n"
		var items: Array = []
		for rw in R.rewards:
			items.append(_c(rw[1], rw[0]))
		s += "　".join(items) if not items.is_empty() else _c("94b0c2", "（什么也没拿到）")
		result_lbl.text = s

# 对战：顶上倒计时、双方血条、开场介绍、结果
func _duel() -> void:
	var T: Dictionary = dun.T
	var R: Node = dun.boss
	var A: Node = main.arena
	var left := maxf(0.0, dun.dur - dun.t)
	top_lbl.text = "「%s」%d:%02d" % [T.name, int(left / 60.0), int(fmod(left, 60.0))]
	(top_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Color("73d060")
	top_bar.max_value = main.car.max_hp
	top_bar.value = main.car.hp
	info_lbl.text = "我 %d / %d" % [ceili(main.car.hp), ceili(main.car.max_hp)] + ("　护盾 %d" % int(main.car.shield) if main.car.shield_max > 0.0 else "") + ("\n加时：伤害 ×%.1f" % (dun.duel_k / dun.duel_k0) if dun.t > 60.0 else "")
	if bottom.visible:
		note_lbl.text = dun.note
		note_box.visible = dun.note != ""
		for k in drive_btns:
			drive_btns[k].modulate = Color(1.3, 1.25, 0.9) if dun.drive == k else Color(0.75, 0.75, 0.75)
	if boss_box.visible:
		boss_lbl.text = "%s　%d / %d" % [dun.duel.name, ceili(R.g.hp), ceili(R.g.max_hp)] + ("　护盾 %d" % int(R.g.shield) if R.g.shield_max > 0.0 else "")
		boss_bar.max_value = R.g.max_hp
		boss_bar.value = R.g.hp
	if intro_box.visible:
		var me: Dictionary = A.snap()
		var s := "[center][b]%s[/b]\n" % _c(T.col, T.name)
		s += _c("ffcd75", "%s（你）· %s · 战力 %d" % [me.name, A.car_text(me), A.est(me).pw]) + "\nVS\n"
		s += _c("ffb050", "%s · %s · 战力 %d" % [dun.duel.name, A.car_text(dun.duel), A.est(dun.duel).pw]) + "\n\n"
		for l in T.desc:
			s += _c("c8d6e5", l) + "\n"
		var l2: float = (1.5 if dun.fast else 4.5) - dun.pt
		s += "\n[font_size=34]%s[/font_size]" % ("" if l2 > 3.0 else (str(int(ceil(l2))) if l2 > 0.4 else "开始！"))
		intro_lbl.text = s + "[/center]"
	if result_box.visible:
		var r: Dictionary = dun.result
		var s := "[center][b]%s[/b]\n\n" % _c("ffcd75" if r.win else "ef7d57", "赢了！" if r.win else "输了……")
		s += _c("c8d6e5", "你剩 %d%% 耐久　%s 剩 %d%% 耐久　打了 %d 秒" % [ceili(r.hp[0] * 100.0), dun.duel.name, ceili(r.hp[1] * 100.0), r.time]) + "\n\n"
		for x in r.rewards:
			s += _c(x[1], x[0]) + "\n"
		result_lbl.text = s + "[/center]"

func _rank() -> void:
	var list: Array = dun.result.list if dun.phase == "result" else dun.ranking(false)
	var s := _c("c27bd6", "实时排名") + "\n"
	for i in list.size():
		var x: Dictionary = list[i]
		var col: String = "6a7484" if x.out else ("ffcd75" if x.get("me", false) else x.col)
		s += _c(col, "%d. %s%s　%d" % [i + 1, x.name, "（淘汰）" if x.out else "", int(x.score)]) + "\n"
	rank_lbl.text = s.strip_edges()

# 传送漩涡（一圈圈光环往外扩，最后满屏闪白）、四角闪主题色、灭星炮发射时满屏白光
func _draw() -> void:
	var sz := size
	if dun.flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.86, 1.0, 1.0, minf(1.0, dun.flash) * 0.85))
	if not dun.active:
		if dun.alarm >= 0.0:
			var a := 0.08 + sin(Time.get_ticks_msec() / 1000.0 * 6.0) * 0.05
			draw_rect(Rect2(Vector2.ZERO, sz), Color(0.76, 0.48, 0.84, a))
		return
	var t := Time.get_ticks_msec() / 1000.0
	if dun.phase == "run":
		var c := Color(dun.T.col)
		var a := 0.12 + sin(t * 3.0) * 0.05
		for k in 6:
			var w := 60.0 - k * 10.0
			draw_rect(Rect2(0, 0, sz.x, w), Color(c.r, c.g, c.b, a * (1.0 - k / 6.0) * 0.5))
	var p := -1.0
	if dun.phase == "warp_in":
		p = dun.pt / 2.2
	elif dun.phase == "warp_out":
		p = 1.0 - dun.pt / 2.0
	if p < 0.0:
		return
	var cx := sz.x / 2.0
	var cy := sz.y * 0.45
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.08, 0.03, 0.16, 0.6 * minf(1.0, p * 1.5)))
	for k in 7:
		var r := fmod(t * 300.0 + k * 140.0, 900.0) * (0.3 + p)
		var a := (1.0 - r / 1100.0) * minf(1.0, p * 2.0)
		if a <= 0.0:
			continue
		var col := Color(0.45, 0.94, 0.97, a) if k % 2 else Color(0.76, 0.48, 0.84, a)
		var pts := PackedVector2Array()
		for j in 41:
			var an := j / 40.0 * TAU
			pts.append(Vector2(cx + cos(an) * r, cy + sin(an) * r * 0.55))
		draw_polyline(pts, col, 4.0 + k % 3)
	for k in 40:
		var an := k / 40.0 * TAU + t * 2.0
		var d := (1.0 - fmod(t * 0.8 + k * 0.137, 1.0)) * 600.0 * (0.4 + p)
		draw_rect(Rect2(cx + cos(an) * d, cy + sin(an) * d * 0.6, 5, 5), Color("e0c8ff") if k % 2 else Color("a8f8ff"))
	var fl := (p - 0.72) / 0.28 if p > 0.72 else 0.0
	if fl > 0.0:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(1, 1, 1, minf(1.0, fl)))
	draw_string(main.ui_font, Vector2(cx - 80, sz.y * 0.8), "空间传送中……", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("e0c8ff"))
