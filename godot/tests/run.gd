## Lance tous les tests : godot --headless --path godot -s res://tests/run.gd [filtre]
extends SceneTree

## Compte les erreurs de script : sans lui, un test qui plante passerait pour réussi.
class Errors extends Logger:
	var messages: Array[String] = []
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, _error_type: int, _script_backtrace: Array[ScriptBacktrace]) -> void:
		messages.append("%s (%s:%d %s)" % [rationale if rationale != "" else code, file.get_file(), line, function])

func _initialize() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		only = a
	var errors := Errors.new()
	OS.add_logger(errors)
	var count := 0
	var failed: Array[String] = []
	var files := DirAccess.get_files_at("res://tests")
	files.sort()
	for file in files:
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		if only != "" and not file.contains(only):
			continue
		var script: Script = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			count += 1
			failed.append("%s : le fichier ne se charge pas (%s)" % [file, " ; ".join(errors.messages)])
			errors.messages.clear()
			continue
		var case: RefCounted = script.new()
		for method in case.get_method_list():
			var name: String = method.name
			if not name.begins_with("test_"):
				continue
			count += 1
			case.current = "%s › %s" % [file.trim_suffix(".gd"), name]
			var before: int = case.failures.size()
			errors.messages.clear()
			case.call(name)
			for m in errors.messages:
				case.failures.append("%s : erreur %s" % [case.current, m])
			if case.failures.size() == before:
				print("  ok   ", case.current)
		failed.append_array(case.failures)
	for f in failed:
		printerr("  ÉCHEC ", f)
	print("%d test%s, %d échec%s" % [count, "s" if count > 1 else "", failed.size(), "s" if failed.size() > 1 else ""])
	quit(1 if failed.size() > 0 or count == 0 else 0)
