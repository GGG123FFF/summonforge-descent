extends Node
# Sound effects autoload ("Sfx"). The clips are made by tools/bake_sfx.py (Ninja Adventure's CC0 recordings, cut and layered).
#   play("chop")        a one-shot. If there are takes of it (chop_1, chop_2 ...) one's picked, never the same one twice running
#   beds({"amb_day": 0.0, "amb_river": -9.0})   the loops that should be going, and how loud. Each fades to where it should be
var on := true
var vol_db := -6.0
const LEVEL_NAME := ["off", "quiet", "full"]
const LEVEL_DB := [-6.0, -16.0, -6.0]
const POOL := 16
const FADE := 26.0        # decibels a second
const HUSH := -50.0
var level := 2
var cache := {}
var pool: Array = []
var bed := {}             # loop -> its player
var want := {}            # loop -> decibels it's heading for
var played := {}          # name -> count (read by the tests)
var last_take := {}
var last_ms := {}
var n_takes := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_level(int(Save.setting("audio", "sfx_level", 2)), false)
	for i in POOL:
		var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)

func _file(id: String) -> String: return "res://art/sfx/%s.ogg" % id

func has(id: String) -> bool: return FileAccess.file_exists(_file(id)) or takes(id) > 0

func takes(id: String) -> int:
	if not n_takes.has(id):
		var n := 0
		while FileAccess.file_exists(_file("%s_%d" % [id, n + 1])): n += 1
		n_takes[id] = n
	return n_takes[id]

func _stream(id: String) -> AudioStream:
	if not cache.has(id):
		cache[id] = AudioStreamOggVorbis.load_from_file(_file(id)) if FileAccess.file_exists(_file(id)) else null
	return cache[id]

func pick(id: String) -> String:
	var n: int = takes(id)
	if n == 0: return id
	var k: int = randi() % n
	if n > 1 and k == int(last_take.get(id, -1)): k = (k + 1 + randi() % (n - 1)) % n
	last_take[id] = k
	return "%s_%d" % [id, k + 1]

func play(id: String, db: float = 0.0, jitter: float = 0.05) -> void:
	played[id] = int(played.get(id, 0)) + 1
	if not on or DisplayServer.get_name() == "headless": return
	var now: int = Time.get_ticks_msec()
	if now - int(last_ms.get(id, -100)) < 28: return      # three foes hit by one swing is one sound, not three on top of each other
	last_ms[id] = now
	var st := _stream(pick(id))
	if st == null: return
	for p in pool:
		if not p.playing:
			p.stream = st; p.volume_db = vol_db + db
			p.pitch_scale = 1.0 + randf_range(-jitter, jitter)
			p.play(); return

# played a moment later: the second half of something
func soon(id: String, wait: float, db: float = 0.0) -> void:
	if not on or DisplayServer.get_name() == "headless": played[id] = int(played.get(id, 0)) + 1; return
	get_tree().create_timer(wait).timeout.connect(play.bind(id, db))

func beds(d: Dictionary) -> void:
	want = d if on else {}

func ambience(id: String) -> void: beds({} if id == "" else {id: 0.0})

func _process(dt: float) -> void:
	if DisplayServer.get_name() == "headless": return
	for id in want:
		if bed.has(id) and is_instance_valid(bed[id]): continue
		var st := _stream(id) as AudioStreamOggVorbis
		if st == null: continue
		st.loop = true
		var p := AudioStreamPlayer.new(); add_child(p)
		p.stream = st; p.volume_db = HUSH; p.play(randf() * st.get_length()); bed[id] = p
	for id in bed.keys():
		var p: AudioStreamPlayer = bed[id]
		var to: float = vol_db + float(want[id]) if want.has(id) else HUSH
		p.volume_db = move_toward(p.volume_db, to, FADE * minf(dt, 0.1))
		if not want.has(id) and p.volume_db <= HUSH + 0.5: p.queue_free(); bed.erase(id)

# off -> quiet -> full -> off, like the music setting; remembered between launches
func cycle() -> String:
	set_level((level + 1) % 3)
	return LEVEL_NAME[level]

func set_level(l: int, remember: bool = true) -> void:
	level = clampi(l, 0, 2)
	on = level > 0; vol_db = LEVEL_DB[level]
	if not on: beds({})
	if remember: Save.set_setting("audio", "sfx_level", level)

func label() -> String:
	return "Sound effects: %s" % LEVEL_NAME[level]
