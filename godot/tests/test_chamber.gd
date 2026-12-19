extends "res://tests/case.gd"

func test_vote_lasts_about_five_seconds() -> void:
	var p := Parliament.new()
	var ends := []
	p.finished.connect(func(): ends.append(true))
	p.play("vote", "Grand débat national", "Adopté.")
	p.advance(4.0)
	same(ends.size(), 0, "fini trop tôt")
	p.advance(1.5)
	same(ends.size(), 1, "pas fini après 5,5 s")
	p.advance(3.0)
	same(ends.size(), 1, "fini deux fois")
	p.free()

func test_scene_can_be_skipped() -> void:
	for kind in ["vote", "force", "decree"]:
		var p := Parliament.new()
		var ends := []
		p.finished.connect(func(): ends.append(true))
		p.play(kind, "Mesure", "Texte")
		p.skip()
		same(ends.size(), 1, "Échap ne passe pas la scène " + kind)
		p.free()

func test_force_makes_deputies_boo() -> void:
	var p := Parliament.new()
	p.play("force", "Mesure", "49.3 !")
	p.advance(1.0)
	same(p.mood, "boo", "les députés ne huent pas le 49.3")
	p.play("vote", "Mesure", "Adopté.")
	p.advance(1.0)
	same(p.mood, "cheer", "les députés n'applaudissent pas le vote")
	p.free()

func _decree() -> Array:
	var p := Parliament.new()
	var ends := []
	p.finished.connect(func(): ends.append(true))
	p.play("decree", "Décret", "Texte")
	return [p, ends]

func test_decree_waits_for_signature() -> void:
	var r := _decree()
	r[0].advance(20.0)
	same(r[1].size(), 0, "le décret se signe tout seul")
	r[0].free()

func test_mouse_signature_ends_decree() -> void:
	var r := _decree()
	var p: Parliament = r[0]
	p.pen_down(Vector2(-0.3, 0.3))
	p.pen_move(Vector2(-0.1, 0.4))
	p.advance(2.0)
	same(r[1].size(), 0, "un petit trait suffit à signer")
	for k in 8:
		p.pen_move(Vector2(-0.3 + 0.08 * k, 0.3 + 0.1 * (k % 2)))
	p.pen_up()
	check(p.ink >= Parliament.INK_NEEDED, "le trait n'a pas été compté")
	check(p.strokes() > 0, "la signature n'est pas dessinée")
	p.advance(0.5)
	same(r[1].size(), 0, "la signature disparaît sans laisser le temps de la voir")
	p.advance(1.0)
	same(r[1].size(), 1, "le décret signé ne se termine pas")
	p.free()

func test_moving_without_pen_down_draws_nothing() -> void:
	var r := _decree()
	var p: Parliament = r[0]
	for k in 10:
		p.pen_move(Vector2(-0.4 + 0.08 * k, 0.3))
	same(p.ink, 0.0, "la souris dessine sans bouton appuyé")
	p.free()

func test_holding_key_signs() -> void:
	var r := _decree()
	var p: Parliament = r[0]
	for k in 60:
		p.scribble(0.05)
	p.advance(1.5)
	same(r[1].size(), 1, "maintenir la touche ne signe pas")
	p.free()

func test_new_decree_starts_blank() -> void:
	var r := _decree()
	var p: Parliament = r[0]
	for k in 60:
		p.scribble(0.05)
	p.play("decree", "Décret", "Autre")
	same(p.ink, 0.0, "l'encre du décret précédent reste")
	same(p.strokes(), 0, "le dessin du décret précédent reste")
	p.free()

## La phrase du décret doit tenir dans une fenêtre 4:3, quitte à passer à la ligne.
func test_decree_text_fits_a_narrow_window() -> void:
	var room := Parliament.new()
	room.play("decree", "Décret", "Payer les fonctionnaires en noix de coco : décret signé.")
	var away: float = room.camera.position.distance_to(room._subtitle.position)
	var visible_width := 2 * away * tan(deg_to_rad(room.camera.fov / 2)) * 4 / 3
	check(room._subtitle.width * room._subtitle.pixel_size <= visible_width, "phrase plus large que l'écran")
	room.free()
