extends Node
# Save system: one JSON file (user://save.json). Saves don't need to survive big changes, so it is just a dictionary.
const FILE := "user://save.json"
var data: Dictionary = {"gold": 0, "chapter": 0, "flags": {}}

func _ready() -> void:
	load_game()

func load_game() -> void:
	if not FileAccess.file_exists(FILE):
		return
	var f := FileAccess.open(FILE, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) == TYPE_DICTIONARY:
		data.merge(d, true)

func save_game() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func set_flag(k: String, v: Variant = true) -> void:
	data.flags[k] = v
	save_game()

func flag(k: String) -> Variant:
	return data.flags.get(k, false)
