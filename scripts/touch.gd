extends CanvasLayer
## Touch controls (phones / tablets): a floating joystick on the left half of the
## screen and four buttons on the right. Each finger is tracked by its own index,
## so moving and attacking work at the same time.

const STICK_R := 120.0
const DEAD := 0.22

var _stick_id := -1
var _stick_center := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _buttons := []            # [action, center (fraction of screen, from bottom-right), radius, label]
var _held := {}               # touch index -> action
var _draw: Control
var _visible := false


func _ready() -> void:
	layer = 20
	_visible = DisplayServer.is_touchscreen_available() or OS.has_feature("web_android") or OS.has_feature("web_ios")
	_draw = TouchDraw.new()
	_draw.owner_touch = self
	_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_draw)
	# one row along the bottom-right: STAFF, TAIL, DASH, then a bigger JUMP; HEAL and BALL above
	_buttons = [
		["attack", Vector2(830, 125), 78.0, "STAFF", Color(0.25, 0.6, 0.35)],
		["tail", Vector2(640, 125), 78.0, "TAIL", Color(0.65, 0.4, 0.35)],
		["dash", Vector2(450, 125), 78.0, "DASH", Color(0.85, 0.3, 0.3)],
		["jump", Vector2(235, 140), 96.0, "JUMP", Color(0.3, 0.5, 0.85)],
		["heal", Vector2(235, 350), 60.0, "HEAL", Color(0.4, 0.75, 0.3)],
		["ball", Vector2(450, 320), 66.0, "BALL", Color(0.95, 0.6, 0.15)],
	]


func _screen() -> Vector2:
	return get_viewport().get_visible_rect().size


func _button_pos(b: Array) -> Vector2:
	var s := _screen()
	var off: Vector2 = b[1]
	return Vector2(s.x - off.x, s.y - off.y)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_visible = true
		var e := event as InputEventScreenTouch
		if e.pressed:
			# a button?
			for b in _buttons:
				if e.position.distance_to(_button_pos(b)) < float(b[2]) * 1.25:
					_held[e.index] = b[0]
					Input.action_press(b[0])
					get_viewport().set_input_as_handled()
					return
			if e.position.x < _screen().x * 0.5 and _stick_id < 0:
				_stick_id = e.index
				_stick_center = e.position
				_stick_pos = e.position
				_apply_stick()
				get_viewport().set_input_as_handled()
		else:
			if e.index == _stick_id:
				_stick_id = -1
				_release_stick()
			if _held.has(e.index):
				var act: String = _held[e.index]
				_held.erase(e.index)
				if not _held.values().has(act):
					Input.action_release(act)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _stick_id:
			_stick_pos = d.position
			# the stick follows the finger if it is dragged far away
			var off := _stick_pos - _stick_center
			if off.length() > STICK_R * 1.4:
				_stick_center = _stick_pos - off.normalized() * STICK_R * 1.4
			_apply_stick()


func _apply_stick() -> void:
	var v := (_stick_pos - _stick_center) / STICK_R
	v = v.limit_length(1.0)
	_set_axis("move_left", "move_right", v.x)
	_set_axis("move_up", "move_down", v.y)


func _set_axis(neg: String, pos: String, x: float) -> void:
	if x > DEAD:
		Input.action_release(neg)
		Input.action_press(pos, clampf(x * 1.3, 0.0, 1.0))
	elif x < -DEAD:
		Input.action_release(pos)
		Input.action_press(neg, clampf(-x * 1.3, 0.0, 1.0))
	else:
		Input.action_release(neg)
		Input.action_release(pos)


func _release_stick() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_stick_id = -1
		_release_stick()
		for act in _held.values():
			Input.action_release(act)
		_held.clear()


func _process(_d: float) -> void:
	_draw.queue_redraw()


class TouchDraw extends Control:
	var owner_touch

	func _draw() -> void:
		var o = owner_touch
		if not o._visible:
			return
		var font := ThemeDB.fallback_font
		if o._stick_id >= 0:
			draw_circle(o._stick_center, o.STICK_R, Color(1, 1, 1, 0.15))
			draw_arc(o._stick_center, o.STICK_R, 0, TAU, 40, Color(1, 1, 1, 0.6), 4.0, true)
			var knob: Vector2 = o._stick_center + (o._stick_pos - o._stick_center).limit_length(o.STICK_R)
			draw_circle(knob, 50.0, Color(1.0, 0.55, 0.5, 0.9))
			draw_arc(knob, 50.0, 0, TAU, 30, Color(1, 1, 1, 0.9), 4.0, true)
		else:
			var c := Vector2(230, size.y - 230)
			draw_circle(c, o.STICK_R, Color(1, 1, 1, 0.12))
			draw_arc(c, o.STICK_R, 0, TAU, 40, Color(1, 1, 1, 0.45), 4.0, true)
			draw_circle(c, 50.0, Color(1.0, 0.55, 0.5, 0.7))
		for b in o._buttons:
			var p: Vector2 = o._button_pos(b)
			var held: bool = o._held.values().has(b[0])
			var bc: Color = b[4]
			draw_circle(p, b[2], Color(bc, 0.95 if held else 0.72))
			draw_arc(p, b[2], 0, TAU, 40, Color(1, 1, 1, 0.95 if held else 0.75), 5.0, true)
			var label: String = b[3]
			var fs := 26
			var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string_outline(font, p + Vector2(-w * 0.5, 9), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.5))
			draw_string(font, p + Vector2(-w * 0.5, 9), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.95))
