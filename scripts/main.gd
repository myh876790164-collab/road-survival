# 总控：搭世界（天空、太阳、公路、车、镜头、界面），资源、刷怪、搜索建筑、昼夜、存档
extends Node3D

const LP = preload("res://scripts/lp.gd")
const D = preload("res://scripts/data.gd")
const Road = preload("res://scripts/road.gd")
const Car = preload("res://scripts/car.gd")
const Monster = preload("res://scripts/monster.gd")
const Decor = preload("res://scripts/decor.gd")
const Sound = preload("res://scripts/sound.gd")
const MenuUI = preload("res://scripts/menu_ui.gd")
const CameraRig = preload("res://scripts/camera_rig.gd")
const Joystick = preload("res://scripts/joystick.gd")
const Garage = preload("res://scripts/garage_ui.gd")
const Weather = preload("res://scripts/weather.gd")
const FurnishUI = preload("res://scripts/furnish_ui.gd")
const WorkbenchUI = preload("res://scripts/workbench_ui.gd")
const FS = preload("res://scripts/furniture.gd")
const Regions = preload("res://scripts/regions.gd")
const Vehicles = preload("res://scripts/vehicles.gd")
const Chat = preload("res://scripts/chat.gd")
const ChatUI = preload("res://scripts/chat_ui.gd")
const TradeUI = preload("res://scripts/trade_ui.gd")
const Events = preload("res://scripts/events.gd")
const Dungeon = preload("res://scripts/dungeon.gd")
const DunUI = preload("res://scripts/dun_ui.gd")
const LookUI = preload("res://scripts/look_ui.gd")
const Dash = preload("res://scripts/dash.gd")
const Title = preload("res://scripts/title.gd")
const WardrobeUI = preload("res://scripts/wardrobe_ui.gd")
const Clothes = preload("res://scripts/clothes.gd")
const UpgradeUI = preload("res://scripts/upgrade_ui.gd")
const BroodUI = preload("res://scripts/brood_ui.gd")
const Arena = preload("res://scripts/arena.gd")
const ArenaUI = preload("res://scripts/arena_ui.gd")
const VPath = preload("res://scripts/vpath.gd")
const Looks = preload("res://scripts/looks.gd")

const SAVE_PATH := "user://save.json"
var save_path := SAVE_PATH   # 测试时用另一个存档，不碰正式存档

var ui_font: Font
var road: Node3D
var car: Node3D
var cam: Node3D
var monsters: Node3D
var fx: Node3D
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var time_of_day := 0.30        # 0~1：0.25 日出，0.5 中午，0.75 日落
const DAY_LEN := 300.0         # 一整天 = 5 分钟
var night := 0.0               # 0 白天 ~ 1 深夜
var spawn_t := 1.5
var kills := 0
var bumps := 0
var res := {}
var over := false
var pending_search: Dictionary = {}
var save_t := 0.0
var weather: Node3D
var force_kind := ""   # 测试用：只刷这一种怪
var region_idx := -1   # 现在在哪个地区
var started := false   # 选好车、世界搭好了
var chat: Node           # 聊天室
var chat_ui: Control
var trade_ui: Control
var dun: Node           # 副本
var events: Node3D      # 公路随机事件、路障
var dun_ui: Control
var arena: Node         # 半联机对战：对战码、对手名单、积分
var arena_ui: Control
var hud_grid: GridContainer
var hud_help: Label
var wardrobe: Control   # 换装扮
var upgrade_ui: Control # 车辆升级
var brood_ui: Control   # 外星生物路线：虫巢
var btn_brood: Button
var btn_view: Button
var view_dist := 19.0   # 去看舱室之前镜头多远（回来时恢复）
var btn_up: Button
var title_node: Node3D  # 开始界面
var shot_armed := false
static var resume_msg := ""   # 不为空 = 刚重建场景（电单车进化）：跳过开始界面直接读档，进来后说这句话
var test_dodge := false
var test_throttle := false   # 测试：手动驾驶时一直踩油门
var afk := false             # 挂机模式（自动驾驶 + 机械臂）：自己开、自己搜、自己修
var arm_b: Dictionary = {}   # 机械臂正在搜的建筑
var arm_t := -1.0            # 机械臂还要搜多久（< 0 = 还在刹车）
var arm_total := 1.0
var arm_fx := 0.0
var force_cloth := false   # 测试：每次搜索都找到衣服
var start_look := ""    # 开局选的形象、名字
var start_name := ""
var ticker_key := ""
var jit: Array = []     # 测试：每帧车在屏幕上的位置（量抖动）
var jit_on := false
var ticker: RichTextLabel   # 右上角滚动显示最新的聊天
var btn_chat: Button
var day := 1
var force_stray := ""   # 测试用：搜完民居必定遇到这种流浪动物
var auto_answer := false   # 测试用：弹窗自动选第一个
var spawn_near := 45.0  # 怪在车前多远刷出来

# 界面
var hud: CanvasLayer
var hud_root: Control
var lbl_res: Label
var lbl_hero: Label
var dash: Control       # 左上角的汽车仪表盘
var lbl_msg: Label
var lbl_prompt: Label
var msg_t := 0.0
var btn_auto: Button
var btn_afk: Button
var btn_astop: Button
var pedal_box: HBoxContainer
var auto_stop := true    # 遇到没搜过的建筑自动停车搜索（存档里记着）
var btn_roof: Button
var joy: Control
var garage: Control
var furnish: Control
var bench_ui: Control
var over_panel: Control

# 测试用（命令行参数）
var shot_path := ""
var shot_at := -1.0
var run_t := 0.0
var test_search := false

# ---------------- 声音、设置 ----------------
var snd: Node
var cfg := {}            # 设置（音量、画质……），见 menu_ui.gd
var menu: CanvasLayer
var msg_log: Array = []  # 消息记录 [第几天, 几点, 内容]
# 消息里有这些字就配上对应的提示音
const SAY_SND := [["搜完", "coin"], ["做好了", "build"], ["造好了", "build"], ["研究完成", "win"], ["修好", "build"], ["打瘫", "bad"], ["不够", "bad"], ["空间波动", "alarm"],
	["被传送进", "warp"], ["回到了公路", "win"], ["经验够了", "dawn"], ["升到", "win"], ["补给箱", "coin"], ["拆完", "coin"], ["战车", "alarm"]]

func open_menu(t := "set") -> void:
	if menu:
		menu.queue_free()
	menu = MenuUI.new()
	menu.main = self
	add_child(menu)
	menu.open(t)

func apply_cfg() -> void:
	var g: int = cfg.gfx
	env.ssao_enabled = g >= 2 and not phone   # 手机的画面模式不支持
	env.glow_enabled = g >= 1
	sun.shadow_enabled = g >= 1
	get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][g]
	get_viewport().scaling_3d_scale = 0.75 if g == 0 else 1.0
	if not snd.muted and not phone:
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if cfg.full else DisplayServer.WINDOW_MODE_WINDOWED
		if (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN) != cfg.full:
			DisplayServer.window_set_mode(want)

func toggle_full() -> void:
	cfg.full = not cfg.full
	var f := ConfigFile.new()
	f.load(MenuUI.PATH)
	f.set_value("s", "full", cfg.full)
	f.save(MenuUI.PATH)
	apply_cfg()

# 冒出来往上飘的字（伤害数字）
var pops := 0
func pop_text(p: Vector3, text: String, col: Color, size := 30) -> void:
	if not cfg.dmg or pops > 26:
		return
	pops += 1
	var l := Label3D.new()
	l.text = text
	l.font = ui_font
	l.font_size = size
	l.outline_size = 9
	l.pixel_size = 0.016
	l.modulate = col
	l.outline_modulate = Color("1a1008")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	fx.add_child(l)
	l.global_position = p + Vector3(randf_range(-0.3, 0.3), 0, 0)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y + 1.3, 0.65).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.35)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.3).set_delay(0.35)
	tw.tween_callback(func():
		pops -= 1
		l.queue_free())

# 一进游戏就把每种车的模型算好（只算一次），路上第一次遇到别人的车才不会卡一下
func _warm_cars() -> void:
	for id in Vehicles.VEH:
		await get_tree().process_frame
		var c: Node3D = load("res://scripts/show_car.gd").new()
		c.veh_id = id
		Vehicles.build(c, id)
		c.free()

func _ready() -> void:
	randomize()
	phone = OS.has_feature("mobile") or "phone" in OS.get_cmdline_user_args()
	_move_old_save()
	cfg = MenuUI.load_cfg(phone)
	snd = Sound.new()
	snd.main = self
	snd.muted = _has_shot(OS.get_cmdline_user_args()) and not ("sound" in OS.get_cmdline_user_args())
	add_child(snd)
	_setup_input()
	# 手机上用自带的字体（新 iPhone 的系统中文字体 Godot 读不了），电脑上用系统的微软雅黑
	if phone:
		ui_font = load("res://assets/font/NotoSansSC.ttf")
		get_tree().node_added.connect(func(n: Node):
			if n is Control and n.get_parent() is CanvasLayer:
				_safe_one.call_deferred(n))
	else:
		var sf := SystemFont.new()
		sf.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC", "Noto Sans SC", "sans-serif"])
		ui_font = sf
	res = D.START_RES.duplicate()
	_layout()
	get_window().size_changed.connect(_layout)
	Decor.font = ui_font
	Vehicles.Art.font = ui_font
	_warm_cars()
	_setup_env()
	apply_cfg()
	fx = Node3D.new()
	add_child(fx)
	monsters = Node3D.new()
	add_child(monsters)
	var args := OS.get_cmdline_user_args()
	if "testsave" in args:
		save_path = "user://save_test.json"
	var saved: Dictionary = {} if "fresh" in args else _read_save()
	if resume_msg != "":
		# 电单车刚进化：直接读档进游戏（测试参数里只保留截图和测试存档）
		saved = _read_save()
		var keep := PackedStringArray()
		for a in args:
			if a.begins_with("shot=") or a.begins_with("at=") or a == "testsave" or a.begins_with("zoom=") or a == "roof" or a.begins_with("yaw="):
				keep.append(a)
		_start(saved.get("car", {}).get("veh", "courier"), saved, keep)
		say(resume_msg)
		resume_msg = ""
		return
	var veh := ""
	for a in args:
		if a.begins_with("veh="):
			veh = a.substr(4)
	# 正常打开游戏：先到开始界面（继续 / 新游戏）；测试截图时直接进游戏（加 title 参数看开始界面）
	if "title" in args or (not _has_shot(args) and not args.has("nopick") and not ("pick" in args)):
		_show_title(saved, args)
		return
	if not saved.is_empty():
		veh = saved.get("car", {}).get("veh", "courier")
	elif veh == "" and "pick" in args:
		_pick_look(args)   # 新游戏：先创建人物，再选车
		return
	if not Vehicles.VEH.has(veh):
		veh = "courier"
	_start(veh, saved, args)

func _has_shot(args: PackedStringArray) -> bool:
	for a in args:
		if a.begins_with("shot="):
			return true
	return false

# 选好车以后搭世界
func _start(veh: String, saved: Dictionary, args: PackedStringArray) -> void:
	car = Car.new()
	car.main = self
	car.veh_id = veh
	add_child(car)
	weather = Weather.new()
	weather.main = self
	add_child(weather)
	road = Road.new()
	road.car = car
	add_child(road)
	cam = CameraRig.new()
	cam.target = car
	cam.main = self
	add_child(cam)
	cam.cam.make_current()
	if title_node:
		title_node.queue_free()
		title_node = null
	chat = Chat.new()
	chat.main = self
	add_child(chat)
	if start_name != "":
		chat.me = start_name
	arena = Arena.new()
	arena.main = self
	add_child(arena)
	dun = Dungeon.new()
	dun.main = self
	add_child(dun)
	events = Events.new()
	events.main = self
	add_child(events)
	_build_hud()
	if saved.is_empty():
		car.mounts = D.START_MOUNTS.duplicate(true)
		car.inv = D.START_INV.duplicate(true)
		car.apply_mounts()
		car.hp = car.max_hp
		res.fuel = minf(res.fuel, car.fuel_cap)
		if car.V.has("electric"):
			res.power = car.power_cap()
		car.furn_from(car.V.start)
		car.hero.set_look(start_look if start_look != "" else car.hero.look)   # 穿上人物本来的衣服
		chat.welcome()
		say("开着%s上路了！" % car.V.name + ("左下角摇杆开车，右下角按钮搜索、改装；单指拖动转镜头，两指捏合拉近" if phone else "方向键 / WASD 开车，空格 自动驾驶，R 看车内，G 改装，路边建筑按 F 搜索"))
	else:
		_apply_save(saved)
	cam.global_position = car.global_position
	started = true
	_parse_args(args)
	car.reset_physics_interpolation()

# ---------------- 开始界面 ----------------
func _show_title(saved: Dictionary, args: PackedStringArray) -> void:
	_arm_shot(args)
	title_node = Title.new()
	title_node.main = self
	title_node.saved = saved
	title_node.on_continue = func():
		var v: String = saved.get("car", {}).get("veh", "courier")
		_start(v if Vehicles.VEH.has(v) else "courier", saved, args)
	title_node.on_new = func():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
		title_node.hide_menu()
		_pick_look(args)
	add_child(title_node)
	if "newgame" in args:   # 测试：直接点「新游戏」
		title_node.on_new.call()

# 测试：开始界面 / 创建人物 / 选车界面也能截图（只设一次）
func _arm_shot(args: PackedStringArray) -> void:
	if shot_armed:
		return
	for x in args:
		if x.begins_with("shot="):
			shot_path = x.substr(5)
		if x.begins_with("at="):
			shot_armed = true
			get_tree().create_timer(float(x.substr(3)), true).timeout.connect(_take_shot)

# ---------------- 开局创建人物 ----------------
func _pick_look(args: PackedStringArray) -> void:
	_arm_shot(args)
	if "pickveh" in args:
		_pick_vehicle(args)
		return
	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var th := Theme.new()
	th.default_font = ui_font
	th.default_font_size = 17
	root.theme = th
	layer.add_child(root)
	var lu := LookUI.new()
	lu.main = self
	root.add_child(lu)
	lu.on_done = func(id: String, n: String):
		start_look = id
		start_name = n
		if title_node:
			title_node.set_hero(id, {})
		layer.queue_free()
		_pick_vehicle(args)
	lu.open("m1", Looks.random_name(), true)

# ---------------- 开局选车 ----------------
func _pick_vehicle(args: PackedStringArray) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var th := Theme.new()
	th.default_font = ui_font
	th.default_font_size = 17
	root.theme = th
	layer.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.06, 0.04, 0.55)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 30
	vb.offset_right = -30
	vb.offset_top = 40
	vb.offset_bottom = -30
	vb.add_theme_constant_override("separation", 16)
	root.add_child(vb)
	var t := _label(vb, 34, Color("ffd860"))
	t.text = "全民穿越公路求生"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var st := _label(vb, 20)
	st.text = "你穿越到了末日公路上。选一辆车，开始一路向前……"
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hsc := ScrollContainer.new()   # 竖屏时五张卡上下排，能滚动
	hsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(hsc)
	var hb := BoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hsc.add_child(hb)
	flip(hb)
	for id in Vehicles.ORDER:
		var v: Dictionary = Vehicles.VEH[id]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", panel_style())
		card.custom_minimum_size = Vector2(236, 0)
		hb.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 8)
		card.add_child(cv)
		var n := _label(cv, 24, Color("ffd860"))
		n.text = v.name
		var d := _label(cv, 15)
		d.text = v.desc
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(216, 0)
		var pk := _label(cv, 15, Color("a7f070"))
		pk.text = "特点：" + v.perk
		pk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pk.custom_minimum_size = Vector2(216, 0)
		var s := _label(cv, 15, Color("c8b89a"))
		s.text = "耐久 %d\n速度 %d 公里/时\n%s\n车厢 %d × %d 格\n挂载点 %d 个" % [int(v.hp), int(v.vmax * 3.6),
			("每公里耗电 %.1f" % v.electric) if v.has("electric") else ("每公里耗油 %.1f，油箱 %d" % [v.fuel, int(v.tank)]),
			v.cols, v.rows, Vehicles.slots(id).size()]
		var sp := Control.new()
		sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cv.add_child(sp)
		var b := _btn(cv, "就开它了！", func():
			layer.queue_free()
			_start(id, {}, args))
		b.custom_minimum_size = Vector2(216, 48)

func _setup_input() -> void:
	var keys := {
		"steer_left": [KEY_A, KEY_LEFT], "steer_right": [KEY_D, KEY_RIGHT],
		"accel": [KEY_W, KEY_UP], "brake": [KEY_S, KEY_DOWN],
		"toggle_auto": [KEY_SPACE], "toggle_roof": [KEY_R], "interact": [KEY_F], "garage": [KEY_G], "furnish": [KEY_B], "workbench": [KEY_K], "chat": [KEY_T], "look": [KEY_L], "afk": [KEY_H], "vup": [KEY_U], "brood": [KEY_J], "view": [KEY_V], "arena": [KEY_P],
		"cam_left": [KEY_Q], "cam_right": [KEY_E], "skip_time": [KEY_N],
	}
	for a in keys:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
		for k in keys[a]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(a, ev)

# ---------------- 手机竖屏 ----------------
# 竖屏时界面按 680 宽来排（字才够大）；各个面板用 fit() 登记，竖屏铺满屏幕宽，横屏还是原来的位置
const PORTRAIT_W := 680
var portrait := false
var fits: Array = []    # [{p 面板, w 竖屏要多宽, part 占屏幕下面几成（1 = 整屏）, old 横屏的位置}]
var flips: Array = []   # 竖屏时改成上下排的盒子

func fit(p: Control, w := PORTRAIT_W - 12, part := 1.0) -> void:
	if p is PanelContainer:
		p.add_theme_stylebox_override("panel", panel_style(0.95))
	fits.append({"p": p, "w": float(w), "part": part, "old": [p.anchor_left, p.anchor_top, p.anchor_right, p.anchor_bottom, p.offset_left, p.offset_top, p.offset_right, p.offset_bottom]})
	_fit_one(fits[-1])

func flip(b: BoxContainer) -> void:
	flips.append(b)
	b.vertical = portrait

func _fit_one(f: Dictionary) -> void:
	var p: Control = f.p
	var o: Array = f.old
	if not portrait:
		p.scale = Vector2.ONE
		p.anchor_left = o[0]
		p.anchor_top = o[1]
		p.anchor_right = o[2]
		p.anchor_bottom = o[3]
		p.offset_left = o[4]
		p.offset_top = o[5]
		p.offset_right = o[6]
		p.offset_bottom = o[7]
		return
	var sa := safe_in()
	var vs := get_viewport().get_visible_rect().size - Vector2(sa.x + sa.z, sa.y + sa.w)
	var s: float = minf(1.0, (vs.x - 12.0) / f.w)
	var h: float = (vs.y - 12.0) * f.part
	p.anchor_left = 0.0
	p.anchor_top = 0.0
	p.anchor_right = 0.0
	p.anchor_bottom = 0.0
	p.scale = Vector2(s, s)
	p.offset_left = 6.0
	p.offset_top = vs.y - 6.0 - h
	p.offset_right = 6.0 + (vs.x - 12.0) / s
	p.offset_bottom = p.offset_top + h / s

# ---------------- 手机：避开刘海、圆角和底部横条 ----------------
var phone := false
# 四边要让开多少（画面坐标）：x 左、y 上、z 右、w 下
func safe_in() -> Vector4:
	if not phone:
		return Vector4.ZERO
	var ws := Vector2(get_window().size)
	var k: float = get_viewport().get_visible_rect().size.x / maxf(ws.x, 1.0)
	if not OS.has_feature("mobile"):   # 电脑上试：假装是有刘海的手机
		return Vector4(0, 59, 0, 34) if portrait else Vector4(75, 0, 75, 26)
	var r := Rect2(DisplayServer.get_display_safe_area())
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return Vector4.ZERO
	return Vector4(maxf(r.position.x, 0.0), maxf(r.position.y, 0.0), maxf(ws.x - r.end.x, 0.0), maxf(ws.y - r.end.y, 0.0)) * k

func _full(c: Control) -> bool:
	return c.anchor_left == 0.0 and c.anchor_top == 0.0 and c.anchor_right == 1.0 and c.anchor_bottom == 1.0

func _safe_one(c) -> void:
	if not is_instance_valid(c) or not _full(c):
		return
	var s := safe_in()
	c.offset_left = s.x
	c.offset_top = s.y
	c.offset_right = -s.z
	c.offset_bottom = -s.w
	for d in c.get_children():   # 变暗的底色还是铺满整个屏幕
		if d is ColorRect and _full(d):
			d.offset_left = -s.x
			d.offset_top = -s.y
			d.offset_right = s.z
			d.offset_bottom = s.w

# 以前存档放在 Godot 自己的文件夹里；改成游戏自己的文件夹后，第一次打开把旧存档抄过来（旧的不删）
func _move_old_save() -> void:
	if OS.has_feature("mobile") or FileAccess.file_exists("user://moved"):
		return
	var old := OS.get_data_dir().path_join("Godot/app_userdata/全民穿越公路求生 3D 小样")
	for n in ["save.json", "arena.json", "settings.cfg"]:
		if FileAccess.file_exists(old.path_join(n)) and not FileAccess.file_exists("user://" + n):
			DirAccess.copy_absolute(old.path_join(n), ProjectSettings.globalize_path("user://" + n))
	var f := FileAccess.open("user://moved", FileAccess.WRITE)
	if f:
		f.store_string("1")

func _layout() -> void:
	var ws := get_window().size
	portrait = ws.y > ws.x
	var want := Vector2i(PORTRAIT_W, 1000) if portrait else Vector2i(1280, 720)
	if get_window().content_scale_size != want:
		get_window().content_scale_size = want
	if phone:
		for l in find_children("*", "CanvasLayer", true, false):
			for c in l.get_children():
				if c is Control:
					_safe_one(c)
	fits = fits.filter(func(f): return is_instance_valid(f.p))
	flips = flips.filter(func(b): return is_instance_valid(b))
	for f in fits:
		_fit_one(f)
	for b in flips:
		b.vertical = portrait
	if hud_grid == null:
		return
	hud_grid.columns = 4 if portrait else 7
	var rows := 4 if portrait else 2
	pedal_box.offset_top = -(rows * 50 + 28) - 76
	pedal_box.offset_bottom = -(rows * 50 + 28)
	if hud_help:
		hud_help.visible = not portrait
	for e in [[lbl_msg, 128.0, 470.0], [lbl_prompt, 196.0, 530.0]]:
		var l: Label = e[0]
		l.offset_left = 20.0 if portrait else 620.0
		l.offset_top = e[2] if portrait else e[1]
		l.offset_bottom = l.offset_top + 56.0
	ticker.offset_left = -(PORTRAIT_W - 14) if portrait else -470
	ticker.offset_top = 372.0 if portrait else 14.0
	ticker.offset_bottom = ticker.offset_top + 90.0

func _setup_env() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sun_angle_max = 20.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.32
	env.adjustment_contrast = 1.18
	env.fog_enabled = true
	env.fog_density = 0.0035
	env.fog_sky_affect = 0.35
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.ssao_enabled = not phone
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.6
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	sun.shadow_blur = 1.4
	add_child(sun)

# ---------------- 界面 ----------------
func _label(parent: Node, size := 18, col := Color("f4e6c8")) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var root := Control.new()
	hud_root = root
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	th.default_font = ui_font
	th.default_font_size = 18
	root.theme = th
	hud.add_child(root)
	# 左上角：仪表
	var panel := PanelContainer.new()
	panel.position = Vector2(14, 14)
	panel.add_theme_stylebox_override("panel", panel_style())
	root.add_child(panel)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	dash = Dash.new()
	dash.main = self
	vb.add_child(dash)
	lbl_res = _label(vb, 17, Color("f0d8a8"))
	lbl_hero = _label(vb, 17, Color("c8e0d0"))
	# 右下角：按钮
	var grid := GridContainer.new()
	grid.columns = 7
	grid.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	grid.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grid.grow_vertical = Control.GROW_DIRECTION_BEGIN
	grid.position = Vector2(-14, -14)
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	root.add_child(grid)
	hud_grid = grid
	_btn(grid, "搜索 / 修车 F", interact)
	_btn(grid, "改装 G", open_garage)
	_btn(grid, "布置车内 B", open_furnish)
	_btn(grid, "工作台 K", open_bench)
	_btn(grid, "衣柜 L", open_wardrobe)
	btn_up = _btn(grid, "升级 U", open_upgrade)
	btn_chat = _btn(grid, "聊天室 T", toggle_chat)
	_btn(grid, "对战 P", open_arena)
	btn_roof = _btn(grid, "", toggle_roof)
	btn_auto = _btn(grid, "", toggle_auto)
	btn_afk = _btn(grid, "挂机 H", toggle_afk)
	_btn(grid, "⟲ 转 Q", func(): cam.turn(0.5))
	_btn(grid, "⟳ 转 E", func(): cam.turn(-0.5))
	_btn(grid, "拉近 +", func(): cam.zoom(0.75))
	_btn(grid, "拉远 −", func(): cam.zoom(1.33))
	_btn(grid, "菜单 Esc", open_menu)
	# 按钮上方：自动停车开关 + 刹车 / 油门（按住 = 按住 S / W）
	pedal_box = HBoxContainer.new()
	pedal_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	pedal_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pedal_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pedal_box.position = Vector2(-14, -128)
	pedal_box.add_theme_constant_override("separation", 8)
	root.add_child(pedal_box)
	btn_view = _btn(pedal_box, "", cycle_view)
	btn_view.custom_minimum_size = Vector2(120, 76)
	btn_brood = _btn(pedal_box, "虫巢 J", open_brood)
	btn_brood.custom_minimum_size = Vector2(110, 76)
	btn_astop = _btn(pedal_box, "", toggle_auto_stop)
	btn_astop.custom_minimum_size = Vector2(150, 76)
	_pedal("刹车
S", "brake", Color(1.35, 0.8, 0.75))
	_pedal("油门
W", "accel", Color(0.8, 1.35, 0.8))
	# 中间：提示
	lbl_msg = _center_label(root, 128, 22)
	lbl_prompt = _center_label(root, 196, 20)
	lbl_prompt.add_theme_color_override("font_color", Color("ffd860"))
	if phone or DisplayServer.is_touchscreen_available():
		joy = Joystick.new()
		joy.main = self
		root.add_child(joy)
	else:
		var help := _label(root, 13)
		hud_help = help
		help.text = "W/S 油门刹车　A/D 转向
F 搜索　空格 自动驾驶
全部按键：Esc → 操作说明"
		help.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		help.offset_left = 14
		help.offset_right = 300
		help.offset_top = -150
		help.offset_bottom = -12
		help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		help.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		help.add_theme_color_override("font_outline_color", Color("2a1a10"))
		help.add_theme_constant_override("outline_size", 6)
	# 改装界面放在单独一层，盖在所有界面上面
	var gl := CanvasLayer.new()
	gl.layer = 5
	gl.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(gl)
	garage = Garage.new()
	garage.main = self
	garage.theme = th
	gl.add_child(garage)
	furnish = FurnishUI.new()
	furnish.main = self
	furnish.theme = th
	gl.add_child(furnish)
	furnish.visible = false
	bench_ui = WorkbenchUI.new()
	bench_ui.main = self
	bench_ui.theme = th
	gl.add_child(bench_ui)
	trade_ui = TradeUI.new()
	trade_ui.main = self
	trade_ui.theme = th
	gl.add_child(trade_ui)
	trade_ui.visible = false
	upgrade_ui = UpgradeUI.new()
	upgrade_ui.main = self
	upgrade_ui.theme = th
	gl.add_child(upgrade_ui)
	upgrade_ui.visible = false
	brood_ui = BroodUI.new()
	brood_ui.main = self
	brood_ui.theme = th
	gl.add_child(brood_ui)
	brood_ui.visible = false
	wardrobe = WardrobeUI.new()
	wardrobe.main = self
	wardrobe.theme = th
	gl.add_child(wardrobe)
	wardrobe.visible = false
	arena_ui = ArenaUI.new()
	arena_ui.main = self
	arena_ui.theme = th
	gl.add_child(arena_ui)
	arena_ui.visible = false
	dun_ui = DunUI.new()
	dun_ui.main = self
	dun_ui.dun = dun
	root.add_child(dun_ui)
	chat_ui = ChatUI.new()
	chat_ui.main = self
	chat_ui.theme = th
	root.add_child(chat_ui)
	chat_ui.visible = false
	# 右上角：最新的几条聊天
	ticker = RichTextLabel.new()
	ticker.bbcode_enabled = true
	ticker.scroll_active = false
	ticker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ticker.anchor_left = 1.0
	ticker.anchor_right = 1.0
	ticker.offset_left = -470
	ticker.offset_right = -14
	ticker.offset_top = 14
	ticker.offset_bottom = 120
	ticker.add_theme_font_size_override("normal_font_size", 14)
	ticker.add_theme_color_override("default_color", Color("f4e6c8"))
	ticker.add_theme_constant_override("outline_size", 6)
	ticker.add_theme_color_override("font_outline_color", Color("1a1008"))
	root.add_child(ticker)
	bench_ui.visible = false
	garage.visible = false
	_layout()

func _center_label(root: Control, y: float, size: int) -> Label:
	var l := _label(root, size, Color("fff4d8"))
	# 放在仪表盘右边的空地上（不挡左上角的仪表盘）
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.offset_left = 620
	l.offset_right = -20
	l.offset_top = y
	l.offset_bottom = y + 56
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_outline_color", Color("3a2a20"))
	l.add_theme_constant_override("outline_size", 8)
	return l

func panel_style(alpha := 0.86) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.085, 0.06, alpha)
	sb.border_color = Color("8a5a3a")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	return sb

func _btn(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE   # 不抢键盘（空格不会按到按钮）
	b.custom_minimum_size = Vector2(130, 44)
	b.pressed.connect(func(): snd.play("click"))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

# 按住不放的踏板：按下 = 按住那个键，松开 = 松开（所以和键盘 W / S 完全一样）
func _pedal(text: String, action: String, tint: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(110, 76)
	b.add_theme_font_size_override("font_size", 22)
	b.self_modulate = tint
	b.button_down.connect(func(): Input.action_press(action))
	b.button_up.connect(func(): Input.action_release(action))
	pedal_box.add_child(b)
	return b

func toggle_auto_stop() -> void:
	auto_stop = not auto_stop
	say("遇到建筑自动停车搜索：" + ("开（危险建筑不会自动停，要搜就按 F）" if auto_stop else "关（路过建筑按 F 停车搜索）"))
	save_game()

# 自动停车：前面有没搜过的建筑，算好刹车距离提前锁车，停在建筑旁边主角下车去搜
func _auto_stop_tick() -> void:
	if not auto_stop or over or dun.active or afk or car.broken or car.hero.outside or not pending_search.is_empty() or not arm_b.is_empty() or not events.stopping.is_empty():
		return
	if (car.arm_search and car.auto) or car.idle_workers() > 0:
		return   # 机械臂 / 工虫会搜
	var stop: float = car.speed * car.speed / 40.0   # 锁车后每秒减速 20 米
	for b in road.buildings.values():
		if road.searched.has(str(b.key)) or car.bug_busy.has(str(b.key)) or D.BUILDINGS[b.type].has("danger"):
			continue
		var ahead: float = b.x - car.position.x
		if ahead < stop + 2.5 and ahead > -12.0:
			pending_search = b
			car.locked = true
			say("前面有【%s】：自动停车搜索" % b.name)
			return

var say_log: Array = []   # 测试：截图时打印最近说过的话
var say_print := false   # 测试：把消息打印出来

func say(t: String) -> void:
	say_log.append(t)
	msg_log.append([day, "%02d:%02d" % [int(time_of_day * 24.0), int(fmod(time_of_day * 1440.0, 60.0))], t])
	if msg_log.size() > 200:
		msg_log.pop_front()
	for q in SAY_SND:
		if q[0] in t:
			snd.play(q[1])
			break
	if say_print:
		print("[%.2fkm] %s" % [car.dist / 1000.0, t])
	lbl_msg.text = t
	msg_t = 5.0

func ui_open() -> bool:
	return get_tree().paused or brood_ui.visible or garage.visible or furnish.visible or bench_ui.visible or trade_ui.visible or wardrobe.visible or upgrade_ui.visible or arena_ui.visible

func joy_value() -> Vector2:
	return joy.value if joy else Vector2.ZERO

# ---------------- 开关 ----------------
func toggle_roof() -> void:
	car.roof_open = not car.roof_open
	say("车顶变透明，看看车里的小窝" if car.roof_open else "车顶盖上了")

func toggle_auto() -> void:
	car.auto = not car.auto
	if car.auto:
		car.target_lane = clampf(round(car.position.z / 3.5) * 3.5, -3.5, 3.5)
	say("自动驾驶：开" if car.auto else "自动驾驶：关（W 加速，S 刹车，A/D 转向）")

func skip_time() -> void:
	time_of_day = fmod(time_of_day + 0.125, 1.0)

func open_garage() -> void:
	if over or furnish.visible or dun.active:
		return
	garage.open()

func open_trade(who: String) -> void:
	if over or garage.visible or furnish.visible or bench_ui.visible or dun.active:
		return
	trade_ui.open(who)

# 铁颅帮找上门：两辆战车一前一后夹着你开枪，还放出驯养的变异兽
func gang_attack() -> void:
	if over or car == null or dun.active:
		return
	car.take_damage(car.max_hp * randf_range(0.15, 0.25))
	for k in 2:
		var g := Monster.new()
		g.setup(self, "gangcar")
		g.gx = 9.0 if k == 0 else -10.0
		g.gz = 3.5 if randf() < 0.5 else -3.5
		g.position = car.position + Vector3(g.gx + (20.0 if k == 0 else -15.0), 0, g.gz)
		monsters.add_child(g)
	for i in 6:
		var d := Monster.new()
		d.setup(self, "dog")
		d.position = Vector3(car.position.x + randf_range(25, 40), 0, randf_range(-5, 5))
		monsters.add_child(d)
	say("铁颅帮的车队来了！两辆战车夹着你开枪，还放出了驯养的变异兽——打退它们！")

func chat_open() -> bool:
	return chat_ui != null and chat_ui.visible

func toggle_chat() -> void:
	chat_ui.visible = not chat_ui.visible

# 聊天室说「兽潮向你靠近」：前面冲来一大群怪
func horde_burst() -> void:
	if over or car == null or dun.active:
		return
	var kind := _pick_kind(car.position.x / 1000.0)
	for i in 8:
		var mm := Monster.new()
		mm.setup(self, kind)
		mm.position = Vector3(car.position.x + randf_range(25, 40), 0, randf_range(-6, 6))
		monsters.add_child(mm)
	say("兽潮来了！一大群%s冲过来了" % Monster.KINDS[kind].name)

# 电单车用了折叠模块：变成电动三轮车（存档后原地重建整个世界）
func evolve_trike() -> void:
	save_game()
	resume_msg = "空间折叠启动！电单车进化成了电动三轮车，车内换成了银白科技舱"
	get_tree().paused = false
	get_tree().reload_current_scene()

func open_upgrade() -> void:
	if over or garage.visible or furnish.visible or bench_ui.visible or dun.active:
		return
	upgrade_ui.open()

# 外星科技：看车 → 舱室 1 → 舱室 2 …… → 回来看车
func cycle_view() -> void:
	if car.rooms.is_empty() or over or dun.active:
		return
	var k: int = car.view_room + 1
	set_view(-1 if k >= car.rooms.size() else k)
	say("正在看车" if car.view_room < 0 else "正在看【%s】：%s（V 切换，到最后回来看车）" % [car.rooms[car.view_room].name, car.rooms[car.view_room].d])

func set_view(k: int) -> void:
	if k >= car.rooms.size():
		k = -1
	if car.view_room < 0 and k >= 0:
		view_dist = cam.want_dist
	car.view_room = k
	cam.focus = car.rooms[k].node if k >= 0 else null
	if k >= 0:
		cam.want_dist = 15.0
	elif cam.want_dist == 15.0:
		cam.want_dist = view_dist

# 虫巢（外星生物路线 Lv3 起）
func open_brood() -> void:
	if over or garage.visible or furnish.visible or bench_ui.visible or dun.active:
		return
	if car.vpath != "bio" or car.vlv < 3:
		say("虫巢要外星生物路线「异巢」Lv3 才开放")
		return
	brood_ui.open()

# 换装扮（人物本身开局定好，不能换）
func open_wardrobe() -> void:
	if over or garage.visible or furnish.visible or bench_ui.visible or dun.active:
		return
	wardrobe.open()

# 车手对战（半联机）
func open_arena() -> void:
	if over or garage.visible or furnish.visible or bench_ui.visible or dun.active:
		return
	arena_ui.open()

func open_bench() -> void:
	if over or garage.visible or furnish.visible or dun.active:
		return
	bench_ui.open()

func open_furnish() -> void:
	if over or garage.visible or dun.active:
		return
	furnish.open()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F11:
		toggle_full()
		return
	if not started or over or garage.visible or furnish.visible or bench_ui.visible or trade_ui.visible or wardrobe.visible or upgrade_ui.visible or arena_ui.visible:
		return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE:
		open_menu()
		return
	if dun.active:   # 副本里只能看车内、开聊天室（开车用 S / W / A / D）
		if e.is_action_pressed("chat"):
			toggle_chat()
		elif e.is_action_pressed("toggle_roof"):
			toggle_roof()
		return
	if e.is_action_pressed("toggle_roof"):
		toggle_roof()
	elif e.is_action_pressed("toggle_auto"):
		toggle_auto()
	elif e.is_action_pressed("skip_time"):
		skip_time()
	elif e.is_action_pressed("interact"):
		interact()
	elif e.is_action_pressed("garage"):
		open_garage()
	elif e.is_action_pressed("furnish"):
		open_furnish()
	elif e.is_action_pressed("chat"):
		toggle_chat()
	elif e.is_action_pressed("workbench"):
		open_bench()
	elif e.is_action_pressed("look"):
		open_wardrobe()
	elif e.is_action_pressed("afk"):
		toggle_afk()
	elif e.is_action_pressed("vup"):
		open_upgrade()
	elif e.is_action_pressed("brood"):
		open_brood()
	elif e.is_action_pressed("arena"):
		open_arena()
	elif e.is_action_pressed("view"):
		cycle_view()

# ---------------- 搜索建筑 ----------------
func nearby_building() -> Dictionary:
	for b in road.buildings.values():
		if road.searched.has(str(b.key)) or car.bug_busy.has(str(b.key)):
			continue
		if absf(b.x - car.position.x) < 16.0:
			return b
	return {}

func interact() -> void:
	if over or dun.active:
		return
	if events.stuck_text() != "":
		events.ask_stuck()
		return
	if car.broken:
		car.repair()
		return
	if car.hero.outside or not pending_search.is_empty():
		return
	if events.interact():
		return
	var b := nearby_building()
	if b.is_empty():
		say("附近没有能搜的建筑（开到路边建筑旁边才能搜）")
		return
	# 先刹车，停稳了主角再下车
	pending_search = b
	car.locked = true
	say("停车，准备去搜" + b.name)

func _update_search() -> void:
	if pending_search.is_empty() or car.speed > 0.3:
		return
	var b := pending_search
	pending_search = {}
	var info: Dictionary = D.BUILDINGS[b.type]
	car.hero.start_search(b, info.time * car.V.get("search", 1.0) * (1.0 - car.search_cut) * (1.0 - float(car.hero.ce().get("search", 0.0))))   # 电单车、衣服搜得快
	_danger(b)
	if info.get("gift", false) and not info.has("danger"):
		say("幸存者营地的人朝你挥手，主角下车去打个招呼")

# 危险建筑：一搜就拉响警报，周围冲出一群怪
func _danger(b: Dictionary) -> void:
	var info: Dictionary = D.BUILDINGS[b.type]
	if info.has("danger"):
		var dg: Array = info.danger
		say("警报响了！%s里冲出一群%s，炮塔快掩护！" % [b.name, Monster.KINDS[dg[0]].name])
		for k in int(dg[1]):
			var m := Monster.new()
			m.setup(self, dg[0])
			var a := randf() * TAU
			m.position = b.door + Vector3(cos(a) * randf_range(6, 12), 0, sin(a) * randf_range(4, 8) - 4.0)
			monsters.add_child(m)

# ---------------- 机械臂自动搜索 ----------------
# 开着自动驾驶（或挂机）路过还没搜过的建筑：算好刹车距离提前减速，正好停在建筑旁边，机械臂伸过去搜，主角不用下车
func _arm_tick(dt: float) -> void:
	if arm_b.is_empty():
		if not car.arm_search or not (car.auto or afk) or car.broken or car.hero.outside or not pending_search.is_empty() or car.speed < 3.0:
			return
		var stop: float = car.speed * car.speed / 40.0   # 锁车后每秒减速 20 米 → 刹车距离 v²/40
		for b in road.buildings.values():
			if road.searched.has(str(b.key)) or car.bug_busy.has(str(b.key)):
				continue
			var ahead: float = b.x - car.position.x
			if ahead > stop - 1.5 and ahead < stop + 2.5:
				arm_b = b
				arm_t = -1.0
				car.locked = true
				say("前面有【%s】：机械臂准备搜索" % b.name)
				return
		return
	if car.speed > 0.3:
		return   # 还在刹车
	var info: Dictionary = D.BUILDINGS[arm_b.type]
	if arm_t < 0.0:
		arm_total = info.time * 0.8 * car.V.get("search", 1.0) * (1.0 - car.search_cut)
		arm_t = arm_total
		_danger(arm_b)
	arm_t -= dt
	arm_fx -= dt
	if arm_fx <= 0.0:
		arm_fx = 0.35
		LP.burst(fx, arm_b.door + Vector3(randf_range(-1, 1), 1.2, randf_range(-1, 1)), Color("ffd860"), 6, 2.5, 0.05)
	if arm_t <= 0.0:
		var b := arm_b
		arm_b = {}
		finish_search(b)   # 会解锁车、发东西

# ---------------- 挂机模式 ----------------
func toggle_afk() -> void:
	if not afk and not car.arm_search and car.brood_n("worker") <= 0:
		say("挂机要先装上「机械臂回收器」（军用品阶以上，装在车侧或车尾），或者养几只工虫（外星生物路线）")
		return
	afk = not afk
	if afk:
		car.auto = true
		car.target_lane = clampf(round(car.position.z / 3.5) * 3.5, -3.5, 3.5)
		say("挂机模式开启：车会自己开、自己搜、自己修。按 H 或 W / S 退出")
	else:
		say("挂机模式关闭")

func _afk_tick() -> void:
	if not afk:
		return
	if not car.arm_search and car.brood_n("worker") <= 0:
		afk = false
		say("机械臂和工虫都没了，挂机模式关闭")
		return
	if Input.is_action_just_pressed("accel") or Input.is_action_just_pressed("brake"):
		afk = false
		say("你接管了方向盘，挂机模式关闭")
		return
	car.auto = true
	if car.vpath == "bio" and car.live_bugs("flyer") > 0 and not dun.active:
		car.send_flyer()   # 挂机时飞虫自己出去远征
	var cost: float = car.repair_cost()
	if car.broken and res.scrap >= cost:
		car.repair()   # 车坏了自己修
	elif events.stuck_text() != "" and not dun.active:
		events.ask_stuck()   # 挂机时也不会卡死
	elif car.speed < 0.5 and car.hp < car.max_hp * 0.5 and res.scrap >= cost + 10.0:
		car.repair()   # 停着（机械臂在搜）时顺手修一下，留点零件备用

# who = "" 主角 / 机械臂搜的（会解锁车、可能遇到流浪猫狗）；"工虫" = 工虫搜的（车没停）
func finish_search(b: Dictionary, who := "") -> void:
	if who == "":
		car.locked = false
	road.searched[str(b.key)] = true
	road.mark_searched(b)
	var info: Dictionary = D.BUILDINGS[b.type]
	var got: Array = []
	var mul: float = (1.0 + car.loot_bonus + car.furn_sum("loot")) * (1.0 + float(car.hero.ce().get("luck", 0.0)))   # 衣服：搜到的东西更多
	for k in info.res:
		var r: Array = info.res[k]
		var n := roundi(randf_range(r[0], r[1]) * mul * (1.0 + car.V.get("scrap", 0.0) + car.scrap_bonus if k == "scrap" else 1.0))   # 垃圾车零件多
		if k == "fuel":
			n = mini(n, int(car.fuel_cap - res.fuel))
		if k == "power":
			n = mini(n, int(car.power_cap() - res.power))
		if n > 0:
			res[k] += n
			got.append("%s +%d" % [D.RES[k].name, n])
	var plist: Array = info.parts
	if not plist.is_empty() and randf() < float(info.get("part_chance", D.PART_CHANCE)) * (1.0 + float(car.hero.ce().get("luck", 0.0))):
		var pid: String = plist.pick_random()
		# 品阶：开得越远越好；军事检查站 +1 档；外星坠落舱和外星区能出外星品阶
		var alien_ok: bool = info.get("alien_tier", false) or Regions.at(car.position.x / 1000.0).key == "alien"
		var it := {"id": pid, "t": D.clamp_tier(pid, D.roll_tier(car.position.x / 1000.0, info.get("tier_bonus", 0), alien_ok))}
		car.inv.append(it)
		got.append("改装件【%s】（按 G 装上）" % D.item_name(it))
		if it.t >= 4:   # 开出好东西：全服公告
			chat.on_player_rare("【%s】%s" % [D.TIERS[it.t].name, D.PARTS[it.id].name])
	var tlist: Array = info.get("trailers", [])
	if not tlist.is_empty() and randf() < D.TRAILER_CHANCE:
		var tid: String = tlist.pick_random()
		car.trl_inv.append(tid)
		got.append("挂车【%s】（按 G →「挂车」挂上）" % Vehicles.TRAILERS[tid].name)
	var glist: Array = info.get("gear", [])
	if not glist.is_empty() and randf() < D.GEAR_CHANCE:
		var gid: String = glist.pick_random()
		car.gear.append(gid)
		got.append("装备【%s】（按 G →「主角装备」换上）" % D.gear(gid).name)
	# 空间折叠货舱模块：研究所、外星坠落舱偶尔能找到
	if b.type in ["lab", "pod"] and randf() < 0.05:
		car.fold_items += 1
		got.append("【空间折叠货舱模块】（按 G 在改装界面使用）")
	# 衣服：每种建筑能找到的风格不一样（军事检查站出战术装备、药店出白大褂……）
	if randf() < (1.0 if force_cloth else Clothes.CHANCE):
		var cid := Clothes.roll(b.type, car.position.x / 1000.0, info.get("tier_bonus", 0))
		if cid != "":
			car.hero.add_cloth(cid)
			got.append("衣服【%s】（按 L 换上）" % Clothes.get_item(cid).name)
	var flist: Array = info.get("furn", [])
	for k in int(info.get("furn_n", 1)):
		if not flist.is_empty() and randf() < info.get("furn_chance", D.FURN_CHANCE):
			var fid: String = flist.pick_random()
			car.furn_inv.append(fid)
			got.append("家具【%s】（按 B 摆）" % FS.FURN[fid].name)
	if info.get("gift", false):
		# 幸存者营地：聊聊天心情变好
		car.hero.needs.fun = minf(100.0, car.hero.needs.fun + 40.0)
		say("幸存者们很友好，聊了好一会儿（心情 +40），临走送你：" + ("、".join(got) if got.size() > 0 else "一句「一路平安」"))
	else:
		say(who + "搜完" + b.name + "：" + ("、".join(got) if got.size() > 0 else "什么也没找到"))
	save_game()
	if who == "":
		_maybe_stray(b)

# ---------------- 流浪猫狗 ----------------
const DOG_NAMES := ["旺财", "豆豆", "阿黄", "小黑", "来福", "土豆"]
const CAT_NAMES := ["小橘", "咪咪", "煤球", "雪团", "花卷", "年糕"]

# 民居、农场、房车营地、幸存者营地门口有时蹲着流浪猫狗（车里摆了宠物窝 / 猫爬架更容易遇到）
func _maybe_stray(b: Dictionary) -> void:
	if car.pet or not (b.type in ["shack", "farm", "rv", "camp"]):
		return
	var has_bed: bool = not car.find_furn("petbed").is_empty()
	var has_tree: bool = not car.find_furn("cattree").is_empty()
	var chance := 0.25 + (0.25 if has_bed or has_tree else 0.0)
	if force_stray == "" and randf() > chance:
		return
	var kind: String = "cat" if (has_tree and not has_bed) else ("dog" if (has_bed and not has_tree) else ["dog", "cat"].pick_random())
	if force_stray != "":
		kind = force_stray
	var pname: String = (DOG_NAMES if kind == "dog" else CAT_NAMES).pick_random()
	var desc := "一只瘦巴巴的流浪狗一直跟着主角，摇着尾巴回到了车边……" if kind == "dog" else "一只流浪猫蹲在车门口，蹭了蹭主角的腿，「喵~」"
	ask(desc, [
		["收留它（取名「%s」）" % pname, func():
			car.adopt(kind, pname)
			var tip := ""
			if car.find_furn("petbowl").is_empty():
				tip = "，记得按 B 摆个宠物食盆"
			say("%s成了车上的一员！%s" % [pname, tip])
			save_game()],
		["给点吃的就走（食物 -0.5）", func():
			res.food = maxf(0.0, res.food - 0.5)
			car.hero.needs.fun = minf(100.0, car.hero.needs.fun + 10.0)
			say("它吃完舔了舔嘴，跑远了")],
		["不管它", func(): say("它在后面看着车开走了……")],
	])

# ---------------- 弹窗（暂停游戏，点一个选项） ----------------
func ask(text: String, opts: Array) -> void:
	if auto_answer:
		opts[0][1].call()
		return
	if afk and not dun.active:
		var pick: Array = opts[opts.size() - 1]
		for o in opts:
			if o.size() > 2 and o[2] == true:
				pick = o
		if String(opts[0][0]).begins_with("交 "):
			pick = opts[0]   # 铁颅帮勒索：挂机时交钱了事（零件不够会自动变成拒绝）
		say("【挂机】%s → %s" % [text.split("\n")[0].left(24), pick[0]])
		pick[1].call()
		return
	get_tree().paused = true
	var layer := CanvasLayer.new()
	layer.layer = 8
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var p := PanelContainer.new()
	p.theme = hud_root.theme
	p.add_theme_stylebox_override("panel", panel_style())
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 0.5
	p.anchor_bottom = 0.5
	p.offset_left = -260
	p.offset_right = 260
	p.offset_top = -130
	p.offset_bottom = 130
	layer.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(vb)
	var l := _label(vb, 20)
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(480, 0)
	for o in opts:
		var cb: Callable = o[1]
		var b := _btn(vb, o[0], func():
			layer.queue_free()
			get_tree().paused = false
			cb.call())
		b.custom_minimum_size = Vector2(480, 44)

# ---------------- 每帧 ----------------
func _process(dt: float) -> void:
	if not started:
		return
	if jit_on:
		_jitter_sample()
	run_t += dt
	var ri := Regions.index_at(car.position.x / 1000.0)
	if ri != region_idx and not dun.active:
		if region_idx != -1:
			say("进入【%s】" % Regions.LIST[ri].name)
		region_idx = ri
	_day_night(dt)
	if not over and not dun.active:
		_spawn(dt)
		_auto_stop_tick()
		_update_search()
		_arm_tick(dt)
		dun.tick_alarm(dt)
	if not over:
		_afk_tick()
	_cleanup()
	save_t += dt
	if save_t > 20.0 and not over and not dun.active:
		save_t = 0.0
		save_game()
	_update_hud(dt)

func _update_hud(dt: float) -> void:
	hud_grid.visible = not dun.active
	var shown := hud_grid.get_children().filter(func(q): return q.visible).size()
	var want_c := 4 if portrait else (8 if shown > 14 else 7)   # 横屏最多两排
	if hud_grid.columns != want_c:
		hud_grid.columns = want_c
	if hud_help != null:
		hud_help.visible = not dun.active and not portrait
	# 聊天：右上角显示最新 3 条；按钮上显示没看的条数
	ticker.visible = not chat_ui.visible and not (portrait and dun.active)
	if ticker.visible:
		var key: String = "" if chat.msgs.is_empty() else str(chat.msgs[0].at) + str(chat.msgs.size()) + str(chat.msgs[0].t)
		if key != ticker_key:
			ticker_key = key
			ticker.clear()
			for i in range(mini(3, chat.msgs.size()) - 1, -1, -1):
				ChatUI.write(ticker, chat.msgs[i], self, 20)
				if i > 0:
					ticker.newline()
	btn_chat.text = "聊天室 T" + (" (%d)" % chat.unread if chat.unread > 0 else "")
	var parts: Array = []
	for k in D.RES_ORDER:
		if k in ["fuel", "power", "scrap", "ammo"]:
			continue   # 这几样在仪表盘上
		elif (k == "alien" and res.alien < 1.0) or (k == "bio" and res.bio < 1.0):
			continue   # 还没有外星晶体时不显示
		else:
			parts.append("%s %d" % [D.RES[k].name, int(res[k])])
	lbl_res.text = "  ".join(parts) + "\n地区：" + Regions.at(car.position.x / 1000.0).name + "    天气：" + weather.status_text()
	var h: Node3D = car.hero
	lbl_hero.text = "主角 血 %d/%d   饱食 %d   精力 %d   心情 %d（%s）   车内舒适度 %d" % [int(h.hp), int(h.max_hp()), int(h.needs.hunger), int(h.needs.energy), int(h.needs.fun), h.mood_text(), car.comfort()]
	lbl_hero.text += "\n装备：%s · %s" % [D.HAND[h.hand].name, D.SUIT[h.suit].name]
	var sets: Array = h.ce()._sets
	if not sets.is_empty():
		lbl_hero.text += " · " + "、".join(sets)
	var jt: String = car.job_text()
	if jt != "":
		lbl_hero.text += "\n研究 / 制作：" + jt
	var shop: String = car.shop_text()
	if shop != "":
		lbl_hero.text += "\n车间：" + shop
	if car.pet:
		lbl_hero.text += "\n宠物 %s（%s）  饱 %d  精神 %d  食盆里还有 %d 顿" % [car.pet.pet_name, "狗" if car.pet.kind == "dog" else "猫", int(car.pet.hunger), int(car.pet.energy), int(car.bowl)]
	btn_roof.text = "车内 R：" + ("开" if car.is_roof_open() else "关")
	btn_auto.text = "自动驾驶：" + ("开" if car.auto else "关")
	btn_afk.visible = car.arm_search or afk or car.brood_n("worker") > 0
	btn_up.text = "升级 U" + ("（可升级！）" if car.can_upgrade() else "")
	btn_up.modulate = Color(1.3, 1.15, 0.7) if car.can_upgrade() and int(run_t * 2.0) % 2 == 0 else Color.WHITE
	btn_afk.text = "挂机 H：" + ("开" if afk else "关")
	btn_astop.text = "遇到建筑
自动停车：" + ("开" if auto_stop else "关")
	pedal_box.visible = hud_grid.visible
	btn_brood.visible = car.vpath == "bio" and car.vlv >= 3
	btn_view.visible = not car.rooms.is_empty()
	if btn_view.visible:
		btn_view.text = "空间门 V\n" + ("看舱室" if car.view_room < 0 else "在看" + car.rooms[car.view_room].name)
	if dun.active and car.view_room >= 0:
		set_view(-1)
	if btn_brood.visible:
		btn_brood.text = "虫巢 J
%d / %d 只" % [car.brood_total(), car.Brood.cap(car.vlv)]
	msg_t -= dt
	lbl_msg.modulate.a = clampf(msg_t, 0.0, 1.0)
	var p := ""
	if not arm_b.is_empty():
		p = "机械臂搜索【%s】%d%%" % [arm_b.name, int((1.0 - maxf(arm_t, 0.0) / arm_total) * 100.0) if arm_t >= 0.0 else 0] if car.speed <= 0.3 else "机械臂：停车对准【%s】…" % arm_b.name
	elif events.stuck_text() != "":
		p = events.stuck_text()
	elif car.broken:
		p = "车瘫痪了！按 F 花 %d 零件修车" % car.repair_cost()
	elif res.fuel <= 0.0:
		p = "没油了！路边有建筑的话按 F 下车去搜燃油"
	elif car.hero.outside:
		p = "主角在车外搜索，车不能开"
	elif not pending_search.is_empty():
		p = "正在停车…"
	else:
		var b := nearby_building()
		if not b.is_empty():
			p = "路边有【%s】：按 F 停车搜索" % b.name + ("（危险！会冲出一群怪）" if D.BUILDINGS[b.type].has("danger") else "")
		elif not events.near_event().is_empty():
			p = "路边有【%s】：按 F 停车看看" % events.NAMES[events.near_event().kind]
	if dun.active:
		p = ""
	lbl_prompt.text = p

func _day_night(dt: float) -> void:
	var rb := Regions.blend(car.position.x / 1000.0)   # 地区的天空、雾、阳光色调（交界处渐变）
	var prev_t := time_of_day
	time_of_day = fmod(time_of_day + dt / DAY_LEN, 1.0)
	if time_of_day < prev_t:
		day += 1
	for q in [[0.25, "dawn"], [0.79, "night"]]:
		if prev_t < q[0] and time_of_day >= q[0]:
			snd.play(q[1], null, -6.0)
	var th := (time_of_day - 0.25) * TAU
	var elev := sin(th)
	var day := smoothstep(-0.12, 0.25, elev)
	var dusk := clampf(1.0 - absf(elev) / 0.35, 0.0, 1.0)
	night = 1.0 - day
	if elev > -0.05:
		sun.rotation = Vector3(-maxf(th, 0.05) if th < PI / 2 else -minf(th, PI - 0.05), deg_to_rad(-30), 0)
		sun.light_color = Regions.mix(rb, "tint", 0).lerp(Color("ff9a50"), dusk)
		sun.light_energy = 1.55 * day + 0.15
	else:
		sun.rotation = Vector3(deg_to_rad(-55), deg_to_rad(150), 0)
		sun.light_color = Color("a8b8e0")
		sun.light_energy = 0.75
	var top := Color("0a0c1c").lerp(Regions.mix(rb, "sky", 0), day).lerp(Color("4a3a6a"), dusk * 0.7)
	var hor := Color("1c1a30").lerp(Regions.mix(rb, "sky", 1), day).lerp(Color("f08a4a"), dusk * 0.8)
	sky_mat.sky_top_color = top
	sky_mat.sky_horizon_color = hor
	sky_mat.ground_horizon_color = hor.darkened(0.1)
	sky_mat.ground_bottom_color = Color("6a4a32").lerp(Color("0a0806"), night)
	env.fog_light_color = hor.lerp(Regions.mix(rb, "fog", 0), 0.5 * day)
	env.ambient_light_color = Color(0.46, 0.52, 0.72).lerp(Color(0.74, 0.8, 0.95), day)   # 影子里偏蓝，和暖阳光有对比
	env.fog_density = 0.0035
	env.adjustment_saturation = lerpf(0.95, 1.32, day)   # 夜里颜色淡一点，不然蓝得刺眼
	env.ambient_light_energy = 0.8 - 0.32 * day
	weather.apply(env, sun, sky_mat)
	dun.apply_env(env, sun, sky_mat)

func _spawn(dt: float) -> void:
	spawn_t -= dt
	if spawn_t > 0.0 or monsters.get_child_count() > 28:
		return
	# 越往后怪越多
	var km: float = car.dist / 1000.0
	spawn_t = randf_range(1.4, 3.2) / (1.0 + km * 0.05) / weather.spawn_mul() / maxf(0.3, 1.0 - car.stealth)   # 烟雾、隐形力场：怪物少
	var kind := _pick_kind(km)
	var nn: Array = Monster.KINDS[kind].n
	var n := randi_range(nn[0], nn[1])
	var on_road := randf() < 0.45
	var base := Vector3(car.position.x + randf_range(spawn_near, spawn_near + 30.0), 0, 0)
	base.z = randf_range(-4, 4) if on_road else (randf_range(9, 20) * (1 if randf() < 0.5 else -1))
	for i in n:
		var m := Monster.new()
		m.setup(self, kind)
		m.position = base + Vector3(randf_range(-3, 3), 0, randf_range(-2, 2))
		monsters.add_child(m)

# 按里程和昼夜挑一种怪（权重随机）；游魂只在夜里出现
func _pick_kind(km: float) -> String:
	var reg := Regions.at(car.position.x / 1000.0)
	if force_kind != "":
		return force_kind
	var total := 0.0
	var pool: Array = []
	for k in Monster.KINDS:
		var m: Dictionary = Monster.KINDS[k]
		if km < m.km:
			continue
		if m.get("night", false) and night < 0.6 and reg.key != "ice":   # 冰封高原白天也有游魂
			continue
		var w: float = m.w * (2.0 if m.get("night", false) else 1.0) * reg.mon.get(k, 1.0)
		pool.append([k, w])
		total += w
	var r := randf() * total
	for e in pool:
		r -= e[1]
		if r <= 0.0:
			return e[0]
	return "dog"

func _cleanup() -> void:
	for m in monsters.get_children():
		if m.position.x < car.position.x - 40.0:
			m.queue_free()

func on_kill(m: Node) -> void:
	kills += 1
	dun.on_kill(m)
	car.add_vxp(VPath.kill_xp(m.info().hp))   # 车辆经验
	car.on_kill_path(float(m.info().hp))
	# 外星怪掉外星晶体
	if m.kind == "sentinel":
		res.alien += 3.0
	elif m.kind == "crawler" and randf() < 0.3:
		res.alien += 1.0
	if m.kind == "gangcar":
		res.scrap += 15.0
		res.ammo += 15.0
		say("打爆了一辆铁颅帮战车！缴获零件 +15、弹药 +15")
		return
	if m.is_heavy():  # 巨型怪掉一大堆东西
		res.scrap += 8.0
		res.ammo += 20.0
		say("打倒了【%s】！零件 +8，弹药 +20" % m.info().name)
	if randf() < 0.15:  # 打怪有时掉点零件、弹药
		res.scrap += 1.0
	if randf() < 0.1:
		res.ammo += 3.0

func add_bump() -> void:
	bumps += 1

# ---------------- 失败 ----------------
func game_over(why: String) -> void:
	if over:
		return
	over = true
	snd.play("over")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	over_panel = PanelContainer.new()
	over_panel.add_theme_stylebox_override("panel", panel_style())
	over_panel.set_anchors_preset(Control.PRESET_CENTER)
	over_panel.position = Vector2(-220, -110)
	over_panel.custom_minimum_size = Vector2(440, 220)
	hud_root.add_child(over_panel)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	over_panel.add_child(vb)
	var t := _label(vb, 30, Color("ef7d57"))
	t.text = why
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var s := _label(vb, 20)
	s.text = "这一趟开了 %.2f 公里，打倒 %d 只怪物" % [car.dist / 1000.0, kills]
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b := _btn(vb, "重新上路", func(): get_tree().reload_current_scene())
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

# ---------------- 存档 ----------------
func save_game() -> void:
	if over or not started or dun.active:
		return   # 副本里不存档（存档 = 进副本前的样子）
	var d := {"v": 1, "dun": dun.to_dict(), "res": res, "time": time_of_day, "day": day, "chat": chat.to_dict(), "kills": kills, "bumps": bumps,
		"searched": road.searched, "car": car.to_dict(), "auto_stop": auto_stop}
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))

func _read_save() -> Dictionary:
	if not FileAccess.file_exists(save_path):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	return d if typeof(d) == TYPE_DICTIONARY else {}

func _apply_save(d: Dictionary) -> bool:
	for k in D.START_RES:
		res[k] = float(d.get("res", {}).get(k, res[k]))
	time_of_day = d.get("time", time_of_day)
	day = int(d.get("day", 1))
	if d.has("chat"):
		chat.from_dict(d.chat)
	else:
		chat.welcome()
	kills = int(d.get("kills", 0))
	dun.from_dict(d.get("dun", {}))
	bumps = int(d.get("bumps", 0))
	road.searched = d.get("searched", {})
	auto_stop = bool(d.get("auto_stop", true))
	car.from_dict(d.get("car", {}))
	say("读取存档：已经开了 %.2f 公里" % (car.dist / 1000.0))
	return true

func _notification(what: int) -> void:
	if (what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED) and is_node_ready():   # 关窗口 / 手机切到后台
		save_game()

# ---------------- 测试用 ----------------
# 例：Godot --path . -- fresh roof time=0.8 zoom=10 shot=shots/a.png at=6 mount=front:plow,side_l:mg
func _parse_args(args: PackedStringArray) -> void:
	for a in args:
		var kv: PackedStringArray = a.split("=")
		var k: String = kv[0]
		var v: String = kv[1] if kv.size() > 1 else ""
		match k:
			"closed":
				car.test_closed = true
			"roof":
				car.roof_open = true
			"time":
				time_of_day = float(v)
			"zoom":
				cam.want_dist = float(v)
				cam.dist = float(v)
			"yaw":
				cam.yaw = float(v)
			"pitch":
				cam.pitch = deg_to_rad(float(v))
			"manual":
				car.auto = false
			"shot":
				shot_path = v
			"at":
				# 用不受暂停影响的计时器（改装界面会暂停游戏）；开始界面已经设过就不再设
				if not shot_armed:
					shot_armed = true
					get_tree().create_timer(float(v), true).timeout.connect(_take_shot)
			"warp":
				Engine.time_scale = float(v)
			"mount":
				for pair in v.split(","):
					var sp := pair.split(":")
					car.mounts[sp[0]] = {"id": sp[1], "t": int(sp[2]) if sp.size() > 2 else 2}
				car.apply_mounts()
				car.hp = car.max_hp
			"giveall":
				for pid in D.PARTS:
					car.inv.append({"id": pid, "t": D.clamp_tier(pid, randi_range(1, 6))})
				for gid in D.HAND:
					car.gear.append(gid)
				for tid in Vehicles.TRAILER_ORDER:
					car.trl_inv.append(tid)
				for gid in D.SUIT:
					car.gear.append(gid)
			"furnish":
				get_tree().create_timer(2.0).timeout.connect(open_furnish)
			"ghost":
				get_tree().create_timer(2.5, true).timeout.connect(func():
					furnish._build(v)
					furnish.cell = Vector2i(6, 3)
					furnish._update_ghost())
			"nohud":
				hud_root.visible = false
			"building":
				road.force_building = v
			"pet":
				car.adopt(v, "旺财" if v == "dog" else "小橘")
			"stray":
				force_stray = v
			"autoanswer":
				auto_answer = true
			"bench":
				get_tree().create_timer(2.0).timeout.connect(func():
					open_bench()
					if v == "craft":
						bench_ui._tab("craft"))
			"learn":
				for rid in v.split(","):
					car.learned[rid] = true
			"research":
				car.start_research(v)
			"craft":
				var cp := v.split(":")
				car.queue_craft(cp[0], int(cp[1]))
			"trailer":
				car.set_trailer(v)
			"tfurn":
				for q in v.split(","):
					var sp := q.split(":")
					if car.can_place(sp[0], int(sp[1]), int(sp[2]), int(sp[3]), null, 1):
						car.place_furn(sp[0], int(sp[1]), int(sp[2]), int(sp[3]), 1)
			"trlui":
				get_tree().create_timer(2.0).timeout.connect(func():
					open_garage()
					garage._select("__trailer"))
			"gearui":
				get_tree().create_timer(2.0).timeout.connect(func():
					open_garage()
					garage._mode("gear"))
			"chat":
				chat_ui.visible = true
			"gang":
				get_tree().create_timer(1.0).timeout.connect(gang_attack)
			"trade":
				get_tree().create_timer(2.0).timeout.connect(func(): open_trade("钱多多"))
			"extort":
				get_tree().create_timer(2.0).timeout.connect(func():
					chat.push({"n": "雷霸天", "t": "测试勒索", "act": {"type": "extort", "label": "回应", "n": 30, "until": chat.clk + 150.0}})
					chat.act(chat.msgs[0]))
			"chatdrop":
				chat.sys("【全服空投】测试空投", 0.5, {"type": "drop", "label": "抢空投"})
				get_tree().create_timer(3.0).timeout.connect(func():
					for mm in chat.msgs:
						if mm.get("act", {}).get("type", "") == "drop":
							chat.act(mm)
							break)
			"chatfast":
				chat.next_ev = 8.0   # 测试：世界事件马上来
				chat.next_idle = 1.0
			"hhp":
				car.hero.hp = float(v)
			"hand", "suit":
				car.hero.equip(v)
			"nofurn":
				car.furn_from([])
			"furn":
				var fl: Array = []
				for q in v.split(","):
					var sp := q.split(":")
					fl.append([sp[0], int(sp[1]), int(sp[2]), int(sp[3]), int(sp[4]) if sp.size() > 4 else 0])   # 第 5 个数 = 区域编号
				car.furn_from(fl)
			"event":   # 测试：马上出一件路边的事，event=wreck / distress / trader / drop / alien / radio
				events.force = v
				events.next_ev = 5.0
			"mshow":   # 测试：把所有怪物摆成一片看模型
				var ms := Node3D.new()
				car.add_child(ms)
				ms.position = Vector3(0, 8, 8)
				LP.box(ms, Vector3(26, 0.1, 18), Vector3(0, -0.06, 0), Color("a08a68"))
				var mk: Array = Monster.KINDS.keys().filter(func(q): return not q in ["gate", "core"])
				for q in mk.size():
					var mo := Monster.new()
					mo.setup(self, mk[q])
					ms.add_child(mo)
					mo.set_physics_process(false)
					mo.position = Vector3(-9.0 + (q % 6) * 3.6, mo.fly_h * 0.3, -4.5 + (q / 6) * 3.6)
					mo.rotation.y = -0.5
			"stuck":   # 测试：1 秒后车瘫痪又没零件
				get_tree().create_timer(1.0).timeout.connect(func():
					car.take_damage(99999.0)
					res.scrap = 0.0
					interact())
			"save":
				get_tree().create_timer(2.0).timeout.connect(save_game)
			"wavdump":   # 测试：把合成的声音存到 shots/snd/（要和 sound 一起用）
				get_tree().create_timer(5.0).timeout.connect(func():
					DirAccess.make_dir_recursive_absolute("res://shots/snd")
					print("[snd] ready=", snd.ready_all, " ms=", snd.gen_ms, " 循环在响=", snd.loops.keys().filter(func(q): return snd.loops[q].playing))
					for q in snd.streams:
						snd.streams[q].save_to_wav("res://shots/snd/%s.wav" % q))
			"menu":   # 测试：2 秒后打开菜单，menu=set / log / help
				get_tree().create_timer(2.0).timeout.connect(func(): open_menu(v if v != "" else "set"))
			"log":
				say_print = true
			"block":   # 测试：马上出路障
				events._spawn_block(car.position.x + (float(v) if v != "" else 60.0))
			"showroom":   # 测试：把第二批家具摆成一片看模型，showroom=0/1/2 第几页
				var sr := Node3D.new()
				car.add_child(sr)
				sr.position = Vector3(0, 8, 0)
				LP.box(sr, Vector3(15, 0.1, 10), Vector3(0, -0.06, 0), Color("6a6058"))
				var ks: Array = FS.F2.FURN.keys().slice(int(v) * 28, int(v) * 28 + 28)
				for q in ks.size():
					var fd := FS.build(ks[q])
					fd.position = Vector3(-6.0 + (q % 7) * 2.0, 0, -3.4 + (q / 7) * 2.2)
					sr.add_child(fd)
					if FS.layer(ks[q]) != "":
						LP.box(sr, Vector3(1.8, 1.4, 0.04), fd.position + Vector3(0, 0.7, -FS.FURN[ks[q]].d * 0.15 - 0.08), Color("a89a88"))
			"garage":
				get_tree().create_timer(2.0).timeout.connect(open_garage)
			"search":
				test_search = true
			"weather":
				weather.start(v, true)
			"kind":
				force_kind = v
			"near":
				spawn_near = float(v)
			"region":
				car.position.x = float(v) * Regions.REGION_KM * 1000.0 + 50.0
				car.dist = car.position.x
			"px":   # 测试：把车放到第几米（60 = 第一座建筑门口）
				car.position.x = float(v)
			"km":
				car.dist = float(v) * 1000.0
			"arenaurl":   # 测试用的服务器地址（例 arenaurl=http://127.0.0.1:8199，= 后面不能再有 =）
				arena.url = v
			"arenatest":   # 检查对战码：乱七八糟的输入不能报错
				_arena_test()
			"arena":   # 打开对战界面；arena=net 再上传、找对手、删除
				get_tree().create_timer(0.3).timeout.connect(func():
					open_arena()
					if v == "net":
						for fn in [arena.upload, arena.fetch, arena.take_down]:
							fn.call()
							while arena.busy != "":
								await get_tree().process_frame
							print("NET ", arena.note, " net=", arena.st.net.size()))
			"dodge":   # 测试：对战时自动躲红圈
				test_dodge = true
			"duel":   # 马上对战：系统车手 0~7，或 me
				get_tree().create_timer(0.3).timeout.connect(func():
					print("DUEL ", dun.start_duel(arena.mirror() if v == "me" else arena.clean(arena.BOTS[int(v)]), "me" if v == "me" else "bot")))
			"dun":   # 马上进一场副本（trial / mine / ghost / fort / abase）
				get_tree().create_timer(0.3).timeout.connect(func(): dun.enter(v))
			"look":   # 换形象（m1~m12 / f1~f12）
				car.hero.set_look(v)
			"dash":   # 强制仪表盘风格（analog / lcd / tech / mil / holo）
				dash.force = v
			"jitter":   # 144 帧量车抖不抖
				jit_on = true
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
				Engine.max_fps = int(v) if v != "" else 144
			"clothes":   # 测试：clothes=all 收集全部衣服；clothes=20 随机收集 20 件
				var ids: Array = Clothes.all_ids()
				for ci in (ids.size() if v == "all" else int(v)):
					car.hero.add_cloth(ids[ci] if v == "all" else ids.pick_random())
			"wearf":   # 测试：穿上 f5 人物的整套衣服（会先收集）
				var w := Clothes.default_wear(v)
				for s in w:
					car.hero.add_cloth(w[s])
					car.hero.set_wear(s, w[s])
			"gas":   # 测试：手动开车一直踩油门；gas=6 = 6 秒后松开（看主角站起来走回车厢）
				test_throttle = true
				if v != "":
					get_tree().create_timer(float(v)).timeout.connect(func(): test_throttle = false)
			"hneed":   # 测试：主角的需求，如 hneed=hunger:20,fun:10
				for pair in v.split(","):
					var sp := pair.split(":")
					car.hero.needs[sp[0]] = float(sp[1])
			"do":   # 测试：1 秒后让主角去做某件事（playpet / pat / coffee / game）
				get_tree().create_timer(1.0).timeout.connect(func(): car.hero.test_do(v))
			"petlog":   # 测试：每 2 秒打印宠物在干嘛
				var tm := Timer.new()
				tm.wait_time = 2.0
				tm.autostart = true
				tm.timeout.connect(func(): print("PET ", car.pet.act if car.pet else "-", " ", car.hero.act))
				add_child(tm)
			"wearset":   # 测试：每个位置穿上这种风格里品阶最高的衣服（wearset=mil），并打印效果
				for sl in Clothes.SLOTS:
					var bi := ""
					for cid in Clothes.all_ids():
						var it: Dictionary = Clothes.get_item(cid)
						if it.slot == sl and v in it.tags and (bi == "" or it.tier > Clothes.get_item(bi).tier):
							bi = cid
					if bi != "":
						car.hero.add_cloth(bi)
						car.hero.set_wear(sl, bi)
				print("CE ", Clothes.eff_text(car.hero.ce()), " SETS ", car.hero.ce()._sets)
			"cloth":   # 测试：搜建筑必出衣服
				force_cloth = true
			"fold":   # 测试：给几个空间折叠货舱模块（fold=1）；foldnow = 1 秒后马上用一个
				car.fold_items += int(v)
			"foldnow":
				get_tree().create_timer(1.0).timeout.connect(func():
					var r: String = car.use_fold()
					if r == "trike":
						evolve_trike())
			"afk":   # 测试：开挂机（要装机械臂）
				get_tree().create_timer(0.5).timeout.connect(toggle_afk)
			"vxp":   # 测试：给车辆经验
				car.add_vxp(float(v))
			"vlv":   # 测试：直接设等级和路线，如 vlv=5:tech
				var sp := v.split(":")
				car.vlv = int(sp[0])
				car.vpath = sp[1] if sp.size() > 1 else ""
				car.apply_mounts()
				car.hp = car.max_hp
			"consist":   # 测试：直接编组，如 consist=pass,gun,cargo（要先 vlv=N:train）
				car.consist = []
				for ty in v.split(","):
					car.consist.append({"uid": car.consist.size() + 1, "type": ty})
				car.apply_mounts()
				car.hp = car.max_hp
			"zfurn":   # 测试：按区域名摆家具，如 zfurn=car_1:bed:0:0:0
				for q in v.split(","):
					var sp := q.split(":")
					var zi: int = car._zone_by_key(sp[0])
					var zok: bool = zi >= 0 and car.can_place(sp[1], int(sp[2]), int(sp[3]), int(sp[4]), null, zi)
					print("ZFURN ", q, " ", zok)
					if zok:
						car.place_furn(sp[1], int(sp[2]), int(sp[3]), int(sp[4]), zi)
			"consistui":   # 测试：打开列车编组；consistui=ops 顺便造 / 换 / 挪 / 拆一遍
				get_tree().create_timer(2.0).timeout.connect(func():
					open_garage()
					garage._select("__consist")
					if v == "ops":
						print("ADD ", car.add_carriage("cargo"), " ", car.consist)
						print("SET ", car.set_carriage_type(0, "armor"), " ", car.consist, " finv=", car.furn_inv)
						car.move_carriage(0, 1)
						print("MOVE ", car.consist, " ", car.furn.map(func(e): return "%s@%s" % [e.id, car.zones[e.z].get("key", "?")]))
						car.remove_carriage(car.consist.size() - 1)
						print("DEL ", car.consist, " inv=", car.inv, " mounts=", car.mounts.keys())
						garage.refresh())
			"chp":   # 测试：车耐久设成多少
				car.hp = float(v)
			"vpick":   # 测试：1 秒后用现有经验升一级（第一次升级选这条路线）
				get_tree().create_timer(1.0).timeout.connect(func(): car.upgrade(v))
			"view":   # 测试：2 秒后去看第几个舱室（view=0）
				get_tree().create_timer(2.0).timeout.connect(func(): set_view(int(v)))
			"brood":   # 测试：1 秒后打开虫巢
				get_tree().create_timer(1.0).timeout.connect(open_brood)
			"bugs":   # 测试：直接给虫子，如 bugs=warrior:3:2（3 只、进化 2 级）
				var bp := v.split(":")
				car._brood_set(bp[0], int(bp[1]), int(bp[2]) if bp.size() > 2 else 1)
			"sendfly":   # 测试：1 秒后派一只飞虫远征（sendfly=秒数 改远征时间）
				get_tree().create_timer(1.0).timeout.connect(func():
					print("SEND ", car.send_flyer())
					if v != "":
						car.expeds[-1].t = float(v))
			"hatch":   # 测试：1 秒后排队孵一只（hatch=warrior），打印结果
				get_tree().create_timer(1.0).timeout.connect(func(): print("HATCH ", v, " -> ", car.queue_hatch(v)))
			"upui":
				get_tree().create_timer(1.0).timeout.connect(open_upgrade)
			"wardrobe":   # 1 秒后打开换装扮
				get_tree().create_timer(1.0).timeout.connect(open_wardrobe)
			"dunfast":   # 副本只有 40 秒、结算后自动回公路
				dun.fast = true
			"dunalarm":   # 马上拉响传送警报
				dun.next_km = 0.0
			"res":
				for pair in v.split(","):
					var sp := pair.split(":")
					res[sp[0]] = float(sp[1])
	if test_search:
		_test_search_loop.call_deferred()

func _arena_test() -> void:
	var me: Dictionary = arena.snap()
	var code: String = arena.encode(me)
	print("CODE ", code.length(), " 字 一致=", arena.encode(arena.decode(code)) == code)
	for b in arena.BOTS:
		var d: Dictionary = arena.clean(b)
		var e: Dictionary = arena.est(d)
		print("BOT ", d.name, " 装上 ", d.m.size(), "/", b.m.size(), " 车厢 ", d.c.size(), " hp=", int(e.hp), " dps=", int(e.dps), " 战力=", e.pw)
	for s in ["ProxyEnable    REG_DWORD    0x1
 ProxyServer    REG_SZ    127.0.0.1:7892", "ProxyEnable REG_DWORD 0x0
 ProxyServer REG_SZ a:1", "ProxyEnable REG_DWORD 0x1
 ProxyServer REG_SZ http=a:1;https=b:2;socks=c:3", "ProxyEnable REG_DWORD 0x1
 ProxyServer REG_SZ socks=c:3", "x"]:
		print("PROXY ", arena.parse_proxy(s))
	print("ME 战力=", arena.est(me).pw, " hp=", arena.est(me).hp, " 实际=", car.max_hp)
	var bad := ["", "RS1.", "RS1.abcd", "RS1.AAAAAAAAAAAAAAAA", "hello", code.left(code.length() - 8), "RS1." + "A".repeat(9000)]
	for j in [[1, 2], {"veh": 5}, {"veh": "courier", "vlv": "x", "m": {"roof_f": ["nope", 3], "front": 7, "gun1a": ["h_rail", 99], "roof_m": ["mg", 1e300]}, "c": [[1], 5, ["a", "gun"]], "aim": 1e30, "name": "[b]坏[/b]\n人<>很长很长很长很长很长很长", "rt": -9e99}]:
		var raw := JSON.stringify(j).to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE)
		bad.append("RS1." + Marshalls.raw_to_base64(raw))
	print("ADD ", arena.add_code(" " + code + "
"), " / ", arena.add_code(code), " / ", arena.add_code("x"), " 名单=", arena.list().size())
	for b in bad:
		print("BAD ", String(b).left(14), " -> ", arena.decode(b))

func _test_search_loop() -> void:
	# 测试：一看到建筑就去搜
	while not over:
		await get_tree().create_timer(0.5).timeout
		if pending_search.is_empty() and not car.hero.outside and not nearby_building().is_empty():
			interact()

# 测试「车抖不抖」：每帧记下车在屏幕上的横坐标，算相邻两帧移动量的波动（越小越稳）
func _jitter_sample() -> void:
	var c := get_viewport().get_camera_3d()
	if c == null or run_t < 0.5:
		return
	var p: Vector3 = car.get_global_transform_interpolated().origin
	jit.append(c.unproject_position(p).x)

func _jitter_report() -> String:
	if jit.size() < 30:
		return "jitter=n/a"
	var d: Array = []
	for i in range(10, jit.size()):
		d.append(jit[i] - jit[i - 1])
	var mean := 0.0
	for v in d:
		mean += v
	mean /= d.size()
	var sd := 0.0
	var mx := 0.0
	for v in d:
		sd += (v - mean) * (v - mean)
		mx = maxf(mx, absf(v - mean))
	sd = sqrt(sd / d.size())
	return "jitter frames=%d 每帧平均移动=%.2fpx 波动=%.2fpx 最大偏差=%.2fpx" % [d.size(), mean, sd, mx]

func _take_shot() -> void:
	if "perf" in OS.get_cmdline_user_args():
		print("PERF fps=%d 每帧绘制次数=%d 三角形=%d 物体=%d 脚本=%.1fms" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
	var img := get_viewport().get_texture().get_image()
	var p := shot_path if shot_path != "" else "shots/shot.png"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://").path_join(p.get_base_dir()))
	img.save_png(ProjectSettings.globalize_path("res://").path_join(p))
	if car == null:
		print("SHOT ", p, " (选车界面)")
		get_tree().quit()
		return
	if jit_on:
		print(_jitter_report())
	for sl in say_log.slice(-6):
		print("SAY ", sl)
	print("SHOT ", p, " kills=", kills, " hp=", car.hp, "/", car.max_hp, " km=", snappedf(car.dist / 1000.0, 0.01),
		" hero=", car.hero.act, " hhp=", int(car.hero.hp), " res=", res, " inv=", car.inv, " finv=", car.furn_inv, " searched=", road.searched.size(), " learned=", car.learned.keys(), " job=", car.job_text(), " pet=", car.pet.to_dict() if car.pet else {}, " pet_act=", car.pet.act if car.pet else "", " bowl=", car.bowl, " seated=", car.hero.seated, " mounts=", car.mounts.keys(), " weapons=", car.weapons.size(), " vlv=", car.vlv, car.vpath, " vxp=", int(car.vxp), " minions=", car.minions.size(), " brood=", car.brood, " hq=", car.hatch_q.size(), " bio=", int(res.bio), " rooms=", car.rooms.size(), " drones=", car.drones.size(), " pcap=", int(car.power_cap()), " comfort=", car.comfort(), " fz=", car.furn.map(func(e): return "%s@%s" % [e.id, car.zones[e.z].get("key", "?")]), " realm=", car.realm_of(car.hero.position.x) if not car.hero.outside else -9, " zones=", car.zones.size(), " burrow_cd=", int(car.burrow_cd), " pnet=", snappedf(car.pow_net * 60.0, 0.01), " look=", car.hero.look, "/", car.hero.wear.get("top", "-"), " closet=", car.hero.closet.size(), " dun=", dun.debug_text())
	get_tree().quit()
