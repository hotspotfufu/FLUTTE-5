extends SceneTree
## Renders FLUTTE's 3D characters into 2D frames: /tmp/bake/<name>/<anim>_<i>.png + meta.json
## Each job: [name, kind, path/args, ppu, anims]; anims: [out_name, clip, start, end, speed, fps, loop]

const VIEW := 1280
const SS := 2.0          # render at 2x, packed down later for crisp lines
var jobs := []
var meta := {}

func _initialize() -> void:
	jobs = [
		["flute", "flute", "", 82.0, [
			["idle", "Idle", 0.0, -1.0, 1.0, 10, true],
			["walk", "Walk", 0.0, -1.0, 1.0, 20, true],
			["run", "Run", 0.0, -1.0, 1.0, 20, true],
			["jump", "Jump", 0.15, 0.8, 1.6, 20, false],
			["fall", "Fall", 0.0, -1.0, 1.0, 16, true],
			["land", "Land", 0.0, -1.0, 1.4, 20, false],
			["attack", "StaffAttack", 0.0, -1.0, 1.4, 24, false],
			["tail", "TailAttack", 0.0, -1.0, 1.0, 20, false],
			["hurt", "Hurt", 0.0, -1.0, 1.0, 20, false],
			["defeat", "Defeat", 0.0, -1.0, 1.0, 12, false],
			["victory", "Victory", 0.0, -1.0, 1.0, 12, true],
			["swim", "Swim", 0.0, -1.0, 1.0, 16, true],
			["fidget_look", "Idle_LookAround", 0.0, -1.0, 1.0, 10, false],
			["fidget_tail", "Idle_TailWag", 0.0, -1.0, 1.0, 10, false],
			["fidget_stretch", "Idle_Stretch", 0.0, -1.0, 1.0, 10, false],
			["fidget_bounce", "Idle_Bounce", 0.0, -1.0, 1.0, 12, false],
		]],
		["spider", "enemy", ["res://enemies/spider/Spider_soft_style_rigged.glb", 0.78, 0.665], 82.0, [
			["idle", "Idle", 0.0, -1.0, 1.0, 10, true],
			["walk", "Walk", 0.0, -1.0, 1.3, 16, true],
			["run", "Run", 0.0, -1.0, 1.0, 16, true],
			["attack", "Attack", 0.0, -1.0, 1.0, 16, false],
			["hurt", "Hurt", 0.0, -1.0, 1.0, 16, false],
			["defeat", "Defeat", 0.0, -1.0, 1.0, 12, false],
		]],
		["snail", "enemy", ["res://enemies/snail/Snail_soft_style_rigged.glb", 0.8, 0.742], 82.0, [
			["idle", "Idle", 0.0, -1.0, 1.0, 10, true],
			["walk", "Crawl", 0.0, -1.0, 1.0, 12, true],
			["roll", "ShellRoll", 0.0, -1.0, 1.0, 14, false],
			["hurt", "Hurt", 0.0, -1.0, 1.0, 16, false],
			["defeat", "Defeat", 0.0, -1.0, 1.0, 12, false],
		]],
		["ninja", "enemy", ["res://Flutte_scripts/ninja_3d.glb", 1.75, 0.0], 82.0, [
			["idle", "idle", 0.0, -1.0, 1.25, 8, true],
			["walk", "walk", 0.0, -1.0, 2.2, 10, true],
			["run", "run", 0.0, -1.0, 1.2, 16, true],
			["attack", "attack", 0.32, 1.05, 2.6, 24, false],
			["jump", "jump", 0.15, 1.0, 1.1, 16, false],
			["hurt", "hurt", 1.45, 2.35, 1.6, 16, false],
			["defeat", "ko", 0.0, 2.95, 1.6, 10, false],
		]],
		["bear", "enemy", ["res://Flutte_scripts/bear_3d.glb", 3.5, 0.0], 60.0, [
			["idle", "idle", 0.0, -1.0, 1.25, 8, true],
			["run", "run", 0.0, -1.0, 1.2, 16, true],
			["walk", "walk", 0.0, -1.0, 2.2, 10, true],
			["swipe", "attack", 0.32, 1.05, 2.0, 20, false],
			["slam", "jump", 0.15, 1.0, 1.1, 14, false],
			["roar", "victory", 1.55, 2.3, 0.9, 12, false],
			["hurt", "hurt", 1.45, 2.35, 1.6, 14, false],
			["defeat", "ko", 0.0, 2.95, 1.0, 10, false],
		]],
		["floater", "floater", "res://Flutte_scripts/floater_3d.glb", 82.0, [
			["idle", "", 0.0, 1.0, 1.0, 1, true],
		]],
	]
	_run.call_deferred()


func _make_stage() -> Array:
	var vp := SubViewport.new()
	vp.size = Vector2i(VIEW, VIEW)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.94, 0.94)
	env.ambient_light_energy = 0.75
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	sun.light_energy = 0.55
	sun.rotation_degrees = Vector3(-35.0, 35.0, 0.0)
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.rotation_degrees = Vector3(-7.0, 0.0, 0.0)
	vp.add_child(cam)
	cam.current = true
	return [vp, cam]


## Illustrated look: cel-shaded colour bands + a soft 3D rim/highlight, and ink lines
## around every part (an "inverted hull" drawn just behind each surface), like a 2D sheet.
var ink_scale := 1.0
var name_now := ""
func _flatten(n: Node) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		if m3.mesh == null:
			continue
		var h: float = maxf(m3.mesh.get_aabb().size.y, m3.mesh.get_aabb().size.x)
		var ink := StandardMaterial3D.new()
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.albedo_color = Color(0.17, 0.07, 0.07)
		ink.cull_mode = BaseMaterial3D.CULL_FRONT
		ink.grow = true
		ink.grow_amount = h * 0.016 * ink_scale
		for i in m3.mesh.get_surface_count():
			var src := m3.get_active_material(i)
			if src == null:
				continue
			if "outline" in src.resource_name.to_lower():
				m3.set_surface_override_material(i, src)
				continue
			if src is BaseMaterial3D:
				var m := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
				m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
				m.specular_mode = BaseMaterial3D.SPECULAR_TOON
				m.roughness = 0.55
				m.metallic = 0.0
				m.metallic_specular = 0.35
				m.rim_enabled = true
				m.rim = 0.55
				m.rim_tint = 0.15
				if name_now == "bear":
					m.albedo_color = Color(2.1, 1.75, 1.95)   # dark plum fur like the 2D sheet, not pure black
					m.rim = 0.8
				m.next_pass = ink
				m3.set_surface_override_material(i, m)


func _aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		if first:
			out = b
			first = false
		else:
			out = out.merge(b)
	return out


func _find(n: Node, cls: String) -> Node:
	if n.is_class(cls):
		return n
	for c in n.get_children():
		var f := _find(c, cls)
		if f:
			return f
	return null


func _run() -> void:
	for job in jobs:
		var name: String = job[0]
		var kind: String = job[1]
		var ppu: float = job[3]
		DirAccess.make_dir_recursive_absolute("/tmp/bake2/" + name)
		var st := _make_stage()
		var vp: SubViewport = st[0]
		var cam: Camera3D = st[1]
		cam.size = VIEW / (ppu * SS)
		var holder := Node3D.new()
		vp.add_child(holder)
		var ap: AnimationPlayer
		var yaw_node: Node3D
		var center_y := 1.0
		match kind:
			"flute":
				var m: Node3D = load("res://Flutte_scripts/flutte_model.gd").new()
				holder.add_child(m)
				m.call("setup", "res://Flutte_scripts")
				ap = m.get("_ap")
				yaw_node = m.get("_root")
				center_y = 1.05
			"enemy":
				var e: Node3D = load("res://Flutte_scripts/enemy_model3d.gd").new()
				holder.add_child(e)
				var a: Array = job[2]
				e.call("setup", a[0], a[1], {}, a[2])
				ap = e.get("_ap")
				yaw_node = e.get("_root")
				center_y = float(a[1]) * (0.55 if name != "bear" else 0.5)
				if a[2] > 0.0:
					center_y = 0.5
			"floater":
				var r: Node3D = (load(job[2]) as PackedScene).instantiate()
				r.scale = Vector3.ONE * (1.45 / 1.9)
				holder.add_child(r)
				var mi := _find(r, "MeshInstance3D") as MeshInstance3D
				if mi and mi.mesh:
					var src := mi.get_active_material(0)
					var mat := StandardMaterial3D.new()
					if src is BaseMaterial3D:
						mat.albedo_texture = (src as BaseMaterial3D).albedo_texture
					mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
					mat.roughness = 0.6
					mat.rim_enabled = true
					mi.set_surface_override_material(0, mat)
				yaw_node = r
				center_y = 0.0
		yaw_node.rotation.y = deg_to_rad(68.0)
		name_now = name
		_flatten(holder)
		await process_frame
		var box := _aabb(holder)
		print("BAKE box ", name, " ", box)
		cam.position = Vector3(0, box.get_center().y + 20.0 * tan(deg_to_rad(7.0)), 20.0)
		await process_frame
		var anchor := Vector2(cam.unproject_position(Vector3(0, box.position.y, 0)))
		var mm := {"ppu": ppu * SS, "base": ppu, "anchor": [anchor.x, anchor.y], "anims": {}}
		var test := OS.get_cmdline_user_args().has("test")
		for a in job[4]:
			var out: String = a[0]
			if test and not (out in ["idle", "attack", "swim", "run", "swipe"]):
				continue
			var clip: String = a[1]
			var fps: int = a[5]
			var t0: float = a[2]
			var t1: float = a[3]
			var spd: float = a[4]
			var n := 1
			if ap and clip != "":
				if not ap.has_animation(clip):
					print("BAKE missing ", name, " ", clip)
					continue
				if t1 < 0.0:
					t1 = ap.get_animation(clip).length
				n = maxi(1, int(round((t1 - t0) / spd * fps)))
				ap.play(clip)
				ap.speed_scale = 1.0
			if test:
				n = 1
			for i in n:
				if ap and clip != "":
					if test:
						ap.seek(t0 + (t1 - t0) * 0.45, true)
						await process_frame
						await RenderingServer.frame_post_draw
						vp.get_texture().get_image().save_png("/tmp/bake2/%s/%s_%03d.png" % [name, out, i])
						continue
					var tt := t0 + (float(i) / n) * (t1 - t0) if bool(a[6]) else t0 + (float(i) / maxf(1.0, n - 1)) * (t1 - t0)
					ap.seek(tt, true)
				await process_frame
				await RenderingServer.frame_post_draw
				var img := vp.get_texture().get_image()
				img.save_png("/tmp/bake2/%s/%s_%03d.png" % [name, out, i])
			mm["anims"][out] = {"frames": n, "fps": fps, "loop": bool(a[6])}
			print("BAKE ", name, " ", out, " ", n)
		meta[name] = mm
		vp.queue_free()
		await process_frame
	var f := FileAccess.open("/tmp/bake2/meta.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, "\t"))
	f.close()
	quit()
