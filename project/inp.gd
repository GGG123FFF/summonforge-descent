extends CanvasLayer
# Input for the whole game. Works with a real gamepad, keyboard, and the Steam Deck Desktop-mode layout
# (which turns the pad into keyboard/mouse): hold LEFT CLICK (RT in Desktop mode) or touch the screen to walk toward the pointer.
# First launch asks you to set your buttons; F2 or Back/View redoes it. F10 skips and keeps the defaults.

const BN := ["A", "B", "X", "Y", "Back/View", "Guide", "Start/Menu", "L3", "R3", "LB", "RB", "D-up", "D-down", "D-left", "D-right"]
const AN := ["LeftX", "LeftY", "RightX", "RightY", "LT", "RT"]
# v0.54: one map everywhere. The shoulders pick hotbar slots, the triggers swap the hotbar row, X attacks,
# Y blocks, and the bow is a weapon in a slot (the old bow button is gone).
const ACTIONS := ["attack", "block", "lock", "roll", "interact", "elem", "slot_prev", "slot_next", "row_prev", "row_next", "inventory", "up", "down", "left", "right"]
const NAMES := {"attack": "ATTACK", "block": "BLOCK / PARRY", "lock": "LOCK-ON", "roll": "DODGE ROLL", "interact": "INTERACT / TALK / CONFIRM", "elem": "NEXT ELEMENT",
	"slot_prev": "PREVIOUS HOTBAR SLOT", "slot_next": "NEXT HOTBAR SLOT", "row_prev": "PREVIOUS HOTBAR ROW", "row_next": "NEXT HOTBAR ROW", "inventory": "INVENTORY",
	"up": "MOVE UP (push stick up)", "down": "MOVE DOWN (push stick down)", "left": "MOVE LEFT (push stick left)", "right": "MOVE RIGHT (push stick right)"}
const BIND_FILE := "user://binds_v4.json"
const CARD := 100   # rb value while the layout card is up (>= 0 so the game ignores input behind it)

# Pads are matched whatever number the system gives them. A fresh binding event is for pad 0 only, and a
# Deck can hand the game its controls as pad 1 or later, which used to leave every button dead (v0.58.2)
const ANY_PAD := -1

var last_input := "(press any button)"
var pad_last := false   # true when the most recent input came from a gamepad, so prompts show pad glyphs
var rb := -1
var rb_ms := 0
var ov: Control

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_defaults()
	if FileAccess.file_exists(BIND_FILE):
		_load()
	else:
		rb = CARD; rb_ms = Time.get_ticks_msec() + 800   # first launch: show the recommended layout first
	ov = Control.new(); ov.set_anchors_preset(Control.PRESET_FULL_RECT); ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ov); ov.draw.connect(_draw_ov)

func _k(a: String, k: Key) -> void:
	if not InputMap.has_action(a): InputMap.add_action(a)
	var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
func _jb(a: String, b: JoyButton) -> void:
	if not InputMap.has_action(a): InputMap.add_action(a)
	var e := InputEventJoypadButton.new(); e.device = ANY_PAD; e.button_index = b; InputMap.action_add_event(a, e)
func _ja(a: String, ax: JoyAxis, v: float) -> void:
	if not InputMap.has_action(a): InputMap.add_action(a)
	var e := InputEventJoypadMotion.new(); e.device = ANY_PAD; e.axis = ax; e.axis_value = v; InputMap.action_add_event(a, e); InputMap.action_set_deadzone(a, 0.3)
func _mb(a: String, b: MouseButton) -> void:
	if not InputMap.has_action(a): InputMap.add_action(a)
	var e := InputEventMouseButton.new(); e.button_index = b; InputMap.action_add_event(a, e)

func _defaults() -> void:
	_k("left", KEY_A); _k("left", KEY_LEFT); _ja("left", JOY_AXIS_LEFT_X, -1.0); _jb("left", JOY_BUTTON_DPAD_LEFT)
	_k("right", KEY_D); _k("right", KEY_RIGHT); _ja("right", JOY_AXIS_LEFT_X, 1.0); _jb("right", JOY_BUTTON_DPAD_RIGHT)
	_k("up", KEY_W); _k("up", KEY_UP); _ja("up", JOY_AXIS_LEFT_Y, -1.0); _jb("up", JOY_BUTTON_DPAD_UP)
	_k("down", KEY_S); _k("down", KEY_DOWN); _ja("down", JOY_AXIS_LEFT_Y, 1.0); _jb("down", JOY_BUTTON_DPAD_DOWN)
	# Steam Deck / Xbox layout: A interact, X attack, B dodge (and back in menus), Y block / parry,
	# LB / RB previous / next hotbar slot, LT / RT previous / next hotbar row, View the inventory
	_k("attack", KEY_J); _jb("attack", JOY_BUTTON_X)
	_k("roll", KEY_SPACE); _jb("roll", JOY_BUTTON_B)
	_k("block", KEY_V); _jb("block", JOY_BUTTON_Y)
	_k("lock", KEY_T); _jb("lock", JOY_BUTTON_LEFT_STICK)
	_k("elem", KEY_Q); _jb("elem", JOY_BUTTON_RIGHT_STICK)
	_k("restart", KEY_R); _jb("restart", JOY_BUTTON_START)
	_jb("slot_prev", JOY_BUTTON_LEFT_SHOULDER); _jb("slot_next", JOY_BUTTON_RIGHT_SHOULDER)
	_ja("row_prev", JOY_AXIS_TRIGGER_LEFT, 1.0); _ja("row_next", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_k("inventory", KEY_I); _jb("inventory", JOY_BUTTON_BACK)
	_k("interact", KEY_F); _k("interact", KEY_E); _jb("interact", JOY_BUTTON_A)
	# the old bow button, kept as an empty action so nothing that asks about it errors
	if not InputMap.has_action("bow"): InputMap.add_action("bow")
	# page turning in the menus (the bag's pages, the Journal's sections): the triggers, or [ ] / PgUp PgDn.
	# Not remappable: they share the triggers with the hotbar-row actions, which only act in play, while
	# these only act inside the tabbed screens, so the two never fire in the same place.
	_ja("pg_prev", JOY_AXIS_TRIGGER_LEFT, 1.0); _k("pg_prev", KEY_BRACKETLEFT); _k("pg_prev", KEY_PAGEUP)
	_ja("pg_next", JOY_AXIS_TRIGGER_RIGHT, 1.0); _k("pg_next", KEY_BRACKETRIGHT); _k("pg_next", KEY_PAGEDOWN)
	# "advance": moves dialogue and cutscenes on, so Enter, Space and a mouse click all work there too
	_k("advance", KEY_ENTER); _k("advance", KEY_KP_ENTER); _k("advance", KEY_SPACE); _mb("advance", MOUSE_BUTTON_LEFT)

func move_vec(from: Vector2 = Vector2.ZERO) -> Vector2:
	var v := Input.get_vector("left", "right", "up", "down")
	if v.length() > 0.2:
		return v
	# pointer fallback (Deck Desktop layout / touchscreen): hold left click or touch to walk toward the pointer
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var d := get_viewport().get_mouse_position() - from
		if d.length() > 24.0:
			return d.normalized()
	return Vector2.ZERO

func describe(ev: InputEvent) -> String:
	if ev is InputEventJoypadButton: return "Pad button %d (%s)" % [ev.button_index, BN[ev.button_index] if ev.button_index < BN.size() else "?"]
	if ev is InputEventJoypadMotion: return "Pad axis %d (%s) %.1f" % [ev.axis, AN[ev.axis] if ev.axis < AN.size() else "?", ev.axis_value]
	if ev is InputEventKey: return "Key " + OS.get_keycode_string(ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode)
	if ev is InputEventMouseButton: return "Mouse button %d" % ev.button_index
	return ""

func _to_d(ev: InputEvent) -> Dictionary:
	if ev is InputEventJoypadButton: return {"t": "jb", "i": ev.button_index}
	if ev is InputEventJoypadMotion: return {"t": "ja", "i": ev.axis, "v": signf(ev.axis_value)}
	if ev is InputEventKey: return {"t": "k", "i": ev.physical_keycode}
	if ev is InputEventMouseButton: return {"t": "mb", "i": ev.button_index}
	return {}

func _from_d(d: Dictionary) -> InputEvent:
	match d.get("t", ""):
		"jb": var e := InputEventJoypadButton.new(); e.device = ANY_PAD; e.button_index = int(d.i); return e
		"ja": var e := InputEventJoypadMotion.new(); e.device = ANY_PAD; e.axis = int(d.i); e.axis_value = float(d.v); return e
		"k": var e := InputEventKey.new(); e.physical_keycode = int(d.i); return e
		"mb": var e := InputEventMouseButton.new(); e.button_index = int(d.i); return e
	return null

func _save() -> void:
	var out := {}
	for a in ACTIONS:
		var arr := []
		for ev in InputMap.action_get_events(a):
			var d := _to_d(ev)
			if not d.is_empty(): arr.append(d)
		out[a] = arr
	var f := FileAccess.open(BIND_FILE, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(out))

func _load() -> void:
	var f := FileAccess.open(BIND_FILE, FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY: return
	for a in data:
		if not InputMap.has_action(a): continue
		InputMap.action_erase_events(a)
		for d in data[a]:
			var ev := _from_d(d)
			if ev: InputMap.action_add_event(a, ev)
			if ev is InputEventJoypadMotion: InputMap.action_set_deadzone(a, 0.3)

func _input(ev: InputEvent) -> void:
	note_input(ev)
	if warn_up and rb < 0 and (ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventMouseButton) and ev.pressed and Time.get_ticks_msec() > warn_ms:
		warn_up = false; get_viewport().set_input_as_handled(); return
	if ev is InputEventJoypadButton or (ev is InputEventJoypadMotion and absf(ev.axis_value) > 0.6): pad_last = true
	elif ev is InputEventKey or ev is InputEventMouseButton: pad_last = false
	if rb == CARD:
		if Time.get_ticks_msec() < rb_ms: return
		if (ev is InputEventJoypadButton or ev is InputEventKey or ev is InputEventMouseButton) and ev.pressed and not (ev is InputEventKey and ev.echo):
			var yes: bool = (ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_A) or (ev is InputEventKey and ev.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_F, KEY_E, KEY_F10, KEY_ESCAPE]) or (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT)
			var cust: bool = (ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_Y) or (ev is InputEventKey and ev.physical_keycode in [KEY_F2, KEY_C])
			var reset: bool = ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_X
			if yes: rb = -1; _save(); get_viewport().set_input_as_handled()
			elif cust: rb = 0; rb_ms = Time.get_ticks_msec() + 500; get_viewport().set_input_as_handled()
			elif reset: _reset_defaults(); rb = -1; _save(); get_viewport().set_input_as_handled()
		return
	var s := describe(ev)
	if s == "": return
	if ev is InputEventJoypadMotion and abs(ev.axis_value) < 0.6: return
	if (ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventMouseButton) and not ev.pressed: return
	if not (ev is InputEventJoypadMotion and rb < 0 and ev.axis <= 1): last_input = s
	if rb < 0:
		if ev is InputEventKey and ev.physical_keycode == KEY_F2:
			rb = CARD; rb_ms = Time.get_ticks_msec() + 400; get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if ev is InputEventKey and ev.physical_keycode == KEY_F10:
		rb = -1; _save(); return
	if Time.get_ticks_msec() < rb_ms: return
	var a: String = ACTIONS[rb]
	var is_move: bool = a in ["up", "down", "left", "right"]
	if ev is InputEventJoypadMotion and not is_move and ev.axis <= 1: return
	if is_move and ev is InputEventJoypadMotion and ev.axis > 1: return
	InputMap.action_erase_events(a)
	if ev is InputEventJoypadMotion:
		var m := InputEventJoypadMotion.new(); m.device = ANY_PAD; m.axis = ev.axis; m.axis_value = signf(ev.axis_value); InputMap.action_add_event(a, m); InputMap.action_set_deadzone(a, 0.3)
	elif ev is InputEventJoypadButton:
		var pb := InputEventJoypadButton.new(); pb.device = ANY_PAD; pb.button_index = ev.button_index; InputMap.action_add_event(a, pb)
	else:
		InputMap.action_add_event(a, ev)
	rb += 1; rb_ms = Time.get_ticks_msec() + 450
	if rb >= ACTIONS.size():
		rb = -1; _save()

func _process(_d: float) -> void:
	ov.queue_redraw()

func _reset_defaults() -> void:
	for a in ACTIONS + ["restart"]:
		if InputMap.has_action(a): InputMap.action_erase_events(a)
	_defaults()

const SHORT_ACT := {"attack": "Attack", "block": "Block / parry", "bow": "Bow", "lock": "Lock-on", "roll": "Dodge roll", "interact": "Interact / use",
	"elem": "Next element", "restart": "Menu", "slot_prev": "Previous slot", "slot_next": "Next slot", "row_prev": "Previous row", "row_next": "Next row",
	"inventory": "Inventory", "up": "Move", "down": "Move", "left": "Move", "right": "Move"}

# what a pad button or trigger currently does, read from the live bindings so a custom layout shows correctly
func act_for_btn(b: int) -> String:
	var out: Array = []
	for a in ACTIONS + ["restart"]:
		if a in ["up", "down", "left", "right"]: continue
		for ev in InputMap.action_get_events(a):
			if ev is InputEventJoypadButton and ev.button_index == b and not (SHORT_ACT[a] in out): out.append(SHORT_ACT[a])
	return " / ".join(PackedStringArray(out)) if out.size() > 0 else "-"

func act_for_axis(ax: int) -> String:
	var out: Array = []
	for a in ACTIONS:
		for ev in InputMap.action_get_events(a):
			if ev is InputEventJoypadMotion and ev.axis == ax and not (SHORT_ACT[a] in out): out.append(SHORT_ACT[a])
	return " / ".join(PackedStringArray(out)) if out.size() > 0 else "-"

# short glyph text for an action's prompt: the pad button name when a pad was used last, else the key
func glyph(a: String) -> String:
	if pad_last:
		for ev in InputMap.action_get_events(a):
			if ev is InputEventJoypadButton:
				return ["A", "B", "X", "Y", "BK", "G", "ST", "L3", "R3", "LB", "RB", "^", "v", "<", ">"][ev.button_index] if ev.button_index < 15 else "?"
		for ev in InputMap.action_get_events(a):
			if ev is InputEventJoypadMotion and ev.axis > 3: return "LT" if ev.axis == 4 else "RT"
	for ev in InputMap.action_get_events(a):
		if ev is InputEventKey:
			var k: String = OS.get_keycode_string(ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode)
			return k.substr(0, 3)
	return "A"

func _draw_card() -> void:
	var f := ThemeDB.fallback_font
	ov.draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.72))
	var pr := Rect2(110, 60, 1060, 600)
	Art.panel(ov, pr, 0.98)
	ov.draw_string(f, Vector2(pr.position.x, 108), "CONTROLLER LAYOUT", HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 26, Art.UI_BRASS)
	ov.draw_string(f, Vector2(pr.position.x, 138), "Set up for Steam Deck and Xbox-style pads. Left stick moves.", HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 16, Art.UI_MUTED)
	var bc := Color("1f3438"); var ln := Color("5b8088"); var bt := Color("0e1c1e")
	# the pad body
	ov.draw_rect(Rect2(450, 300, 380, 190), bc); ov.draw_rect(Rect2(450, 300, 380, 190), ln, false, 2.0)
	ov.draw_circle(Vector2(450, 395), 60, bc); ov.draw_circle(Vector2(830, 395), 60, bc)
	# bumpers and triggers
	ov.draw_rect(Rect2(470, 276, 110, 18), Art.UI_BRASS if true else bc); ov.draw_rect(Rect2(700, 276, 110, 18), Art.UI_BRASS)
	ov.draw_rect(Rect2(485, 238, 80, 30), ln); ov.draw_rect(Rect2(715, 238, 80, 30), ln)
	# sticks, d-pad, face buttons
	ov.draw_circle(Vector2(505, 345), 26, bt); ov.draw_circle(Vector2(505, 345), 16, ln)
	ov.draw_circle(Vector2(775, 430), 26, bt); ov.draw_circle(Vector2(775, 430), 16, ln)
	for d in [Vector2(0, -16), Vector2(0, 16), Vector2(-16, 0), Vector2(16, 0)]: ov.draw_rect(Rect2(Vector2(560, 430) + d - Vector2(9, 9), Vector2(18, 18)), bt)
	var fb := {"Y": [Vector2(775, 335), Color("e8c34a")], "X": [Vector2(748, 362), Color("4a8be8")], "B": [Vector2(802, 362), Color("e8574a")], "A": [Vector2(775, 389), Color("5ac85a")]}
	for k in fb:
		ov.draw_circle(fb[k][0], 15, fb[k][1]); ov.draw_string(f, fb[k][0] + Vector2(-8, 7), k, HORIZONTAL_ALIGNMENT_CENTER, 16, 18, Color.BLACK)
	ov.draw_rect(Rect2(618, 332, 18, 10), bt); ov.draw_rect(Rect2(660, 332, 18, 10), bt)
	# labels with leader lines: [text, control point, label anchor, align right?]
	var L := [
		["LT", act_for_axis(JOY_AXIS_TRIGGER_LEFT), Vector2(485, 253), Vector2(420, 190), true],
		["LB", act_for_btn(JOY_BUTTON_LEFT_SHOULDER), Vector2(470, 285), Vector2(420, 238), true],
		["L-Stick", "Move   (click: " + act_for_btn(JOY_BUTTON_LEFT_STICK) + " / Cloudwing)", Vector2(480, 345), Vector2(420, 300), true],
		["D-pad", "Menus (also moves)", Vector2(545, 430), Vector2(420, 430), true],
		["View", act_for_btn(JOY_BUTTON_BACK), Vector2(618, 337), Vector2(420, 480), true],
		["RT", act_for_axis(JOY_AXIS_TRIGGER_RIGHT), Vector2(795, 253), Vector2(860, 190), false],
		["RB", act_for_btn(JOY_BUTTON_RIGHT_SHOULDER), Vector2(810, 285), Vector2(860, 238), false],
		["Y", act_for_btn(JOY_BUTTON_Y), Vector2(790, 335), Vector2(860, 292), false],
		["X", act_for_btn(JOY_BUTTON_X), Vector2(763, 362), Vector2(860, 336), false],
		["B", act_for_btn(JOY_BUTTON_B), Vector2(817, 362), Vector2(860, 380), false],
		["A", act_for_btn(JOY_BUTTON_A), Vector2(790, 389), Vector2(860, 424), false],
		["R-Stick", "Click: " + act_for_btn(JOY_BUTTON_RIGHT_STICK), Vector2(795, 430), Vector2(860, 468), false],
		["Start", act_for_btn(JOY_BUTTON_START), Vector2(678, 337), Vector2(860, 512), false]]
	for e in L:
		var cp: Vector2 = e[2]; var ap: Vector2 = e[3]; var right_al: bool = e[4]
		var ex: Vector2 = ap + Vector2(8 if right_al else -8, -5)
		ov.draw_line(cp, ex, Color(0.85, 0.7, 0.35, 0.55), 1.5)
		if right_al:
			ov.draw_string(f, ap + Vector2(-300, 0), "%s  %s" % [e[0], e[1]], HORIZONTAL_ALIGNMENT_RIGHT, 300, 16, Art.UI_INK)
		else:
			ov.draw_string(f, ap, "%s  %s" % [e[0], e[1]], HORIZONTAL_ALIGNMENT_LEFT, 300, 16, Art.UI_INK)
	ov.draw_string(f, Vector2(pr.position.x, 560), "Hotbar: LB / RB pick the slot, LT / RT swap the row. The bow and sword are slots too: X uses the one in hand.", HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 15, Art.UI_MUTED)
	ov.draw_string(f, Vector2(pr.position.x, 590), "Cloudwing: L-Stick click (lock-on in fights).   Touchscreen and trackpad: hold to walk toward the pointer, tap a hotbar slot.", HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 15, Art.UI_MUTED)
	ov.draw_string(f, Vector2(pr.position.x, 628), "A / Enter / click  Keep this layout        Y / F2  Set buttons one by one        X  Reset to recommended", HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 18, Art.UI_BRASS)

# ---- controller check (v0.58.2). On the Deck's DESKTOP button layout Steam sends keys instead of a pad, and
# X means "show keyboard": Steam keeps that press, the game never hears it, and the controls stay with the
# keyboard until something closes it. The game can't stop that, but it can say so.
var warn_up := false       # the "this Deck is on the desktop layout" card is showing (the game waits behind it)
var warned := false        # shown once per launch
var warn_ms := 0
var pad_ever := false      # a real pad event has arrived since launch
var check_on := false      # the live readout, from Options
var in_log: Array = []     # the last few inputs: {s, t}
var focused := true

func on_deck() -> bool:
	return OS.get_environment("SteamDeck") == "1" or OS.get_distribution_name().to_lower().contains("steamos")

func note_input(ev: InputEvent, deck: bool = on_deck()) -> void:
	if ev is InputEventJoypadButton or (ev is InputEventJoypadMotion and absf(ev.axis_value) > 0.6): pad_ever = true
	# keys the desktop layout makes out of the A, B, Y buttons and the d-pad, on a Deck that has sent no pad input at all
	if deck and not pad_ever and not warned and ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode in [KEY_ENTER, KEY_ESCAPE, KEY_SPACE, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
		warned = true; warn_up = true; warn_ms = Time.get_ticks_msec() + 700
	if not check_on or (ev is InputEventKey and ev.echo): return
	var s := describe(ev)
	if s == "": return
	if ev is InputEventJoypadMotion:
		if absf(ev.axis_value) < 0.6: return
		s = s.get_slice(")", 0) + ")"
		if not in_log.is_empty() and String(in_log[0].s).begins_with(s): in_log[0].t = Time.get_ticks_msec(); return
	else: s += "  down" if ev.pressed else "  up"
	if ev is InputEventJoypadButton or ev is InputEventJoypadMotion: s += "  [pad %d]" % ev.device
	in_log.push_front({"s": s, "t": Time.get_ticks_msec()})
	if in_log.size() > 6: in_log.resize(6)

func check_label() -> String:
	return "Controller check: %s" % ("on" if check_on else "off")

func toggle_check() -> void:
	check_on = not check_on; in_log.clear()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT: focused = false
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN: focused = true

func check_lines() -> Array:
	var pads: Array = []
	for d in Input.get_connected_joypads(): pads.append("%d: %s" % [d, Input.get_joy_name(d).left(34)])
	var held: Array = []
	for a in ACTIONS:
		if Input.is_action_pressed(a): held.append(a)
	var v := Input.get_vector("left", "right", "up", "down")
	return ["Pads   " + (", ".join(PackedStringArray(pads)) if not pads.is_empty() else "none (Steam is sending keys or mouse)"),
		"Held   " + (", ".join(PackedStringArray(held)) if not held.is_empty() else "nothing") + "     Stick  %.1f, %.1f" % [v.x, v.y],
		"Game has the controls   " + ("yes" if focused else "NO, another window has them")]

func _draw_check() -> void:
	var f := ThemeDB.fallback_font
	var r := Rect2(14, 392, 440, 226)
	Art.panel(ov, r, 0.94)
	ov.draw_string(f, r.position + Vector2(18, 28), "CONTROLLER CHECK", HORIZONTAL_ALIGNMENT_LEFT, 300, 15, Art.UI_BRASS)
	var y := r.position.y + 52.0
	for l in check_lines():
		ov.draw_string(f, Vector2(r.position.x + 18, y), l, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 34, 14, Art.UI_INK); y += 20.0
	if in_log.is_empty(): ov.draw_string(f, Vector2(r.position.x + 18, y + 4), "Press a button. If nothing shows here, Steam kept it.", HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 34, 14, Art.UI_MUTED)
	for q in in_log.slice(0, 5):
		ov.draw_string(f, Vector2(r.position.x + 18, y + 4), "%5.1fs ago   %s" % [float(Time.get_ticks_msec() - int(q.t)) / 1000.0, q.s], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 34, 14, Art.UI_MUTED); y += 19.0

func _draw_warn() -> void:
	var f := ThemeDB.fallback_font
	ov.draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.72))
	Art.panel(ov, Rect2(190, 170, 900, 380), 0.98)
	ov.draw_string(f, Vector2(190, 222), "THIS DECK IS SENDING KEYS, NOT A GAMEPAD", HORIZONTAL_ALIGNMENT_CENTER, 900, 24, Art.UI_BRASS)
	var ls := ["Steam's desktop button layout is on. In that layout X opens Steam's keyboard,", "so you can't attack, and you stand still until it closes.", "",
		"To fix it, play from Gaming Mode:", "1.  In Desktop Mode, add the game to Steam as a Non-Steam Game.", "2.  Double-click \"Return to Gaming Mode\" and start it from your library.",
		"3.  If this shows again: controller icon on the game's page, then pick a Gamepad layout."]
	for i in ls.size(): ov.draw_string(f, Vector2(250, 268 + i * 32), ls[i], HORIZONTAL_ALIGNMENT_LEFT, 800, 18, Art.UI_INK)
	ov.draw_string(f, Vector2(190, 522), "Using a real keyboard? Ignore this. Press any button to carry on.", HORIZONTAL_ALIGNMENT_CENTER, 900, 16, Art.UI_MUTED)

func _draw_ov() -> void:
	if check_on and rb < 0: _draw_check()
	if rb < 0 and warn_up: _draw_warn(); return
	if rb < 0: return
	if rb == CARD: _draw_card(); return
	var f := ThemeDB.fallback_font
	ov.draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.6))
	Art.panel(ov, Rect2(190, 200, 900, 300), 0.97)
	ov.draw_string(f, Vector2(190, 250), "SET YOUR BUTTONS", HORIZONTAL_ALIGNMENT_CENTER, 900, 18, Art.UI_MUTED)
	ov.draw_string(f, Vector2(190, 296), "Press the button you want for", HORIZONTAL_ALIGNMENT_CENTER, 900, 24, Art.UI_INK)
	ov.draw_string(f, Vector2(190, 360), NAMES[ACTIONS[rb]], HORIZONTAL_ALIGNMENT_CENTER, 900, 40, Art.UI_BRASS)
	for i in ACTIONS.size():
		ov.draw_circle(Vector2(640 - ACTIONS.size() * 11 + i * 22 + 11, 400), 6, Art.UI_BRASS if i <= rb else Art.UI_LINE)
	ov.draw_string(f, Vector2(190, 440), "%d of %d     Last pressed: %s" % [rb + 1, ACTIONS.size(), last_input], HORIZONTAL_ALIGNMENT_CENTER, 900, 16, Art.UI_MUTED)
	ov.draw_string(f, Vector2(190, 470), "F10 keeps the default buttons", HORIZONTAL_ALIGNMENT_CENTER, 900, 15, Art.UI_MUTED)

# ---- controls page (title Options and in-game pause)
const PAGE := [["Move", "up"], ["Interact / use what's in hand", "interact"], ["Attack with your weapon (hold to charge)", "attack"], ["Dodge roll", "roll"], ["Block / parry", "block"],
	["Hotbar slot: previous / next", "slot_prev"], ["Hotbar row: previous / next", "row_prev"], ["Inventory", "inventory"], ["Lock-on", "lock"], ["Next element", "elem"], ["Menu", "restart"]]

func short(ev: InputEvent) -> String:
	if ev is InputEventKey:
		var s := OS.get_keycode_string(ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode)
		return s.replace("Space", "Space")
	if ev is InputEventJoypadButton: return "Pad " + (BN[ev.button_index] if ev.button_index < BN.size() else str(ev.button_index))
	if ev is InputEventJoypadMotion: return "Pad " + (AN[ev.axis] if ev.axis < AN.size() else str(ev.axis))
	if ev is InputEventMouseButton: return "Mouse %d" % ev.button_index
	return ""

func binding_text(a: String) -> String:
	if a == "up": return "WASD / arrows / left stick"
	if a == "slot_prev": return "LB / RB  /  mouse wheel  /  keys 1-0"
	if a == "row_prev": return "LT / RT  /  Tab, Shift+Tab"
	var keys: Array = []
	for ev in InputMap.action_get_events(a):
		var s := short(ev)
		if s != "" and not (s in keys): keys.append(s)
	return "  /  ".join(PackedStringArray(keys.slice(0, 3)))

func draw_controls(ci: CanvasItem, r: Rect2) -> void:
	var f := ThemeDB.fallback_font
	Art.panel(ci, r, 0.97)
	ci.draw_string(f, r.position + Vector2(0, 40), "CONTROLS", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, Art.UI_BRASS)
	for i in PAGE.size():
		var y := r.position.y + 84.0 + i * 36.0
		ci.draw_string(f, Vector2(r.position.x + 40, y), PAGE[i][0], HORIZONTAL_ALIGNMENT_LEFT, 360, 17, Art.UI_INK)
		ci.draw_string(f, Vector2(r.position.x + 400, y), binding_text(PAGE[i][1]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 440, 17, Art.UI_MUTED)
	ci.draw_string(f, Vector2(r.position.x, r.end.y - 50), "Cloudwing: M / L3     Hold left click or touch to walk toward the pointer", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, Art.UI_MUTED)
	ci.draw_string(f, Vector2(r.position.x, r.end.y - 22), "F2 opens the controller layout page.   Press any button to close.", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, Art.UI_BRASS)
