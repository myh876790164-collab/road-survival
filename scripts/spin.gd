# 一直转的小东西（农场风车、雷达、废车场吊车的磁盘……）
extends Node3D

var axis := Vector3(1, 0, 0)
var speed := 1.5
var swing := false   # true = 来回摆，不转整圈
var t := 0.0

func _process(dt: float) -> void:
	t += dt
	if swing:
		rotation = axis * sin(t * speed) * 0.5
	else:
		rotate_object_local(axis, speed * dt)
