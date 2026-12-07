# 聊天室界面（T 打开）：右边一个面板，最新的消息在最上面；下面三个按钮：打招呼 / 求助 / 炫耀
# 游戏不暂停，聊天继续刷新。有的消息带按钮（抢空投、前往坐标）
extends Control

const Looks = preload("res://scripts/looks.gd")

var main: Node
var head: Label
var list: VBoxContainer
var shown_n := -1
var shown_top := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", main.panel_style())
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -500
	panel.offset_right = -14
	panel.offset_top = 14
	panel.offset_bottom = -130
	add_child(panel)
	main.fit(panel, 500, 0.6)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	var h := HBoxContainer.new()
	vb.add_child(h)
	head = main._label(h, 16, Color("ffd860"))
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var close: Button = main._btn(h, "关闭（T）", func(): main.toggle_chat())
	close.custom_minimum_size = Vector2(100, 36)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	sc.add_child(list)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	vb.add_child(row)
	for k in [["hello", "打招呼"], ["help", "求助"], ["brag", "炫耀"]]:
		var b: Button = main._btn(row, k[1], _send.bind(k[0]))
		b.custom_minimum_size = Vector2(150, 40)

func _send(kind: String) -> void:
	if not main.chat.send(kind):
		main.say("刚说过了，等一会儿再发")

func _process(_dt: float) -> void:
	if not visible:
		return
	var c: Node = main.chat
	head.text = "%s\n在线存活 %d / %d 人 · 你是「%s」" % [c.channel, c.alive(), c.total(), c.me]
	c.unread = 0
	# 有新消息才重画
	var top: String = "" if c.msgs.is_empty() else str(c.msgs[0].at) + c.msgs[0].t
	if top != shown_top or c.msgs.size() != shown_n:
		shown_top = top
		shown_n = c.msgs.size()
		_redraw()

func _redraw() -> void:
	var c: Node = main.chat
	for ch in list.get_children():
		ch.queue_free()
	for i in mini(c.msgs.size(), 60):
		var m: Dictionary = c.msgs[i]
		var rt := RichTextLabel.new()
		rt.bbcode_enabled = true
		rt.fit_content = true
		rt.scroll_active = false
		rt.add_theme_font_size_override("normal_font_size", 15)
		rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		write(rt, m, main, 26)
		list.add_child(rt)
		var a: Dictionary = m.get("act", {})
		if not a.is_empty() and not a.get("used", false) and c.clk <= a.get("until", -1.0):
			var b: Button = main._btn(list, a.label, func():
				c.act(m)
				shown_n = -1)
			b.custom_minimum_size = Vector2(120, 32)
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

# 一条消息：头像 + 文字（主界面滚动条也用）
static func write(rt: RichTextLabel, m: Dictionary, main: Node, sz: int) -> void:
	if not m.get("sys", false):
		var tex: Texture2D
		if m.get("mine", false):
			var L: Dictionary = main.car.hero.dressed()
			tex = Looks.icon_look(L, "me" + str(L.hash()))
		else:
			tex = Looks.icon(Looks.for_person(String(m.get("pid", m.get("n", "")))))
		rt.add_image(tex, sz, sz, Color.WHITE, INLINE_ALIGNMENT_CENTER)
		rt.add_text(" ")
	rt.append_text(format(m))

# 一条消息的文字
static func format(m: Dictionary) -> String:
	var t: String = str(m.get("t", "")).replace("[", "［").replace("]", "］")
	if m.get("sys", false):
		return "[color=#8a8070]%s[/color] [color=#ffcd75]%s[/color]" % [m.get("h", ""), t]
	var tag: String = m.get("tag", "")
	var name: String = m.get("n", "")
	if tag != "":
		name += "［%s］" % tag
	var col: String = m.get("c", "c8d6e5")
	return "[color=#8a8070]%s[/color] [color=#%s]%s[/color]：%s" % [m.get("h", ""), col, name, t]
