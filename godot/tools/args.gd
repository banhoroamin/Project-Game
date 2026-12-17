## Options de la ligne de commande, après « -- » : --nom=valeur ou --nom.
class_name Args
extends RefCounted

static func read() -> Dictionary:
	var out := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			out[kv[0]] = kv[1] if kv.size() > 1 else "1"
	return out

## Enregistre l'image de la fenêtre après `frames` images, puis quitte.
static func shot_later(node: Node, path: String, frames := 40) -> void:
	for i in frames:
		await node.get_tree().process_frame
	node.get_viewport().get_texture().get_image().save_png(path)
	node.get_tree().quit()
