extends CharacterBody2D
## FLUTTE enemies, using their own animations (sprite sheets from the 3D models):
##   "snail"   crawls; when Flute is ahead it pulls into its shell and rolls at him
##   "spider"  patrols, runs at Flute, then rears up and lunges
##   "ninja"   walks up, raises his blade, slashes; hops onto ledges
##   "floater" drifts through the air and swoops toward Flute
## Hits: white flash, knockback, star burst. Defeat: animation, stars, bamboo drop.

const M := 96.0
const ART := 96.0 / 82.0

var kind := "snail"
var role := ""
var hp := 4
var contact_damage := 10
var harmless := false
var facing := -1
var bound_min := Vector2(-INF, -INF)    # floaters stay inside this box
var bound_max := Vector2(INF, INF)

var _art: Node2D
var _flash := 0.0
var _knock := Vector2.ZERO
var _knock_t := 0.0
var _t := 0.0
var _state := "walk"
var _state_t := 0.0
var _home := Vector2.ZERO
var _player: Node2D
var _awake := false
var _attack_box: Area2D
var _size := Vector2(100, 70)
var _dead := false


func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 1 << 2
	collision_mask = 1
	_home = global_position
	var character := kind
	match kind:
		"snail":
			hp = 4
			contact_damage = 10
			_size = Vector2(110, 72)
		"spider":
			hp = 4
			contact_damage = 12
			_size = Vector2(110, 70)
		"ninja":
			hp = 6
			contact_damage = 12
			_size = Vector2(64, 160)
		"floater":
			hp = 3
			contact_damage = 10
			_size = Vector2(120, 80)
			motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = _size
	cs.shape = r
	cs.position = Vector2(0, -_size.y * 0.5) if kind != "floater" else Vector2.ZERO
	add_child(cs)
	_art = load("res://scripts/sprite_anim.gd").new()
	_art.character = character
	_art.scale = Vector2.ONE * ART
	add_child(_art)
	if kind == "floater":
		_art.position = Vector2(0, 45)       # its sheet is anchored at its lowest point
	if kind == "ninja" or kind == "spider" or kind == "snail":
		_attack_box = Area2D.new()
		_attack_box.collision_layer = 1 << 3
		_attack_box.collision_mask = 0
		_attack_box.add_to_group("harm")
		_attack_box.set_meta("damage", 15 if kind == "ninja" else contact_damage)
		var acs := CollisionShape2D.new()
		var ar := RectangleShape2D.new()
		ar.size = Vector2(170, 130) if kind == "ninja" else Vector2(_size.x + 20, _size.y)
		acs.shape = ar
		acs.position = Vector2(95, -80) if kind == "ninja" else Vector2(0, -_size.y * 0.5)
		_attack_box.add_child(acs)
		_attack_box.monitorable = false
		add_child(_attack_box)
	_t = randf() * 10.0
	if role == "guard":
		_state = "idle"


func _physics_process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta * 6.0)
	if _dead:
		if kind != "floater":
			velocity.y = minf(velocity.y + 30.0 * M * delta, 15.0 * M)
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * M * delta)
		move_and_slide()
		_draw_art()
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
		if _player == null:
			return
	var to_p := _player.global_position - global_position
	if not _awake:
		if absf(to_p.x) < 2200.0:
			_awake = true
		else:
			return
	_state_t += delta

	if _knock_t > 0.0:
		_knock_t -= delta
		velocity = _knock
		_knock = _knock.move_toward(Vector2.ZERO, 40.0 * M * delta)
		if kind != "floater":
			velocity.y += 30.0 * M * delta
		move_and_slide()
		_draw_art()
		return

	match kind:
		"snail":
			_snail(delta, to_p)
		"spider":
			_spider(delta, to_p)
		"floater":
			_floater(delta, to_p)
		"ninja":
			_ninja(delta, to_p)
	_draw_art()


# ---------------------------------------------------------------- behaviours
func _gravity(delta: float) -> void:
	velocity.y = minf(velocity.y + 30.0 * M * delta, 15.0 * M)


func _patrol(delta: float, speed: float) -> void:
	_gravity(delta)
	velocity.x = facing * speed
	move_and_slide()
	if is_on_floor() and (is_on_wall() or not _ground_ahead() or absf(global_position.x - _home.x) > 2.5 * M and signf(global_position.x - _home.x) == facing):
		facing = -facing


func _ground_ahead() -> bool:
	var space := get_world_2d().direct_space_state
	var from := global_position + Vector2(facing * (_size.x * 0.5 + 8), -10)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 60), 1)
	return not space.intersect_ray(q).is_empty()


func _sees(to_p: Vector2, dist: float) -> bool:
	return absf(to_p.y) < 1.6 * M and absf(to_p.x) < dist and signf(to_p.x) == facing


func _snail(delta: float, to_p: Vector2) -> void:
	match _state:
		"walk", "idle":
			_patrol(delta, 0.7 * M)
			if _sees(to_p, 5.5 * M) and _state_t > 1.5 and is_on_floor():
				_go("roll")
				_art.play("roll", true)
		"roll":
			_gravity(delta)
			# pulls in (0.34 s), rolls, then pops back out
			var rolling := _state_t > 0.34 and _state_t < 1.6
			velocity.x = facing * 6.0 * M if rolling else move_toward(velocity.x, 0.0, 20.0 * M * delta)
			_set_attack(rolling)
			move_and_slide()
			if is_on_wall() or (is_on_floor() and not _ground_ahead()):
				facing = -facing
			if _state_t > 2.0:
				_set_attack(false)
				_go("walk")


func _spider(delta: float, to_p: Vector2) -> void:
	match _state:
		"walk", "idle":
			_patrol(delta, 1.3 * M)
			if _sees(to_p, 6.0 * M):
				_go("run")
		"run":
			_gravity(delta)
			facing = int(signf(to_p.x)) if absf(to_p.x) > 10.0 else facing
			velocity.x = facing * 2.8 * M
			if is_on_floor() and not _ground_ahead():
				velocity.x = 0.0
			move_and_slide()
			if absf(to_p.x) < 4.2 * M and absf(to_p.y) < 1.5 * M and _state_t > 0.4:
				_go("crouch")
				_art.play("attack", true)
			elif absf(to_p.x) > 8.0 * M or _state_t > 4.0:
				_go("walk")
		"crouch":
			_gravity(delta)
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * M * delta)
			move_and_slide()
			if _state_t > 0.32:
				_go("leap")
				velocity = Vector2(facing * 7.5 * M, -6.0 * M)
				_set_attack(true)
		"leap":
			_gravity(delta)
			move_and_slide()
			if _state_t > 0.15 and is_on_floor():
				_set_attack(false)
				_go("rest")
		"rest":
			_gravity(delta)
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * M * delta)
			move_and_slide()
			if _state_t > 0.8:
				_go("walk")


func _floater(delta: float, to_p: Vector2) -> void:
	var target := Vector2(sin(_t * 0.7) * 60.0, sin(_t * 2.0) * 40.0)
	var chase := to_p + Vector2(0, -90)
	if chase.length() < 7.0 * M:
		target = chase.normalized() * 2.4 * M
		if absf(to_p.x) > 6.0:
			facing = int(signf(to_p.x))
	else:
		target = (_home - global_position) * 1.5 + target
	velocity = velocity.move_toward(target, 6.0 * M * delta)
	move_and_slide()
	global_position = global_position.clamp(bound_min, bound_max)


func _ninja(delta: float, to_p: Vector2) -> void:
	_gravity(delta)
	var near := absf(to_p.x) < 9.0 * M and absf(to_p.y) < 3.0 * M
	match _state:
		"idle":
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * M * delta)
			if near and absf(to_p.x) < 6.0 * M:
				_go("walk")
		"walk":
			if near:
				facing = int(signf(to_p.x)) if absf(to_p.x) > 8.0 else facing
				velocity.x = move_toward(velocity.x, facing * 2.4 * M, 12.0 * M * delta)
				if is_on_floor() and absf(to_p.x) < 1.9 * M and _state_t > 0.6:
					_go("windup")
					_art.play("attack", true)
				elif is_on_floor() and to_p.y < -1.5 * M and absf(to_p.x) < 3.0 * M and _state_t > 0.8:
					velocity.y = -13.0 * M        # hop up after Flute
					_go("hop")
			else:
				velocity.x = move_toward(velocity.x, 0.0, 12.0 * M * delta)
				if absf(global_position.x - _home.x) > 3.0 * M:
					velocity.x = signf(_home.x - global_position.x) * 1.5 * M
			if is_on_floor() and not _ground_ahead() and _state == "walk":
				velocity.x = 0.0
		"hop":
			if _state_t > 0.2 and is_on_floor():
				_go("walk")
		"windup":
			velocity.x = move_toward(velocity.x, 0.0, 25.0 * M * delta)
			if _state_t > 0.32:
				_go("slash")
				_set_attack(true)
				velocity.x = facing * 3.5 * M
				Game.sfx("slash", 0.8, -8.0)
		"slash":
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * M * delta)
			if _state_t > 0.18:
				_set_attack(false)
			if _state_t > 0.6:
				_go("walk")
	move_and_slide()


func _go(s: String) -> void:
	_state = s
	_state_t = 0.0


func _set_attack(on: bool) -> void:
	if _attack_box:
		_attack_box.scale.x = float(facing)
		_attack_box.set_deferred("monitorable", on)


# ---------------------------------------------------------------- being hit
func take_hit(dmg: int, from: Vector2, dir: Vector2) -> bool:
	if hp <= 0 or _dead:
		return false
	hp -= dmg
	_flash = 1.0
	var push := dir * 6.0 * M
	if dir.y == 0.0:
		push.y = -2.5 * M
	if kind == "floater":
		push *= 1.5
	if kind == "snail" and _state == "roll":
		push *= 0.3              # a rolling shell is hard to stop
	_knock = push
	_knock_t = 0.14
	if kind != "snail" or _state != "roll":
		_go("walk")
		_set_attack(false)
	if signf(from.x - global_position.x) != 0.0 and kind != "floater":
		facing = int(signf(from.x - global_position.x))
	var c := global_position + (Vector2(0, -_size.y * 0.5) if kind != "floater" else Vector2.ZERO)
	get_tree().call_group("flutte_fx", "spawn", "hit", c, {"color": _juice()})
	Game.sfx("hit", randf_range(0.95, 1.2), -4.0)
	if _art.has_anim("hurt"):
		_art.play("hurt", true)
	if hp <= 0:
		_die(c)
	return true


func _die(c: Vector2) -> void:
	_dead = true
	harmless = true
	_set_attack(false)
	collision_layer = 0
	get_tree().call_group("flutte_fx", "spawn", "kill", c, {"color": _juice()})
	Game.sfx("kill", 1.0, -4.0)
	Game.hitstop(0.08)
	Game.shake(9.0)
	get_tree().call_group("flutte_level", "drop_bamboo", c, 3 if kind == "ninja" else 2)
	if _art.has_anim("defeat"):
		_art.play("defeat", true)
	var tw := create_tween()
	tw.tween_interval(0.7)
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.tween_callback(queue_free)


func _juice() -> Color:
	match kind:
		"floater":
			return Color(0.6, 0.95, 1.0)
		"spider":
			return Color(0.8, 0.6, 1.0)
		"ninja":
			return Color(1.0, 0.5, 0.4)
	return Color(1.0, 0.85, 0.45)


# ---------------------------------------------------------------- animation
func _draw_art() -> void:
	_art.facing = facing
	_art.flash = _flash
	if _dead:
		return
	var anim := "idle"
	match kind:
		"snail":
			anim = "roll" if _state == "roll" else ("walk" if absf(velocity.x) > 10.0 else "idle")
		"spider":
			match _state:
				"run":
					anim = "run"
				"crouch", "leap":
					anim = "attack"
				"rest":
					anim = "idle"
				_:
					anim = "walk" if absf(velocity.x) > 10.0 else "idle"
		"ninja":
			match _state:
				"windup", "slash":
					anim = "attack"
				"hop":
					anim = "jump"
				_:
					anim = "run" if absf(velocity.x) > 2.0 * M else ("walk" if absf(velocity.x) > 10.0 else "idle")
		"floater":
			anim = "idle"
			_art.rotation = clampf(velocity.x * 0.0006, -0.3, 0.3)
			_art.scale = Vector2(ART * (1.0 + sin(_t * 6.0) * 0.04) * float(facing), ART * (1.0 - sin(_t * 6.0) * 0.04))
	if _knock_t > 0.0 and _art.has_anim("hurt"):
		anim = "hurt"
	if _art.current != "hurt" or _knock_t <= 0.0:
		_art.play(anim)
