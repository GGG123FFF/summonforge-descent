extends Node2D
# Summonforge combat test (Godot 4.3). Zelda-style: few foes, no stat grind, read the tells.
# Move: WASD / left stick   Attack: J / B (tap = 3-hit combo, hold ~0.9s = spin)   Roll: Space / A or RT
# Block+parry: V / LB   Bow: G / Y (hold to draw)   Lock-on: T / L3   Restart: R / Start

const ARENA := Rect2(60, 60, 1160, 600)
const TYPES := {
	"grunt": {"hp": 3.0, "spd": 95.0, "r": 16.0, "wind": 0.65, "dmg": 1, "reach": 44.0, "col": Color("e8803a"), "lunge": 70.0, "el": 0},
	"archer": {"hp": 2.0, "spd": 75.0, "r": 14.0, "wind": 0.55, "dmg": 1, "reach": 0.0, "col": Color("7ec850"), "lunge": 0.0, "el": 2},
	"brute": {"hp": 9.0, "spd": 58.0, "r": 26.0, "wind": 0.95, "dmg": 2, "reach": 62.0, "col": Color("9a5cd0"), "lunge": 30.0, "el": 3},
}

var P := {}
var enemies: Array = []
var projs: Array = []
var fx: Array = []
var wave := 0
var kills := 0
var hitstop := 0.0
var slow_t := 0.0
var msg := ""
var msg_t := 0.0
var lock = null
var state := "play" # play / dead / won
var test_mode := false
var rng := RandomNumberGenerator.new()
var held_atk := 0.0
var held_bow := 0.0
var shake := 0.0
var log_lines: Array = []
var shot_mode := false
var elem := 0
const EL_NAME := ["Ember", "Tide", "Gale", "Stone"]
const EL_COL := [Color("ff7a3a"), Color("4aa8ff"), Color("b8f0c8"), Color("c8a878")]
const EL_FX := ["burns foes", "slows foes", "blasts foes back", "can stun foes"]
const STRONG := [1, 0, 3, 2]  # element that is strong against an enemy of this element
var frames := 0

func _ready() -> void:
	rng.seed = 7
	_reset()
	test_mode = "--selftest" in OS.get_cmdline_user_args()
	if test_mode:
		run_tests()
		get_tree().quit(0)
	if "--shot" in OS.get_cmdline_user_args():
		shot_mode = true
		enemies[0].st = "wind"; enemies[0].t = 0.3; enemies[0].pos = P.pos + Vector2(70, 10)
		lock = enemies[0]; P.block = true; P.parry_t = 0.1; held_atk = 0.5

func _reset() -> void:
	P = {"pos": ARENA.get_center(), "face": Vector2.RIGHT, "hp": 12, "maxhp": 12, "cd": 0.0, "combo": 0, "combo_t": 0.0,
		"roll_t": 0.0, "roll_cd": 0.0, "roll_dir": Vector2.RIGHT, "invul": 0.0, "block": false, "parry_t": 0.0,
		"flurry": 0.0, "swing_t": 0.0, "swing_step": 1, "swing_a": 0.0, "bow_cd": 0.0, "spin_cd": 0.0, "vel": Vector2.ZERO}
	enemies.clear(); projs.clear(); fx.clear(); wave = 0; kills = 0; lock = null; state = "play"
	say("Wave 1 incoming. Read the red tells.", 3.0)
	next_wave()

func say(t: String, d: float = 1.2) -> void:
	msg = t; msg_t = d
	log_lines.append(t)

# ---------------------------------------------------------------- waves
func next_wave() -> void:
	wave += 1
	var plan := {
		1: ["grunt", "grunt", "grunt"],
		2: ["grunt", "grunt", "archer"],
		3: ["grunt", "archer", "archer", "grunt"],
		4: ["brute", "grunt", "grunt"],
		5: ["brute", "archer", "archer", "grunt"],
	}
	if wave > 5:
		state = "won"; say("All foes cleared. A/R = again, B = menu.", 99.0); return
	say("Wave %d" % wave, 2.0)
	for t in plan[wave]:
		spawn(t)

func spawn(t: String, at: Variant = null) -> Dictionary:
	var d: Dictionary = TYPES[t]
	var pos: Vector2
	if at != null:
		pos = at
	else:
		var side := rng.randi() % 4
		match side:
			0: pos = Vector2(ARENA.position.x + 30, rng.randf_range(ARENA.position.y, ARENA.end.y))
			1: pos = Vector2(ARENA.end.x - 30, rng.randf_range(ARENA.position.y, ARENA.end.y))
			2: pos = Vector2(rng.randf_range(ARENA.position.x, ARENA.end.x), ARENA.position.y + 30)
			_: pos = Vector2(rng.randf_range(ARENA.position.x, ARENA.end.x), ARENA.end.y - 30)
	var e := {"type": t, "pos": pos, "hp": d.hp, "maxhp": d.hp, "r": d.r, "st": "chase", "t": 0.0, "cd": rng.randf_range(0.6, 1.6),
		"kb": Vector2.ZERO, "face": Vector2.LEFT, "hurt": 0.0, "dodged": false, "el": d.el, "burn": 0.0, "slow": 0.0, "strafe": 1.0 if rng.randf() < 0.5 else -1.0}
	enemies.append(e)
	return e

# ---------------------------------------------------------------- helpers
func aim_dir() -> Vector2:
	if lock != null and not lock.is_empty() and lock.hp > 0.0:
		return (lock.pos - P.pos).normalized()
	return P.face

func hit_stop(t: float) -> void:
	hitstop = max(hitstop, t)

func burst(pos: Vector2, col: Color, n: int = 8) -> void:
	for i in n:
		var a := rng.randf() * TAU
		fx.append({"k": "spark", "pos": pos, "v": Vector2(cos(a), sin(a)) * rng.randf_range(60, 200), "t": 0.0, "max": 0.35, "col": col})

func ftext(pos: Vector2, s: String, col: Color) -> void:
	fx.append({"k": "text", "pos": pos, "s": s, "t": 0.0, "max": 0.8, "col": col})

func hurt_enemy(e: Dictionary, dmg: float, kb: float, from: Vector2, dot: bool = false) -> void:
	if e.hp <= 0.0:
		return
	if not dot:
		if STRONG[e.el] == elem:
			dmg *= 1.35; ftext(e.pos + Vector2(0, -56), "Weak!", EL_COL[elem])
		elif e.el == elem:
			dmg *= 0.8
		match elem:
			0: e.burn = 3.0
			1: e.slow = 2.0
			2: kb *= 1.8
			3:
				if rng.randf() < 0.25 and e.st != "stun":
					e.st = "stun"; e.t = 0.5; ftext(e.pos + Vector2(0, -44), "Stunned", EL_COL[3])
	if e.st == "wind":
		# Zelda-style: interrupt the tell and the foe staggers
		e.st = "stun"; e.t = 0.7; dmg *= 1.5
		ftext(e.pos + Vector2(0, -40), "Stagger!", Color("ffe08a")); hit_stop(0.07)
	elif e.st == "stun":
		pass
	e.hp -= dmg
	e.hurt = 0.15
	e.kb = (e.pos - from).normalized() * kb
	burst(e.pos, Color("fff2a8"), 6)
	if e.hp <= 0.0:
		kills += 1
		burst(e.pos, TYPES[e.type].col, 14); hit_stop(0.05)
		if lock == e:
			lock = null

func hurt_player(dmg: int, src: Vector2, e: Variant = null) -> void:
	if state != "play":
		return
	if P.invul > 0.0:
		if P.roll_t > 0.0 and e != null and not e.dodged:
			e.dodged = true
			P.flurry = 2.0; slow_t = 0.7
			ftext(P.pos + Vector2(0, -50), "Perfect dodge!", Color("9fd8ff"))
		return
	var to_src: Vector2 = (src - P.pos).normalized()
	if P.block and to_src.dot(aim_dir()) > 0.1:
		if P.parry_t > 0.0 and e != null:
			e.st = "stun"; e.t = 1.0
			ftext(P.pos + Vector2(0, -50), "Parry!", Color("ffe08a")); hit_stop(0.1); burst(P.pos + to_src * 24, Color("ffffff"), 12)
			return
		if dmg >= 2:
			dmg = 1
			ftext(P.pos + Vector2(0, -50), "Guard broken", Color("ff9a7a"))
		else:
			ftext(P.pos + Vector2(0, -50), "Blocked", Color("9fc4ff")); P.vel = -to_src * 120.0
			return
	P.hp -= dmg
	P.invul = 0.9
	P.vel = -to_src * 260.0
	shake = 0.25
	ftext(P.pos + Vector2(0, -50), "-%d" % dmg, Color("ff5a50"))
	if P.hp <= 0:
		P.hp = 0; state = "dead"; say("Defeated. A/R = retry, B = menu.", 99.0)

# ---------------------------------------------------------------- player actions
func do_swing() -> void:
	if P.cd > 0.0 or P.roll_t > 0.0 or P.block:
		return
	var step: int = (P.swing_step % 3) + 1 if P.combo_t > 0.0 else 1
	P.swing_step = step
	var fin := step == 3
	var reach := 78.0 if fin else 60.0
	var half := 1.7 if fin else 1.0
	var d := aim_dir()
	if lock == null and (Inp.move_vec(P.pos).length() > 0.2):
		d = Inp.move_vec(P.pos).normalized()
	P.face = d
	var dmg := 2.0 if fin else 1.0
	if P.flurry > 0.0:
		dmg *= 2.0
	var ang := d.angle()
	for e in enemies:
		if e.hp <= 0.0:
			continue
		var to: Vector2 = e.pos - P.pos
		if to.length() <= reach + e.r and abs(angle_difference(ang, to.angle())) <= half:
			hurt_enemy(e, dmg, 300.0 if fin else 150.0, P.pos)
	P.cd = (0.5 if fin else 0.24) * (0.6 if P.flurry > 0.0 else 1.0)
	P.combo_t = 0.65
	P.swing_t = 0.2
	P.swing_a = ang
	fx.append({"k": "arc", "pos": P.pos, "a": ang, "half": half, "r": reach, "t": 0.0, "max": 0.2, "col": Color("fff2a8") if fin else Color("ffffff")})
	if fin:
		ftext(P.pos + Vector2(0, -44), "Finisher!", Color("ffe08a")); shake = 0.1

func do_spin() -> void:
	if P.spin_cd > 0.0:
		return
	P.spin_cd = 1.1; P.cd = 0.5; P.swing_t = 0.3
	for e in enemies:
		if e.hp > 0.0 and (e.pos - P.pos).length() <= 96.0 + e.r:
			hurt_enemy(e, 2.0 * (2.0 if P.flurry > 0.0 else 1.0), 340.0, P.pos)
	fx.append({"k": "arc", "pos": P.pos, "a": 0.0, "half": PI, "r": 96.0, "t": 0.0, "max": 0.3, "col": Color("ffe08a")})
	shake = 0.2

func do_roll() -> void:
	if P.roll_cd > 0.0 or P.roll_t > 0.0 or state != "play":
		return
	var v := Inp.move_vec(P.pos)
	P.roll_dir = v.normalized() if v.length() > 0.2 else -aim_dir()
	P.roll_t = 0.28; P.invul = max(P.invul, 0.32); P.roll_cd = 0.7

func do_shoot(full: bool) -> void:
	if P.bow_cd > 0.0:
		return
	P.bow_cd = 0.4
	var d := aim_dir()
	projs.append({"team": "p", "pos": P.pos + d * 16, "v": d * 720.0, "r": 5.0, "dmg": 2.0 if full else 1.0, "pierce": 2 if full else 0, "hit": [], "life": 1.1})
	P.face = d

func do_lock() -> void:
	var best = null
	var bd := 520.0
	for e in enemies:
		if e.hp <= 0.0 or e == lock:
			continue
		var dd: float = (e.pos - P.pos).length()
		if dd < bd:
			bd = dd; best = e
	lock = best

# ---------------------------------------------------------------- update
func _process(delta: float) -> void:
	if shot_mode:
		frames += 1
		if frames == 20:
			get_viewport().get_texture().get_image().save_png("res://shot.png")
			get_tree().quit(0)
	if hitstop > 0.0:
		hitstop -= delta
		queue_redraw()
		return
	if Inp.rb >= 0:
		queue_redraw()
		return
	var dt := delta
	if slow_t > 0.0:
		slow_t -= delta; dt *= 0.35
	tick(dt)
	queue_redraw()

func tick(dt: float) -> void:
	msg_t -= dt
	shake = max(0.0, shake - dt)
	for f in fx:
		f.t += dt
		if f.k == "spark":
			f.pos += f.v * dt
	fx = fx.filter(func(f): return f.t < f.max)
	if state != "play":
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("restart"):
			_reset(); return
		if Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("ui_cancel"):
			get_tree().change_scene_to_file("res://hub.tscn"); return
	elif Input.is_action_just_pressed("ui_cancel"):
		get_tree().change_scene_to_file("res://hub.tscn"); return
	if state == "play":
		player_tick(dt)
	enemy_tick(dt)
	proj_tick(dt)
	if state == "play" and enemies.filter(func(e): return e.hp > 0.0).is_empty():
		next_wave()
	enemies = enemies.filter(func(e): return e.hp > 0.0)

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed:
		var n: int = ev.physical_keycode - KEY_1
		if n >= 0 and n < 4:
			elem = n

func player_tick(dt: float) -> void:
	if Input.is_action_just_pressed("elem"):
		elem = (elem + 1) % 4
	P.cd -= dt; P.combo_t -= dt; P.roll_cd -= dt; P.invul -= dt; P.parry_t -= dt
	P.flurry -= dt; P.swing_t -= dt; P.bow_cd -= dt; P.spin_cd -= dt
	if P.combo_t <= 0.0:
		P.swing_step = 0
	if Input.is_action_just_pressed("lock"):
		if lock != null:
			lock = null
		else:
			do_lock()
	if lock != null and (lock.hp <= 0.0):
		lock = null
	var wants_block := Input.is_action_pressed("block")
	if wants_block and not P.block:
		P.parry_t = 0.22
	P.block = wants_block and P.roll_t <= 0.0
	if Input.is_action_just_pressed("roll"):
		do_roll()
	# attack / spin charge
	if Input.is_action_pressed("attack"):
		held_atk += dt
	else:
		if held_atk >= 0.9:
			do_spin()
		held_atk = 0.0
	if Input.is_action_just_pressed("attack"):
		do_swing()
	# bow
	if Input.is_action_pressed("bow"):
		held_bow += dt
	else:
		if held_bow > 0.12:
			do_shoot(held_bow >= 0.8)
		held_bow = 0.0
	# movement
	var v := Inp.move_vec(P.pos)
	var spd := 230.0
	if P.block:
		spd *= 0.45
	if held_bow > 0.1:
		spd *= 0.5
	if P.roll_t > 0.0:
		P.roll_t -= dt
		P.pos += P.roll_dir * 520.0 * dt
	else:
		P.pos += v * spd * dt
		if v.length() > 0.2 and lock == null:
			P.face = v.normalized()
	if lock != null:
		P.face = (lock.pos - P.pos).normalized()
	P.pos += P.vel * dt
	P.vel = P.vel.move_toward(Vector2.ZERO, 900.0 * dt)
	P.pos = P.pos.clamp(ARENA.position + Vector2(16, 16), ARENA.end - Vector2(16, 16))
	# push out of foes
	for e in enemies:
		var d: Vector2 = P.pos - e.pos
		var m: float = 16.0 + e.r
		if d.length() < m and d.length() > 0.01:
			P.pos = e.pos + d.normalized() * m

func enemy_tick(dt: float) -> void:
	for e in enemies:
		var T: Dictionary = TYPES[e.type]
		e.hurt -= dt
		if e.burn > 0.0:
			e.burn -= dt; e.hp -= 0.5 * dt
			if e.hp <= 0.0:
				kills += 1; burst(e.pos, EL_COL[0], 12)
				if lock == e: lock = null
				continue
		e.slow -= dt
		e.cd -= dt
		e.pos += e.kb * dt
		e.kb = e.kb.move_toward(Vector2.ZERO, 700.0 * dt)
		e.pos = e.pos.clamp(ARENA.position + Vector2(e.r, e.r), ARENA.end - Vector2(e.r, e.r))
		if state != "play":
			continue
		var to: Vector2 = P.pos - e.pos
		var dist := to.length()
		e.face = to.normalized()
		match e.st:
			"stun":
				e.t -= dt
				if e.t <= 0.0:
					e.st = "chase"; e.cd = 0.8
			"wind":
				e.t -= dt
				if e.t <= 0.0:
					fire_attack(e, T)
					e.st = "recover"; e.t = 0.5; e.cd = rng.randf_range(1.0, 1.8)
			"recover":
				e.t -= dt
				if e.t <= 0.0:
					e.st = "chase"
			_:
				if e.type == "archer":
					if dist < 220.0:
						e.pos -= e.face * T.spd * dt
					elif dist > 380.0:
						e.pos += e.face * T.spd * dt
					else:
						e.pos += e.face.orthogonal() * e.strafe * T.spd * 0.6 * dt
					if e.cd <= 0.0 and dist < 460.0:
						e.st = "wind"; e.t = T.wind; e.dodged = false
				else:
					if dist > T.reach + e.r * 0.4:
						e.pos += e.face * T.spd * (0.55 if e.slow > 0.0 else 1.0) * dt
					elif e.cd <= 0.0:
						e.st = "wind"; e.t = T.wind; e.dodged = false
		# keep foes from stacking
		for o in enemies:
			if o != e:
				var d: Vector2 = e.pos - o.pos
				var m: float = e.r + o.r
				if d.length() < m and d.length() > 0.01:
					e.pos += d.normalized() * (m - d.length()) * 0.5

func fire_attack(e: Dictionary, T: Dictionary) -> void:
	if e.type == "archer":
		projs.append({"team": "e", "pos": e.pos, "v": e.face * 340.0, "r": 6.0, "dmg": T.dmg, "pierce": 0, "hit": [], "life": 2.5, "src": e})
		return
	e.pos += e.face * T.lunge * 0.4
	var to: Vector2 = P.pos - e.pos
	if to.length() <= T.reach + e.r + 22.0:
		hurt_player(T.dmg, e.pos, e)
	fx.append({"k": "arc", "pos": e.pos, "a": e.face.angle(), "half": 0.9, "r": T.reach + e.r, "t": 0.0, "max": 0.15, "col": Color("ff8a6a")})

func proj_tick(dt: float) -> void:
	for p in projs:
		p.pos += p.v * dt
		p.life -= dt
		if not ARENA.grow(20).has_point(p.pos):
			p.life = 0.0
		if p.team == "p":
			for e in enemies:
				if e.hp > 0.0 and not (e in p.hit) and (e.pos - p.pos).length() < e.r + p.r:
					hurt_enemy(e, p.dmg, 120.0, p.pos - p.v.normalized() * 10)
					p.hit.append(e)
					if p.pierce > 0:
						p.pierce -= 1
					else:
						p.life = 0.0
						break
		else:
			if state == "play" and (P.pos - p.pos).length() < 16.0 + p.r:
				var src = p.get("src")
				hurt_player(p.dmg, p.pos - p.v.normalized() * 8, src if (src != null and src.hp > 0.0) else null)
				p.life = 0.0
	projs = projs.filter(func(p): return p.life > 0.0)

# ---------------------------------------------------------------- drawing
func _draw() -> void:
	var off := Vector2.ZERO
	if shake > 0.0:
		off = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * shake * 24.0
	draw_set_transform(off)
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color("1b2a1e"))
	draw_rect(ARENA, Color("3f6b3a"))
	var x := ARENA.position.x
	while x < ARENA.end.x:
		draw_line(Vector2(x, ARENA.position.y), Vector2(x, ARENA.end.y), Color(0, 0, 0, 0.06))
		x += 40
	var y := ARENA.position.y
	while y < ARENA.end.y:
		draw_line(Vector2(ARENA.position.x, y), Vector2(ARENA.end.x, y), Color(0, 0, 0, 0.06))
		y += 40
	draw_rect(ARENA, Color("2a1c10"), false, 6.0)
	for e in enemies:
		draw_enemy(e)
	draw_player()
	for p in projs:
		draw_circle(p.pos, p.r, Color("ffd24a") if p.team == "p" else Color("ff6a4a"))
	for f in fx:
		var k: float = f.t / f.max
		match f.k:
			"arc":
				draw_arc(f.pos, f.r, f.a - f.half, f.a + f.half, 24, Color(f.col, 1.0 - k), 5.0)
			"spark":
				draw_circle(f.pos, 3.0 * (1.0 - k), Color(f.col, 1.0 - k))
			"text":
				draw_string(ThemeDB.fallback_font, f.pos + Vector2(-30, -k * 30.0), f.s, HORIZONTAL_ALIGNMENT_CENTER, 120, 18, Color(f.col, 1.0 - k * 0.6))
	draw_set_transform(Vector2.ZERO)
	draw_hud()

func draw_enemy(e: Dictionary) -> void:
	var T: Dictionary = TYPES[e.type]
	draw_circle(e.pos + Vector2(0, e.r * 0.7), e.r * 0.9, Color(0, 0, 0, 0.25))
	var col: Color = T.col
	if e.hurt > 0.0:
		col = Color.WHITE
	if e.st == "stun":
		col = col.lerp(Color("c8d8ff"), 0.5)
	draw_circle(e.pos, e.r, col)
	draw_arc(e.pos, e.r, 0, TAU, 20, Color(0, 0, 0, 0.5), 2.0)
	var eye: Vector2 = e.face.orthogonal() * e.r * 0.3
	draw_circle(e.pos + e.face * e.r * 0.4 + eye, 3, Color.WHITE)
	draw_circle(e.pos + e.face * e.r * 0.4 - eye, 3, Color.WHITE)
	if e.st == "wind":
		var k: float = 1.0 - e.t / T.wind
		var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.04)
		draw_string(ThemeDB.fallback_font, e.pos + Vector2(-6, -e.r - 10 - 6 * k), "!", HORIZONTAL_ALIGNMENT_CENTER, 20, 28, Color(1, 0.2, 0.15, pulse))
		if e.type == "archer":
			draw_line(e.pos, e.pos + e.face * 300.0, Color(1, 0.3, 0.2, 0.25 + 0.4 * k), 2.0)
		else:
			draw_arc(e.pos, T.reach + e.r, e.face.angle() - 0.9, e.face.angle() + 0.9, 16, Color(1, 0.25, 0.2, 0.2 + 0.5 * k), 4.0)
	if e.burn > 0.0:
		draw_arc(e.pos, e.r + 3, 0, TAU, 16, Color(1, 0.5, 0.1, 0.8), 2.0)
	if e.slow > 0.0:
		draw_arc(e.pos, e.r + 6, 0, TAU, 16, Color(0.3, 0.7, 1, 0.8), 2.0)
	if e.st == "stun":
		draw_string(ThemeDB.fallback_font, e.pos + Vector2(-8, -e.r - 8), "*", HORIZONTAL_ALIGNMENT_CENTER, 20, 28, Color("ffe08a"))
	if e.hp < e.maxhp:
		draw_rect(Rect2(e.pos + Vector2(-e.r, e.r + 6), Vector2(e.r * 2, 4)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(e.pos + Vector2(-e.r, e.r + 6), Vector2(e.r * 2 * e.hp / e.maxhp, 4)), Color("ff6a4a"))
	if lock == e:
		draw_arc(e.pos, e.r + 8, 0, TAU, 24, Color("ffe08a"), 3.0)
		draw_colored_polygon(PackedVector2Array([e.pos + Vector2(0, -e.r - 22), e.pos + Vector2(-8, -e.r - 34), e.pos + Vector2(8, -e.r - 34)]), Color("ffe08a"))

func draw_player() -> void:
	var pos: Vector2 = P.pos
	draw_circle(pos + Vector2(0, 12), 15, Color(0, 0, 0, 0.25))
	var col := Color("5aa0ff")
	if P.roll_t > 0.0:
		col = Color("9fd8ff")
	elif P.invul > 0.0 and int(P.invul * 20) % 2 == 0:
		col = Color(1, 1, 1, 0.5)
	if P.flurry > 0.0:
		draw_arc(pos, 24, 0, TAU, 20, Color("9fd8ff"), 3.0)
	draw_circle(pos, 16, col)
	draw_arc(pos, 16, 0, TAU, 20, Color(0, 0, 0, 0.5), 2.0)
	var d: Vector2 = aim_dir()
	draw_line(pos + d * 12, pos + d * 40, Color("e8e8f0"), 4.0)
	if P.block:
		var c := Color("ffe08a") if P.parry_t > 0.0 else Color("8ab4ff")
		draw_arc(pos, 28, d.angle() - 0.9, d.angle() + 0.9, 14, c, 7.0)
	if held_atk > 0.25:
		var k: float = min(1.0, held_atk / 0.9)
		draw_arc(pos, 34, -PI / 2, -PI / 2 + TAU * k, 28, Color.WHITE if k >= 1.0 else Color("ffe08a"), 4.0)
	if held_bow > 0.12:
		var k2: float = min(1.0, held_bow / 0.8)
		draw_line(pos, pos + d * (50 + 140 * k2), Color(1, 0.9, 0.5, 0.3 + 0.5 * k2), 2.0)
		draw_arc(pos + d * 14, 16, d.angle() - 1.1, d.angle() + 1.1, 10, Color("d8b878"), 3.0)

func draw_hud() -> void:
	var f := ThemeDB.fallback_font
	for i in range(P.maxhp / 2):
		var full: int = clamp(P.hp - i * 2, 0, 2)
		var c := Vector2(40 + i * 34, 34)
		draw_circle(c, 12, Color(0.15, 0.05, 0.05))
		if full == 2:
			draw_circle(c, 11, Color("e0384a"))
		elif full == 1:
			draw_circle(c, 11, Color("e0384a")); draw_rect(Rect2(c + Vector2(0, -12), Vector2(12, 24)), Color(0.15, 0.05, 0.05))
	draw_string(f, Vector2(1080, 34), "Wave %d/5   Foes beaten %d" % [min(wave, 5), kills], HORIZONTAL_ALIGNMENT_LEFT, 190, 18, Color("fff2d0"))
	draw_string(f, Vector2(60, 684), "Move WASD/L-stick   Attack J/B/X (tap combo, hold = spin)   Roll Space/A/RT   Block+parry V/LB/LT   Bow G/Y/RB   Lock T/L3   Element Q/R3", HORIZONTAL_ALIGNMENT_LEFT, 1160, 15, Color(1, 1, 1, 0.75))
	for i in 4:
		var c := Vector2(60 + i * 40, 640)
		draw_circle(c, 15, Color(0, 0, 0, 0.5))
		draw_circle(c, 12 if i == elem else 8, EL_COL[i])
		if i == elem:
			draw_arc(c, 17, 0, TAU, 20, Color.WHITE, 2.0)
	draw_string(f, Vector2(220, 646), "%s: %s   (Q / R3 = next, 1-4 = pick)" % [EL_NAME[elem], EL_FX[elem]], HORIZONTAL_ALIGNMENT_LEFT, 800, 16, EL_COL[elem])
	if msg_t > 0.0:
		draw_string(f, Vector2(0, 110), msg, HORIZONTAL_ALIGNMENT_CENTER, 1280, 26, Color("ffe9a8"))

# ---------------------------------------------------------------- headless self-test
func check(name: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + name)

func run_tests() -> void:
	enemies.clear(); projs.clear(); state = "play"; wave = 99
	elem = 2  # Gale: no damage modifier against Ember grunts, so the damage numbers below are plain
	P.pos = Vector2(600, 360); P.face = Vector2.RIGHT
	# combo: three swings, finisher does double damage
	var g := spawn("grunt", Vector2(650, 360)); g.hp = 10.0; g.maxhp = 10.0; g.cd = 99.0
	do_swing(); var h1: float = g.hp; P.cd = 0.0; g.kb = Vector2.ZERO; g.pos = Vector2(650, 360)
	do_swing(); P.cd = 0.0; g.kb = Vector2.ZERO; g.pos = Vector2(650, 360)
	var before: float = g.hp; do_swing()
	check("combo step 3 is a finisher (2 dmg)", abs((before - g.hp) - 2.0) < 0.01 and P.swing_step == 3)
	check("first swing hits for 1", abs(10.0 - h1 - 1.0) < 0.01)
	# stagger on interrupting a wind-up
	g.hp = 10.0; g.st = "wind"; g.t = 0.4; P.cd = 0.0; g.pos = Vector2(650, 360); P.swing_step = 0; P.combo_t = 0.0
	do_swing()
	check("hit during wind-up staggers (stun, x1.5 dmg)", g.st == "stun" and abs(g.hp - 8.5) < 0.01)
	# damage to player + invulnerability
	P.hp = 12; P.invul = 0.0; P.block = false
	hurt_player(1, Vector2(700, 360), null)
	check("unblocked hit costs half a heart", P.hp == 11)
	hurt_player(1, Vector2(700, 360), null)
	check("brief invulnerability after a hit", P.hp == 11)
	# parry
	P.invul = 0.0; P.block = true; P.parry_t = 0.2; P.face = Vector2.RIGHT
	var gg := spawn("grunt", Vector2(660, 360)); gg.st = "wind"
	hurt_player(1, gg.pos, gg)
	check("parry inside the window stuns the attacker, no damage", gg.st == "stun" and P.hp == 11)
	# plain block
	P.parry_t = 0.0; P.invul = 0.0
	hurt_player(1, Vector2(700, 360), null)
	check("block in front takes no damage", P.hp == 11)
	# brute guard break
	P.invul = 0.0
	hurt_player(2, Vector2(700, 360), null)
	check("brute attack breaks the guard (1 dmg)", P.hp == 10)
	# block from behind fails
	P.invul = 0.0; P.parry_t = 0.0
	hurt_player(1, Vector2(500, 360), null)
	check("block does nothing against hits from behind", P.hp == 9)
	# perfect dodge
	P.block = false; P.invul = 0.3; P.roll_t = 0.2
	var pd := spawn("grunt", Vector2(640, 360))
	hurt_player(1, pd.pos, pd)
	check("rolling through a hit gives a perfect dodge (flurry + slow-mo)", P.flurry > 1.0 and slow_t > 0.0 and P.hp == 9)
	# spin
	enemies.clear(); P.roll_t = 0.0; P.invul = 0.0; P.spin_cd = 0.0
	var s1 := spawn("grunt", Vector2(P.pos.x + 60, P.pos.y)); var s2 := spawn("grunt", Vector2(P.pos.x - 70, P.pos.y)); s1.hp = 5.0; s2.hp = 5.0
	P.flurry = 0.0; do_spin()
	check("spin hits foes on all sides", s1.hp < 5.0 and s2.hp < 5.0)
	# bow
	enemies.clear(); projs.clear(); P.bow_cd = 0.0; P.face = Vector2.RIGHT
	var t1 := spawn("grunt", Vector2(P.pos.x + 300, P.pos.y)); var t2 := spawn("grunt", Vector2(P.pos.x + 360, P.pos.y)); t1.hp = 6.0; t2.hp = 6.0
	do_shoot(true)
	for i in 120:
		proj_tick(1.0 / 60.0)
	check("full-draw arrow pierces two foes", t1.hp < 6.0 and t2.hp < 6.0)
	# lock-on
	lock = null; do_lock()
	check("lock-on picks the nearest foe", lock == t1)
	# waves + win
	enemies.clear(); wave = 5; lock = null
	tick(0.016)
	check("clearing the last wave wins the arena", state == "won")
	# real input path: each default binding triggers its action
	var pairs := [["attack", JOY_BUTTON_B], ["attack", JOY_BUTTON_X], ["block", JOY_BUTTON_LEFT_SHOULDER], ["bow", JOY_BUTTON_Y], ["lock", JOY_BUTTON_LEFT_STICK], ["roll", JOY_BUTTON_A]]
	for p in pairs:
		var ev := InputEventJoypadButton.new(); ev.button_index = p[1]; ev.pressed = true
		Input.parse_input_event(ev); Input.flush_buffered_events()
		var ok := Input.is_action_pressed(p[0])
		ev = InputEventJoypadButton.new(); ev.button_index = p[1]; ev.pressed = false
		Input.parse_input_event(ev); Input.flush_buffered_events()
		check("pad button %d fires %s" % [p[1], p[0]], ok)
	for p in [["block", JOY_AXIS_TRIGGER_LEFT], ["roll", JOY_AXIS_TRIGGER_RIGHT]]:
		var ev2 := InputEventJoypadMotion.new(); ev2.axis = p[1]; ev2.axis_value = 1.0
		Input.parse_input_event(ev2); Input.flush_buffered_events()
		var ok2 := Input.is_action_pressed(p[0])
		ev2 = InputEventJoypadMotion.new(); ev2.axis = p[1]; ev2.axis_value = 0.0
		Input.parse_input_event(ev2); Input.flush_buffered_events()
		check("trigger axis %d fires %s" % [p[1], p[0]], ok2)
	# elements
	enemies.clear(); elem = 1
	var ee := spawn("grunt", Vector2(P.pos.x + 400, P.pos.y)); ee.hp = 10.0; ee.maxhp = 10.0
	hurt_enemy(ee, 1.0, 100.0, P.pos)
	check("Tide slows foes and is strong against Ember grunts (x1.35)", ee.slow > 0.0 and abs(ee.hp - (10.0 - 1.35)) < 0.01)
	elem = 0; hurt_enemy(ee, 1.0, 100.0, P.pos)
	check("same element is resisted (x0.8) and Ember burns", ee.burn > 0.0 and abs(ee.hp - (10.0 - 1.35 - 0.8)) < 0.01)
	var hb: float = ee.hp; ee.burn = 3.0; enemy_tick(1.0)
	check("burn deals damage over time", ee.hp < hb)
	elem = 2; var k0: Vector2 = ee.pos; ee.kb = Vector2.ZERO; hurt_enemy(ee, 0.1, 100.0, P.pos)
	check("Gale knocks foes back harder", ee.kb.length() > 170.0)
	# death
	_reset(); P.invul = 0.0; P.block = false; P.hp = 1
	hurt_player(1, Vector2(900, 360), null)
	check("reaching 0 hearts ends the run", state == "dead")
