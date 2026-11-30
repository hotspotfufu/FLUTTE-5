extends Camera2D
## Kirby-style follow camera (group "flutte_camera"):
##   * looks ahead ~18% of the screen in the direction Flute faces
##   * the ground he stands on sits ~28% up from the bottom of the screen
##   * ignores normal jumps; moves up/down when he lands higher/lower or goes far
##   * never shows past the edges of the level painting
##   * shakes on big hits

## Kirby: Return to Dream Land Deluxe framing (measured from gameplay footage)
const FEET_AT := 0.61        # Flute's feet sit 61% down the screen (ground + dirt fill the bottom ~40%)
const LEAD := 0.15           # he stays ~35% from the side he's leaving: more room ahead
const BASE_ZOOM := 1.0       # Flute is ~18% of the screen height, like Kirby
const DEAD_ZONE := 0.18      # ignore jumps; re-centre on landing or big climbs/falls

var target: Node2D
var bounds := Rect2()
var _lead := 0.0
var _shake := 0.0
var _focus := Vector2.ZERO
var _focus_y := 0.0


func _ready() -> void:
	add_to_group("flutte_camera")
	ignore_rotation = true


func add_shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func _view() -> Vector2:
	return get_viewport_rect().size / zoom


func snap() -> void:
	if target:
		var v := _view()
		_focus_y = target.global_position.y - v.y * (FEET_AT - 0.5)
		_focus = Vector2(target.global_position.x, _focus_y)
		global_position = _clamp(_focus)


func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	# never show past the painting: zoom in a little if the screen is wider than the stage
	if bounds.size != Vector2.ZERO:
		var vp := get_viewport_rect().size
		var z := maxf(BASE_ZOOM, maxf(vp.x / bounds.size.x, vp.y / bounds.size.y))
		zoom = Vector2(z, z)
	var v := _view()
	var facing := float(target.get("facing"))
	_lead = move_toward(_lead, facing * v.x * LEAD, v.x * LEAD * 2.5 * delta)
	var want_y := target.global_position.y - v.y * (FEET_AT - 0.5)
	var on_floor: bool = target.call("is_on_floor")
	var vel: Vector2 = target.get("velocity")
	var swimming: bool = bool(target.get("water_mode")) or target.global_position.y - 60.0 > float(target.get("water_surface"))
	if on_floor or swimming or absf(want_y - _focus_y) > v.y * DEAD_ZONE or vel.y > 1400.0:
		_focus_y = want_y
	_focus.x = lerpf(_focus.x, target.global_position.x + _lead, minf(1.0, delta * 5.5))
	_focus.y = lerpf(_focus.y, _focus_y, minf(1.0, delta * 4.0))
	var p := _clamp(_focus)
	_shake = maxf(0.0, _shake - delta * 45.0)
	if _shake > 0.0:
		p += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	global_position = p


func _clamp(p: Vector2) -> Vector2:
	if bounds.size == Vector2.ZERO:
		return p
	var half := _view() * 0.5
	var x := clampf(p.x, bounds.position.x + half.x, maxf(bounds.position.x + half.x, bounds.end.x - half.x))
	# if the screen is taller than the painting, show the painting at the top
	var y := clampf(p.y, bounds.position.y + half.y, maxf(bounds.position.y + half.y, bounds.end.y - half.y))
	return Vector2(x, y)
