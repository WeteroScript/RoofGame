extends StaticBody3D

var caption := ""
var tool := ""
var destination := Vector3.ZERO

func prompt(player: Node3D) -> String:
	if tool.is_empty():
		return caption
	return caption if player.get("selected_item") != tool else caption + " · выбран"

func interact(player: Node3D) -> void:
	if not tool.is_empty():
		player.acquire_item(tool)
	else:
		player.global_position = destination
		player.velocity = Vector3.ZERO
