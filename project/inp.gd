extends CanvasLayer
# Input for the whole game. Works with a real gamepad, keyboard, and the Steam Deck Desktop-mode layout
# (which turns the pad into keyboard/mouse): hold LEFT CLICK (RT in Desktop mode) or touch the screen to walk toward the pointer.
# First launch shows the layout; F2 or Options > Change buttons opens the list (v1.9, "change buttons" below).

const BN := ["A", "B", "X", "Y", "Back/View", "Guide", "Start/Menu", "L3", "R3", "LB", "RB", "D-up", "D-down", "D-left", "D-right"]
const AN := ["LeftX", "LeftY", "RightX", "RightY", "LT", "RT"]
# v0.54: one map everywhere. The shoulders pick hotbar slots, the triggers swap the hotbar row, X attacks,
# Y blocks, and the bow is a weapon in a slot (the old bow button is gone).
const ACTIONS := ["attack", "block", "lock", "roll", "interact", "elem", "slot_prev", "slot_next", "row_prev", "row_next", "inventory", "up", "down", "left", "right"]
const BIND_FILE := "user://binds_v4.json"
const CARD := 100   # rb value while the layout card is up (>= 0 so the game ignores input behind it)
const LIST := 101   # rb value while the change-buttons list is up

# Pads are matched whatever number the system gives them. A fresh binding event is for pad 0 only, and a
# Deck can hand the game its controls as pad 1 or later, which used to leave every button dead (v0.58.2)
const ANY_PAD := -1

var last_input := "(press any button)"
var pad_last := false   # true when the most recent input came from a gamepad, so prompts show pad glyphs
var rb := -1
var trig := {}          # triggers held down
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
	_sync()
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
	_k("totem", KEY_G)        # calling the totem: its own key, or hold the element button (totem_tick)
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
	for a in ACTIONS + ["restart"]:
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
	_mend()

func _input(ev: InputEvent) -> void:
	note_input(ev)
	if rb == LIST: bind_input(ev); return
	# a trigger being held sends a stream of events, and each one would count as a new press in the menus
	if ev is InputEventJoypadMotion and ev.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		var was: bool = trig.get(ev.axis, false); trig[ev.axis] = ev.axis_value >= 0.3
		if was and trig[ev.axis]: get_viewport().set_input_as_handled(); return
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
			elif cust: open_binds(); get_viewport().set_input_as_handled()
			elif reset: _reset_defaults(); rb = -1; _save(); get_viewport().set_input_as_handled()
		return
	var s := describe(ev)
	if s == "": return
	if ev is InputEventJoypadMotion and abs(ev.axis_value) < 0.6: return
	if (ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventMouseButton) and not ev.pressed: return
	if not (ev is InputEventJoypadMotion and rb < 0 and ev.axis <= 1): last_input = s
	if ev is InputEventKey and ev.physical_keycode == KEY_F2:
		rb = CARD; rb_ms = Time.get_ticks_msec() + 400; get_viewport().set_input_as_handled()

func _process(_d: float) -> void:
	if rb == LIST: bind_tick()
	ov.queue_redraw()

func _reset_defaults() -> void:
	for a in ACTIONS + ["restart"]:
		if InputMap.has_action(a): InputMap.action_erase_events(a)
	for a in ["pg_prev", "pg_next", "advance", "totem"]: InputMap.action_erase_events(a)
	_defaults(); _sync()

const SHORT_ACT := {"attack": "Attack", "block": "Block / parry", "bow": "Bow", "lock": "Lock-on", "roll": "Dodge roll", "interact": "Interact / use",
	"elem": "Next element, hold: totem", "restart": "Menu", "slot_prev": "Previous slot", "slot_next": "Next slot", "row_prev": "Previous row", "row_next": "Next row",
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
	Art.ds(ov, f, Vector2(pr.position.x, 108), "CONTROLLER LAYOUT", HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 26, Art.UI_BRASS)
	Art.ds(ov, f, Vector2(pr.position.x, 138), "Set up for Steam Deck and Xbox-style pads. Left stick moves.", HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 16, Art.UI_MUTED)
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
		ov.draw_circle(fb[k][0], 15, fb[k][1]); Art.ds(ov, f, fb[k][0] + Vector2(-8, 7), k, HORIZONTAL_ALIGNMENT_CENTER, 16, 18, Color.BLACK)
	ov.draw_rect(Rect2(618, 332, 18, 10), bt); ov.draw_rect(Rect2(660, 332, 18, 10), bt)
	# labels with leader lines: [text, control point, label anchor, align right?]
	var L := [
		["LT", act_for_axis(JOY_AXIS_TRIGGER_LEFT), Vector2(485, 253), Vector2(420, 190), true],
		["LB", act_for_btn(JOY_BUTTON_LEFT_SHOULDER), Vector2(470, 285), Vector2(420, 238), true],
		["L-Stick", "Move   (click: " + act_for_btn(JOY_BUTTON_LEFT_STICK) + ")", Vector2(480, 345), Vector2(420, 300), true],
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
			Art.ds(ov, f, ap + Vector2(-300, 0), "%s  %s" % [e[0], e[1]], HORIZONTAL_ALIGNMENT_RIGHT, 300, 16, Art.UI_INK)
		else:
			Art.ds(ov, f, ap, "%s  %s" % [e[0], e[1]], HORIZONTAL_ALIGNMENT_LEFT, 300, 16, Art.UI_INK)
	Art.ds(ov, f, Vector2(pr.position.x, 560), say("Hotbar: {slot_prev} / {slot_next} pick the slot, {row_prev} / {row_next} swap the row. The bow and sword are slots too: {attack} uses the one in hand."), HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 15, Art.UI_MUTED)
	Art.ds(ov, f, Vector2(pr.position.x, 590), say("Cloudwing: {lock} (lock-on in fights).   Touchscreen and trackpad: hold to walk toward the pointer, tap a hotbar slot."), HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 15, Art.UI_MUTED)
	Art.ds(ov, f, Vector2(pr.position.x, 628), "A / Enter / click  Keep this layout        Y / F2  Change buttons        X  Reset to recommended", HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 18, Art.UI_BRASS)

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
	Art.ds(ov, f, r.position + Vector2(18, 28), "CONTROLLER CHECK", HORIZONTAL_ALIGNMENT_LEFT, 300, 15, Art.UI_BRASS)
	var y := r.position.y + 52.0
	for l in check_lines():
		Art.ds(ov, f, Vector2(r.position.x + 18, y), l, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 34, 14, Art.UI_INK); y += 20.0
	if in_log.is_empty(): Art.ds(ov, f, Vector2(r.position.x + 18, y + 4), "Press a button. If nothing shows here, Steam kept it.", HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 34, 14, Art.UI_MUTED)
	for q in in_log.slice(0, 5):
		Art.ds(ov, f, Vector2(r.position.x + 18, y + 4), "%5.1fs ago   %s" % [float(Time.get_ticks_msec() - int(q.t)) / 1000.0, q.s], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 34, 14, Art.UI_MUTED); y += 19.0

func _draw_warn() -> void:
	var f := ThemeDB.fallback_font
	ov.draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.72))
	Art.panel(ov, Rect2(190, 170, 900, 380), 0.98)
	Art.ds(ov, f, Vector2(190, 222), "THIS DECK IS SENDING KEYS, NOT A GAMEPAD", HORIZONTAL_ALIGNMENT_CENTER, 900, 24, Art.UI_BRASS)
	var ls := ["Steam's desktop button layout is on. In that layout X opens Steam's keyboard,", "so you can't attack, and you stand still until it closes.", "",
		"To fix it, play from Gaming Mode:", "1.  In Desktop Mode, add the game to Steam as a Non-Steam Game.", "2.  Double-click \"Return to Gaming Mode\" and start it from your library.",
		"3.  If this shows again: controller icon on the game's page, then pick a Gamepad layout."]
	for i in ls.size(): Art.ds(ov, f, Vector2(250, 268 + i * 32), ls[i], HORIZONTAL_ALIGNMENT_LEFT, 800, 18, Art.UI_INK)
	Art.ds(ov, f, Vector2(190, 522), "Using a real keyboard? Ignore this. Press any button to carry on.", HORIZONTAL_ALIGNMENT_CENTER, 900, 16, Art.UI_MUTED)

func _draw_ov() -> void:
	if check_on and rb < 0: _draw_check()
	if rb < 0 and warn_up: _draw_warn(); return
	if rb < 0: return
	if rb == CARD: _draw_card(); return
	if rb == LIST: _draw_binds()

# ---- controls page (title Options and in-game pause)
const PAGE := [["Move", "up"], ["Interact / use what's in hand", "interact"], ["Attack with your weapon (hold to charge)", "attack"], ["Dodge roll", "roll"], ["Block / parry", "block"],
	["Hotbar slot: previous / next", "slot_prev"], ["Hotbar row: previous / next", "row_prev"], ["Inventory", "inventory"], ["Lock-on", "lock"], ["Next element.  Hold: call your totem", "elem"], ["Menu", "restart"]]

# The element button does two jobs: a tap picks the next element, holding it calls your totem. Call this once a frame.
# "" nothing, "tap", or "call"
const TOT_HOLD := 0.35
var tot_t := 0.0
var tot_done := true
func totem_tick(dt: float) -> String:
	if Input.is_action_just_pressed("totem"): return "call"
	return totem_step(dt, Input.is_action_just_pressed("elem"), Input.is_action_pressed("elem"))
func totem_step(dt: float, just: bool, down: bool) -> String:
	if just: tot_t = 0.0; tot_done = false
	if tot_done: return ""
	if not down: tot_done = true; return "tap"
	tot_t += dt
	if tot_t < TOT_HOLD: return ""
	tot_done = true; return "call"
func totem_held() -> float: return 0.0 if tot_done else clampf(tot_t / TOT_HOLD, 0.0, 1.0)
func totem_how() -> String: return "Hold " + pname("elem") if pad_last else "G"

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
	if a == "slot_prev": return "%s, %s  /  mouse wheel  /  keys 1-0" % [pname("slot_prev"), pname("slot_next")]
	if a == "row_prev": return "%s, %s  /  Tab, Shift+Tab" % [pname("row_prev"), pname("row_next")]
	var keys: Array = []
	for ev in InputMap.action_get_events(a):
		var s := short(ev)
		if s != "" and not (s in keys): keys.append(s)
	return "  /  ".join(PackedStringArray(keys.slice(0, 3)))

func draw_controls(ci: CanvasItem, r: Rect2) -> void:
	var f := ThemeDB.fallback_font
	Art.panel(ci, r, 0.97)
	Art.ds(ci, f, r.position + Vector2(0, 40), "CONTROLS", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, Art.UI_BRASS)
	for i in PAGE.size():
		var y := r.position.y + 84.0 + i * 36.0
		Art.ds(ci, f, Vector2(r.position.x + 40, y), PAGE[i][0], HORIZONTAL_ALIGNMENT_LEFT, 360, 17, Art.UI_INK)
		Art.ds(ci, f, Vector2(r.position.x + 400, y), binding_text(PAGE[i][1]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 440, 17, Art.UI_MUTED)
	Art.ds(ci, f, Vector2(r.position.x, r.end.y - 50), "Cloudwing: M / %s     Hold left click or touch to walk toward the pointer" % pname("lock"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, Art.UI_MUTED)
	Art.ds(ci, f, Vector2(r.position.x, r.end.y - 22), "To change these: Options > Change buttons.   Press any button to close.", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, Art.UI_BRASS)


# ---- change buttons (v1.9): one list, a pad column and a keyboard column. Each is changed on its own.
# Every action always has a pad button, and no two share one: taking a button hands yours to whoever had it.
const PLAY := ["attack", "roll", "block", "interact", "inventory", "restart", "lock", "elem", "slot_prev", "slot_next", "row_prev", "row_next"]
const MOVES := ["up", "down", "left", "right"]
const ROWN := {"attack": "Attack", "roll": "Dodge roll, and back in menus", "block": "Block and parry", "interact": "Interact, and OK in menus", "inventory": "Inventory", "restart": "Menu",
	"lock": "Lock on, and ride the Cloudwing", "elem": "Next element, and hold to call your totem", "slot_prev": "Hotbar slot: previous", "slot_next": "Hotbar slot: next", "row_prev": "Hotbar row: previous", "row_next": "Hotbar row: next",
	"up": "Walk up", "down": "Walk down", "left": "Walk left", "right": "Walk right"}
const PADN := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "View", 6: "Menu", 7: "L3", 8: "R3", 9: "LB", 10: "RB", 15: "Extra", 16: "Paddle 1", 17: "Paddle 2", 18: "Paddle 3", 19: "Paddle 4"}
# keys that always do one thing: changing them would leave two jobs on one key
const FIXED := {KEY_TAB: "the hotbar row", KEY_K: "skipping the tutorial", KEY_C: "the mine cart", KEY_M: "the Cloudwing", KEY_B: "the farm editor", KEY_G: "calling your totem", KEY_ENTER: "OK", KEY_KP_ENTER: "OK", KEY_ESCAPE: "going back",
	KEY_UP: "walking", KEY_DOWN: "walking", KEY_LEFT: "walking", KEY_RIGHT: "walking", KEY_F2: "the button layout", KEY_F3: "the game itself", KEY_F10: "the button layout"}
const SPARE := [KEY_H, KEY_N, KEY_O, KEY_P, KEY_L, KEY_U, KEY_Y, KEY_X]
const WAIT_MS := 6000
const BL := Rect2(150, 16, 980, 688)

var b_row := 0
var b_col := 0              # 0 the pad, 1 the keyboard
var b_wait := false         # waiting for the new button
var b_t := 0                # when that started, or when the list may close
var b_msg := ""
var b_sure := false         # "recommended" has been pressed once
var b_shut := false
var b_ax := {}              # axes past the halfway mark, so a held trigger counts once

func is_pad(ev: InputEvent) -> bool: return ev is InputEventJoypadButton or ev is InputEventJoypadMotion
func evs(a: String, pad: bool) -> Array: return InputMap.action_get_events(a).filter(func(e): return is_pad(e) == pad)
func sid(ev: InputEvent) -> String: var d := _to_d(ev); return "%s%d" % [d.get("t", ""), int(d.get("i", 0))]

func put(a: String, pad: bool, list: Array) -> void:
	for e in evs(a, pad): InputMap.action_erase_event(a, e)
	for e in list:
		InputMap.action_add_event(a, e)
		if e is InputEventJoypadMotion: InputMap.action_set_deadzone(a, 0.3)

# the recommended buttons for one action, read from _defaults so there's only one list of them
var _def := {}
func def_evs(a: String, pad: bool) -> Array:
	if _def.is_empty():
		var keep := {}
		for q in PLAY + MOVES: keep[q] = InputMap.action_get_events(q); InputMap.action_erase_events(q)
		for q in ["pg_prev", "pg_next", "advance", "totem"]: InputMap.action_erase_events(q)
		_defaults()
		for q in PLAY + MOVES:
			_def[q] = InputMap.action_get_events(q); InputMap.action_erase_events(q)
			for e in keep[q]: InputMap.action_add_event(q, e)
	return _def[a].filter(func(e): return is_pad(e) == pad)

# Puts a saved layout right. Before v1.9 setting a pad button wiped that action's key, and two actions could share
# a button. Whoever comes first in PLAY keeps it; anything left with nothing gets its usual button, or a free one.
func _mend() -> void:
	for a in MOVES:
		put(a, true, def_evs(a, true))
		var own: Array = evs(a, false).filter(func(e): return not (e is InputEventKey and FIXED.has(e.physical_keycode)))
		put(a, false, own.slice(0, 1) + def_evs(a, false).slice(0 if own.is_empty() else 1))
	for pad in [true, false]:
		var used := {}
		if not pad: for a in MOVES: for e in evs(a, false): used[sid(e)] = a
		for a in PLAY:
			var ok: Array = []
			for e in evs(a, pad):
				if used.has(sid(e)) or not may(e, pad): continue
				used[sid(e)] = a; ok.append(e)
			put(a, pad, ok)
		for a in PLAY:
			if not evs(a, pad).is_empty(): continue
			var want: Array = def_evs(a, pad)
			if want.is_empty(): continue                  # the hotbar has no letter keys of its own
			var give: Array = want.filter(func(e): return not used.has(sid(e)))
			if give.is_empty():
				if pad: for q in PLAY: give += def_evs(q, true).filter(func(e): return not used.has(sid(e)))
				else:
					for k in SPARE:
						var ke := InputEventKey.new(); ke.physical_keycode = k
						if not used.has(sid(ke)): give.append(ke)
				give = give.slice(0, 1)
			for e in give: used[sid(e)] = a
			put(a, pad, give)
	_sync()

# "Back" and page turning follow the layout: B and the triggers used to do those jobs whatever you'd chosen
func _sync() -> void:
	put("ui_cancel", true, evs("roll", true)); put("ui_accept", true, evs("interact", true))
	put("pg_prev", true, evs("row_prev", true)); put("pg_next", true, evs("row_next", true))

# can this be given to a play action at all?
func may(ev: InputEvent, pad: bool) -> bool:
	if ev is InputEventJoypadButton: return pad and PADN.has(ev.button_index)
	if ev is InputEventJoypadMotion: return pad and ev.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]
	if ev is InputEventKey: return not pad and ev.physical_keycode != 0 and not FIXED.has(ev.physical_keycode) and not (ev.physical_keycode >= KEY_0 and ev.physical_keycode <= KEY_9)
	if ev is InputEventMouseButton: return not pad and ev.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]
	return false

# give `a` this button. Returns the action it was taken from ("" if nobody had it)
func bind(a: String, ev: InputEvent) -> String:
	var pad := is_pad(ev); var id := sid(ev); var had: Array = evs(a, pad); var from := ""
	for e in had: if sid(e) == id: return ""
	for q in PLAY + ([] if pad else MOVES): if q != a and evs(q, pad).any(func(e): return sid(e) == id): from = q
	# nothing to hand over in return, and it's their only one: leave it be
	if from != "" and had.is_empty() and (from in MOVES or evs(from, pad).size() == 1) and not def_evs(from, pad).is_empty(): return "!" + from
	var left: Array = [] if from == "" else evs(from, pad).filter(func(e): return sid(e) != id)
	var clean: InputEvent = _from_d(_to_d(ev))
	put(a, pad, [clean] + (def_evs(a, false).slice(1) if a in MOVES else []))
	if from in MOVES: put(from, false, had.slice(0, 1) + left)
	elif from != "": put(from, pad, left if not left.is_empty() else (had.slice(0, 1) if a in MOVES else had))
	_sync()
	return from

# the name of a pad button in words, whatever was used last
func pname(a: String) -> String:
	for e in evs(a, true): return ev_name(e)
	return "-"

func ev_name(e: InputEvent) -> String:
	if e is InputEventJoypadButton: return PADN.get(e.button_index, "Button %d" % e.button_index)
	if e is InputEventJoypadMotion: return "LT" if e.axis == JOY_AXIS_TRIGGER_LEFT else "RT"
	if e is InputEventMouseButton: return {2: "Right click", 3: "Middle click", 8: "Side button 1", 9: "Side button 2"}.get(e.button_index, "Mouse %d" % e.button_index)
	if e is InputEventKey: return OS.get_keycode_string(e.physical_keycode)
	return "?"

# "{attack}" in a line becomes the pad button that does it
func say(t: String) -> String:
	if not t.contains("{"): return t
	for a in PLAY: t = t.replace("{" + a + "}", pname(a))
	return t

func open_binds() -> void:
	rb = LIST; b_row = 0; b_col = 0 if pad_last or not Input.get_connected_joypads().is_empty() else 1
	b_wait = false; b_msg = ""; b_sure = false; b_shut = false; b_ax = {}; rb_ms = Time.get_ticks_msec() + 350

func rows() -> Array: return PLAY + MOVES + ["reset", "done"]
func row_rect(i: int) -> Rect2:
	var n := PLAY.size() + MOVES.size()
	if i >= n: return Rect2(BL.position.x + (24.0 if i == n else 502.0), 634, 454, 32)
	return Rect2(BL.position.x + 24, 104.0 + 31.0 * float(i), BL.size.x - 48, 29)
func cell_rect(i: int, c: int) -> Rect2: return Rect2(BL.position.x + (400.0 if c == 0 else 676.0), row_rect(i).position.y, 260 if c == 0 else 276, 29)

func bind_close() -> void: _save(); b_wait = false; b_shut = true; b_t = Time.get_ticks_msec() + 120       # not at once: the same press would reach the game

func bind_tick() -> void:
	if b_shut and Time.get_ticks_msec() >= b_t: b_shut = false; rb = -1
	elif b_wait and Time.get_ticks_msec() - b_t > WAIT_MS: b_wait = false; b_msg = "Nothing pressed, so nothing changed."

func bind_start() -> void:
	var a: String = rows()[b_row]
	if a == "done": bind_close(); return
	if a == "reset":
		if not b_sure: b_sure = true; b_msg = "This clears all your changes. Press it again to go ahead."; return
		b_sure = false; _reset_defaults(); _save(); b_msg = "Back to the recommended buttons."; return
	if a in MOVES and b_col == 0: b_msg = "The left stick and the d-pad always walk. The keys can be changed."; return
	b_wait = true; b_t = Time.get_ticks_msec(); rb_ms = b_t + 200; b_msg = ""

func bind_move(dx: int, dy: int) -> void:
	b_sure = false; b_msg = ""; var n: int = PLAY.size() + MOVES.size()
	if b_row >= n:
		if dx != 0: b_row = n + 1 if b_row == n else n
		elif dy < 0: b_row = n - 1
		elif dy > 0: b_row = 0
		return
	if dx != 0: b_col = 1 - b_col
	if dy != 0: b_row = posmod(b_row + dy, n + 1)

# every event while the list is up comes here, and none of them go further
func bind_input(ev: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if b_shut: return
	var down := false
	if ev is InputEventJoypadMotion:
		var k: String = "%d%s" % [ev.axis, "+" if ev.axis_value >= 0.0 else "-"]
		if absf(ev.axis_value) < 0.4: b_ax.erase("%d+" % ev.axis); b_ax.erase("%d-" % ev.axis)
		elif absf(ev.axis_value) > 0.6 and not b_ax.has(k): b_ax[k] = true; down = true
	elif ev is InputEventMouseMotion:
		if not b_wait:
			for i in rows().size(): if row_rect(i).has_point(ev.position):
				if i != b_row: b_row = i; b_sure = false
				if i < PLAY.size() + MOVES.size(): b_col = 1 if ev.position.x >= cell_rect(i, 1).position.x else 0
		return
	elif ev is InputEventJoypadButton or ev is InputEventMouseButton: down = ev.pressed
	elif ev is InputEventKey: down = ev.pressed and not ev.echo
	if ev is InputEventKey and ev.echo and ev.pressed and not b_wait: down = ev.physical_keycode in [KEY_UP, KEY_DOWN]
	if not down: return
	pad_last = is_pad(ev)
	if Time.get_ticks_msec() < rb_ms: return
	if b_wait: bind_take(ev); return
	if ev is InputEventMouseButton:
		if ev.button_index != MOUSE_BUTTON_LEFT: return
		for i in rows().size(): if row_rect(i).has_point(ev.position):
			b_row = i; b_col = 1 if ev.position.x >= cell_rect(i, 1).position.x else 0; bind_start(); return
		return
	for m in [["up", 0, -1], ["down", 0, 1], ["left", -1, 0], ["right", 1, 0]]:
		if ev.is_action(m[0]): bind_move(m[1], m[2]); return
	if ev.is_action("interact") or (ev is InputEventKey and ev.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]): bind_start()
	elif ev.is_action("ui_cancel") or ev.is_action("restart"): bind_close()

func bind_take(ev: InputEvent) -> void:
	var a: String = rows()[b_row]; var pad: bool = b_col == 0
	if (ev is InputEventKey and ev.physical_keycode == KEY_ESCAPE) or (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT): b_wait = false; b_msg = "Nothing changed."; return
	if is_pad(ev) != pad: b_msg = "That's a key. Press a button on the pad, or Esc to stop." if pad else "That's the pad. Press a key, or click to stop."; return
	if not may(ev, pad):
		if ev is InputEventJoypadMotion or ev is InputEventMouseButton: return
		var why: String = "the hotbar" if ev is InputEventKey and ev.physical_keycode >= KEY_0 and ev.physical_keycode <= KEY_9 else (String(FIXED.get(ev.physical_keycode, "something else")) if ev is InputEventKey else "walking and menus")
		b_msg = "That one's always for %s. Try another." % why; return
	b_wait = false; rb_ms = Time.get_ticks_msec() + 250
	var from: String = bind(a, ev); var nm: String = ev_name(ev)
	if from.begins_with("!"): b_msg = "%s is the only one for \"%s\". Change that first." % [nm, ROWN[from.substr(1)]]
	elif from == "": b_msg = "%s: %s." % [ROWN[a], nm]
	else: var now: String = names(from, pad); b_msg = "%s: %s. \"%s\" is now %s." % [ROWN[a].get_slice(",", 0), nm, ROWN[from].get_slice(",", 0), now if now != "" else "not set"]
	_save()

func names(a: String, pad: bool) -> String:
	return " or ".join(PackedStringArray(evs(a, pad).map(func(e): return ev_name(e))))

func _draw_binds() -> void:
	var f := ThemeDB.fallback_font
	ov.draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.72)); Art.panel(ov, BL, 0.98)
	Art.ds(ov, f, Vector2(BL.position.x, 52), "CHANGE BUTTONS", HORIZONTAL_ALIGNMENT_CENTER, BL.size.x, 24, Art.UI_BRASS)
	for c in 2: Art.ds(ov, f, Vector2(cell_rect(0, c).position.x + 12, 92), ["Controller", "Keyboard and mouse"][c], HORIZONTAL_ALIGNMENT_LEFT, 250, 16, Art.UI_BRASS if b_col == c else Art.UI_MUTED)
	var rs := rows()
	for i in rs.size():
		var r := row_rect(i); var on: bool = i == b_row; var a: String = rs[i]
		if a in ["reset", "done"]:
			ov.draw_rect(r, Color(Art.UI_BRASS, 0.32 if on else 0.08)); ov.draw_rect(r, Color(Art.UI_BRASS, 1.0 if on else 0.4), false, 2.0 if on else 1.0)
			Art.ds(ov, f, Vector2(r.position.x, r.position.y + 22), "Done" if a == "done" else ("Sure? Press again" if b_sure else "Recommended buttons"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 17, Art.UI_INK); continue
		if i % 2 == 0: ov.draw_rect(r, Color(1, 1, 1, 0.035))
		if on: ov.draw_rect(r, Color(Art.UI_BRASS, 0.12))
		Art.ds(ov, f, Vector2(r.position.x + 12, r.position.y + 21), ROWN[a], HORIZONTAL_ALIGNMENT_LEFT, 360, 17, Art.UI_INK)
		for c in 2:
			var q := cell_rect(i, c); var fixed: bool = c == 0 and a in MOVES; var t: String = names(a, c == 0)
			if fixed: t = "Left stick, d-pad"
			elif t == "": t = "Mouse wheel, 1 to 0" if a.begins_with("slot") else ("Tab" if a == "row_next" else "Shift and Tab")
			if on and b_col == c:
				ov.draw_rect(q, Color(Art.UI_BRASS, 0.32)); ov.draw_rect(q, Art.UI_BRASS, false, 2.0)
				if b_wait: t = "Press a %s   %d" % ["button" if c == 0 else "key", ceili(float(WAIT_MS - (Time.get_ticks_msec() - b_t)) / 1000.0)]
			Art.ds(ov, f, Vector2(q.position.x + 12, q.position.y + 21), t, HORIZONTAL_ALIGNMENT_LEFT, q.size.x - 20, 17, Art.UI_MUTED if fixed or evs(a, c == 0).is_empty() else Art.UI_INK)
	Art.ds(ov, f, Vector2(BL.position.x, 621), b_msg, HORIZONTAL_ALIGNMENT_CENTER, BL.size.x, 16, Art.UI_BRASS)
	var ok: String = pname("interact") if pad_last else "Enter or click"; var bk: String = pname("roll") if pad_last else "Esc"
	Art.ds(ov, f, Vector2(BL.position.x, 690), ("Press the new one now.   Esc or click to stop, or just wait." if b_wait else "%s change     %s done     Changes save as you go" % [ok, bk]), HORIZONTAL_ALIGNMENT_CENTER, BL.size.x, 15, Art.UI_MUTED)
