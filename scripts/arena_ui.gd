# 对战界面（P）：我的战力和积分、复制 / 粘贴对战码、上传和找对手（服务器开通后）、对手名单。游戏暂停。
extends Control

var main: Node
var A: Node
var info: Label
var msg: Label
var paste: LineEdit
var list: VBoxContainer
var net_row: HBoxContainer

func _ready() -> void:
	A = main.arena
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", main.panel_style(0.94))
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -400
	panel.offset_right = 400
	panel.offset_top = -330
	panel.offset_bottom = 330
	add_child(panel)
	main.fit(panel, 760)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	var t: Label = main._label(head, 22, Color("ffd860"))
	t.text = "车手对战"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main._btn(head, "关闭 P", close_ui).custom_minimum_size = Vector2(100, 38)
	info = main._label(vb, 17, Color("f0d8a8"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vb.add_child(row)
	main._btn(row, "复制我的对战码", func():
		var c: String = A.encode(A.snap())
		DisplayServer.clipboard_set(c)
		paste.text = c
		_say("对战码已复制：发给朋友，他粘贴进来就能和你的车打"))
	paste = LineEdit.new()
	paste.placeholder_text = "把朋友的对战码粘贴到这里"
	paste.max_length = A.MAX_CODE
	paste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paste.text_submitted.connect(func(_x): _add())
	row.add_child(paste)
	main._btn(row, "加入名单", _add).custom_minimum_size = Vector2(100, 44)
	net_row = HBoxContainer.new()
	net_row.add_theme_constant_override("separation", 8)
	vb.add_child(net_row)
	msg = main._label(vb, 16, Color("a7f070"))
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	sc.add_child(list)
	A.changed.connect(func():
		if visible:
			refresh())

func _say(s: String) -> void:
	A.note = s
	msg.text = s

func _add() -> void:
	var s: String = A.add_code(paste.text)
	if s.begins_with("加入"):
		paste.text = ""
	_say(s)

func open() -> void:
	visible = true
	get_tree().paused = true
	A.note = "武器自动开火，你管换车道和冲刺。对战是虚拟的：打完耐久、弹药都恢复原样。"
	refresh()

func close_ui() -> void:
	visible = false
	paste.release_focus()
	get_tree().paused = false

func _input(e: InputEvent) -> void:
	if not visible or not (e is InputEventKey) or not e.pressed or e.echo:
		return
	if e.physical_keycode == KEY_ESCAPE or (e.physical_keycode == KEY_P and not paste.has_focus()):
		get_viewport().set_input_as_handled()
		close_ui()

func refresh() -> void:
	var me: Dictionary = A.snap()
	var my: Dictionary = A.est(me)
	var left: int = A.REWARD_PER_DAY - (A.st.day_n if A.st.day == Time.get_date_string_from_system() else 0)
	info.text = "%s · %s　战力 %d\n段位 %s（%d 分）　胜 %d　负 %d　今天还有 %d 次胜利奖励" % [me.name, A.car_text(me), my.pw, A.rank_name(A.st.rt), A.st.rt, A.st.win, A.st.lose, left]
	msg.text = A.busy if A.busy != "" else A.note
	for c in net_row.get_children():
		c.queue_free()
	if A.online():
		var u: Button = main._btn(net_row, "上传我的车" if A.st.up == "" else "更新上传的车", A.upload)
		var f: Button = main._btn(net_row, "找对手（联网）", A.fetch)
		u.disabled = A.busy != ""
		f.disabled = A.busy != ""
		if A.st.up != "":
			main._btn(net_row, "删除上传", A.take_down).disabled = A.busy != ""
		var l: Label = main._label(net_row, 14, Color("a89878"))
		l.text = "只上传游戏里的昵称和车" + ("（上次 %s）" % A.st.up if A.st.up != "" else "")
	else:
		var l: Label = main._label(net_row, 14, Color("a89878"))
		l.text = "联网上传还没开通：现在可以用对战码和朋友互相打，或者挑战系统车手。"
	for c in list.get_children():
		c.queue_free()
	for x in A.list():
		_card(x, my.pw)

func _card(x: Dictionary, mine: int) -> void:
	var d: Dictionary = x.d
	var e: Dictionary = A.est(d)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", main.panel_style(0.5))
	list.add_child(p)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	p.add_child(hb)
	var ic := TextureRect.new()
	ic.texture = main.Looks.icon(d.look)
	ic.custom_minimum_size = Vector2(52, 52)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hb.add_child(ic)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	var n: Label = main._label(vb, 18, Color({"code": "73eff7", "net": "a7f070", "me": "c8d6e5", "bot": "ffd0a0"}[x.src]))
	n.text = "%s　[%s] %d 分" % [d.name, {"code": "对战码", "net": "玩家", "me": "练习", "bot": "系统车手"}[x.src], d.rt]
	var s: Label = main._label(vb, 15)
	var cnt := {}
	for w in e.guns:
		cnt[w] = cnt.get(w, 0) + 1
	s.text = A.car_text(d) + "\n" + ("没装武器" if cnt.is_empty() else "、".join(cnt.keys().map(func(w): return w + (" ×%d" % cnt[w] if cnt[w] > 1 else ""))))
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var r := float(e.pw) / maxf(1.0, mine)
	var pl: Label = main._label(hb, 16, Color("a7f070") if r < 0.85 else (Color("ffd860") if r < 1.2 else Color("ef7d57")))
	pl.text = "战力 %d\n%s" % [e.pw, "较弱" if r < 0.85 else ("势均力敌" if r < 1.2 else ("较强" if r < 1.8 else "非常强"))]
	pl.custom_minimum_size.x = 90
	main._btn(hb, "挑战", func():
		close_ui()
		var err: String = main.dun.start_duel(d, x.src)
		if err != "":
			main.say(err)).custom_minimum_size = Vector2(90, 48)
	if x.src == "code":
		main._btn(hb, "删除", func(): A.remove_code(x.i)).custom_minimum_size = Vector2(64, 48)
