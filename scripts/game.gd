extends Node
## FLUTTE game state (autoload "Game").
## Health, bamboo silk, checkpoints, level changes, hit-stop, screen shake and sounds.

signal health_changed
signal bamboo_changed

const LEVEL_COUNT := 6
const HEAL_COST := 10          # bamboo spent to heal
const HEAL_AMOUNT := 30

var max_health := 100
var health := 100
var bamboo := 0
var level_index := 0
var checkpoint_level := 0
var checkpoint_pos := Vector2.INF       # INF = the level's start
var bosses_beaten := {}
var deaths := 0
var _level_start_bamboo := 0

var _hitstop_left := 0.0
var _sfx_cache := {}
var _players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)


func _process(_delta: float) -> void:
	# hit-stop: freeze the action for a few frames when a blow lands (real time,
	# because the game's own clock is slowed down while it lasts)
	if _hitstop_left > 0.0 and Time.get_ticks_msec() >= _hitstop_left:
		_hitstop_left = 0.0
		Engine.time_scale = 1.0


func hitstop(seconds: float, scale: float = 0.03) -> void:
	_hitstop_left = maxf(_hitstop_left, Time.get_ticks_msec() + seconds * 1000.0)
	Engine.time_scale = scale


func shake(amount: float) -> void:
	get_tree().call_group("flutte_camera", "add_shake", amount)


# ------------------------------------------------------------------ player state
func reset_run() -> void:
	health = max_health
	bamboo = 0
	_level_start_bamboo = 0
	level_index = 0
	checkpoint_level = 0
	checkpoint_pos = Vector2.INF
	bosses_beaten.clear()


func damage(amount: int) -> void:
	health = maxi(0, health - amount)
	health_changed.emit()


func heal(amount: int) -> void:
	health = mini(max_health, health + amount)
	health_changed.emit()


func add_bamboo(amount: int) -> void:
	bamboo = maxi(0, bamboo + amount)
	bamboo_changed.emit()


func set_checkpoint(pos: Vector2) -> void:
	checkpoint_level = level_index
	checkpoint_pos = pos


func goto_level(index: int) -> void:
	_level_start_bamboo = bamboo
	level_index = index
	checkpoint_level = index
	checkpoint_pos = Vector2.INF
	get_tree().call_group("flutte_main", "load_level", index)


func respawn() -> void:
	deaths += 1
	health = max_health
	health_changed.emit()
	bamboo = _level_start_bamboo      # bamboo picked up in this try is dropped again
	level_index = checkpoint_level
	get_tree().call_group("flutte_main", "load_level", level_index)


# ------------------------------------------------------------------ input
func _setup_input() -> void:
	_add("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT])
	_add("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT])
	_add("move_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP])
	_add("move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN])
	_add("jump", [KEY_SPACE, KEY_Z, KEY_K], [JOY_BUTTON_A])
	_add("attack", [KEY_X, KEY_J], [JOY_BUTTON_X])
	_add("dash", [KEY_C, KEY_SHIFT, KEY_L], [JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER])
	_add("tail", [KEY_V, KEY_I], [JOY_BUTTON_Y])
	_add("heal", [KEY_F, KEY_Q], [JOY_BUTTON_LEFT_SHOULDER])
	_add("pause", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START])
	_add("ball", [KEY_E, KEY_R, KEY_B], [JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_LEFT_STICK])
	_add_axis("ball", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_add_axis("ball", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_add_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_add_axis("move_up", JOY_AXIS_LEFT_Y, -1.0)
	_add_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)


func _add(action: String, keys: Array, buttons: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)
	for b in buttons:
		var j := InputEventJoypadButton.new()
		j.button_index = b
		InputMap.action_add_event(action, j)


func _add_axis(action: String, axis: int, dir: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = dir
	InputMap.action_add_event(action, e)


# ------------------------------------------------------------------ sounds (made in code)
func sfx(name: String, pitch: float = 1.0, volume_db: float = -6.0) -> void:
	if not _sfx_cache.has(name):
		_sfx_cache[name] = _make_sfx(name)
	for p in _players:
		if not p.playing:
			p.stream = _sfx_cache[name]
			p.pitch_scale = pitch * randf_range(0.95, 1.05)
			p.volume_db = volume_db
			p.play()
			return


func _make_sfx(name: String) -> AudioStreamWAV:
	var rate := 22050
	var len := 0.15
	match name:
		"slash": len = 0.14
		"hit": len = 0.16
		"hurt": len = 0.35
		"jump": len = 0.1
		"dash": len = 0.2
		"heal": len = 0.6
		"land": len = 0.08
		"kill": len = 0.4
		"boss": len = 0.7
		"pickup": len = 0.25
	var n := int(rate * len)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)
	var lp := 0.0
	for i in n:
		var t := float(i) / rate
		var k := t / len
		var env := pow(1.0 - k, 2.0)
		var s := 0.0
		match name:
			"slash":   # airy whoosh: filtered noise sweeping up
				var nz := rng.randf_range(-1, 1)
				lp = lerpf(lp, nz, 0.15 + 0.6 * k)
				s = lp * env * 1.4
			"hit":     # crunchy thwack
				phase += TAU * lerpf(220.0, 60.0, k) / rate
				s = (sin(phase) * 0.7 + rng.randf_range(-1, 1) * 0.5 * (1.0 - k)) * env
			"hurt":
				phase += TAU * lerpf(300.0, 90.0, k) / rate
				s = (signf(sin(phase)) * 0.35 + rng.randf_range(-1, 1) * 0.3) * env
			"jump":
				phase += TAU * lerpf(300.0, 620.0, k) / rate
				s = sin(phase) * env * 0.4
			"dash":
				var nz2 := rng.randf_range(-1, 1)
				lp = lerpf(lp, nz2, 0.5 - 0.4 * k)
				s = lp * env
			"heal":
				phase += TAU * (520.0 + 260.0 * floor(k * 4.0)) / rate
				s = sin(phase) * (1.0 - k) * 0.35
			"land":
				lp = lerpf(lp, rng.randf_range(-1, 1), 0.08)
				s = lp * env * 2.0
			"kill":
				phase += TAU * lerpf(500.0, 40.0, sqrt(k)) / rate
				s = (sin(phase) * 0.6 + rng.randf_range(-1, 1) * 0.4 * env) * env
			"boss":
				phase += TAU * lerpf(90.0, 30.0, k) / rate
				s = (sin(phase) + rng.randf_range(-1, 1) * 0.3) * env * 0.9
			"pickup":
				phase += TAU * (880.0 if k < 0.4 else 1320.0) / rate
				s = sin(phase) * env * 0.3
		var v := int(clampf(s, -1.0, 1.0) * 30000.0)
		data.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w
