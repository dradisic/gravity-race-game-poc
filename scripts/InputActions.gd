extends Node

# Ensures expected input actions exist even before configuring via the editor.
func _enter_tree() -> void:
	_ensure_actions()

func _ensure_actions() -> void:
	var bindings := [
		{"action": &"ui_left", "keys": [Key.KEY_A, Key.KEY_LEFT]},
		{"action": &"ui_right", "keys": [Key.KEY_D, Key.KEY_RIGHT]},
		{"action": &"ui_up", "keys": [Key.KEY_W, Key.KEY_UP]},
		{"action": &"ui_down", "keys": [Key.KEY_S, Key.KEY_DOWN]},
		{"action": &"g_dash", "keys": [Key.KEY_SHIFT, Key.KEY_X]},
		{"action": &"g_pull", "keys": [Key.KEY_SPACE, Key.KEY_C]},
		{"action": &"g_grip", "keys": [Key.KEY_CTRL, Key.KEY_Z]},
		{"action": &"reset", "keys": [Key.KEY_R, Key.KEY_BACKSPACE]},
		{"action": &"handbrake_toggle", "keys": [Key.KEY_B]},
	]

	for entry in bindings:
		var action: StringName = entry["action"]
		var keys: Array = entry["keys"]
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		for key_code in keys:
			var event := InputEventKey.new()
			@warning_ignore("int_as_enum_without_cast")
			event.physical_keycode = key_code
			InputMap.action_add_event(action, event)
