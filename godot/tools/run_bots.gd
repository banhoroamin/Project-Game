## godot --headless --path godot -s res://tools/run_bots.gd [-- nombre de pays]
extends SceneTree

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var count := int(args[0]) if args.size() > 0 else 1000
	var table := Bots.table(count)
	print("%d pays, 40 ans" % count)
	for p in table:
		var r: Dictionary = table[p]
		print("%-11s superpuissance %3d %% (an %2d)  ruine %3d %% (an %2d)  score %3d  richesse x%.1f  dette %4d  confiance %3d  faillites %d  chutes %d  bloquées %d  infinis %d  choix %d %%  scandales %d" % [p,
			roundi(r.top * 100), r.topYear, roundi(r.bottom * 100), r.bottomYear, roundi(r.score), r.wealth, roundi(r.debt), roundi(r.trust), r.defaults, r.falls, r.stuck, r.broken, roundi(r.choice * 100), r.scandals])
	print("correcte au-dessus de reconduire : %d %%" % roundi(table.correcte.better * 100))
	quit()
