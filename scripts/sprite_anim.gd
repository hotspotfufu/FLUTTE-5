extends Node2D
## Plays a character's animations from the sprite sheets in res://art/sprites
## (frames rendered from the 3D models by tools/bake_sprites.gd).
## The node's origin is the character's feet (or centre for floaters).
## Faces right; set `facing` to -1 to mirror. `flash` 0..1 tints white for hits.

signal finished(anim)

static var _cache := {}

var character := "flute"
var facing := 1
var flash := 0.0
var tint := Color.WHITE
var speed_scale := 1.0
var current := ""

var _data: Dictionary
var _pages: Array = []
var _sprite: Sprite2D
var _frame := 0
var _t := 0.0
var _mat: ShaderMaterial

const FLASH_SHADER := """shader_type canvas_item;
uniform float flash = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	c.rgb *= tint.rgb;
	c.rgb = mix(c.rgb, vec3(1.0), flash);
	COLOR = vec4(c.rgb, c.a * tint.a);
}"""


static func load_data(name: String) -> Dictionary:
	if _cache.has(name):
		return _cache[name]
	var f := FileAccess.open("res://art/sprites/%s.json" % name, FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	var pages: Array = []
	for p in d["pages"]:
		pages.append(load("res://art/sprites/" + str(p)))
	d["_tex"] = pages
	_cache[name] = d
	return d


func _ready() -> void:
	_data = load_data(character)
	_pages = _data["_tex"]
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.region_enabled = true
	_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = FLASH_SHADER
	_mat.shader = sh
	_sprite.material = _mat
	add_child(_sprite)
	if current == "":
		play("idle")


func has_anim(anim: String) -> bool:
	return (_data["anims"] as Dictionary).has(anim)


func play(anim: String, restart: bool = false) -> void:
	if not _data or not has_anim(anim):
		return
	if anim == current and not restart:
		return
	current = anim
	_frame = 0
	_t = 0.0
	_apply()


func length(anim: String) -> float:
	if not has_anim(anim):
		return 0.0
	var a: Dictionary = _data["anims"][anim]
	return float((a["frames"] as Array).size()) / float(a["fps"])


func _process(delta: float) -> void:
	if current == "":
		return
	var a: Dictionary = _data["anims"][current]
	var frames: Array = a["frames"]
	_t += delta * speed_scale
	var step := 1.0 / float(a["fps"])
	while _t >= step:
		_t -= step
		_frame += 1
		if _frame >= frames.size():
			if bool(a["loop"]):
				_frame = 0
			else:
				_frame = frames.size() - 1
				finished.emit(current)
				break
	_apply()


func _apply() -> void:
	var a: Dictionary = _data["anims"][current]
	var fr: Array = a["frames"][_frame]
	var anchor: Array = a["anchor"]
	_sprite.texture = _pages[int(fr[0])]
	_sprite.region_rect = Rect2(fr[1], fr[2], fr[3], fr[4])
	# sheets may be drawn at a higher resolution than the game size: scale them back down
	var k := float(_data.get("base", _data["ppu"])) / float(_data["ppu"])
	_sprite.scale = Vector2(k, k)
	_sprite.position = Vector2(-float(anchor[0]), -float(anchor[1])) * k
	scale.x = absf(scale.x) * (1.0 if facing >= 0 else -1.0)
	_mat.set_shader_parameter("flash", flash)
	_mat.set_shader_parameter("tint", tint)


## size of the current frame in local pixels (for effects)
func frame_height() -> float:
	if current == "":
		return 100.0
	var a: Dictionary = _data["anims"][current]
	return float(a["anchor"][1]) * float(_data.get("base", _data["ppu"])) / float(_data["ppu"])
