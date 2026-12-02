extends Area2D
## A crossbow bolt: flies straight, hurts the first enemy it touches, cracks lanterns,
## and stops against walls and platforms.

const SPEED := 24.0 * 96.0
const LIFE := 1.1

var dir := Vector2.RIGHT
var damage := 4
var _t := 0.0
var _done := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | (1 << 2) | (1 << 3)      # world, enemies, lanterns
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(60, 14)
	cs.shape = r
	add_child(cs)
	rotation = dir.angle()
	z_index = 5
	body_entered.connect(_on_body)
	area_entered.connect(_on_area)


func _physics_process(delta: float) -> void:
	if _done:
		return
	position += dir * SPEED * delta
	_t += delta
	if _t > LIFE:
		_finish(false)


func _on_body(b: Node) -> void:
	if _done:
		return
	if b.is_in_group("enemy"):
		if bool(b.get("harmless")):
			return
		b.call("take_hit", damage, global_position - dir * 60.0, dir)
		Game.hitstop(0.03)
		_finish(true)
	elif b is StaticBody2D and dir.y == 0.0:
		_finish(false)          # platforms are one-way from below: bolts shot upward pass through


func _on_area(a: Area2D) -> void:
	if _done or not a.has_meta("prop"):
		return
	var p: Node = a.get_meta("prop")
	if p.has_method("take_hit") and bool(p.call("take_hit", damage, global_position - dir * 60.0, dir)):
		_finish(true)


func _finish(hit: bool) -> void:
	_done = true
	set_deferred("monitoring", false)
	get_tree().call_group("flutte_fx", "spawn", "stars" if hit else "puff", global_position)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.12)
	tw.tween_callback(queue_free)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_line(Vector2(-34, 0), Vector2(26, 0), Color(0.4, 0.22, 0.08), 6.0)
	draw_line(Vector2(-34, -1), Vector2(26, -1), Color(0.85, 0.6, 0.3), 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(24, -8), Vector2(40, 0), Vector2(24, 8)]), Color(0.85, 0.88, 0.95))
	draw_colored_polygon(PackedVector2Array([Vector2(-34, 0), Vector2(-44, -10), Vector2(-26, 0)]), Color(1.0, 0.35, 0.3))
	draw_colored_polygon(PackedVector2Array([Vector2(-34, 0), Vector2(-44, 10), Vector2(-26, 0)]), Color(1.0, 0.35, 0.3))
