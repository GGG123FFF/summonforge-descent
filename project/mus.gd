extends Node
# Soundtrack autoload ("Mus"): the supplied MIDI tracks rendered to OGG (res://art/mus/tNN.ogg), crossfaded by area.
# set_zone(list) picks the first track of the list on change and rotates through the list when a track ends.
var cur: AudioStreamPlayer
var old: AudioStreamPlayer
var zone := ""
var list: Array = []
var idx := 0
var on := true
var vol_db := -9.0
# 0 = off, 1 = quiet, 2 = full. Kept in its own settings file (not the save) so it survives New Game and restarts.
const SETTINGS := "user://settings.cfg"
const LEVEL_NAME := ["off", "quiet", "full"]
const LEVEL_DB := [-9.0, -22.0, -9.0]
var level := 2
var cache := {}
var fade_t := 0.0
var cur_id := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cf := ConfigFile.new()
	if cf.load(SETTINGS) == OK: level = clampi(int(cf.get_value("audio", "music_level", 2)), 0, 2)
	on = level > 0; vol_db = LEVEL_DB[level]

# off -> quiet -> full -> off; applies at once and is remembered for next launch
func cycle() -> String:
	set_level((level + 1) % 3)
	return LEVEL_NAME[level]

func set_level(l: int) -> void:
	level = clampi(l, 0, 2)
	vol_db = LEVEL_DB[level]
	var want := level > 0
	if want != on: toggle()
	var cf := ConfigFile.new(); cf.load(SETTINGS)
	cf.set_value("audio", "music_level", level); cf.save(SETTINGS)

func label() -> String:
	return "Music: %s" % LEVEL_NAME[level]

func _stream(id: String) -> AudioStream:
	if not cache.has(id):
		cache[id] = AudioStreamOggVorbis.load_from_file(("res://art/mus/%s.ogg" % id) if id.begins_with("n_") else ("res://art/mus/t%s.ogg" % id))
	return cache[id]

func set_zone(z: String, tracks: Array) -> void:
	if z == zone: return
	zone = z; list = tracks; idx = 0
	_play(tracks[0] if tracks.size() > 0 else "")

func _play(id: String) -> void:
	if old != null: old.queue_free(); old = null
	if cur != null:
		old = cur; fade_t = 0.0
	cur = null; cur_id = id
	if id == "" or not on: return
	var st := _stream(id)
	if st == null: return
	cur = AudioStreamPlayer.new(); add_child(cur)
	cur.stream = st; cur.volume_db = -60.0
	cur.finished.connect(_next.bind(cur))
	cur.play()

func _next(p: AudioStreamPlayer) -> void:
	if p != cur or list.is_empty(): return
	idx = (idx + 1) % list.size()
	_play(list[idx])

func toggle() -> bool:
	on = not on
	if not on:
		if cur != null: cur.queue_free(); cur = null
		if old != null: old.queue_free(); old = null
	else:
		var z := zone; zone = ""; set_zone(z, list)
	return on

func _process(dt: float) -> void:
	if cur != null: cur.volume_db = move_toward(cur.volume_db, vol_db, dt * 30.0)
	if old != null:
		old.volume_db = move_toward(old.volume_db, -60.0, dt * 40.0)
		if old.volume_db <= -59.0: old.queue_free(); old = null
