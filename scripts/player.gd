extends CharacterBody2D
## Flute: fast, precise 2D movement with his own 3D-rendered animations.
##   run, variable jump, double jump, dash (dodges attacks), wall slide + wall jump,
##   STAFF slash (forward, or hold Up for an upward slash),
##   TAIL spin (all around him; Down + attack in the air = tail-spin bounce / pogo),
##   swimming in water, hold HEAL to turn 10 bamboo into health,
##   idle fidgets now and then when he stands still.
## Layers: 1 world, 2 player, 3 enemies, 4 enemy attacks, 6 hazards.

signal died

const M := 96.0                        # pixels per metre
const RUN_SPEED := 7.6 * M
const ACCEL := 70.0 * M
const AIR_ACCEL := 46.0 * M
const FRICTION := 80.0 * M
const JUMP_VEL := -15.2 * M
const DOUBLE_JUMP_VEL := -12.6 * M
const GRAVITY := 38.0 * M
const FALL_GRAVITY := 50.0 * M
const MAX_FALL := 17.0 * M
const JUMP_CUT := 0.45
const COYOTE := 0.1
const BUFFER := 0.13
const DASH_SPEED := 15.5 * M
const DASH_TIME := 0.16
const DASH_COOLDOWN := 0.3
const WALL_SLIDE := 2.8 * M
const WALL_JUMP := Vector2(6.8 * M, -13.8 * M)
const WALL_LOCK := 0.15
const ATTACK_TIME := 0.32
const ATTACK_ACTIVE := Vector2(0.05, 0.18)
const TAIL_TIME := 0.42
const POGO_VEL := -12.8 * M
const INVULN := 1.2
const HEAL_TIME := 0.8
const SWIM_GRAVITY := 0.25
const SWIM_SINK := 2.6 * M
const SWIM_STROKE := -7.5 * M
const ART_SCALE := 1.17
const FIDGETS := ["fidget_look", "fidget_tail", "fidget_stretch", "fidget_bounce"]

var facing := 1
var art: Node2D
var dead := false
var controls_locked := false
var water_mode := false               # whole level is underwater
var water_surface := INF              # pond levels: y of the surface (below it = water)
var celebrating := false

var _coyote := 0.0
var _buffer := 0.0
var _air_jumps := 1
var _dash_t := 0.0
var _dash_cd := 0.0
var _dash_dir := 1
var _can_air_dash := true
var _wall_lock := 0.0
var _wall_dir := 0
var _atk_t := -1.0
var _atk_kind := "side"               # side, up, tail, pogo
var _atk_hit := {}
var _atk_cd := 0.0
var _invuln := 0.0
var _knock_t := 0.0
var _heal_t := 0.0
var _was_floor := true
var _fall_peak := 0.0
var _last_safe := Vector2.ZERO
var _safe_t := 0.0
var _land_t := 0.0
var _idle_t := 0.0
var _idle_next := 7.0
var _fidget := ""
var _flash := 0.0
var _squash := Vector2.ONE
var _slash_box: Area2D
var _hurt_box: Area2D
var _afterimage_t := 0.0
var _in_water := false
var _splash_cd := 0.0


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 12.0
	floor_max_angle = deg_to_rad(50.0)
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(58, 160)
	shape.shape = r
	shape.position = Vector2(0, -80)
	add_child(shape)

	art = load("res://scripts/sprite_anim.gd").new()
	art.character = "flute"
	art.scale = Vector2.ONE * ART_SCALE
	art.finished.connect(_on_anim_finished)
	add_child(art)

	_slash_box = Area2D.new()
	_slash_box.collision_layer = 0
	_slash_box.collision_mask = (1 << 2) | (1 << 3) | (1 << 5)
	_slash_box.monitoring = false
	var ss := CollisionShape2D.new()
	ss.shape = RectangleShape2D.new()
	_slash_box.add_child(ss)
	add_child(_slash_box)

	_hurt_box = Area2D.new()
	_hurt_box.collision_layer = 0
	_hurt_box.collision_mask = (1 << 2) | (1 << 3) | (1 << 5)
	var hs := CollisionShape2D.new()
	var hr := RectangleShape2D.new()
	hr.size = Vector2(44, 130)
	hs.shape = hr
	hs.position = Vector2(0, -78)
	_hurt_box.add_child(hs)
	add_child(_hurt_box)
	_last_safe = global_position
	_idle_next = randf_range(5.0, 10.0)


func _physics_process(delta: float) -> void:
	if dead:
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
		velocity.x = move_toward(velocity.x, 0.0, 15.0 * M * delta)
		move_and_slide()
		return

	_in_water = water_mode or global_position.y - 60.0 > water_surface
	var on_floor := is_on_floor()
	var ix := 0.0 if controls_locked else Input.get_axis("move_left", "move_right")
	var iy := 0.0 if controls_locked else Input.get_axis("move_up", "move_down")
	if absf(ix) < 0.3:
		ix = 0.0

	_dash_cd = maxf(0.0, _dash_cd - delta)
	_wall_lock = maxf(0.0, _wall_lock - delta)
	_invuln = maxf(0.0, _invuln - delta)
	_knock_t = maxf(0.0, _knock_t - delta)
	_atk_cd = maxf(0.0, _atk_cd - delta)
	_splash_cd = maxf(0.0, _splash_cd - delta)
	_coyote = COYOTE if on_floor else _coyote - delta
	_buffer = BUFFER if _pressed("jump") else _buffer - delta
	if on_floor:
		_air_jumps = 1
		_can_air_dash = true

	# ---------------------------------------------------- dash
	if _pressed("dash") and _dash_cd <= 0.0 and _dash_t <= 0.0 and (on_floor or _can_air_dash or _in_water) and _heal_t <= 0.0:
		_dash_dir = int(signf(ix)) if ix != 0.0 else facing
		facing = _dash_dir
		_dash_t = DASH_TIME
		_dash_cd = DASH_COOLDOWN
		if not on_floor:
			_can_air_dash = false
		_atk_t = -1.0
		_slash_box.set_deferred("monitoring", false)
		Game.sfx("dash", 1.0, -8.0)
		_fx("puff", global_position + Vector2(-facing * 30, -10))
	if _dash_t > 0.0:
		_dash_t -= delta
		velocity = Vector2(_dash_dir * DASH_SPEED, 0.0)
		_afterimage_t -= delta
		if _afterimage_t <= 0.0:
			_afterimage_t = 0.03
			_fx("afterimage", global_position, {"facing": facing})
		move_and_slide()
		if _dash_t <= 0.0:
			velocity.x = _dash_dir * RUN_SPEED * 0.8
		_after_move(delta)
		return

	# ---------------------------------------------------- heal (stand still, hold)
	if Input.is_action_pressed("heal") and not controls_locked and (on_floor or _in_water) and Game.bamboo >= Game.HEAL_COST and Game.health < Game.max_health and _atk_t < 0.0:
		_heal_t += delta
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
		if _heal_t >= HEAL_TIME:
			_heal_t = 0.0
			Game.add_bamboo(-Game.HEAL_COST)
			Game.heal(Game.HEAL_AMOUNT)
			Game.sfx("heal")
			_fx("heal_burst", global_position + Vector2(0, -90))
			_flash = 0.5
		if _in_water:
			velocity.y = move_toward(velocity.y, 0.0, 10.0 * M * delta)
		else:
			velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
		move_and_slide()
		_after_move(delta)
		return
	_heal_t = 0.0

	# ---------------------------------------------------- run / swim
	if _knock_t > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * M * delta)
	elif _wall_lock > 0.0:
		pass
	else:
		var target := ix * RUN_SPEED * (0.7 if _in_water else 1.0)
		var acc := ACCEL if on_floor else AIR_ACCEL
		if ix == 0.0:
			acc = FRICTION if on_floor else AIR_ACCEL * 0.6
		if _in_water:
			acc *= 0.5
		velocity.x = move_toward(velocity.x, target, acc * delta)
		if ix != 0.0 and _atk_t < 0.0:
			facing = int(signf(ix))

	# ---------------------------------------------------- wall slide
	_wall_dir = 0
	if not on_floor and not _in_water and is_on_wall() and velocity.y > -100.0:
		var n := get_wall_normal()
		var wd := -int(signf(n.x))
		if wd != 0 and int(signf(ix)) == wd:
			_wall_dir = wd
			_air_jumps = 1
			_can_air_dash = true

	# ---------------------------------------------------- jump / swim stroke
	if _buffer > 0.0:
		if _in_water and not on_floor and not _near_surface():
			velocity.y = SWIM_STROKE
			_buffer = 0.0
			_squash = Vector2(0.85, 1.15)
			_fx("bubbles", global_position + Vector2(0, -60))
		elif _coyote > 0.0 or (_in_water and _near_surface()):
			_jump(JUMP_VEL)
			_coyote = 0.0
		elif _wall_dir != 0:
			velocity = Vector2(-_wall_dir * WALL_JUMP.x, WALL_JUMP.y)
			facing = -_wall_dir
			_wall_lock = WALL_LOCK
			_buffer = 0.0
			_squash = Vector2(0.8, 1.2)
			Game.sfx("jump", 1.1, -10.0)
			_fx("puff", global_position + Vector2(_wall_dir * 30, -80))
		elif _air_jumps > 0:
			_air_jumps -= 1
			_jump(DOUBLE_JUMP_VEL)
			_fx("ring", global_position + Vector2(0, -20))
	if Input.is_action_just_released("jump") and velocity.y < 0.0 and _knock_t <= 0.0 and not _in_water:
		velocity.y *= JUMP_CUT

	# ---------------------------------------------------- gravity
	if _in_water:
		velocity.y = minf(velocity.y + GRAVITY * SWIM_GRAVITY * delta, SWIM_SINK)
	else:
		var g := GRAVITY if velocity.y < 0.0 else FALL_GRAVITY
		velocity.y = minf(velocity.y + g * delta, MAX_FALL)
		if _wall_dir != 0 and velocity.y > WALL_SLIDE:
			velocity.y = WALL_SLIDE

	# ---------------------------------------------------- attacks
	if _pressed("attack") and _atk_cd <= 0.0:
		if iy > 0.5 and not on_floor:
			_start_attack("pogo")
		elif iy < -0.5:
			_start_attack("up")
		else:
			_start_attack("side")
	elif _pressed("tail") and _atk_cd <= 0.0:
		_start_attack("pogo" if (iy > 0.5 and not on_floor) else "tail")
	_update_attack(delta)

	move_and_slide()
	_after_move(delta)


func _after_move(delta: float) -> void:
	var on_floor := is_on_floor()
	if not _was_floor and on_floor:
		var hard := clampf(_fall_peak / MAX_FALL, 0.0, 1.0)
		_squash = Vector2(1.0 + 0.22 * hard, 1.0 - 0.2 * hard)
		if hard > 0.3:
			_fx("puff", global_position)
			Game.sfx("land", 1.0, -12.0)
			_land_t = 0.25
		_fall_peak = 0.0
	if not on_floor:
		_fall_peak = maxf(_fall_peak, velocity.y)
	_was_floor = on_floor
	_land_t = maxf(0.0, _land_t - delta)

	# splash when crossing the pond surface
	if water_surface < INF and _splash_cd <= 0.0 and absf(global_position.y - 60.0 - water_surface) < 20.0 and absf(velocity.y) > 300.0:
		_splash_cd = 0.4
		_fx("splash", Vector2(global_position.x, water_surface))

	_safe_t -= delta
	if on_floor and _safe_t <= 0.0 and _knock_t <= 0.0:
		_safe_t = 0.15
		_last_safe = global_position
	_check_hurt()


func _pressed(action: String) -> bool:
	return not controls_locked and Input.is_action_just_pressed(action)


func _jump(v: float) -> void:
	velocity.y = v
	_buffer = 0.0
	_squash = Vector2(0.8, 1.22)
	Game.sfx("jump", 1.0, -10.0)
	if is_on_floor():
		_fx("puff", global_position)


func _near_surface() -> bool:
	return water_surface < INF and global_position.y - 140.0 < water_surface


# ---------------------------------------------------------------- attacks
func _start_attack(kind: String) -> void:
	_atk_kind = kind
	_atk_t = 0.0
	_atk_cd = (TAIL_TIME if kind == "tail" or kind == "pogo" else ATTACK_TIME) * 0.85
	_atk_hit.clear()
	var cs := _slash_box.get_child(0) as CollisionShape2D
	var r := cs.shape as RectangleShape2D
	match kind:
		"side":
			r.size = Vector2(210, 150)
			cs.position = Vector2(facing * 110, -85)
			art.play("attack", true)
		"up":
			r.size = Vector2(170, 210)
			cs.position = Vector2(facing * 20, -230)
			art.play("attack", true)
		"tail":
			r.size = Vector2(300, 170)
			cs.position = Vector2(0, -80)
			art.play("tail", true)
		"pogo":
			r.size = Vector2(190, 200)
			cs.position = Vector2(0, 20)
			art.play("tail", true)
	Game.sfx("slash", 1.0 + randf() * 0.15 - (0.2 if kind == "tail" or kind == "pogo" else 0.0), -7.0)
	_fx("slash", global_position, {"kind": kind, "facing": facing, "follow": self})
	if is_on_floor() and kind == "side":
		velocity.x += facing * 1.4 * M


func _update_attack(delta: float) -> void:
	if _atk_t < 0.0:
		return
	_atk_t += delta
	var total := TAIL_TIME if _atk_kind == "tail" or _atk_kind == "pogo" else ATTACK_TIME
	var live_end := ATTACK_ACTIVE.y if total == ATTACK_TIME else 0.32
	var live := _atk_t >= ATTACK_ACTIVE.x and _atk_t <= live_end
	if _slash_box.monitoring != live:
		_slash_box.monitoring = live
	if live:
		for b in _slash_box.get_overlapping_bodies():
			_try_hit(b)
		for a in _slash_box.get_overlapping_areas():
			_try_hit(a)
	if _atk_t >= total:
		_atk_t = -1.0
		_slash_box.monitoring = false


func _try_hit(target: Node) -> void:
	if target.has_meta("prop"):
		target = target.get_meta("prop")
	var id := target.get_instance_id()
	if _atk_hit.has(id):
		return
	_atk_hit[id] = true
	var dir := Vector2(facing, 0)
	match _atk_kind:
		"up":
			dir = Vector2.UP
		"pogo":
			dir = Vector2.DOWN
		"tail":
			dir = Vector2(signf(target.global_position.x - global_position.x), 0)
			if dir.x == 0.0:
				dir.x = facing
	var hit := false
	if target.has_method("take_hit"):
		var dmg := 2 if _atk_kind == "tail" else 3
		hit = bool(target.call("take_hit", dmg, global_position, dir))
	elif target.is_in_group("hazard") and _atk_kind == "pogo":
		hit = true
		_fx("stars", global_position + Vector2(0, 30))
	if not hit:
		return
	Game.hitstop(0.05)
	Game.shake(6.0)
	match _atk_kind:
		"pogo":
			velocity.y = POGO_VEL
			_air_jumps = 1
			_can_air_dash = true
			_squash = Vector2(0.82, 1.2)
		"side":
			velocity.x = -facing * 3.0 * M
			if not is_on_floor():
				velocity.y = minf(velocity.y, -1.5 * M)


# ---------------------------------------------------------------- getting hurt
func _check_hurt() -> void:
	if _invuln > 0.0 or dead:
		return
	for a in _hurt_box.get_overlapping_areas():
		if a.is_in_group("hazard"):
			take_damage(int(a.get_meta("damage", 15)), a.global_position, true)
			return
		if a.is_in_group("harm"):
			take_damage(int(a.get_meta("damage", 15)), a.global_position)
			return
	if _dash_t > 0.0:
		return
	for b in _hurt_box.get_overlapping_bodies():
		if b.is_in_group("enemy") and not bool(b.get("harmless")):
			take_damage(int(b.get("contact_damage")), b.global_position)
			return


func take_damage(amount: int, from: Vector2, hazard: bool = false) -> void:
	if _invuln > 0.0 or dead or celebrating:
		return
	if _dash_t > 0.0 and not hazard:
		return
	Game.damage(amount)
	_invuln = INVULN
	_heal_t = 0.0
	_atk_t = -1.0
	_fidget = ""
	_slash_box.set_deferred("monitoring", false)
	_flash = 1.0
	Game.sfx("hurt")
	Game.hitstop(0.12, 0.02)
	Game.shake(14.0)
	_fx("hurt_burst", global_position + Vector2(0, -90))
	art.play("hurt", true)
	if Game.health <= 0:
		_die()
		return
	if hazard:
		# fell somewhere bad: a short freeze, then back to the last safe ledge
		controls_locked = true
		velocity = Vector2.ZERO
		var tw := create_tween()
		tw.tween_interval(0.35)
		tw.tween_callback(func():
			global_position = _last_safe
			velocity = Vector2.ZERO
			controls_locked = false)
		return
	var away := signf(global_position.x - from.x)
	if away == 0.0:
		away = -facing
	velocity = Vector2(away * 6.0 * M, -6.5 * M)
	_knock_t = 0.22


func _die() -> void:
	dead = true
	controls_locked = true
	velocity = Vector2(-facing * 3.0 * M, -7.0 * M)
	Game.hitstop(0.4, 0.05)
	art.play("defeat", true)
	died.emit()
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_callback(Game.respawn)


func celebrate() -> void:
	celebrating = true
	controls_locked = true
	velocity.x = 0.0
	art.play("victory", true)


func _on_anim_finished(anim: String) -> void:
	if anim == _fidget:
		_fidget = ""


# ---------------------------------------------------------------- animation
func _process(delta: float) -> void:
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, delta * 12.0))
	_flash = maxf(0.0, _flash - delta * 5.0)
	var speed := absf(velocity.x)
	var on_floor := is_on_floor()
	var still := on_floor and speed < 20.0 and _atk_t < 0.0 and _heal_t <= 0.0 and not dead and not celebrating and _invuln < INVULN - 0.4

	var anim := "idle"
	if dead:
		anim = "defeat"
	elif celebrating:
		anim = "victory"
	elif _knock_t > 0.0 or _invuln > INVULN - 0.25:
		anim = "hurt"
	elif _atk_t >= 0.0:
		anim = "tail" if _atk_kind == "tail" or _atk_kind == "pogo" else "attack"
	elif _dash_t > 0.0:
		anim = "run"
	elif _in_water and not on_floor:
		anim = "swim"
	elif _wall_dir != 0:
		anim = "fall"
	elif not on_floor:
		anim = "jump" if velocity.y < 0.0 else "fall"
	elif _land_t > 0.0 and speed < 40.0:
		anim = "land"
	elif speed > RUN_SPEED * 0.6:
		anim = "run"
	elif speed > 30.0:
		anim = "walk"

	# idle fidgets: only after standing still for a while (5-10 s)
	if still and anim == "idle":
		if _fidget != "":
			anim = _fidget
		else:
			_idle_t += delta
			if _idle_t >= _idle_next:
				_idle_t = 0.0
				_idle_next = randf_range(5.0, 10.0)
				_fidget = FIDGETS[randi() % FIDGETS.size()]
				art.play(_fidget, true)
				anim = _fidget
	else:
		_idle_t = 0.0
		_fidget = ""
	art.play(anim)
	art.speed_scale = clampf(speed / (RUN_SPEED * 0.75), 0.7, 1.4) if anim == "run" or anim == "walk" else 1.0

	art.facing = facing if _wall_dir == 0 else -_wall_dir
	art.scale = Vector2(ART_SCALE * _squash.x * float(art.facing), ART_SCALE * _squash.y)
	# lean: into a dash, and forward into the stroke while swimming (turning around his middle)
	var lean := 0.0
	if _dash_t > 0.0:
		lean = facing * 0.18
	elif anim == "swim":
		lean = facing * lerpf(0.3, 1.0, clampf(speed / (RUN_SPEED * 0.6), 0.0, 1.0))
	art.rotation = lerp_angle(art.rotation, lean, minf(1.0, delta * 8.0))
	var mid := Vector2(0, -90)
	art.position = mid - mid.rotated(art.rotation)
	art.flash = _flash
	art.visible = dead or _invuln <= 0.0 or fmod(_invuln, 0.16) > 0.06

	if _heal_t > 0.0 and randf() < 0.5:
		_fx("heal_spark", global_position + Vector2(randf_range(-60, 60), randf_range(-170, -20)))
	if _in_water and randf() < delta * 2.0:
		_fx("bubble", global_position + Vector2(facing * 30, -150))


func _fx(kind: String, at: Vector2, opts: Dictionary = {}) -> void:
	get_tree().call_group("flutte_fx", "spawn", kind, at, opts)
