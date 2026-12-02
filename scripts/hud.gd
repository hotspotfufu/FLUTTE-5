extends CanvasLayer
## HUD: Flute's portrait + green health bar (top-left), bamboo counter (top-right),
## level title banner, short messages, and Claus the Bear's health bar.

var _draw_node: Control
var _title: Label
var _sub: Label
var _toast: Label
var _portrait: Texture2D
var _boss_name := ""
var _boss_hp := 0.0
var _boss_shown := 0.0
var _boss_max := 1.0
var _boss_on := false
var _t := 0.0
var _hp_shown := 100.0
var _bamboo_pop := 0.0


func _ready() -> void:
	layer = 10
	_portrait = load("res://art/ui/flutte_portrait.png")
	_draw_node = HudDraw.new()
	_draw_node.hud = self
	_draw_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_draw_node)
	_title = _label(72, Color(1.0, 0.98, 0.9), Color(0.55, 0.15, 0.35))
	_sub = _label(32, Color(1.0, 1.0, 1.0), Color(0.2, 0.25, 0.5))
	_toast = _label(36, Color(1.0, 1.0, 0.85), Color(0.3, 0.2, 0.4))
	for l in [_title, _sub, _toast]:
		l.modulate.a = 0.0
	_place_labels()
	get_viewport().size_changed.connect(_place_labels)
	Game.bamboo_changed.connect(func(): _bamboo_pop = 1.0)
	_hp_shown = Game.health


func _label(size: int, col: Color, outline: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", outline)
	l.add_theme_constant_override("outline_size", 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size = Vector2(1600, 100)
	add_child(l)
	return l


func _place_labels() -> void:
	var s := get_viewport().get_visible_rect().size
	var x := (s.x - 1600.0) * 0.5
	_title.position = Vector2(x, s.y * 0.24)
	_sub.position = Vector2(x, s.y * 0.24 + 95.0)
	_toast.position = Vector2(x, s.y * 0.62)


func area_title(name: String, sub: String) -> void:
	_title.text = name
	_sub.text = sub
	var tw := create_tween()
	tw.tween_interval(0.3)
	tw.tween_property(_title, "modulate:a", 1.0, 0.5)
	tw.parallel().tween_property(_sub, "modulate:a", 1.0, 0.7)
	tw.tween_interval(2.2)
	tw.tween_property(_title, "modulate:a", 0.0, 0.8)
	tw.parallel().tween_property(_sub, "modulate:a", 0.0, 0.8)


func toast(text: String) -> void:
	_toast.text = text
	var tw := create_tween()
	tw.tween_property(_toast, "modulate:a", 1.0, 0.3)
	tw.tween_interval(2.2)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.6)


func boss_bar(name: String, hp: int, max_hp: int) -> void:
	_boss_on = true
	_boss_name = name
	_boss_hp = hp
	_boss_max = max_hp
	if _boss_shown <= 0.0:
		_boss_shown = hp


func boss_bar_hide() -> void:
	_boss_on = false


func _process(delta: float) -> void:
	_t += delta
	_hp_shown = move_toward(_hp_shown, Game.health, delta * 80.0)
	_boss_shown = move_toward(_boss_shown, _boss_hp, delta * 20.0)
	_bamboo_pop = maxf(0.0, _bamboo_pop - delta * 4.0)
	_draw_node.queue_redraw()


class HudDraw extends Control:
	var hud

	func _draw() -> void:
		var h = hud
		var font := ThemeDB.fallback_font
		# portrait in a round frame
		var pc := Vector2(84, 80)
		draw_circle(pc, 62.0, Color(0.35, 0.12, 0.08))
		draw_circle(pc, 57.0, Color(1.0, 0.95, 0.85))
		draw_texture_rect(h._portrait, Rect2(pc - Vector2(54, 54), Vector2(108, 108)), false)
		# segmented green bar with the real number
		var x0 := 150.0
		var y0 := 52.0
		var w := 520.0
		var hh := 48.0
		draw_rect(Rect2(x0 - 4, y0 - 4, w + 8, hh + 8), Color(0.08, 0.1, 0.06), true)
		draw_rect(Rect2(x0, y0, w, hh), Color(0.12, 0.16, 0.1))
		var k: float = clampf(h._hp_shown / float(Game.max_health), 0.0, 1.0)
		var real := clampf(float(Game.health) / float(Game.max_health), 0.0, 1.0)
		if k > real:
			draw_rect(Rect2(x0, y0, w * k, hh), Color(1.0, 0.45, 0.35))
		var green := Color(0.42, 0.85, 0.3) if real > 0.3 else Color(1.0, 0.7, 0.2)
		draw_rect(Rect2(x0, y0, w * real, hh), green)
		draw_rect(Rect2(x0, y0, w * real, hh * 0.35), Color(1, 1, 1, 0.25))
		for i in range(1, 10):
			draw_line(Vector2(x0 + w * i / 10.0, y0 + 4), Vector2(x0 + w * i / 10.0, y0 + hh - 4), Color(0, 0, 0, 0.25), 2.0)
		var txt := "%d / %d" % [Game.health, Game.max_health]
		var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		draw_string_outline(font, Vector2(x0 + (w - tw) * 0.5, y0 + 35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 6, Color(0.1, 0.2, 0.05))
		draw_string(font, Vector2(x0 + (w - tw) * 0.5, y0 + 35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1, 1, 1))
		# bamboo counter (top-right)
		var bx := size.x - 260.0
		var by := 58.0
		var pop: float = 1.0 + h._bamboo_pop * 0.25
		draw_set_transform(Vector2(bx, by), -0.5, Vector2(pop, pop))
		draw_line(Vector2(0, -34), Vector2(0, 34), Color(0.15, 0.3, 0.08), 20.0)
		draw_line(Vector2(0, -34), Vector2(0, 34), Color(0.55, 0.85, 0.25), 13.0)
		draw_line(Vector2(-9, 0), Vector2(9, 0), Color(0.3, 0.55, 0.12), 4.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var bt := "x %d" % Game.bamboo
		draw_string_outline(font, Vector2(bx + 40, by + 18), bt, HORIZONTAL_ALIGNMENT_LEFT, -1, 52, 10, Color(0.45, 0.12, 0.1))
		draw_string(font, Vector2(bx + 40, by + 18), bt, HORIZONTAL_ALIGNMENT_LEFT, -1, 52, Color(1, 0.95, 0.7))
		if Game.bamboo >= Game.HEAL_COST and Game.health < Game.max_health:
			var a: float = 0.6 + 0.4 * sin(h._t * 4.0)
			draw_string_outline(font, Vector2(bx - 90, by + 62), "HEAL READY! hold HEAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 6, Color(0.1, 0.3, 0.1, a))
			draw_string(font, Vector2(bx - 90, by + 62), "HEAL READY! hold HEAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.8, 1.0, 0.6, a))
		# crossbow bolts (under the health bar) while Flute has the crossbow
		var pl = h.get_tree().get_first_node_in_group("player")
		if pl and int(pl.get("bolts")) > 0:
			var ct := "CROSSBOW  x %d" % int(pl.get("bolts"))
			draw_string_outline(font, Vector2(x0, y0 + hh + 42), ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 8, Color(0.35, 0.15, 0.05))
			draw_string(font, Vector2(x0, y0 + hh + 42), ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1, 0.9, 0.6))
		# boss bar along the bottom
		if h._boss_on:
			var bw := size.x * 0.5
			var bx0 := (size.x - bw) * 0.5
			var by0 := size.y - 60.0
			draw_rect(Rect2(bx0 - 5, by0 - 5, bw + 10, 30), Color(0.1, 0.05, 0.05, 0.85))
			draw_rect(Rect2(bx0, by0, bw * clampf(h._boss_shown / h._boss_max, 0, 1), 20), Color(1.0, 0.9, 0.75))
			draw_rect(Rect2(bx0, by0, bw * clampf(h._boss_hp / h._boss_max, 0, 1), 20), Color(0.9, 0.3, 0.2))
			draw_string_outline(font, Vector2(bx0, by0 - 16), h._boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 8, Color(0.3, 0.05, 0.05))
			draw_string(font, Vector2(bx0, by0 - 16), h._boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(1, 0.95, 0.85))
