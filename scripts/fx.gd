extends Node2D
## Bright, bubbly effects for FLUTTE (group "flutte_fx").
## spawn(kind, position, options): slash arcs, Kirby-style star bursts, puffs,
## bubbles, splashes, afterimages, heal sparkles...

const STAR_COLS := [Color(1.0, 0.92, 0.35), Color(1.0, 1.0, 1.0), Color(1.0, 0.6, 0.75), Color(0.6, 0.95, 1.0)]


func _ready() -> void:
	add_to_group("flutte_fx")
	z_index = 20


func spawn(kind: String, at: Vector2, opts: Dictionary = {}) -> void:
	match kind:
		"slash":
			var s := Slash.new()
			s.kind = str(opts.get("kind", "side"))
			s.facing = int(opts.get("facing", 1))
			s.position = at
			s.follow = opts.get("follow", null)
			add_child(s)
		"afterimage":
			var p := get_tree().get_first_node_in_group("player")
			if p == null:
				return
			var art: Node2D = p.get("art")
			var src: Sprite2D = art.get_child(0)
			var ghost := Sprite2D.new()
			ghost.texture = src.texture
			ghost.region_enabled = true
			ghost.region_rect = src.region_rect
			ghost.centered = false
			ghost.position = src.position
			var holder := Node2D.new()
			holder.position = at
			holder.scale = art.scale
			holder.rotation = art.rotation
			holder.add_child(ghost)
			holder.modulate = Color(1.0, 0.7, 0.9, 0.5)
			holder.z_index = -1
			add_child(holder)
			var tw := holder.create_tween()
			tw.tween_property(holder, "modulate:a", 0.0, 0.22)
			tw.tween_callback(holder.queue_free)
		_:
			var b := Burst.new()
			b.position = at
			b.setup(kind, opts)
			add_child(b)


## a bright crescent that sweeps along the staff's path (or a ring for the tail spin)
class Slash extends Node2D:
	var kind := "side"
	var facing := 1
	var follow = null
	var k := 0.0
	const LIFE := 0.2

	func _process(delta: float) -> void:
		k += delta / LIFE
		if follow != null and is_instance_valid(follow):
			position = follow.global_position
		if k >= 1.0:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var center := Vector2(facing * 40, -95)
		var a0 := -1.9
		var a1 := 0.9
		var r := 150.0
		var col_core := Color(1.0, 1.0, 0.95)
		var col_edge := Color(0.6, 1.0, 0.45)
		match kind:
			"up":
				center = Vector2(facing * 10, -150)
				a0 = 0.4 - PI
				a1 = 0.1
				r = 140.0
			"tail", "pogo":
				center = Vector2(0, -80) if kind == "tail" else Vector2(0, -40)
				a0 = -PI * 0.5
				a1 = a0 + TAU * 0.95
				r = 150.0 if kind == "tail" else 130.0
				col_edge = Color(1.0, 0.75, 0.4)
		if facing < 0 and kind != "tail" and kind != "pogo":
			var t0 := PI - a1
			a1 = PI - a0
			a0 = t0
		var sweep := clampf(k * 2.0, 0.0, 1.0)
		var fade := clampf(1.0 - (k - 0.4) / 0.6, 0.0, 1.0)
		var end_a := lerpf(a0, a1, sweep)
		if absf(end_a - a0) < 0.03:
			return
		var n := 26
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		var mid := PackedVector2Array()
		for i in n + 1:
			var u := float(i) / n
			var a := lerpf(a0, end_a, u)
			var thick := sin(u * PI) * 46.0 + 4.0
			var rr := r * (1.0 + k * 0.1)
			var d := Vector2(cos(a), sin(a))
			outer.append(center + d * rr)
			mid.append(center + d * (rr - thick * 0.35))
			inner.append(center + d * (rr - thick))
		for i in n:
			draw_colored_polygon(PackedVector2Array([outer[i], outer[i + 1], mid[i + 1], mid[i]]), Color(col_core, 0.95 * fade))
			draw_colored_polygon(PackedVector2Array([mid[i], mid[i + 1], inner[i + 1], inner[i]]), Color(col_edge, 0.75 * fade))
		var tip := outer[n]
		for i in 3:
			var off := Vector2(cos(i * 2.1 + k * 9.0), sin(i * 2.1 + k * 9.0)) * (10.0 + i * 6.0)
			Burst.star(self, tip + off, 7.0 - i * 1.5, Color(1, 1, 0.8, fade), k * 4.0)


## generic particle burst
class Burst extends Node2D:
	var parts: Array = []        # [pos, vel, life, max_life, size, color, shape, grav, spin]
	var flash_r := 0.0
	var flash_life := 0.0
	var flash_t := 0.0
	var flash_col := Color.WHITE
	var ring := false

	static func star(ci: CanvasItem, c: Vector2, r: float, col: Color, rot: float) -> void:
		var p := PackedVector2Array()
		for i in 10:
			var a := rot + TAU * i / 10.0 - PI * 0.5
			var rr := r if i % 2 == 0 else r * 0.45
			p.append(c + Vector2(cos(a), sin(a)) * rr)
		ci.draw_colored_polygon(p, col)

	func setup(kind: String, opts: Dictionary) -> void:
		var col: Color = opts.get("color", Color.WHITE)
		match kind:
			"puff":
				for i in 7:
					_add(Vector2(randf_range(-18, 18), randf_range(-8, 0)), Vector2(randf_range(-220, 220), randf_range(-120, -30)), randf_range(0.3, 0.5), randf_range(10, 18), Color(1, 1, 1, 0.8), 0, -150.0)
			"ring":
				ring = true
				flash_r = 90.0
				flash_life = 0.28
				flash_col = Color(1, 1, 1, 0.9)
				for i in 5:
					_add(Vector2.ZERO, Vector2.from_angle(PI * 0.25 + i * PI * 0.125) * 260.0, 0.3, 8.0, STAR_COLS[i % 4], 2, 0.0)
			"stars":
				for i in 6:
					_add(Vector2.ZERO, Vector2.from_angle(randf() * TAU) * randf_range(250, 500), 0.35, randf_range(8, 13), STAR_COLS[i % 4], 2, 900.0)
			"hit":
				flash_r = 60.0
				flash_life = 0.08
				for i in 7:
					_add(Vector2.ZERO, Vector2.from_angle(randf() * TAU) * randf_range(350, 750), randf_range(0.3, 0.5), randf_range(9, 15), STAR_COLS[i % 4], 2, 1200.0)
				for i in 5:
					_add(Vector2.ZERO, Vector2.from_angle(randf() * TAU) * randf_range(200, 400), 0.3, randf_range(6, 10), col, 0, 800.0)
			"kill":
				flash_r = 120.0
				flash_life = 0.16
				flash_col = Color(1, 1, 0.9)
				for i in 16:
					_add(Vector2.ZERO, Vector2.from_angle(TAU * i / 16.0 + randf() * 0.2) * randf_range(450, 900), randf_range(0.4, 0.75), randf_range(11, 20), STAR_COLS[i % 4], 2, 1400.0)
				for i in 8:
					_add(Vector2(randf_range(-30, 30), randf_range(-30, 30)), Vector2(randf_range(-200, 200), randf_range(-300, -60)), randf_range(0.4, 0.7), randf_range(16, 26), Color(1, 1, 1, 0.85), 0, -100.0)
			"hurt_burst":
				flash_r = 90.0
				flash_life = 0.12
				flash_col = Color(1.0, 0.85, 0.85)
				for i in 10:
					_add(Vector2.ZERO, Vector2.from_angle(randf() * TAU) * randf_range(350, 750), randf_range(0.3, 0.55), randf_range(8, 13), [Color(1, 0.35, 0.35), Color(1, 1, 1), Color(1, 0.8, 0.3)][i % 3], 2, 1300.0)
			"heal_burst":
				ring = true
				flash_r = 150.0
				flash_life = 0.45
				flash_col = Color(0.7, 1.0, 0.5, 0.95)
				for i in 16:
					_add(Vector2(randf_range(-40, 40), randf_range(-40, 40)), Vector2(randf_range(-120, 120), randf_range(-420, -160)), randf_range(0.5, 0.9), randf_range(7, 12), [Color(0.7, 1.0, 0.5), Color(1, 1, 0.7)][i % 2], 2, -200.0)
			"heal_spark":
				_add(Vector2.ZERO, Vector2(randf_range(-20, 20), randf_range(-200, -100)), 0.5, randf_range(5, 8), Color(0.75, 1.0, 0.55, 0.95), 2, 0.0)
			"pickup":
				for i in 6:
					_add(Vector2.ZERO, Vector2.from_angle(randf() * TAU) * 220.0, 0.35, 8.0, [Color(0.6, 1.0, 0.4), Color(1, 1, 0.6)][i % 2], 2, 0.0)
			"bubbles":
				for i in 5:
					_add(Vector2(randf_range(-30, 30), randf_range(-20, 20)), Vector2(randf_range(-60, 60), randf_range(-220, -90)), randf_range(0.6, 1.0), randf_range(5, 11), Color(0.85, 0.97, 1.0, 0.85), 3, -80.0)
			"bubble":
				_add(Vector2.ZERO, Vector2(randf_range(-20, 20), -140), 1.2, randf_range(4, 8), Color(0.85, 0.97, 1.0, 0.8), 3, -40.0)
			"splash":
				for i in 14:
					_add(Vector2(randf_range(-40, 40), 0), Vector2(randf_range(-260, 260), randf_range(-700, -300)), randf_range(0.4, 0.7), randf_range(6, 12), Color(0.8, 0.95, 1.0, 0.9), 0, 2200.0)
			"shock":
				flash_r = 70.0
				flash_life = 0.22
				flash_col = Color(1.0, 0.85, 0.5, 0.9)
				for i in 12:
					_add(Vector2(randf_range(-40, 40), 0), Vector2(randf_range(-320, 320), randf_range(-640, -260)), randf_range(0.35, 0.6), randf_range(10, 16), Color(0.75, 0.6, 0.45), 0, 2200.0)
			"lantern_break":
				flash_r = 90.0
				flash_life = 0.15
				flash_col = Color(1.0, 0.8, 0.4)
				for i in 12:
					_add(Vector2.ZERO, Vector2.from_angle(randf() * TAU) * randf_range(250, 600), randf_range(0.4, 0.7), randf_range(8, 14), [Color(1, 0.3, 0.2), Color(1, 0.85, 0.3)][i % 2], 2, 1200.0)

	func _add(p: Vector2, v: Vector2, life: float, size: float, col: Color, shape: int, grav: float) -> void:
		parts.append([p, v, life, life, size, col, shape, grav, randf() * TAU])

	func _process(delta: float) -> void:
		flash_t += delta
		var alive := flash_t < flash_life
		for p in parts:
			p[2] -= delta
			if p[2] > 0.0:
				alive = true
				p[1].y += p[7] * delta
				p[1] *= 1.0 - minf(1.0, delta * 2.2)
				p[0] += p[1] * delta
				p[8] += delta * 6.0
		if not alive:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		if flash_t < flash_life:
			var k := flash_t / flash_life
			if ring:
				draw_arc(Vector2.ZERO, flash_r * (0.4 + k), 0, TAU, 40, Color(flash_col, flash_col.a * (1.0 - k)), 7.0 * (1.0 - k) + 1.0, true)
			else:
				draw_circle(Vector2.ZERO, flash_r * (0.6 + 0.6 * k), Color(flash_col, 0.85 * (1.0 - k)))
		for p in parts:
			if p[2] <= 0.0:
				continue
			var a := clampf(p[2] / p[3], 0.0, 1.0)
			var c: Color = p[5]
			c.a *= minf(1.0, a * 1.6)
			var sz: float = p[4] * (0.5 + 0.5 * a)
			match int(p[6]):
				2:
					star(self, p[0], sz, c, p[8])
				3:
					draw_arc(p[0], sz, 0, TAU, 14, c, 2.0, true)
					draw_circle(p[0] + Vector2(-sz * 0.3, -sz * 0.3), sz * 0.25, Color(1, 1, 1, c.a))
				_:
					draw_circle(p[0], sz, c)
