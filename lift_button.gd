extends StaticBody3D

var lift: Node3D
var floor_index: int
var is_call_button: bool


func prompt(_player: Node3D) -> String:
	if is_call_button:
		return "Вызвать лифт"
	return "Ехать на %d-й этаж" % (floor_index + 1)


func interact(_player: Node3D) -> void:
	lift.request_floor(floor_index)
