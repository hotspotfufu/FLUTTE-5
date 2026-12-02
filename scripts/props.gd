extends Node2D
## Level props:
##   "lantern" - your red 福 lantern; sways when struck, cracks, bursts open and drops bamboo
##   "bamboo"  - a glowing bamboo stick to collect (pulled toward Flute when he's close)
##   "goal"    - the bamboo gate at the end of a level
##   "crossbow" - a weapon pick-up: Flute's STAFF button shoots bolts until they run out
##   "catapult" - the bamboo catapult (from the 3D model) at the end of level 1:
##               walk into it and it flings Flute up to the sky level

var kind := "bamboo"
var bob_phase := 0.0
var next_level := -1

var _t := 0.0
var _hits := 0
var _swing := 0.0
var _swing_v := 0.0
var _sprite: Sprite2D
var _area: Area2D
var _collected := false
var _vel := Vector2.ZERO
var _glow: Sprite2D
var _broken := false
var _break_t := 0.0

const LANTERN_HP := 3
const CROSSBOW_BOLTS := 12
const CATAPULT_W := 3.8 * 96.0       # on-screen width of the catapult


func _ready() -> void:
	_t = bob_phase
	_area = Area2D.new()
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	cs.shape = r
	_area.add_child(cs)
	add_child(_area)
	match kind:
		"lantern":
			_sprite = Sprite2D.new()
			_sprite.texture = load("res://art/ui/lantern.png")
			_sprite.region_enabled = true
			_sprite.offset = Vector2(0, 60)
			_sprite.scale = Vector2(1.1, 1.1)
			add_child(_sprite)
			_frame(0)
			r.size = Vector2(110, 140)
			cs.position = Vector2(0, 70)
			_area.collision_layer = 1 << 3        # the staff can reach it
			_area.collision_mask = 0
			_area.set_meta("prop", self)
		"bamboo":
			r.size = Vector2(70, 90)
			_area.collision_layer = 0
			_area.collision_mask = 1 << 1
			_area.body_entered.connect(_collect)
			var add := CanvasItemMaterial.new()
			add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			_glow = Sprite2D.new()
			_glow.texture = glow_texture()
			_glow.material = add
			_glow.modulate = Color(0.7, 1.0, 0.4, 0.45)
			_glow.scale = Vector2(0.7, 0.7)
			add_child(_glow)
		"goal":
			r.size = Vector2(160, 300)
			cs.position = Vector2(0, -150)
			_area.collision_layer = 0
			_area.collision_mask = 1 << 1
			_area.body_entered.connect(_on_goal)
		"crossbow":
			r.size = Vector2(110, 110)
			_area.collision_layer = 0
			_area.collision_mask = 1 << 1
			_area.body_entered.connect(_grab_crossbow)
			var add2 := CanvasItemMaterial.new()
			add2.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			_glow = Sprite2D.new()
			_glow.texture = glow_texture()
			_glow.material = add2
			_glow.modulate = Color(1.0, 0.85, 0.4, 0.5)
			_glow.scale = Vector2(1.2, 1.2)
			add_child(_glow)
		"catapult":
			# picture rendered from the catapult .glb; this node sits where its wheels touch the ground
			_sprite = Sprite2D.new()
			_sprite.texture = load("res://art/props/catapult.png")
			var k := CATAPULT_W / float(_sprite.texture.get_width())
			_sprite.scale = Vector2(k, k)
			_sprite.centered = false
			_sprite.offset = Vector2(-_sprite.texture.get_width() * 0.5, -_sprite.texture.get_height())
			_sprite.z_index = -5
			add_child(_sprite)
			var h := _sprite.texture.get_height() * k
			r.size = Vector2(CATAPULT_W * 0.8, h * 0.9)
			cs.position = Vector2(-CATAPULT_W * 0.05, -h * 0.45)
			_area.collision_layer = 0
			_area.collision_mask = 1 << 1
			_area.body_entered.connect(_on_catapult)


static func glow_texture() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t


func _frame(i: int) -> void:
	_sprite.region_rect = Rect2((i % 8) * 144, (i / 8) * 154, 144, 154)


func _process(delta: float) -> void:
	_t += delta
	match kind:
		"lantern":
			_swing_v += (-_swing * 30.0 - _swing_v * 1.8) * delta
			_swing += _swing_v * delta
			rotation = _swing * 0.5 + sin(_t * 1.4) * 0.03
			if _broken:
				_break_t += delta
				_frame(mini(10, 8 + int(_break_t * 10.0)))
				modulate.a = clampf(1.0 - (_break_t - 0.3) * 3.0, 0.0, 1.0)
				if _break_t > 0.7:
					queue_free()
			elif _hits == 0:
				_frame(int(_t * 3.0) % 2)
			else:
				_frame(clampi(2 + (_hits - 1) * 3 + int(_t * 4.0) % 2, 2, 7))
		"bamboo":
			if not _collected:
				var p := get_tree().get_first_node_in_group("player") as Node2D
				if p:
					var to := p.global_position + Vector2(0, -90) - global_position
					if to.length() < 220.0:
						_vel = _vel.move_toward(to.normalized() * 900.0, 4000.0 * delta)
						position += _vel * delta
			queue_redraw()
		"goal", "crossbow":
			queue_redraw()


## lanterns: the staff swings them, three hits burst them open
func take_hit(_d: int, from: Vector2, _dir: Vector2) -> bool:
	if _broken:
		return false
	_swing_v += signf(global_position.x - from.x) * 7.0
	_hits += 1
	Game.sfx("hit", 1.4, -8.0)
	if _hits >= LANTERN_HP:
		_broken = true
		get_tree().call_group("flutte_fx", "spawn", "lantern_break", global_position + Vector2(0, 70))
		get_tree().call_group("flutte_level", "drop_bamboo", global_position + Vector2(0, 70), 5)
		Game.sfx("kill", 1.5, -6.0)
		_area.set_deferred("collision_layer", 0)
	return true


func _collect(body: Node) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	Game.add_bamboo(1)
	Game.sfx("pickup", randf_range(0.95, 1.15), -12.0)
	get_tree().call_group("flutte_fx", "spawn", "pickup", global_position)
	queue_free()


func _grab_crossbow(body: Node) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	body.call("give_crossbow", CROSSBOW_BOLTS)
	Game.sfx("pickup", 0.8, -6.0)
	get_tree().call_group("flutte_fx", "spawn", "kill", global_position, {"color": Color(1, 0.85, 0.4)})
	get_tree().call_group("flutte_level", "toast", "CROSSBOW!  STAFF shoots bolts (hold Up to aim up)")
	queue_free()


func _on_catapult(body: Node) -> void:
	if not body.is_in_group("player") or bool(body.get("dead")):
		return
	_area.set_deferred("monitoring", false)
	get_tree().call_group("flutte_level", "launch_catapult", self)


## where Flute sits before he is flung (the woven basket at the end of the arm)
func basket_pos() -> Vector2:
	var k := CATAPULT_W / float(_sprite.texture.get_width())
	var w := _sprite.texture.get_width() * k
	var h := _sprite.texture.get_height() * k
	return global_position + Vector2(-w * 0.34, -h * 0.78)


## the arm snaps: a quick jolt of the whole catapult
func fire() -> void:
	var tw := create_tween()
	tw.tween_property(_sprite, "rotation", 0.12, 0.08)
	tw.tween_property(_sprite, "rotation", -0.05, 0.12)
	tw.tween_property(_sprite, "rotation", 0.0, 0.2)
	get_tree().call_group("flutte_fx", "spawn", "puff", global_position + Vector2(-60, -20))


func _on_goal(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	_area.set_deferred("monitoring", false)
	get_tree().call_group("flutte_level", "reach_goal")


func _draw() -> void:
	match kind:
		"crossbow":
			# a crossbow spinning slowly in a golden glow
			var bob := sin(_t * 2.5) * 8.0
			draw_set_transform(Vector2(0, bob), sin(_t * 1.5) * 0.25, Vector2(1.6, 1.6))
			draw_line(Vector2(-30, 0), Vector2(30, 0), Color(0.35, 0.18, 0.06), 12.0)
			draw_line(Vector2(-30, -2), Vector2(30, -2), Color(0.8, 0.55, 0.25), 5.0)
			draw_arc(Vector2(14, 0), 30.0, -1.2, 1.2, 16, Color(0.3, 0.15, 0.05), 8.0)
			draw_line(Vector2(25, -28), Vector2(4, 0), Color(1, 1, 0.9), 2.5)
			draw_line(Vector2(25, 28), Vector2(4, 0), Color(1, 1, 0.9), 2.5)
			draw_line(Vector2(4, 0), Vector2(46, 0), Color(0.85, 0.85, 0.9), 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(46, -6), Vector2(58, 0), Vector2(46, 6)]), Color(0.9, 0.9, 0.95))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if _glow:
				_glow.position = Vector2(0, bob)
		"bamboo":
			var bob := sin(_t * 3.0) * 6.0
			var a := Vector2(-8, 26 + bob).rotated(0.35)
			var b := Vector2(8, -26 + bob).rotated(0.35)
			draw_line(a, b, Color(0.15, 0.3, 0.08), 15.0)
			draw_line(a, b, Color(0.55, 0.85, 0.25), 10.0)
			draw_line(a.lerp(b, 0.5) + Vector2(-6, 0), a.lerp(b, 0.5) + Vector2(6, 0), Color(0.3, 0.55, 0.12), 3.0)
			draw_line(a + Vector2(3, -6), b + Vector2(3, 6), Color(0.85, 1.0, 0.6, 0.8), 2.5)
		"goal":
			# a bamboo gate with a glowing doorway and a little flag
			var glow := 0.5 + 0.2 * sin(_t * 3.0)
			draw_rect(Rect2(-70, -300, 140, 300), Color(1.0, 0.95, 0.7, 0.35 * glow))
			draw_circle(Vector2(0, -170), 90.0, Color(1.0, 1.0, 0.8, 0.25 * glow))
			for x in [-85.0, 85.0]:
				draw_rect(Rect2(x - 14, -330, 28, 330), Color(0.2, 0.35, 0.1))
				draw_rect(Rect2(x - 10, -330, 20, 330), Color(0.55, 0.8, 0.25))
				for k in 4:
					draw_rect(Rect2(x - 12, -300 + k * 80, 24, 6), Color(0.35, 0.55, 0.15))
			draw_rect(Rect2(-120, -350, 240, 30), Color(0.2, 0.35, 0.1))
			draw_rect(Rect2(-116, -346, 232, 22), Color(0.6, 0.85, 0.3))
			draw_rect(Rect2(-110, -310, 220, 16), Color(0.85, 0.2, 0.2))
			var f := ThemeDB.fallback_font
			draw_string(f, Vector2(-52, -360), "GOAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(1, 1, 0.85))
			for k in 6:
				var y := fmod(_t * 80.0 + k * 50.0, 280.0)
				Burst_star(Vector2(sin(k * 2.3 + _t) * 50.0, -y), 6.0, Color(1, 1, 0.7, 1.0 - y / 280.0))


func Burst_star(c: Vector2, r: float, col: Color) -> void:
	var p := PackedVector2Array()
	for i in 10:
		var a := _t * 2.0 + TAU * i / 10.0
		var rr := r if i % 2 == 0 else r * 0.45
		p.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(p, col)
