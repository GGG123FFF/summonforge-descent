extends Node
# Save system: three save files (slot 1 keeps the old name user://save.json, so existing saves carry over).
# Writes are crash-safe: the new data goes to a .tmp file first, the previous good file is kept as a .bak,
# and only then does the .tmp replace the real file. If a save ever fails to read (power cut, full disk),
# load_game() quietly falls back to the .bak and sets `recovered` so the game can tell the player.
const SLOTS := 3
const SETTINGS := "user://settings.cfg"
var slot := 1
var recovered := false
var data: Dictionary = {"gold": 0, "chapter": 0, "flags": {}}

func path(n: int = -1) -> String:
	var k := slot if n < 0 else n
	return "user://save.json" if k == 1 else "user://save_%d.json" % k

func _ready() -> void:
	slot = clampi(int(setting("save", "slot", 1)), 1, SLOTS)
	load_game()
	# An exported build (the Steam Deck binary) starts fullscreen until the player says otherwise;
	# running from the project folder keeps the old windowed default.
	if bool(setting("video", "fullscreen", default_fullscreen())) and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	apply_fps()

func default_fullscreen() -> bool:
	return OS.has_feature("template") or OS.get_environment("SteamDeck") == "1"

# options that belong to the player, not to a save file (volume, fullscreen, last save slot)
# read once and kept: the Options page asks for every label on every frame, and used to open the file each time
var _cf: ConfigFile = null
func cfg() -> ConfigFile:
	if _cf == null: _cf = ConfigFile.new(); _cf.load(SETTINGS)
	return _cf

func setting(sec: String, key: String, def: Variant) -> Variant:
	return cfg().get_value(sec, key, def)

func set_setting(sec: String, key: String, val: Variant) -> void:
	cfg().set_value(sec, key, val); cfg().save(SETTINGS)

# frame cap: 60 is the screen's own pace (vsync); 40 and 30 save a Steam Deck's battery
const FPS_CAPS := [60, 40, 30]
func fps_cap() -> int:
	var c := int(setting("video", "fps", 60))
	return c if c in FPS_CAPS else 60

func apply_fps() -> void:
	if DisplayServer.get_name() == "headless": return    # tests and soaks run flat out
	Engine.max_fps = fps_cap()

func cycle_fps() -> void:
	set_setting("video", "fps", FPS_CAPS[(FPS_CAPS.find(fps_cap()) + 1) % FPS_CAPS.size()])
	apply_fps()

# v0.59: once a Descent floor is clear, go on down by yourself (off unless asked for)
func auto_descend() -> bool:
	return bool(setting("play", "auto_descend", false))

func toggle_auto_descend() -> void:
	set_setting("play", "auto_descend", not auto_descend())

func descend_label() -> String:
	return "Auto-descend: %s" % ("on" if auto_descend() else "off")

# v1.8: easier to read, easier on the eyes. All three belong to the player, not the save
var force_big := "--big" in OS.get_cmdline_user_args()      # dev: screenshots with large text
func big_text() -> bool: return force_big or bool(setting("comfort", "big_text", false))
func shake_on() -> bool: return bool(setting("comfort", "shake", true))
func calm() -> bool: return bool(setting("comfort", "calm", false))
func comfort_rows() -> Array: return [["Text size: %s" % ("large" if big_text() else "normal"), "big_text"], ["Screen shake: %s" % ("on" if shake_on() else "off"), "shake"], ["Flashes: %s" % ("soft" if calm() else "full"), "calm"]]
func comfort_flip(k: String) -> void: set_setting("comfort", k, not {"big_text": big_text(), "shake": shake_on(), "calm": calm()}[k])

func fps_label() -> String:
	return "Frame rate: %d%s" % [fps_cap(), "  (battery saver)" if fps_cap() < 60 else ""]

func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN

func toggle_fullscreen() -> void:
	var fs := not is_fullscreen()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fs else DisplayServer.WINDOW_MODE_WINDOWED)
	set_setting("video", "fullscreen", fs)

func _read(p: String) -> Variant:
	if not FileAccess.file_exists(p): return null
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null: return null
	var d = JSON.parse_string(f.get_as_text())
	return d if typeof(d) == TYPE_DICTIONARY else null

func load_game() -> void:
	recovered = false
	var p := path()
	if not FileAccess.file_exists(p) and not FileAccess.file_exists(p + ".bak"): return
	var d = _read(p)
	if d == null and FileAccess.file_exists(p + ".bak"):
		d = _read(p + ".bak")
		recovered = d != null
	if d != null: data.merge(d, true)

func save_game() -> void:
	var p := path()
	var f := FileAccess.open(p + ".tmp", FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(data)); f.close()
	if FileAccess.file_exists(p):
		DirAccess.copy_absolute(p, p + ".bak")
	DirAccess.rename_absolute(p + ".tmp", p)

# switch to another save file; the caller reloads G afterwards (G.reload())
func use_slot(n: int) -> void:
	slot = clampi(n, 1, SLOTS)
	data = {"gold": 0, "chapter": 0, "flags": {}}
	set_setting("save", "slot", slot)
	load_game()

# one line for the title screen: "Day 12 · 340g" or "empty"
func summary(n: int) -> String:
	var d = _read(path(n))
	if d == null: d = _read(path(n) + ".bak")
	if d == null or not d.has("g"): return "empty"
	var g: Dictionary = d["g"]
	if not bool(g.get("intro", false)): return "empty"
	return "Day %d · %dg" % [int(g.get("day", 1)), int(g.get("gold", 0))]

func delete_slot(n: int) -> void:
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path(n) + suffix): DirAccess.remove_absolute(path(n) + suffix)

func set_flag(k: String, v: Variant = true) -> void:
	data.flags[k] = v
	save_game()

func flag(k: String) -> Variant:
	return data.flags.get(k, false)
