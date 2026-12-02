extends Node2D
## One FLUTTE level, built from its painting (art/levels/flutte_levelN.jpg).
## The painting is repeated side by side (every second copy mirrored, so the edges
## match) to make a long stage that scrolls left -> right. Invisible floors and
## one-way platforms are laid exactly over the painted ones; enemies, lanterns and
## bamboo are placed along the way; a GOAL gate waits at the end. Level 1 ends with a
## bamboo catapult that flings Flute up to CLOUD ISLES (a "sky" level built from the
## 3D island models instead of a painting). The last level is the boss fight with Claus the Bear.
##
## TO EDIT A LEVEL: every number in LEVELS is a PIXEL position in that level's
## painting (x from the left, y from the top), so you can read them straight off
## the picture in any image viewer.
##   "ground"  y of the line Flute's feet stand on     "floor" true = solid ground everywhere
##   "plats"   [x_left, x_right, y_top] platforms you can jump up through and stand on
##   "waves"   groups of enemies [kind, x, y] (+ role). Group 1 goes in the first copy of
##             the painting, group 2 in the next, and so on (repeating for longer stages).
##   "lanterns" [x, y_of_floor]      "bamboo" [x, y, how_many]

const IMG_W := 1086.0
const M := 96.0                       # pixels per metre (Flute is about 2 m tall)
const K_DEFAULT := M / (IMG_W / 16.0) # world pixels per painting pixel (each painting = 16 m)

const LEVELS := [
	{
		# ONE continuous stage painted as a single panorama (no mirrored copies).
		# Numbers are pixels in level1_panorama.png (2170 x 725).
		"name": "LANTERN GARDEN", "sub": "Dash, jump and slash your way to the catapult!",
		"img": "level1_panorama.png", "single": true, "k": 2.75, "h": 725,
		"ground": 482, "floor": true, "min_x": 8, "max_x": 2160, "spawn": 110,
		# solid ground you walk on: [x_left, x_right, y_top]
		"grounds": [[0, 492, 432], [492, 1123, 483], [1123, 1280, 472], [1280, 2170, 487]],
		# platforms you can jump up through: grassy mounds, steps, bamboo beams, floating islands
		"plats": [
			[245, 350, 336], [300, 352, 405], [395, 492, 408], [425, 515, 336],
			[60, 140, 333], [275, 358, 268], [377, 455, 300], [355, 420, 352],
			[620, 765, 402], [700, 793, 350], [763, 843, 398], [908, 998, 400],
			[938, 1033, 466], [1003, 1098, 440], [1053, 1153, 415], [1093, 1178, 365], [1153, 1268, 395],
			[1403, 1446, 425], [1446, 1551, 390], [1511, 1556, 452],
			[1546, 1676, 358], [1676, 1761, 395], [1731, 1851, 340],
			[1856, 1981, 418], [1956, 2136, 320], [2096, 2170, 425],
		],
		"waves": [[
			["ninja", 640, 483, "patrol"], ["ninja", 1000, 440, "guard"], ["ninja", 1210, 472, "patrol"],
			["ninja", 1500, 390, "guard"], ["ninja", 1660, 487, "patrol"], ["ninja", 2040, 320, "guard"],
		]],
		"launcher": [2060, 320],      # the bamboo catapult on the last tall block flings Flute to the sky level
		"lanterns": [[560, 483], [1330, 487], [1900, 487]],
		"bamboo": [[300, 268, 3], [800, 398, 3], [950, 400, 3], [1135, 365, 3], [1610, 358, 3], [1790, 340, 3], [2040, 320, 4], [700, 483, 4]],
	},
	{
		# SKY LEVEL, laid out like the reference picture: start on the long island at the
		# top-left, then work DOWN - drop off its left end to the middle island and the little
		# islands at the bottom, or off its right end to the climbing island (crossbow up there),
		# and roll down the big ramp on the bottom-right to the GOAL.
		# Numbers here are METRES, not painting pixels (Flute is about 2 m tall).
		#   "islands"  [picture, x_left, y_top, width, mirrored, tilt_degrees]  - walkable tops: ISLANDS below
		#   "waves"    enemies [kind, x, y]      "lanterns" [x, y_of_floor]      "bamboo" [x, y, how_many]
		#   "crossbow" where the crossbow pick-up floats            "goal" where the GOAL gate stands
		"name": "CLOUD ISLES", "sub": "Work your way down the islands - press BALL to roll!",
		"sky": true, "length": 52.2, "h": 36.4, "ground": 35.4, "floor": false,
		"min_x": 0.5, "max_x": 51.7, "spawn": 9.38,
		"islands": [
			["isle_garden", 2.19, 3.32, 25.72, false, 0.0],
			["isle_slope_a", 26.19, 7.96, 25.06, true, 4.0],
			["isle_blossom_a", 1.19, 15.19, 18.75, false, 0.0],
			["isle_chunk", 1.09, 23.64, 10.78, false, 0.0],
			["isle_plain", 14.38, 24.36, 5.5, false, 0.0],
			["isle_chunk", 20.88, 23.49, 5.84, false, 0.0],
			["isle_slope_b", 27.34, 18.52, 24.69, false, 4.5],
		],
		"plats": [],
		"waves": [[["floater", 17.5, 5.09], ["floater", 25.0, 4.79], ["floater", 36.88, 12.08], ["floater", 45.31, 10.51], ["floater", 10.31, 15.72], ["floater", 13.12, 14.85], ["floater", 23.75, 21.55], ["floater", 34.38, 20.71], ["floater", 43.12, 23.28]]],
		"lanterns": [[14.38, 7.5], [40.62, 13.99], [6.25, 18.02], [39.06, 24.77]],
		"bamboo": [[7.81, 7.45, 3], [21.88, 7.45, 3], [31.25, 15.11, 4], [48.44, 12.73, 3], [15.0, 17.93, 4], [6.25, 24.86, 3], [17.12, 24.75, 3], [23.75, 24.15, 3], [31.25, 22.26, 3], [45.31, 26.24, 4]],
		"crossbow": [46.88, 11.98],
		"goal": [50.0, 26.41],
	},
	{
		"name": "LILY POND", "sub": "Fell in the pond? Swim! Tap JUMP to paddle and hop back out",
		"img": "flutte_level2", "h": 1440, "ground": 870, "floor": false, "water_px": 985,
		"min_x": 16, "max_x": 1070, "spawn": 120,
		"plats": [[0, 315, 870], [0, 85, 712], [250, 435, 787], [477, 643, 818], [580, 775, 670],
				[580, 795, 815], [842, 1000, 772], [895, 1075, 643], [1000, 1086, 770], [990, 1086, 905],
				[318, 380, 912], [392, 512, 945], [635, 745, 935], [815, 890, 930], [918, 990, 925]],
		"waves": [
			[["mushroom", 270, 870], ["mushroom", 700, 815], ["spider", 345, 787], ["spider", 1045, 770]],
			[["mushroom", 452, 945], ["spider", 680, 670], ["mushroom", 1040, 905], ["floater", 520, 560], ["floater", 860, 500]],
		],
		"lanterns": [[205, 870], [690, 815]],
		"bamboo": [[342, 787, 3], [560, 818, 3], [678, 670, 3], [920, 772, 3], [985, 643, 3]],
	},
	{
		"name": "SUNKEN RUINS", "sub": "Tap JUMP again and again to swim",
		"img": "flutte_level3", "h": 1448, "ground": 1230, "floor": true, "water": true, "ceil_px": 340,
		"min_x": 72, "max_x": 962, "spawn": 250,
		"plats": [[45, 200, 582], [40, 320, 713], [40, 200, 912], [445, 595, 840], [770, 960, 880], [315, 515, 680]],
		"waves": [
			[["floater", 340, 600], ["floater", 560, 760], ["floater", 800, 560], ["floater", 870, 1010]],
			[["floater", 300, 1010], ["floater", 520, 480], ["floater", 700, 900], ["floater", 860, 660], ["floater", 200, 470]],
		],
		"lanterns": [[520, 840], [860, 1230]],
		"bamboo": [[120, 582, 3], [520, 840, 3], [865, 880, 3], [620, 620, 4], [420, 1000, 4]],
	},
	{
		"name": "DEEP GROTTO", "sub": "Keep swimming to the GOAL!",
		"img": "flutte_level4", "h": 1448, "ground": 1150, "floor": true, "water": true, "ceil_px": 322,
		"min_x": 118, "max_x": 962, "spawn": 300,
		"plats": [[150, 315, 745], [320, 480, 680], [410, 540, 805], [730, 830, 765], [845, 975, 712], [790, 975, 808]],
		"waves": [
			[["floater", 500, 550], ["floater", 640, 640], ["floater", 850, 600], ["floater", 330, 900], ["floater", 760, 910]],
			[["floater", 250, 520], ["floater", 540, 460], ["floater", 820, 480], ["floater", 420, 760], ["floater", 660, 860], ["floater", 900, 920]],
		],
		"lanterns": [[400, 680], [640, 1150]],
		"bamboo": [[232, 745, 3], [780, 765, 3], [910, 712, 3], [560, 560, 4], [600, 930, 4]],
	},
	{
		"name": "CLAUS THE BEAR!", "sub": "Jump over his shockwaves!",
		"img": "flutte_level5", "h": 1448, "ground": 1015, "floor": true, "boss_px": 830,
		"min_x": 22, "max_x": 1064, "spawn": 170,
		"plats": [[8, 240, 737], [0, 210, 880], [763, 930, 858], [922, 1086, 565], [880, 1086, 730]],
		"waves": [],
		"lanterns": [[330, 1015], [640, 1015]],
		"bamboo": [[124, 737, 4], [846, 858, 3]],
	},
]

## The floating islands of sky levels: pictures rendered from the 3D island models
## (art/islands/NAME.png). "surface" is the walkable top as [x, y] fractions of the picture
## (0..1 from its left / top edge); invisible one-way slopes are laid along it.
const ISLANDS := {
	"isle_garden": {"w": 1024, "h": 332, "surface": [[0.0547, 0.4854], [0.1094, 0.4887], [0.165, 0.4922], [0.2207, 0.4951], [0.2764, 0.4976], [0.332, 0.4994], [0.3877, 0.5007], [0.4434, 0.5015], [0.499, 0.5017], [0.5547, 0.5014], [0.6104, 0.5005], [0.666, 0.499], [0.7217, 0.497], [0.7773, 0.4945], [0.833, 0.4914], [0.8887, 0.4877], [0.9443, 0.4861]]},
	"isle_plain": {"w": 1024, "h": 244, "surface": [[0.0547, 0.2582], [0.1094, 0.2669], [0.165, 0.2757], [0.2207, 0.2832], [0.2764, 0.2893], [0.332, 0.294], [0.3877, 0.2973], [0.4434, 0.2993], [0.499, 0.2999], [0.5547, 0.2992], [0.6104, 0.2971], [0.666, 0.2936], [0.7217, 0.2888], [0.7773, 0.2826], [0.833, 0.275], [0.8887, 0.2676], [0.9443, 0.2676]]},
	"isle_blossom_a": {"w": 1024, "h": 254, "surface": [[0.0547, 0.5318], [0.1094, 0.5554], [0.165, 0.5772], [0.2207, 0.5952], [0.2764, 0.6097], [0.332, 0.6205], [0.3877, 0.6276], [0.4434, 0.6311], [0.499, 0.631], [0.5547, 0.6272], [0.6104, 0.6197], [0.666, 0.6086], [0.7217, 0.5939], [0.7773, 0.5755], [0.833, 0.5535], [0.8887, 0.5278], [0.9443, 0.5188]]},
	"isle_blossom_b": {"w": 1024, "h": 298, "surface": [[0.0547, 0.4455], [0.1094, 0.4838], [0.165, 0.5199], [0.2207, 0.5504], [0.2764, 0.5752], [0.332, 0.5944], [0.3877, 0.608], [0.4434, 0.616], [0.499, 0.6183], [0.5547, 0.615], [0.6104, 0.6061], [0.666, 0.5915], [0.7217, 0.5713], [0.7773, 0.5455], [0.833, 0.514], [0.8887, 0.4769], [0.9443, 0.4517]]},
	"isle_slope_a": {"w": 1024, "h": 356, "surface": [[0.0547, 0.3516], [0.1094, 0.3706], [0.165, 0.3988], [0.2207, 0.4332], [0.2764, 0.4722], [0.332, 0.5142], [0.3877, 0.5578], [0.4434, 0.6014], [0.499, 0.6436], [0.5547, 0.6826], [0.6104, 0.7171], [0.666, 0.7455], [0.7217, 0.7663], [0.7773, 0.7779], [0.833, 0.7788], [0.8887, 0.7675], [0.9443, 0.7518]]},
	"isle_slope_b": {"w": 1024, "h": 345, "surface": [[0.0547, 0.3623], [0.1094, 0.3816], [0.165, 0.4089], [0.2207, 0.4421], [0.2764, 0.4798], [0.332, 0.5203], [0.3877, 0.562], [0.4434, 0.6036], [0.499, 0.6433], [0.5547, 0.6796], [0.6104, 0.7111], [0.666, 0.736], [0.7217, 0.7529], [0.7773, 0.7603], [0.833, 0.7565], [0.8887, 0.7401], [0.9443, 0.7314]]},
	"isle_chunk": {"w": 1024, "h": 384, "surface": [[0.0547, 0.2385], [0.1094, 0.244], [0.165, 0.2532], [0.2207, 0.2622], [0.2764, 0.2711], [0.332, 0.2799], [0.3877, 0.2884], [0.4434, 0.2969], [0.499, 0.3051], [0.5547, 0.3132], [0.6104, 0.3212], [0.666, 0.3289], [0.7217, 0.3366], [0.7773, 0.3416], [0.833, 0.3416], [0.8887, 0.3416], [0.9443, 0.3416]]},
}

const ENEMY_KINDS := {"ninja": "ninja", "mushroom": "snail", "snail": "snail", "spider": "spider", "floater": "floater"}

var level_index := 0
var player: CharacterBody2D
var cam: Camera2D
var hud: CanvasLayer
var size_px := Vector2.ZERO

var _d: Dictionary
var _segs := 1
var K := K_DEFAULT
var _img_w := IMG_W
var _single := false
var _start_x := 0.0
var _end_x := 0.0
var _ground_y := 0.0
var _boss: Node
var _boss_started := false
var _done := false
var _ending := false
var _sky := false
var _sky_bg: Sprite2D


func _ready() -> void:
	add_to_group("flutte_level")
	level_index = clampi(level_index, 0, LEVELS.size() - 1)
	_d = LEVELS[level_index]
	_single = bool(_d.get("single", false))
	_sky = bool(_d.get("sky", false))
	if _d.has("k"):
		K = float(_d["k"])
	if _sky:
		K = M                         # sky levels are measured in metres
	# older one-screen paintings are repeated (4 copies) to make a long stage;
	# "single" levels are one continuous panorama
	_segs = 1 if (_d.has("boss_px") or _single or _sky) else maxi(4, (_d["waves"] as Array).size())
	if _single:
		_img_w = float((load("res://art/levels/" + str(_d["img"])) as Texture2D).get_width())
	if _sky:
		_img_w = float(_d["length"])
	size_px = Vector2(_segs * _img_w * K, float(_d["h"]) * K)
	_ground_y = _py(float(_d["ground"]))
	_start_x = _seg_x(0, float(_d["min_x"]))
	var last := _segs - 1
	_end_x = _seg_x(last, float(_d["min_x"]) if last % 2 == 1 else float(_d["max_x"]))

	if _sky:
		_build_sky()
	else:
		_build_paintings()
	_build_collision()
	var fx: Node2D = load("res://scripts/fx.gd").new()
	add_child(fx)
	_spawn_player()
	_spawn_props()
	if _d.has("boss_px"):
		_boss = load("res://scripts/boss.gd").new()
		_boss.position = Vector2(_px(float(_d["boss_px"])), _ground_y)
		_boss.set("arena", Rect2(_start_x, 0, _end_x - _start_x, size_px.y))
		_boss.connect("defeated", _on_boss_defeated)
		add_child(_boss)
	else:
		_place_enemies()
		_build_goal()
	_build_ambience()

	cam = load("res://scripts/camera.gd").new()
	cam.target = player
	cam.bounds = Rect2(0, 0, size_px.x, size_px.y)
	add_child(cam)
	cam.make_current()
	cam.snap()
	if _sky:
		_arrive_by_air()

	hud = load("res://scripts/hud.gd").new()
	add_child(hud)
	add_child(load("res://scripts/touch.gd").new())
	hud.area_title("LEVEL %d  -  %s" % [level_index + 1, _d["name"]], _d["sub"])
	if _boss:
		_boss.connect("health_changed", func(hp, mx): hud.boss_bar("CLAUS THE BEAR", hp, mx))


# ------------------------------------------------------------------ helpers
func _px(x: float) -> float:
	return x * K


func _py(y: float) -> float:
	return y * K


## x pixel of the painting -> world x in copy number `seg` (odd copies are mirrored)
func _seg_x(seg: int, x_px: float) -> float:
	var local := x_px
	if seg % 2 == 1:
		local = IMG_W - local
	return (seg * _img_w + local) * K


func _segp(seg: int, x: float, y: float) -> Vector2:
	return Vector2(_seg_x(seg, x), _py(y))


## world y of the solid ground under painting-x (levels with "grounds")
func _ground_at(x_px: float) -> float:
	if _d.has("grounds"):
		for g in _d["grounds"]:
			if x_px >= float(g[0]) and x_px <= float(g[1]):
				return _py(float(g[2]))
	return _ground_y


# ------------------------------------------------------------------ painting
func _build_paintings() -> void:
	if _single:
		var pano: Texture2D = load("res://art/levels/" + str(_d["img"]))
		var ps := Sprite2D.new()
		ps.texture = pano
		ps.centered = false
		ps.scale = Vector2(K, K)
		ps.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		ps.z_index = -50
		add_child(ps)
		# water continues below the painting for tall screens
		var wr := ColorRect.new()
		wr.color = Color(0.16, 0.42, 0.85)
		wr.position = Vector2(-200, size_px.y - 4)
		wr.size = Vector2(size_px.x + 400, 2000)
		wr.z_index = -51
		add_child(wr)
		return
	var tex: Texture2D = load("res://art/levels/%s.jpg" % _d["img"])
	var under: Texture2D = load("res://art/levels/%s_under.jpg" % _d["img"])
	for seg in _segs:
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.scale = Vector2(K, K) * (IMG_W / tex.get_width())
		s.flip_h = seg % 2 == 1
		s.position = Vector2(seg * IMG_W * K, 0)
		s.z_index = -50
		add_child(s)
		# a soft continuation below the painting for tall screens
		var u := Sprite2D.new()
		u.texture = under
		u.centered = false
		u.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		u.region_enabled = true
		u.region_rect = Rect2(0, 0, IMG_W * K, 1600)
		u.position = Vector2(seg * IMG_W * K, size_px.y - 2)
		u.z_index = -51
		add_child(u)


func _build_ambience() -> void:
	# floating petals on land, rising bubbles underwater (purely for life)
	var p := CPUParticles2D.new()
	var underwater := bool(_d.get("water", false))
	p.amount = 40 * _segs
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(size_px.x * 0.5, size_px.y * 0.5)
	p.position = size_px * 0.5
	p.gravity = Vector2(0, -25) if underwater else Vector2(12, 18)
	p.direction = Vector2(0, -1) if underwater else Vector2(1, 0.3)
	p.spread = 30.0
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 40.0
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	p.scale_amount_min = 4.0
	p.scale_amount_max = 9.0
	p.color = Color(0.9, 0.97, 1.0, 0.55) if underwater else Color(1.0, 0.75, 0.85, 0.8)
	p.z_index = 10
	add_child(p)


# ------------------------------------------------------------------ collision
func _box(rect: Rect2, one_way: bool) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = rect.size
	cs.shape = rs
	cs.position = rect.get_center()
	cs.one_way_collision = one_way
	body.add_child(cs)
	add_child(body)


func _build_collision() -> void:
	if _d.has("grounds"):
		for g in _d["grounds"]:
			var a0: Array = g
			_box(Rect2(_px(float(a0[0])), _py(float(a0[2])), _px(float(a0[1]) - float(a0[0])), size_px.y + 400 - _py(float(a0[2]))), false)
	elif bool(_d["floor"]):
		_box(Rect2(-1000, _ground_y, size_px.x + 2000, 400), false)
	if _d.has("water_px"):
		# the bottom of the pond: Flute can swim down and walk along it
		_box(Rect2(-1000, _py(float(_d["h"]) - 60.0), size_px.x + 2000, 400), false)
	_box(Rect2(_start_x - 200, -2000, 200, size_px.y + 4000), false)
	_box(Rect2(_end_x, -2000, 200, size_px.y + 4000), false)
	if _d.has("ceil_px"):
		_box(Rect2(-1000, _py(float(_d["ceil_px"])) - 200, size_px.x + 2000, 200), false)
	if _sky:
		for item in _d["islands"]:
			_island_collision(item)
	for seg in _segs:
		for pl in _d["plats"]:
			var a: Array = pl
			var xa := _seg_x(seg, float(a[0]))
			var xb := _seg_x(seg, float(a[1]))
			var left := minf(xa, xb)
			var right := maxf(xa, xb)
			_box(Rect2(left, _py(float(a[2])), right - left, 26), true)


# ------------------------------------------------------------------ actors
func _spawn_player() -> void:
	var spawn := Vector2(_px(float(_d["spawn"])), _ground_at(float(_d["spawn"])) - 4)
	if _sky:
		spawn.y = _island_top(float(_d["spawn"])) - 4
	elif not bool(_d["floor"]):
		spawn.y = _py(870.0) - 4
	player = load("res://scripts/player.gd").new()
	player.position = spawn
	player.set("water_mode", bool(_d.get("water", false)))
	if _d.has("water_px"):
		player.set("water_surface", _py(float(_d["water_px"])))
	add_child(player)


## every group of enemies gets its own stretch of the level, spread out
## (Kirby style: one at a time, now and then two - never a crowd)
func _place_enemies() -> void:
	var spawn_x := _px(float(_d["spawn"]))
	var placed: Array[Vector2] = []
	var waves: Array = _d["waves"]
	var enemy: Script = load("res://scripts/enemy.gd")
	for seg in _segs:
		var wi := seg % waves.size()
		for e in waves[wi]:
			var pos := _segp(seg, float(e[1]), float(e[2]))
			if seg == 0 and absf(pos.x - spawn_x) < 5.0 * M:
				continue
			var crowded := false
			for q in placed:
				var gap := (6.0 if str(e[0]) != "floater" else 3.5) * M
				if absf(q.x - pos.x) < gap and absf(q.y - pos.y) < 3.0 * M:
					crowded = true
					break
			if crowded:
				continue
			placed.append(pos)
			var n: CharacterBody2D = enemy.new()
			n.kind = ENEMY_KINDS.get(str(e[0]), "snail")
			if e.size() > 3:
				n.role = str(e[3])
			if n.kind == "floater" and _sky:
				n.bound_min = pos - Vector2(5.0 * M, 3.0 * M)
				n.bound_max = pos + Vector2(5.0 * M, 2.5 * M)
			elif n.kind == "floater":
				var a := _seg_x(seg, float(_d["min_x"]))
				var b := _seg_x(seg, float(_d["max_x"]))
				n.bound_min = Vector2(minf(a, b) + 30, _py(float(_d.get("ceil_px", 100))) + 80)
				n.bound_max = Vector2(maxf(a, b) - 30, _ground_y - 90)
			else:
				pos.y -= 4
			n.position = pos
			add_child(n)


func _spawn_props() -> void:
	var props: Script = load("res://scripts/props.gd")
	for seg in _segs:
		for item in _d["lanterns"]:
			var l: Node2D = props.new()
			l.kind = "lantern"
			l.position = _segp(seg, float(item[0]), float(item[1])) + Vector2(0, -1.75 * M - 70)
			add_child(l)
		for item in _d["bamboo"]:
			var n := int(item[2])
			var base := _segp(seg, float(item[0]), float(item[1])) + Vector2(0, -0.95 * M)
			for i in n:
				var u := (float(i) / maxf(1.0, n - 1)) - 0.5
				var b: Node2D = props.new()
				b.kind = "bamboo"
				b.bob_phase = i * 0.6
				b.position = base + Vector2(u * (n - 1) * 0.55 * M, -sin((u + 0.5) * PI) * 0.8 * M)
				add_child(b)


func _build_goal() -> void:
	if _d.has("crossbow"):
		var cb: Node2D = load("res://scripts/props.gd").new()
		cb.kind = "crossbow"
		cb.position = Vector2(_px(float(_d["crossbow"][0])), _py(float(_d["crossbow"][1])))
		add_child(cb)
	if _d.has("launcher"):
		# end of the stage: a bamboo catapult instead of the GOAL gate
		var c: Node2D = load("res://scripts/props.gd").new()
		c.kind = "catapult"
		c.position = Vector2(_px(float(_d["launcher"][0])), _py(float(_d["launcher"][1])))
		add_child(c)
		return
	var g: Node2D = load("res://scripts/props.gd").new()
	g.kind = "goal"
	var y := _ground_y if bool(_d["floor"]) else _py(870.0)
	g.position = Vector2(_end_x - 1.6 * M, y)
	if _d.has("goal"):
		g.position = Vector2(_px(float(_d["goal"][0])), _py(float(_d["goal"][1])))
	add_child(g)


func drop_bamboo(at: Vector2, count: int) -> void:
	var props: Script = load("res://scripts/props.gd")
	for i in count:
		var b: Node2D = props.new()
		b.kind = "bamboo"
		b.bob_phase = randf() * 3.0
		b.position = at
		add_child.call_deferred(b)
		var target := at + Vector2(randf_range(-120, 120), randf_range(-120, -30))
		var tw := b.create_tween()
		tw.tween_property(b, "position", target, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(_delta: float) -> void:
	if _sky_bg and cam:
		_scroll_sky()
	if player == null or not is_instance_valid(player):
		return
	# fell below the world: back to safe ground
	if player.global_position.y > size_px.y + 300.0 and not player.dead:
		player.take_damage(15, player.global_position, true)
	if _boss and not _boss_started and is_instance_valid(_boss) and player.global_position.x > _start_x + 6.0 * M:
		_boss_started = true
		_boss.call("wake")
		hud.boss_bar("CLAUS THE BEAR", _boss.get("hp"), _boss.get("MAX_HP"))


func _on_boss_defeated() -> void:
	Game.bosses_beaten[level_index] = true
	hud.boss_bar_hide()
	toast("Claus is beaten! Head for the GOAL")
	_build_goal()


func reach_goal() -> void:
	if _done:
		return
	_done = true
	player.celebrate()
	Game.sfx("heal")
	hud.area_title("LEVEL CLEAR!", "")
	var tw := create_tween()
	tw.tween_interval(2.2)
	if level_index + 1 < LEVELS.size():
		tw.tween_callback(func(): Game.goto_level(level_index + 1))
	else:
		tw.tween_callback(show_ending)


## the catapult at the end of a level: Flute curls into his ball, hops into the
## basket and is flung up into the next level (it starts with him landing from the air)
func launch_catapult(catapult: Node2D) -> void:
	if _done or player.dead:
		return
	_done = true
	hud.area_title("TO THE CLOUDS!", "")
	player.call("launch_from", catapult.call("basket_pos"), catapult)
	var tw := create_tween()
	tw.tween_interval(2.3)
	tw.tween_callback(func(): Game.goto_level(level_index + 1))


func toast(text: String) -> void:
	if hud:
		hud.toast(text)


func show_ending() -> void:
	if _ending:
		return
	_ending = true
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.05, 0.2, 0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var l := Label.new()
	l.text = "YOU WIN!\n\nFlute saved the bamboo forest.\nBamboo collected: %d\n\n(tap or press any key to play again)" % Game.bamboo
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.add_theme_font_size_override("font_size", 56)
	l.add_theme_color_override("font_color", Color(1, 0.97, 0.85))
	l.add_theme_color_override("font_outline_color", Color(0.45, 0.1, 0.3))
	l.add_theme_constant_override("outline_size", 14)
	l.modulate.a = 0.0
	layer.add_child(l)
	var tw := create_tween()
	tw.tween_property(dim, "color:a", 0.6, 1.0)
	tw.parallel().tween_property(l, "modulate:a", 1.0, 1.5)
	tw.tween_callback(func(): set_meta("ending_ready", true))


func _unhandled_input(event: InputEvent) -> void:
	if _ending and has_meta("ending_ready") and (event is InputEventKey or event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed():
		get_tree().reload_current_scene()


# ------------------------------------------------------------------ sky levels
func _island_size(item: Array) -> Vector2:
	var info: Dictionary = ISLANDS[str(item[0])]
	var w := float(item[3]) * M
	return Vector2(w, w * float(info["h"]) / float(info["w"]))


## the walkable top of one island as world points, left to right
func _island_surface(item: Array) -> PackedVector2Array:
	var info: Dictionary = ISLANDS[str(item[0])]
	var sz := _island_size(item)
	var left := float(item[1]) * M
	var top := float(item[2]) * M
	var flip := bool(item[4])
	var tilt := _island_tilt(item)
	var pts := PackedVector2Array()
	for p in info["surface"]:
		var u := float(p[0])
		if flip:
			u = 1.0 - u
		pts.append(Vector2(left, top) + Vector2(u * sz.x, float(p[1]) * sz.y).rotated(tilt))
	if flip:
		pts.reverse()
	return pts


## optional 6th number: the island is turned this many degrees (clockwise) around its top-left corner
func _island_tilt(item: Array) -> float:
	return deg_to_rad(float(item[5])) if item.size() > 5 else 0.0


## world y of the highest island top under metre-x (or the bottom of the level)
func _island_top(x_m: float) -> float:
	var x := x_m * M
	var best := size_px.y
	for item in _d["islands"]:
		var pts := _island_surface(item)
		for i in pts.size() - 1:
			if x >= pts[i].x and x <= pts[i + 1].x:
				var k := (x - pts[i].x) / maxf(1.0, pts[i + 1].x - pts[i].x)
				best = minf(best, lerpf(pts[i].y, pts[i + 1].y, k))
	return best


func _build_sky() -> void:
	# the sky picture fills the screen behind everything and drifts slowly (parallax)
	_sky_bg = Sprite2D.new()
	_sky_bg.texture = load("res://art/levels/cloud_sky.png")
	_sky_bg.centered = false
	_sky_bg.region_enabled = true
	_sky_bg.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	_sky_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_sky_bg.z_index = -60
	add_child(_sky_bg)
	for item in _d["islands"]:
		var a: Array = item
		var info: Dictionary = ISLANDS[str(a[0])]
		var tex: Texture2D = load("res://art/islands/%s.png" % a[0])
		var sz := _island_size(a)
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.centered = false
		sp.flip_h = bool(a[4])
		sp.scale = Vector2.ONE * (sz.x / float(info["w"]))
		sp.position = Vector2(float(a[1]) * M, float(a[2]) * M)
		sp.rotation = _island_tilt(a)
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.z_index = -40
		add_child(sp)
		# gentle bobbing, like they float on the wind
		var tw := sp.create_tween().set_loops()
		var base := sp.position
		var amp := 3.0 + fmod(float(a[1]), 3.0)
		tw.tween_property(sp, "position", base + Vector2(0, amp), 2.2 + fmod(float(a[1]), 1.3)).set_trans(Tween.TRANS_SINE)
		tw.tween_property(sp, "position", base, 2.2 + fmod(float(a[1]), 1.3)).set_trans(Tween.TRANS_SINE)


func _scroll_sky() -> void:
	var tex := _sky_bg.texture
	var view := get_viewport_rect().size / cam.zoom
	var centre := cam.get_screen_center_position()
	var k := view.y / float(tex.get_height())
	_sky_bg.scale = Vector2(k, k)
	_sky_bg.position = centre - view * 0.5
	_sky_bg.region_rect = Rect2(centre.x * 0.12 / k, 0, view.x / k + 2.0, float(tex.get_height()))


## one-way slopes along an island's walkable top (Flute can jump up through them)
func _island_collision(item: Array) -> void:
	var pts := _island_surface(item)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	for i in pts.size() - 1:
		var cs := CollisionShape2D.new()
		var poly := ConvexPolygonShape2D.new()
		var a := pts[i]
		var b := pts[i + 1]
		poly.set_point_cloud(PackedVector2Array([a, b, b + Vector2(0, 26), a + Vector2(0, 26)]))
		cs.shape = poly
		cs.one_way_collision = true
		body.add_child(cs)
	add_child(body)


## start of a sky level: Flute arrives flying in from below as a ball and lands on the first island
func _arrive_by_air() -> void:
	var land := player.global_position
	player.call("arrive_from", land + Vector2(-9.0 * M, 2.0 * M), land)
