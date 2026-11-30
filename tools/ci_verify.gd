extends SceneTree
## Loads every script, shader and scene headlessly; exits 1 on any failure.
func _initialize() -> void:
	var bad := 0
	var files := []
	_walk("res://", files)
	for f in files:
		var r = load(f)
		if r == null:
			print("CI_VERIFY: FAIL ", f); bad += 1
		elif r is Script and not (r as Script).can_instantiate():
			print("CI_VERIFY: FAIL (does not compile) ", f); bad += 1
		else:
			print("CI_VERIFY: ok   ", f)
	print("CI_VERIFY: ", "PASS" if bad == 0 else "FAIL", " (", files.size(), " files)")
	quit(1 if bad > 0 else 0)

func _walk(dir: String, out: Array) -> void:
	for d in DirAccess.get_directories_at(dir):
		if d.begins_with(".") or d == "tools" or d == "build":
			continue
		_walk(dir.path_join(d), out)
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") or f.ends_with(".gdshader") or f.ends_with(".tscn"):
			out.append(dir.path_join(f))
