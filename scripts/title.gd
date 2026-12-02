extends CanvasLayer
## Title screen: FLUTTE's own title painting, "tap / press to begin" and the controls.

signal start_pressed(title)

var _t := 0.0
var _started := false
var _prompt: Label


func _ready() -> void:
	layer = 1
	var bg := TextureRect.new()
	bg.texture = load("res://art/ui/flutte_title.jpg")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var bar := ColorRect.new()
	bar.color = Color(0.1, 0.05, 0.2, 0.55)
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -190
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	_prompt = _label("tap or press any key to begin", 48, Color(1, 1, 0.9))
	_prompt.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_prompt.offset_top = -180
	_prompt.offset_bottom = -110
	var keys := _label("Move: A/D or arrows   Jump: Space   Staff: X (hold Up = up-slash)   Tail spin: V (Down in air = bounce)   Dash: C / Shift   Heal: hold F   Ball: E", 26, Color(0.92, 0.92, 1.0))
	keys.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	keys.offset_top = -95
	keys.offset_bottom = -40


func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.35, 0.1, 0.3))
	l.add_theme_constant_override("outline_size", 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _process(delta: float) -> void:
	_t += delta
	_prompt.modulate.a = 0.55 + 0.45 * sin(_t * 3.0)


func _input(event: InputEvent) -> void:
	if _started or _t < 0.6:
		return
	var go := false
	if event is InputEventKey and event.pressed and not event.echo:
		go = true
	elif event is InputEventScreenTouch and event.pressed:
		go = true
	elif event is InputEventMouseButton and event.pressed:
		go = true
	elif event is InputEventJoypadButton and event.pressed:
		go = true
	if go:
		_started = true
		Game.sfx("pickup")
		start_pressed.emit(self)
		get_viewport().set_input_as_handled()
