extends Node

func _ready() -> void:
	_ensure_action("move_left", [KEY_A, KEY_LEFT])
	_ensure_action("move_right", [KEY_D, KEY_RIGHT])
	_ensure_action("jump", [KEY_W, KEY_UP])
	_ensure_action("attack", [KEY_J, KEY_SPACE, KEY_ENTER])
	_ensure_action("dodge", [KEY_K, KEY_SHIFT])
	_ensure_action("pause", [KEY_ESCAPE])

func _ensure_action(action_name: String, keys: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for k in keys:
		var ev := InputEventKey.new()
		ev.keycode = k
		InputMap.action_add_event(action_name, ev)
