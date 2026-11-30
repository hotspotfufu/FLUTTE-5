extends Node
## Starts FLUTTE: title screen first, then levels. Levels call Game.goto_level / respawn,
## which come back here through the "flutte_main" group.

var _level: Node = null
var _fade: ColorRect
var _busy := false


func _ready() -> void:
	add_to_group("flutte_main")
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)
	var title: Node = load("res://scripts/title.gd").new()
	title.connect("start_pressed", _on_start)
	add_child(title)
	_fade_to(0.0, 0.6)


func _on_start(title: Node) -> void:
	Game.reset_run()
	await _fade_to(1.0, 0.4)
	title.queue_free()
	_spawn_level(0)
	_fade_to(0.0, 0.5)


func load_level(index: int) -> void:
	if _busy:
		return
	_busy = true
	await _fade_to(1.0, 0.45)
	_spawn_level(index)
	await _fade_to(0.0, 0.45)
	_busy = false


func _spawn_level(index: int) -> void:
	Engine.time_scale = 1.0
	if _level:
		_level.queue_free()
	var lv: Node2D = load("res://scripts/level.gd").new()
	lv.set("level_index", index)
	_level = lv
	add_child(lv)


func _fade_to(a: float, t: float) -> void:
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(_fade, "color:a", a, t)
	await tw.finished
