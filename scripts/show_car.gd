# 开始界面用的「摆设车」：只用 vehicles.gd 搭出车身外观，不跑任何游戏逻辑
extends Node3D

var low: Node3D
var body: Node3D
var cargo: Node3D
var wheels: Array = []
var deco: Array = []
var veh_id := "courier"

# vehicles.gd 会调用它来登记能变透明的车厢墙；摆设车不需要，什么也不做
func _fade_part(_nodes: Array, _normal: Vector3, _roof := false, _is_trl := false) -> void:
	pass
