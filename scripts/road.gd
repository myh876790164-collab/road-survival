# 无尽公路：路被切成一段段（每段 40 米），车往前开就在前面造新的一段、把后面的删掉
extends Node3D

const LP = preload("res://scripts/lp.gd")
const D = preload("res://scripts/data.gd")
const Buildings = preload("res://scripts/buildings.gd")
const Regions = preload("res://scripts/regions.gd")
const Scenery = preload("res://scripts/scenery.gd")
const Decor = preload("res://scripts/decor.gd")
const CHUNK := 40.0
const BEHIND := 2
const AHEAD := 6

var car: Node3D
var chunks := {}
var buildings := {}   # 段号 -> 建筑信息（类型、名字、门口位置）
var searched := {}    # 搜过的建筑（段号字符串），存档用
var force_building := ""   # 测试用：只出这一种建筑

# 沙漠调色板（沿用网页版的暖色末日风）
const SAND := Color("c99c68")
const SAND2 := Color("b98a5a")
const SAND3 := Color("d6ad7a")
const ASPHALT := Color("4d4642")
const ASPHALT2 := Color("3f3936")
const LINE := Color("e6d6a6")
const LINE_Y := Color("d8a23c")
const RAIL := Color("a8a49a")
const RUST := Color("8a5a3a")
const ROCK := Color("a86e4a")
const ROCK2 := Color("8e5a3c")
const CACTUS := Color("6e8a4a")
const WOOD := Color("7a5a3c")

func _process(_d: float) -> void:
	if car == null:
		return
	var ci := floori(car.position.x / CHUNK)
	for i in range(ci - BEHIND, ci + AHEAD + 1):
		if not chunks.has(i):
			chunks[i] = _make(i)
	for k in chunks.keys():
		if k < ci - BEHIND or k > ci + AHEAD:
			chunks[k].queue_free()
			chunks.erase(k)
			buildings.erase(k)

# 这个位置的地形起伏（地区交界处慢慢过渡）
func _amp(x: float) -> float:
	var b := Regions.blend(x / 1000.0)
	return lerpf(Scenery.LOOK[b[0].key].amp, Scenery.LOOK[b[1].key].amp, b[2])

func _make(i: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = i * 7919 + 13
	var n := Node3D.new()
	n.position.x = i * CHUNK
	add_child(n)
	var c := CHUNK / 2.0
	# 这一段属于哪个地区（交界处两个地区的颜色和物件混在一起，慢慢过渡）
	var km := i * CHUNK / 1000.0
	var bl := Regions.blend(km)
	var reg: Dictionary = bl[0] if rng.randf() >= bl[2] else bl[1]
	var key: String = reg.key
	var G1 := Regions.mix(bl, "g", 0)
	var G2 := Regions.mix(bl, "g", 1)
	var G3 := Regions.mix(bl, "g", 2)
	var R1 := Regions.mix(bl, "road", 0)
	var R2 := Regions.mix(bl, "road", 1)
	# 地面 + 路
	var a0 := _amp(i * CHUNK)
	var a1 := _amp((i + 1) * CHUNK)
	Scenery.ground(n, i * CHUNK, CHUNK, a0, a1, G1, G2, G3)
	LP.box(n, Vector3(CHUNK, 0.08, 11.0), Vector3(c, -0.01, 0), R1)
	# 路肩：沙子 / 碎石 / 落叶 / 积雪漫上来
	for s in [-1, 1]:
		LP.box(n, Vector3(CHUNK, 0.08, 1.6), Vector3(c, 0.0, s * 6.2), G2)
		for k in rng.randi_range(1, 3):
			LP.box(n, Vector3(rng.randf_range(2, 6), 0.03, rng.randf_range(0.4, 1.2)), Vector3(rng.randf_range(2, 38), 0.04, s * rng.randf_range(4.8, 5.4)), G3)
	# 车轮压出的深色带（冰封高原是车辙里的冰）
	for z in [-3.5, -1.0, 1.0, 3.5]:
		LP.box(n, Vector3(CHUNK, 0.02, 0.5), Vector3(c, 0.035, z), Color("8aa0b4") if key == "ice" else R1.lerp(R2, 0.55))
	# 白边线（褪色）和虚线
	for s in [-1, 1]:
		LP.box(n, Vector3(CHUNK, 0.03, 0.14), Vector3(c, 0.045, s * 5.2), LINE)
	for x in range(2, 40, 8):
		LP.box(n, Vector3(3.2, 0.03, 0.14), Vector3(x + 1.6, 0.045, 1.75), LINE)
		LP.box(n, Vector3(3.2, 0.03, 0.14), Vector3(x + 1.6, 0.045, -1.75), LINE)
	# 补丁、裂缝、坑洼（辐射区和外星区的裂缝会发光）
	for k in rng.randi_range(2, 5):
		var w := rng.randf_range(0.6, 2.4)
		var crack := R2
		var glow := 0.0
		if key == "rad" and k == 0:
			crack = Color("a7f070")
			glow = 1.5
		elif key == "alien" and k == 0:
			crack = Color("c27bd6")
			glow = 2.0
		LP.box(n, Vector3(w, 0.025, rng.randf_range(0.1, 0.4) if glow > 0.0 else rng.randf_range(0.4, 1.4)), Vector3(rng.randf_range(1, 39), 0.04, rng.randf_range(-4.6, 4.6)), crack, Vector3(0, rng.randf_range(-0.5, 0.5), 0), glow)
	# 护栏
	Regions.rail(n, rng, reg.rail, i % 3 == 1 and i > 0)
	# 电线杆（北边；外星区没有）
	if key != "alien":
		for x in [5.0, 36.0 if i % 3 == 1 else 25.0]:   # 建筑门前不立电线杆
			LP.cyl(n, 0.13, 7.0, Vector3(x, 3.5, -9.5), WOOD, Vector3(0, 0, 0.15 if rng.randf() < 0.15 else 0.0), 6)
			LP.box(n, Vector3(0.14, 0.14, 1.8), Vector3(x, 6.6, -9.5), WOOD)
	# 路边小物件
	for k in rng.randi_range(10, 16) if key == "forest" else rng.randi_range(5, 9):
		var side := -1 if rng.randf() < 0.5 else 1
		var pos := Vector3(rng.randf_range(0, 40), 0, side * rng.randf_range(8.5, 28))
		pos.y = Scenery.height(i * CHUNK + pos.x, pos.z, a0)
		Regions.prop(n, rng, pos, key)
	# 起伏的小土丘 / 沙丘 / 雪堆
	for k in rng.randi_range(0, 2):
		var side := -1 if rng.randf() < 0.6 else 1
		var r := rng.randf_range(4, 9)
		LP.ball(n, r, Vector3(rng.randf_range(0, 40), -r * 0.65, side * rng.randf_range(24, 60)), G2 if rng.randf() < 0.5 else G3, Vector3(1.8, 1.0, 1.2), 0.0, 10)
	# 远景
	if rng.randf() < 0.55:
		Regions.far(n, rng, key)
	# 草丛、碎石（建筑底下不长）
	Scenery.cover(n, rng, i * CHUNK, CHUNK, key, a0, a1, [[21.0, -16.0, 9.0, 8.0]] if i % 3 == 1 and i > 0 else [])
	# 路边建筑（每隔几段出现一座）
	if i % 3 == 1 and i > 0:
		var t := _pick_building(rng, i * CHUNK / 1000.0)
		var g := Node3D.new()
		n.add_child(g)
		var door := Vector3.ZERO
		match t:
			"gas":
				g.position = Vector3(24, 0, -15)
				g.rotation.y = PI  # 转过来，雨棚朝着公路
				_gas_station(g, Vector3.ZERO)
				door = Vector3(6, 0, -0.6)
			"shack":
				g.position = Vector3(18, 0, -16)
				_shack(g, rng, Vector3.ZERO)
				door = Vector3(-1, 0, 3.0)
			"garage":
				g.position = Vector3(20, 0, -17)
				_garage(g)
				door = Vector3(0, 0, 4.6)
			"police":
				g.position = Vector3(20, 0, -16)
				_police(g)
				door = Vector3(0, 0, 3.6)
			"market":
				g.position = Vector3(20, 0, -17)
				_market(g)
				door = Vector3(0, 0, 4.2)
			_:
				g.position = Vector3(20, 0, -17)
				door = Buildings.build(t, g, rng)
		Decor.add(t, g, i, key, G3)
		var b := {"key": i, "type": t, "name": D.BUILDINGS[t].name, "door": g.to_global(door), "x": g.global_position.x, "node": g}
		buildings[i] = b
		if searched.has(str(i)):
			mark_searched(b)
	return n

# 按里程挑一种建筑（权重随机；有的建筑要开远了才会出现）
func _pick_building(rng: RandomNumberGenerator, km: float) -> String:
	if force_building != "":
		return force_building
	var mult: Dictionary = Regions.at(km).bld   # 每个地区常见的建筑不一样
	var total := 0.0
	for k in D.BUILDINGS:
		if km >= D.BUILDINGS[k].km:
			total += D.BUILDINGS[k].w * mult.get(k, 1.0)
	var r := rng.randf() * total
	for k in D.BUILDINGS:
		if km >= D.BUILDINGS[k].km:
			r -= D.BUILDINGS[k].w * mult.get(k, 1.0)
			if r <= 0.0:
				return k
	return "gas"

# 搜过的建筑：门口地上和墙上喷橙色 X
func mark_searched(b: Dictionary) -> void:
	if not is_instance_valid(b.node):
		return   # 这段路已经卸掉了（工虫搜完时车早开远了）
	var g: Node3D = b.node
	var p: Vector3 = g.to_local(b.door) + Vector3(0, 0, -0.2)
	for s in [-1, 1]:
		var x := LP.box(g, Vector3(1.4, 0.16, 0.05), p + Vector3(1.6, 2.2, 0.15), Color("f08a30"), Vector3(0, 0, s * 0.8), 1.2)
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _garage(g: Node3D) -> void:
	var wall := Color("8a8a80")
	LP.box(g, Vector3(11, 5, 8), Vector3(0, 2.5, 0), wall)
	for x in range(-5, 6):
		LP.box(g, Vector3(0.08, 5, 8.05), Vector3(x, 2.5, 0), wall.darkened(0.15))  # 波纹铁皮
	LP.box(g, Vector3(11.4, 0.3, 8.4), Vector3(0, 5.1, 0), Color("6a5a4a"))
	LP.box(g, Vector3(5, 3.6, 0.1), Vector3(0, 1.8, 4.0), Color("2a2622"))       # 卷帘门里黑洞洞
	LP.box(g, Vector3(5.2, 0.9, 0.15), Vector3(0, 3.2, 4.02), Color("a8a49a"))    # 卷了一半的门
	LP.box(g, Vector3(0.3, 2.6, 0.3), Vector3(-1.2, 1.3, 2.8), Color("c8a030"))   # 举升机
	LP.box(g, Vector3(0.3, 2.6, 0.3), Vector3(1.2, 1.3, 2.8), Color("c8a030"))
	LP.box(g, Vector3(3.5, 0.6, 0.5), Vector3(4.5, 5.6, 4.0), Color("d8a23c"))   # 招牌
	for k in 3:
		for h in 3 - k:
			LP.cyl(g, 0.45, 0.3, Vector3(-4.2 + k * 0.2, 0.15 + h * 0.3, 5.2 + k * 0.9), Color("2a2622"), Vector3.ZERO, 10)
	LP.cyl(g, 0.32, 0.9, Vector3(4.2, 0.45, 5.0), Color("2a5a8a"), Vector3.ZERO, 8)
	LP.cyl(g, 0.32, 0.9, Vector3(4.9, 0.45, 5.3), RUST, Vector3.ZERO, 8)

func _police(g: Node3D) -> void:
	LP.box(g, Vector3(10, 4, 6), Vector3(0, 2, 0), Color("d8d2c0"))
	LP.box(g, Vector3(10.05, 0.4, 6.05), Vector3(0, 1.4, 0), Color("2a4a8a"))     # 蓝腰线
	LP.box(g, Vector3(10.4, 0.3, 6.4), Vector3(0, 4.1, 0), Color("5a5a5a"))
	LP.box(g, Vector3(1.6, 2.4, 0.1), Vector3(0, 1.2, 3.02), Color("3a3430"))
	for x in [-3.0, 3.0]:
		LP.box(g, Vector3(2.0, 1.2, 0.08), Vector3(x, 2.4, 3.02), Color("3a4a52"))
		for k in 4:
			LP.box(g, Vector3(0.06, 1.2, 0.1), Vector3(x - 0.75 + k * 0.5, 2.4, 3.05), Color("4a4440"))  # 铁栏窗
	LP.box(g, Vector3(3, 0.6, 0.15), Vector3(0, 3.4, 3.05), Color("2a4a8a"))
	LP.cyl(g, 0.06, 7, Vector3(-5.5, 3.5, 4.5), Color("a8a49a"), Vector3.ZERO, 6)   # 旗杆
	LP.box(g, Vector3(1.4, 0.9, 0.04), Vector3(-4.8, 6.4, 4.5), Color("a8432e"))
	for x in range(-4, 5, 1):
		LP.box(g, Vector3(0.9, 0.4, 0.5), Vector3(x * 0.9 + 0.5, 0.2, 5.6), Color("b8a070"))  # 沙袋
	# 门口报废警车
	var c := Node3D.new()
	c.position = Vector3(5.5, 0, 6.5)
	c.rotation.y = 0.4
	g.add_child(c)
	LP.box(c, Vector3(4.2, 0.8, 1.8), Vector3(0, 0.7, 0), Color("e6e2d6"))
	LP.box(c, Vector3(2.2, 0.7, 1.7), Vector3(-0.2, 1.4, 0), Color("2a2a2a"))
	LP.box(c, Vector3(0.3, 0.18, 1.0), Vector3(-0.2, 1.85, 0), Color("e04a3a"), Vector3.ZERO, 2.0)
	for x in [-1.4, 1.4]:
		for z in [-0.9, 0.9]:
			LP.cyl(c, 0.38, 0.3, Vector3(x, 0.35, z), Color("221e1a"), Vector3(PI / 2, 0, 0), 8)

func _market(g: Node3D) -> void:
	LP.box(g, Vector3(14, 4.2, 8), Vector3(0, 2.1, 0), Color("c8b48e"))
	LP.box(g, Vector3(14.4, 0.4, 8.4), Vector3(0, 4.3, 0), Color("6a8a5a"))
	LP.box(g, Vector3(9, 2.4, 0.1), Vector3(-1.5, 1.4, 4.02), Color("4a6a7a"))     # 玻璃橱窗
	for x in [-5.0, -3.0, -1.0, 1.0]:
		LP.box(g, Vector3(0.12, 2.4, 0.14), Vector3(x + 0.5, 1.4, 4.05), Color("8a8070"))
	LP.box(g, Vector3(1.8, 2.6, 0.12), Vector3(4.5, 1.3, 4.04), Color("2a2622"))   # 自动门坏了
	LP.box(g, Vector3(6, 1.0, 0.2), Vector3(0, 5.0, 4.0), Color("e6d6a6"))
	LP.box(g, Vector3(5.6, 0.6, 0.22), Vector3(0, 5.0, 4.02), Color("a8432e"))
	LP.box(g, Vector3(1.6, 0.8, 1.2), Vector3(-4, 4.9, -1), Color("8a8a82"))        # 屋顶空调
	for k in 3:
		var cart := Node3D.new()
		cart.position = Vector3(2 + k * 1.1, 0, 6 + k * 0.3)
		cart.rotation.y = k * 0.7
		g.add_child(cart)
		LP.box(cart, Vector3(0.9, 0.5, 0.55), Vector3(0, 0.7, 0), Color("a8a49a"))
		LP.box(cart, Vector3(0.05, 0.45, 0.05), Vector3(-0.45, 0.25, 0), Color("6a625a"))

func _gas_station(n: Node3D, p: Vector3) -> void:
	# 便利店
	LP.box(n, Vector3(10, 3.6, 6), p + Vector3(4, 1.8, 3), Color("c8b48e"))
	LP.box(n, Vector3(10.4, 0.4, 6.4), p + Vector3(4, 3.7, 3), Color("8a3a2a"))
	LP.box(n, Vector3(3.5, 1.6, 0.05), p + Vector3(2, 1.6, -0.03), Color("3a4a52"))
	LP.box(n, Vector3(1.2, 2.2, 0.06), p + Vector3(6, 1.1, -0.03), Color("4a3428"))
	LP.box(n, Vector3(4, 0.7, 0.1), p + Vector3(4, 4.3, 0.2), Color("d8a23c"))
	# 雨棚和油泵
	LP.box(n, Vector3(9, 0.35, 5), p + Vector3(4, 4.6, -5), Color("e6d6a6"))
	LP.box(n, Vector3(9.1, 0.3, 5.1), p + Vector3(4, 4.35, -5), Color("a8432e"))
	for x in [0.5, 7.5]:
		LP.box(n, Vector3(0.3, 4.4, 0.3), p + Vector3(x, 2.2, -5), Color("a8a49a"))
	for x in [2.5, 5.5]:
		LP.box(n, Vector3(0.6, 1.5, 0.9), p + Vector3(x, 0.75, -5), Color("a8432e"))
		LP.box(n, Vector3(0.45, 0.4, 0.05), p + Vector3(x, 1.2, -5.47), Color("e6d6a6"))
		LP.box(n, Vector3(1.4, 0.15, 1.4), p + Vector3(x, 0.07, -5), Color("6a625a"))
	# 高杆价格牌
	LP.box(n, Vector3(0.3, 8, 0.3), p + Vector3(10, 4, -8), Color("6a625a"))
	LP.box(n, Vector3(2.4, 1.8, 0.2), p + Vector3(10, 8.4, -8), Color("e6d6a6"))
	LP.box(n, Vector3(2.0, 0.5, 0.22), p + Vector3(10, 8.7, -8), Color("a8432e"))

func _shack(n: Node3D, rng: RandomNumberGenerator, p: Vector3) -> void:
	var wall := Color("b89a72") if rng.randf() < 0.5 else Color("9aa08a")
	LP.box(n, Vector3(7, 3, 5), p + Vector3(0, 1.5, 0), wall)
	for s in [-1, 1]:
		LP.box(n, Vector3(7.6, 0.2, 3.3), p + Vector3(0, 3.58, s * 1.28), Color("6e4a36"), Vector3(s * 0.45, 0, 0))
		for k in 4:   # 一排排瓦
			LP.box(n, Vector3(7.64, 0.06, 0.12), p + Vector3(0, 4.12 - k * 0.33, s * (0.36 + k * 0.7)), Color("5a3a2a"), Vector3(s * 0.45, 0, 0))
	var gb := MeshInstance3D.new()   # 三角形山墙
	var pm := PrismMesh.new()
	pm.size = Vector3(5.0, 1.15, 6.9)
	gb.mesh = pm
	gb.material_override = LP.mat(wall)
	gb.position = p + Vector3(0, 3.55, 0)
	gb.rotation.y = PI / 2
	n.add_child(gb)
	LP.box(n, Vector3(0.6, 1.3, 0.6), p + Vector3(2.2, 4.3, -0.9), Color("9a5a40"))   # 烟囱
	LP.box(n, Vector3(0.72, 0.14, 0.72), p + Vector3(2.2, 4.95, -0.9), Color("7a4632"))
	LP.box(n, Vector3(1.1, 2.0, 0.06), p + Vector3(-1, 1.0, 2.52), Color("4a3428"))
	LP.box(n, Vector3(1.4, 1.0, 0.06), p + Vector3(1.8, 1.7, 2.52), Color("2a3238"))
	# 塌了一角
	LP.box(n, Vector3(1.8, 1.2, 1.4), p + Vector3(3.3, 0.4, 2.4), wall.darkened(0.2), Vector3(0.3, 0.4, 0.2))
	# 门口白栅栏和信箱
	for k in 5:
		LP.box(n, Vector3(0.1, 0.9, 0.1), p + Vector3(-3 + k * 0.8, 0.45, 4.5), Color("e6dcc6"))
	LP.box(n, Vector3(3.4, 0.08, 0.06), p + Vector3(-1.4, 0.7, 4.5), Color("e6dcc6"))
	LP.box(n, Vector3(0.1, 1.1, 0.1), p + Vector3(2.5, 0.55, 5.2), WOOD)
	LP.box(n, Vector3(0.5, 0.3, 0.3), p + Vector3(2.5, 1.2, 5.2), Color("5a7a8a"))
