# 菜单（Esc）：设置（声音、画质、伤害数字、全屏）、消息记录、操作说明、存档回到开始界面
# 设置单独存在 user://settings.cfg，换存档、重新开局都不会丢
extends CanvasLayer

const PATH := "user://settings.cfg"
const DEF := {"vol": 0.8, "amb": 0.7, "dmg": true, "gfx": 2, "full": false}
const HELP := [
	["W / S（↑ ↓）", "油门 / 刹车"], ["A / D（← →）", "转向；自动驾驶时是换车道"], ["空格", "自动驾驶 开 / 关"], ["H", "挂机模式（要装机械臂回收器）"],
	["F", "搜索建筑 / 停车看路边的事 / 修车"], ["G", "改装车（改装件、主角装备、列车编组）"], ["B", "布置车内"], ["K", "工作台：制作、研究、造弹药"],
	["L", "衣柜"], ["U", "车辆升级"], ["J", "虫群（生物路线）"], ["V", "切换看哪个舱室"], ["T", "聊天室"], ["P", "对战：和别人的车打一场"], ["R", "看车内 / 关车顶"],
	["Q / E", "转镜头"], ["滚轮", "拉近 / 拉远"], ["N", "时间快进"], ["Esc", "打开 / 关闭这个菜单"], ["F11", "全屏"],
]

const TOUCH := [
	["左下角摇杆", "往上推是油门，往下拉是刹车，左右是转向（自动驾驶时是换车道）"], ["右下角按钮", "搜索、改装、布置、制作……所有功能都在这里"],
	["单指拖空白处", "转镜头"], ["两指捏合", "拉近 / 拉远；拉得很近会自动看进车里"], ["切到后台", "会自动存档（副本里除外）"],
]

var main: Node
var body: VBoxContainer
var tab := "set"
var tabs := {}
var was_paused := false
var panel: PanelContainer

static func load_cfg(phone := false) -> Dictionary:
	var c := DEF.duplicate()
	if phone:
		c.gfx = 1   # 手机默认中画质，省电不发烫
	var f := ConfigFile.new()
	if f.load(PATH) == OK:
		for k in DEF:
			c[k] = f.get_value("s", k, c[k])
	return c

func save_cfg() -> void:
	var f := ConfigFile.new()
	for k in main.cfg:
		f.set_value("s", k, main.cfg[k])
	f.save(PATH)
	main.apply_cfg()

func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var th := Theme.new()
	th.default_font = main.ui_font
	th.default_font_size = 18
	root.theme = th
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", main.panel_style(0.95))
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -320
	panel.offset_right = 320
	panel.offset_top = -290
	panel.offset_bottom = 290
	root.add_child(panel)
	main.fit(panel, 640)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	vb.add_child(hb)
	for q in [["set", "设置"], ["log", "消息记录"], ["help", "操作说明"]]:
		var b: Button = main._btn(hb, q[1], func(): _show(q[0]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs[q[0]] = b
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	sc.add_child(body)
	var fb := HBoxContainer.new()
	fb.add_theme_constant_override("separation", 10)
	vb.add_child(fb)
	var go: Button = main._btn(fb, "继续游戏（Esc）", close)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.custom_minimum_size.y = 52
	if main.started:
		var bk: Button = main._btn(fb, "存档并回到开始界面", func():
			if main.dun.active:
				main.say("副本里不能存档，打完再走吧")
				close()
				return
			main.save_game()
			get_tree().paused = false
			get_tree().reload_current_scene())
		bk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bk.custom_minimum_size.y = 52
	else:
		go.text = "返回"

func open(t := "set") -> void:
	was_paused = get_tree().paused
	get_tree().paused = true
	visible = true
	_show(t)

func close() -> void:
	visible = false
	get_tree().paused = was_paused

func _input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()

func _show(t: String) -> void:
	tab = t
	for k in tabs:
		tabs[k].modulate = Color("ffd860") if k == t else Color.WHITE
	for c in body.get_children():
		c.queue_free()
	match t:
		"set":
			_slider("音效（枪声、爆炸、按钮）", "vol")
			_slider("环境声（引擎、风雨、虫鸣）", "amb")
			_pick("画质（卡的话调低）", "gfx", ["低", "中", "高"])
			_pick("打怪时显示伤害数字", "dmg", ["关", "开"])
			if not main.phone:
				_pick("全屏（F11）", "full", ["关", "开"])
			var l: Label = main._label(body, 15, Color("a89878"))
			l.text = "设置会自动保存。"
		"log":
			if main.msg_log.is_empty():
				main._label(body, 17).text = "还没有消息。"
			for i in range(main.msg_log.size() - 1, -1, -1):
				var m: Array = main.msg_log[i]
				var l: Label = main._label(body, 16)
				l.text = "第 %d 天 %s　%s" % [m[0], m[1], m[2]]
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		"help":
			for h in (TOUCH if main.phone else HELP):
				var hb := HBoxContainer.new()
				body.add_child(hb)
				var a: Label = main._label(hb, 17, Color("ffd860"))
				a.text = h[0]
				a.custom_minimum_size.x = 170
				var b: Label = main._label(hb, 17)
				b.text = h[1]
				b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _slider(text: String, k: String) -> void:
	var l: Label = main._label(body, 18)
	l.text = "%s：%d%%" % [text, roundi(main.cfg[k] * 100)]
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = main.cfg[k]
	s.custom_minimum_size = Vector2(0, 34)
	s.focus_mode = Control.FOCUS_NONE
	s.value_changed.connect(func(v: float):
		main.cfg[k] = v
		l.text = "%s：%d%%" % [text, roundi(v * 100)])
	s.drag_ended.connect(func(_c):
		save_cfg()
		main.snd.play("coin"))
	body.add_child(s)

func _pick(text: String, k: String, opts: Array) -> void:
	main._label(body, 18).text = text
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	body.add_child(hb)
	for i in opts.size():
		var on: bool = int(main.cfg[k]) == i
		var b: Button = main._btn(hb, opts[i], func():
			main.cfg[k] = i if typeof(DEF[k]) == TYPE_INT else i == 1
			save_cfg()
			_show("set"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.modulate = Color("ffd860") if on else Color(0.75, 0.75, 0.75)
