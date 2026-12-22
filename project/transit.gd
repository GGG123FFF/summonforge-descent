extends CanvasLayer
# Tr: every move between places (v0.60). The screen closes, the swap happens while it is fully covered, and it
# opens again on the far side. An autoload, so one transition carries across a change of scene.
#
#   Tr.go(swap, kind, at)    kind: "fade", "iris" (closes on `at`, a screen point), or a wipe the way you are
#                            walking: "left" "right" "up" "down"
#   Tr.scene(path, kind)     the same, for a new scene
#   Tr.busy()                true while the player must not act: games skip their tick on it
#   Tr.finish()              lands at once: the swap happens now if it hasn't, and nothing is left half done.
#                            Called when the window loses focus (the Steam menu, its keyboard, alt-tab)
# Tests, soaks and screenshots run with `instant` on: the swap is immediate, so a door is still one call.

const T_OUT := 0.24
const T_IN := 0.30
const INK := Color("07090c")

var phase := ""          # "", "out", "hold", "in"
var t := 0.0
var kind := "fade"
var at := Vector2(640, 360)
var cb := Callable()
var hold_n := 0
var instant := false
var count := 0           # swaps made since launch (tests)
var ov: Control

func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		for k in ["--selftest", "--soak", "--shot", "--perf", "--measure", "--deepshot", "--mineshot", "--doors", "--updtest"]:
			if a.begins_with(k): instant = true
	ov = Control.new(); ov.set_anchors_preset(Control.PRESET_FULL_RECT); ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ov); ov.draw.connect(_draw_ov)

func active() -> bool: return phase != ""

func busy() -> bool:
	return phase == "out" or phase == "hold" or (phase == "in" and t < T_IN * 0.5)

# false if one is already closing: a second press on a door does nothing
func go(swap: Callable, k: String = "fade", where: Vector2 = Vector2(640, 360)) -> bool:
	if phase == "out" or phase == "hold": return false
	if instant:
		count += 1; swap.call(); return true
	t = T_OUT * (1.0 - clampf(t / T_IN, 0.0, 1.0)) if phase == "in" else 0.0   # caught mid-opening: close from where it is
	cb = swap; kind = k; at = where; phase = "out"
	return true

func scene(path: String, k: String = "fade", where: Vector2 = Vector2(640, 360)) -> bool:
	return go(func(): get_tree().change_scene_to_file(path), k, where)

func _swap() -> void:
	var c := cb
	cb = Callable(); count += 1
	phase = "hold"; hold_n = 4; t = 0.0      # a few covered frames, for the new place's ground to be drawn
	if c.is_valid(): c.call()

func finish() -> void:
	if phase == "out": _swap()
	phase = ""; t = 0.0; hold_n = 0
	ov.queue_redraw()

func _process(d: float) -> void:
	if phase == "": return
	# a long frame (a scene loading) must not eat the opening
	var dt: float = minf(d, 0.05)
	match phase:
		"out":
			t += dt
			if t >= T_OUT: _swap()
		"hold":
			hold_n -= 1
			if hold_n <= 0: phase = "in"; t = 0.0
		"in":
			t += dt
			if t >= T_IN: phase = ""; t = 0.0
	ov.queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and phase != "": finish()

# 0 open, 1 fully covered
func cover() -> float:
	match phase:
		"out": return smoothstep(0.0, 1.0, t / T_OUT)
		"hold": return 1.0
		"in": return 1.0 - smoothstep(0.0, 1.0, t / T_IN)
	return 0.0

func _draw_ov() -> void:
	var c: float = cover()
	if c <= 0.0: return
	var full := Rect2(-4, -4, 1288, 728)
	if c >= 0.999: ov.draw_rect(full, INK); return
	var clear := Color(INK, 0.0)
	match kind:
		"iris":
			var r: float = (1.0 - c) * 860.0
			ov.draw_arc(at, r + 800.0, 0.0, TAU, 72, INK, 1600.0)
		"left", "right", "up", "down":
			# the dark comes in from the side you are walking to and carries on past you, as if the camera panned
			var horiz: bool = kind == "left" or kind == "right"
			var span: float = 1280.0 if horiz else 720.0
			var soft: float = 180.0
			var e: float = c * (span + soft)
			var from_far: bool = (kind == "right" or kind == "down") == (phase == "out")
			var solid: float = e - soft
			var a0: float; var a1: float; var s0: float; var s1: float
			if from_far: s0 = span - solid; s1 = span + 4.0; a0 = span - e; a1 = s0
			else: s0 = -4.0; s1 = solid; a0 = e; a1 = solid
			if solid > 0.0: ov.draw_rect(Rect2(s0, -4, s1 - s0, 728) if horiz else Rect2(-4, s0, 1288, s1 - s0), INK)
			var q := PackedVector2Array([Vector2(a0, -4), Vector2(a1, -4), Vector2(a1, 724), Vector2(a0, 724)]) if horiz else PackedVector2Array([Vector2(-4, a0), Vector2(-4, a1), Vector2(1284, a1), Vector2(1284, a0)])
			ov.draw_polygon(q, PackedColorArray([clear, INK, INK, clear]))
		_:
			ov.draw_rect(full, Color(INK, c))
