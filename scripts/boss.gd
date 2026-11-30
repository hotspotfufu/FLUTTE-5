extends CharacterBody2D
## Claus the Bear - the final boss, with his own animations.
## Moves: charge across the arena (stuns himself on the wall), leap + slam that sends
## shockwaves along the floor (jump them!), and a close-range claw swipe.
## Below half health he gets faster and slams twice.

signal defeated
signal health_changed(hp, max_hp)

const M := 96.0
const MAX_HP := 90
const ART := 96.0 / 60.0

var hp := MAX_HP
var contact_damage := 15
var harmless := false
var facing := -1
var active := false
var arena := Rect2()

var _art: Node2D
var _state := "sleep"
var _state_t := 0.0
var _t := 0.0
var _flash := 0.0
var _player: Node2D
var _claw: Area2D
var _slams := 0
var _dead := false
var _target_x := 0.0


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("boss")
	collision_layer = 1 << 2
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(210, 290)
	cs.shape = r
	cs.position = Vector2(0, -145)
	add_child(cs)
	_art = load("res://scripts/sprite_anim.gd").new()
	_art.character = "bear"
	_art.scale = Vector2.ONE * ART
	add_child(_art)
	_claw = Area2D.new()
	_claw.collision_layer = 1 << 3
	_claw.collision_mask = 0
	_claw.add_to_group("harm")
	_claw.set_meta("damage", 20)
	_claw.monitorable = false
	var acs := CollisionShape2D.new()
	var ar := RectangleShape2D.new()
	ar.size = Vector2(260, 240)
	acs.shape = ar
	acs.position = Vector2(170, -130)
	_claw.add_child(acs)
	add_child(_claw)


func wake() -> void:
	active = true
	_go("roar")
	_art.play("roar", true)
	Game.sfx("boss", 1.0, 0.0)
	Game.shake(22.0)


func _go(s: String) -> void:
	_state = s
	_state_t = 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta * 6.0)
	_state_t += delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	velocity.y = minf(velocity.y + 36.0 * M * delta, 20.0 * M)
	var angry := hp <= MAX_HP / 2
	var spd := 1.25 if angry else 1.0
	if _dead or not active or _player == null:
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * M * delta)
		move_and_slide()
		_anim()
		return
	var dx := _player.global_position.x - global_position.x

	match _state:
		"roar":
			velocity.x = 0.0
			if _state_t > 1.2:
				_go("think")
		"think":
			velocity.x = move_toward(velocity.x, 0.0, 30.0 * M * delta)
			facing = int(signf(dx)) if absf(dx) > 10.0 else facing
			if _state_t > 0.6 / spd:
				var r := randf()
				if absf(dx) < 3.2 * M and r < 0.6:
					_go("swipe_wind")
					_art.play("swipe", true)
				elif r < 0.5:
					_go("charge_wind")
				else:
					_slams = 2 if angry else 1
					_go("leap_wind")
		"charge_wind":
			velocity.x = -facing * 0.5 * M
			if _state_t > 0.55 / spd:
				_go("charge")
		"charge":
			velocity.x = facing * 9.5 * M * spd
			if randf() < 0.35:
				get_tree().call_group("flutte_fx", "spawn", "puff", global_position + Vector2(-facing * 90, 0))
			if (is_on_wall() or global_position.x < arena.position.x + 130 or global_position.x > arena.end.x - 130) and _state_t > 0.15:
				Game.shake(20.0)
				Game.sfx("boss", 1.4, -2.0)
				velocity.x = -facing * 3.0 * M
				velocity.y = -5.0 * M
				_go("stunned")
			elif _state_t > 2.6:
				_go("think")
		"stunned":
			velocity.x = move_toward(velocity.x, 0.0, 15.0 * M * delta)
			if _state_t > 1.4:
				_go("think")
		"leap_wind":
			velocity.x = 0.0
			if _state_t > 0.45 / spd:
				_target_x = clampf(_player.global_position.x, arena.position.x + 200, arena.end.x - 200)
				velocity.y = -17.0 * M
				_art.play("slam", true)
				_go("leap")
		"leap":
			velocity.x = clampf((_target_x - global_position.x) * 2.4, -10.0 * M, 10.0 * M)
			if _state_t > 0.15 and is_on_floor():
				_slam()
				_slams -= 1
				_go("leap_wind" if _slams > 0 else "recover")
		"recover":
			velocity.x = 0.0
			if _state_t > 0.9 / spd:
				_go("think")
		"swipe_wind":
			velocity.x = 0.0
			facing = int(signf(dx)) if absf(dx) > 10.0 else facing
			if _state_t > 0.35 / spd:
				_go("swipe")
				_claw.scale.x = float(facing)
				_claw.set_deferred("monitorable", true)
				velocity.x = facing * 4.0 * M
				Game.sfx("slash", 0.6, -2.0)
		"swipe":
			velocity.x = move_toward(velocity.x, 0.0, 16.0 * M * delta)
			if _state_t > 0.22:
				_claw.set_deferred("monitorable", false)
			if _state_t > 0.65:
				_go("think")
	move_and_slide()
	_anim()


func _anim() -> void:
	_art.facing = facing
	_art.flash = _flash
	_art.tint = Color(1.0, 0.82, 0.82) if hp <= MAX_HP / 2 and not _dead else Color.WHITE
	if _dead:
		_art.play("defeat")
		return
	match _state:
		"charge":
			_art.play("run")
		"charge_wind", "recover", "think", "sleep":
			_art.play("idle")
		"stunned":
			_art.play("hurt")
		"leap_wind", "leap":
			_art.play("slam")
		"swipe_wind", "swipe":
			_art.play("swipe")
		"roar":
			_art.play("roar")


func _slam() -> void:
	Game.shake(26.0)
	Game.sfx("boss", 0.8, 0.0)
	get_tree().call_group("flutte_fx", "spawn", "shock", global_position)
	for dir in [-1, 1]:
		var w := Shockwave.new()
		w.dir = dir
		w.position = position + Vector2(dir * 110, 0)
		w.limit = arena
		get_parent().add_child(w)


func take_hit(dmg: int, _from: Vector2, _dir: Vector2) -> bool:
	if _dead or not active:
		return false
	hp -= dmg
	_flash = 1.0
	health_changed.emit(hp, MAX_HP)
	get_tree().call_group("flutte_fx", "spawn", "hit", global_position + Vector2(0, -170), {"color": Color(1.0, 0.7, 0.35)})
	Game.sfx("hit", 0.8, -3.0)
	if hp <= 0:
		_die()
	return true


func _die() -> void:
	_dead = true
	active = false
	harmless = true
	_claw.set_deferred("monitorable", false)
	Game.hitstop(0.5, 0.05)
	Game.shake(30.0)
	Game.sfx("kill", 0.6, 0.0)
	for i in 5:
		get_tree().call_group("flutte_fx", "spawn", "kill", global_position + Vector2(randf_range(-120, 120), randf_range(-280, -40)), {"color": Color(1.0, 0.75, 0.4)})
	get_tree().call_group("flutte_level", "drop_bamboo", global_position + Vector2(0, -150), 10)
	defeated.emit()
	var tw := create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(self, "modulate:a", 0.0, 1.0)
	tw.tween_callback(queue_free)


## a wave of force that rolls along the floor after a slam
class Shockwave extends Area2D:
	var dir := 1
	var limit := Rect2()
	var _t := 0.0

	func _ready() -> void:
		collision_layer = 1 << 3
		collision_mask = 0
		add_to_group("harm")
		set_meta("damage", 15)
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(80, 90)
		cs.shape = r
		cs.position = Vector2(0, -45)
		add_child(cs)
		z_index = 5

	func _physics_process(delta: float) -> void:
		_t += delta
		position.x += dir * 9.0 * 96.0 * delta
		if position.x < limit.position.x or position.x > limit.end.x or _t > 2.2:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var flick := sin(_t * 40.0) * 8.0
		draw_colored_polygon(PackedVector2Array([Vector2(-46, 0), Vector2(-14 * dir, -110 + flick), Vector2(10 * dir, -56), Vector2(40, 0)]), Color(1.0, 0.85, 0.45, 0.85))
		draw_colored_polygon(PackedVector2Array([Vector2(-28, 0), Vector2(-6 * dir, -70 + flick), Vector2(24, 0)]), Color(1, 1, 1, 0.95))
