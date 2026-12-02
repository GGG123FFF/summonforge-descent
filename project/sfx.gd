extends Node
# Sound effects autoload ("Sfx"): CC0 clips from the Ninja Adventure pack, converted to OGG (res://art/sfx/<name>.ogg).
# play(name) fires a one-shot with a little pitch jitter; ambience(name) loops a bed (rain, waves) and fades between them.
var on := true
var vol_db := -6.0
var cache := {}
var pool: Array = []
var amb: AudioStreamPlayer
var amb_id := ""
var played := {}   # name -> count (read by the tests)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 8:
		var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)

func _stream(id: String) -> AudioStream:
	if not cache.has(id):
		var path := "res://art/sfx/%s.ogg" % id
		cache[id] = AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else null
	return cache[id]

func play(id: String, db: float = 0.0, jitter: float = 0.06) -> void:
	played[id] = int(played.get(id, 0)) + 1
	if not on or DisplayServer.get_name() == "headless": return
	var st := _stream(id)
	if st == null: return
	for p in pool:
		if not p.playing:
			p.stream = st; p.volume_db = vol_db + db
			p.pitch_scale = 1.0 + randf_range(-jitter, jitter)
			p.play(); return

func ambience(id: String) -> void:
	if id == amb_id: return
	amb_id = id
	if amb != null: amb.queue_free(); amb = null
	if id == "" or not on or DisplayServer.get_name() == "headless": return
	var st := _stream(id)
	if st == null: return
	var oggs := st as AudioStreamOggVorbis
	if oggs != null: oggs.loop = true
	amb = AudioStreamPlayer.new(); add_child(amb)
	amb.stream = st; amb.volume_db = vol_db - 8.0; amb.play()
