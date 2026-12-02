extends CharacterBody2D
## Flute: fast, precise 2D movement with his own 3D-rendered animations.
##   run, variable jump, double jump, dash (dodges attacks), wall slide + wall jump,
##   STAFF slash (forward, or hold Up for an upward slash),
##   TAIL spin (all around him; Down + attack in the air = tail-spin bounce / pogo),
##   swimming in water, hold HEAL to turn 10 bamboo into health,
##   BALL: curl up into his hat-ball and roll fast; rolling into enemies or landing on
##     them hurts them, he can jump (and double jump) as a ball; getting hurt knocks him
##     out of the ball (hurt animation + fall back). STAFF or TAIL also pops him out.
##   CROSSBOW (pick-up): while he has bolts, STAFF shoots them (hold Up to shoot upward),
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
# ball form
const BALL_R := 56.0                   # collision radius (the picture is a bit bigger: the hat)
const BALL_SPEED := 10.5 * M
const BALL_ACCEL := 26.0 * M
const BALL_AIR_ACCEL := 20.0 * M
const BALL_ROLL_FRICTION := 7.0 * M    # keeps rolling for a while when you let go
const BALL_BOOST := 15.0 * M           # DASH while rolling = a burst of speed
const BALL_HIT_SPEED := 3.2 * M        # this fast (or landing on them) hurts enemies
const BALL_DAMAGE := 3
const BALL_ART := 0.43                 # flute_ball.png is 300 px wide
const BOLT_DAMAGE := 4
const FIDGETS := ["fidget_look", "fidget_tail", "fidget_stretch", "fidget_bounce"]

var facing := 1
var art: Node2D
var dead := false
var controls_locked := false
var water_mode := false               # whole level is underwater
var water_surface := INF              # pond levels: y of the surface (below it = water)
var celebrating := false
var ball := false                     # rolled up into the ball form
var bolts := 0                        # crossbow bolts left (0 = no crossbow)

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
var _stand_shape: CollisionShape2D
var _ball_shape: CollisionShape2D
var _hurt_shape: RectangleShape2D
var _hurt_cs: CollisionShape2D
var _ball_sprite: Sprite2D
var _ball_spin := 0.0
var _ball_cd := 0.0
var _ball_grace := 0.0
var _ball_hits := {}
var _scripted := false                # flying in / out of a level: the tween moves him
var _bow: Node2D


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
	_stand_shape = shape
	_ball_shape = CollisionShape2D.new()
	var circ := CircleShape2D.new()
	circ.radius = BALL_R
	_ball_shape.shape = circ
	_ball_shape.position = Vector2(0, -BALL_R)
	_ball_shape.disabled = true
	add_child(_ball_shape)

	_ball_sprite = Sprite2D.new()
	_ball_sprite.texture = load("res://art/sprites/flute_ball.png")
	_ball_sprite.position = Vector2(0, -BALL_R - 6)
	_ball_sprite.scale = Vector2.ONE * BALL_ART
	_ball_sprite.visible = false
	add_child(_ball_sprite)

	_bow = Bow.new()
	_bow.visible = false
	add_child(_bow)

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
	_hurt_shape = hr
	_hurt_cs = hs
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
	if _scripted:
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
	_ball_cd = maxf(0.0, _ball_cd - delta)
	_ball_grace = maxf(0.0, _ball_grace - delta)
	_coyote = COYOTE if on_floor else _coyote - delta
	_buffer = BUFFER if _pressed("jump") else _buffer - delta
	if on_floor:
		_air_jumps = 1
		_can_air_dash = true

	# ---------------------------------------------------- ball form
	if _pressed("ball") and _ball_cd <= 0.0 and _knock_t <= 0.0 and _heal_t <= 0.0 and not _in_water:
		set_ball(not ball)
	if ball and (_in_water or _pressed("attack") or _pressed("tail")):
		set_ball(false)            # STAFF / TAIL pop him out (and the attack below still happens)
	if ball:
		_ball_physics(delta, on_floor, ix)
		return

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
		if bolts > 0 and not (iy > 0.5 and not on_floor):
			_shoot(iy < -0.5)
		elif iy > 0.5 and not on_floor:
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
	if ball:
		_ball_hit_check()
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
	if ball and (_ball_grace > 0.0 or _ball_attacking()):
		return                     # a fast ball hits them instead of getting hurt
	for b in _hurt_box.get_overlapping_bodies():
		if b.is_in_group("enemy") and not bool(b.get("harmless")):
			take_damage(int(b.get("contact_damage")), b.global_position)
			return


func take_damage(amount: int, from: Vector2, hazard: bool = false) -> void:
	if _invuln > 0.0 or dead or celebrating:
		return
	if _dash_t > 0.0 and not hazard:
		return
	if ball:
		set_ball(false, true)      # knocked out of the ball
		_ball_cd = 0.8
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
	if ball:
		set_ball(false, true)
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
	if ball:
		art.visible = false
		_ball_sprite.visible = _invuln <= 0.0 or fmod(_invuln, 0.16) > 0.06
		if _scripted:
			_ball_spin += delta * 16.0 * float(facing)
		elif on_floor:
			_ball_spin += velocity.x * delta / BALL_R
		else:
			_ball_spin += delta * clampf(velocity.x / BALL_R, -14.0, 14.0)
		_ball_sprite.rotation = _ball_spin
		_ball_sprite.scale = Vector2(BALL_ART * _squash.x, BALL_ART * _squash.y)
		_ball_sprite.material = (art.get_child(0) as CanvasItem).material   # same white hit-flash
	_bow.visible = bolts > 0 and not ball and not dead
	if _bow.visible:
		_bow.position = Vector2(facing * 38, -100)
		_bow.scale = Vector2(float(facing), 1.0)

	if _heal_t > 0.0 and randf() < 0.5:
		_fx("heal_spark", global_position + Vector2(randf_range(-60, 60), randf_range(-170, -20)))
	if _in_water and randf() < delta * 2.0:
		_fx("bubble", global_position + Vector2(facing * 30, -150))


func _fx(kind: String, at: Vector2, opts: Dictionary = {}) -> void:
	get_tree().call_group("flutte_fx", "spawn", kind, at, opts)


# ---------------------------------------------------------------- ball form
func set_ball(on: bool, quiet: bool = false) -> void:
	if on == ball:
		return
	ball = on
	_ball_cd = 0.25
	_ball_hits.clear()
	_stand_shape.set_deferred("disabled", on)
	_ball_shape.set_deferred("disabled", not on)
	_hurt_shape.size = Vector2(100, 100) if on else Vector2(44, 130)
	_hurt_cs.position = Vector2(0, -BALL_R) if on else Vector2(0, -78)
	_ball_sprite.visible = on
	_atk_t = -1.0
	_slash_box.set_deferred("monitoring", false)
	_heal_t = 0.0
	_fidget = ""
	if on:
		_squash = Vector2(1.25, 0.75)
		_ball_spin = 0.0
	else:
		_squash = Vector2(0.8, 1.2)
		if not quiet and not is_on_floor():
			velocity.y = minf(velocity.y, -5.0 * M)     # a little hop out of the ball
	if not quiet:
		Game.sfx("dash", 1.3 if on else 0.9, -8.0)
		_fx("puff", global_position + Vector2(0, -40))


func _ball_physics(delta: float, on_floor: bool, ix: float) -> void:
	# roll
	var target := ix * BALL_SPEED
	var acc := BALL_ACCEL if on_floor else BALL_AIR_ACCEL
	if ix == 0.0:
		acc = BALL_ROLL_FRICTION if on_floor else AIR_ACCEL * 0.25
	if absf(velocity.x) > BALL_SPEED and signf(velocity.x) == signf(target):
		acc = BALL_ROLL_FRICTION       # a boost fades out slowly
	velocity.x = move_toward(velocity.x, target, acc * delta)
	if ix != 0.0:
		facing = int(signf(ix))
	# DASH = speed burst
	if _pressed("dash") and _dash_cd <= 0.0:
		_dash_cd = 0.6
		velocity.x = (int(signf(ix)) if ix != 0.0 else facing) * BALL_BOOST
		_squash = Vector2(1.3, 0.75)
		Game.sfx("dash", 1.2, -6.0)
		_fx("ring", global_position + Vector2(0, -BALL_R))
	# jump / double jump as a ball
	if _buffer > 0.0:
		if _coyote > 0.0:
			_jump(JUMP_VEL * 0.95)
			_coyote = 0.0
		elif _air_jumps > 0:
			_air_jumps -= 1
			_jump(DOUBLE_JUMP_VEL)
			_fx("ring", global_position + Vector2(0, -BALL_R))
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= JUMP_CUT
	var g := GRAVITY if velocity.y < 0.0 else FALL_GRAVITY
	velocity.y = minf(velocity.y + g * delta, MAX_FALL)
	move_and_slide()
	_after_move(delta)
	if on_floor and absf(velocity.x) > BALL_SPEED * 0.7 and randf() < delta * 12.0:
		_fx("puff", global_position + Vector2(-facing * 40, 0))


func _ball_attacking() -> bool:
	return absf(velocity.x) > BALL_HIT_SPEED or velocity.y > 4.0 * M


func _ball_hit_check() -> void:
	var now := Time.get_ticks_msec()
	for b in _hurt_box.get_overlapping_bodies():
		if not b.is_in_group("enemy") or bool(b.get("harmless")):
			continue
		if not _ball_attacking() and _ball_grace <= 0.0:
			continue
		var id := b.get_instance_id()
		if now - int(_ball_hits.get(id, -100000)) < 350:
			continue
		_ball_hits[id] = now
		var from_above := velocity.y > 2.0 * M and global_position.y < b.global_position.y + 10.0
		var dir := Vector2.DOWN if from_above else Vector2(signf(velocity.x) if velocity.x != 0.0 else facing, 0)
		if not bool(b.call("take_hit", BALL_DAMAGE, global_position, dir)):
			continue
		_ball_grace = 0.3
		Game.hitstop(0.04)
		Game.shake(7.0)
		_fx("stars", global_position + Vector2(0, -BALL_R))
		if from_above:
			velocity.y = POGO_VEL            # bounce off them
			_air_jumps = 1
			_squash = Vector2(1.3, 0.75)
		else:
			velocity.x *= 0.75               # plough on through
			velocity.y = minf(velocity.y, -4.0 * M)
	for a in _hurt_box.get_overlapping_areas():
		if a.has_meta("prop") and _ball_attacking():
			var p: Node = a.get_meta("prop")
			var pid := p.get_instance_id()
			if now - int(_ball_hits.get(pid, -100000)) < 350:
				continue
			_ball_hits[pid] = now
			if bool(p.call("take_hit", BALL_DAMAGE, global_position, Vector2(facing, 0))):
				velocity.x *= 0.6


# ---------------------------------------------------------------- crossbow
func give_crossbow(count: int) -> void:
	bolts += count


func _shoot(up: bool) -> void:
	bolts -= 1
	_atk_cd = 0.3
	var bolt: Area2D = load("res://scripts/bolt.gd").new()
	bolt.dir = Vector2.UP if up else Vector2(facing, 0)
	bolt.damage = BOLT_DAMAGE
	bolt.position = global_position + (Vector2(facing * 15, -190) if up else Vector2(facing * 70, -100))
	get_parent().add_child(bolt)
	art.play("attack", true)
	Game.sfx("slash", 1.6, -6.0)
	_fx("puff", bolt.position)
	if bolts == 0:
		get_tree().call_group("flutte_level", "toast", "Out of bolts - back to the staff!")


# ---------------------------------------------------------------- flying between levels
## the catapult: hop into the basket as a ball, then get flung up out of the level
func launch_from(basket: Vector2, catapult: Node = null) -> void:
	controls_locked = true
	set_ball(true)
	_scripted = true
	velocity = Vector2.ZERO
	facing = 1
	var start := global_position
	var tw := create_tween()
	tw.tween_method(func(t: float): global_position = start.lerp(basket, t) + Vector2(0, -1.6 * M * 4.0 * t * (1.0 - t)), 0.0, 1.0, 0.45)
	tw.tween_interval(0.35)
	tw.tween_callback(func():
		if catapult and catapult.has_method("fire"):
			catapult.call("fire")
		Game.sfx("boss", 1.7, -4.0)
		Game.shake(12.0)
		_fx("ring", global_position))
	var top := basket + Vector2(16.0 * M, -20.0 * M)
	tw.tween_method(func(t: float): global_position = basket.lerp(top, t) + Vector2(0, -6.0 * M * 4.0 * t * (1.0 - t)), 0.0, 1.0, 1.3).set_ease(Tween.EASE_IN)


## the start of a sky level: arrive flying in as a ball and land on `land`
func arrive_from(start: Vector2, land: Vector2) -> void:
	controls_locked = true
	set_ball(true, true)
	_scripted = true
	velocity = Vector2.ZERO
	facing = 1
	global_position = start
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_method(func(t: float): global_position = start.lerp(land, t) + Vector2(0, -5.0 * M * 4.0 * t * (1.0 - t)), 0.0, 1.0, 1.0).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		_scripted = false
		controls_locked = false
		velocity = Vector2(3.0 * M, 0.0)
		_squash = Vector2(1.35, 0.7)
		_last_safe = land
		Game.shake(8.0)
		Game.sfx("land", 0.8, -6.0)
		_fx("puff", land))


## a small crossbow drawn in his hands while he has bolts
class Bow extends Node2D:
	func _draw() -> void:
		var wood := Color(0.45, 0.25, 0.1)
		var light := Color(0.75, 0.5, 0.25)
		draw_line(Vector2(-30, 4), Vector2(34, 4), wood, 10.0)              # stock
		draw_line(Vector2(-30, 2), Vector2(34, 2), light, 4.0)
		draw_arc(Vector2(20, 4), 30.0, -1.2, 1.2, 16, Color(0.3, 0.15, 0.05), 7.0)   # bow limbs
		draw_line(Vector2(31, -24), Vector2(12, 4), Color(0.95, 0.95, 0.85), 2.0)   # string
		draw_line(Vector2(31, 32), Vector2(12, 4), Color(0.95, 0.95, 0.85), 2.0)
		draw_line(Vector2(14, 4), Vector2(52, 4), Color(0.8, 0.8, 0.85), 3.0)       # loaded bolt
		draw_colored_polygon(PackedVector2Array([Vector2(52, -2), Vector2(62, 4), Vector2(52, 10)]), Color(0.85, 0.85, 0.9))
