## Couleurs des maisons : les toits suivent le climat, les murs changent d'une maison à l'autre.
## On repeint des cases de la palette Kenney, sans toucher aux modèles.
class_name Facades
extends RefCounted

const WALLS := ["f6ead2", "f0d2b0", "e9c3b0", "dfe5dc"]
const TIMBER := "6a5446"
## Cases de 32 × 128 pixels dans la palette : colonne, ligne.
const ROOF_TILE := Vector2i(1, 1)
const BUSH_TILE := Vector2i(3, 3)
const WALL_TILE := Vector2i(7, 2)
const TIMBER_TILE := Vector2i(1, 2)

## Une matière par couleur de mur, tirée de la matière d'origine des maisons.
static func materials(base: BaseMaterial3D, roof: Color, leaf: Color) -> Array[Material]:
	var out: Array[Material] = []
	for k in WALLS.size():
		var picture := base.albedo_texture.get_image()
		if picture.is_compressed():
			picture.decompress()
		picture.clear_mipmaps()
		picture.convert(Image.FORMAT_RGBA8)
		var tone := roof.lightened(0.08 * (k % 2)).darkened(0.1 * (k / 2))
		_repaint(picture, ROOF_TILE, tone)
		_repaint(picture, BUSH_TILE, leaf)
		_repaint(picture, WALL_TILE, Color(WALLS[k]))
		_repaint(picture, TIMBER_TILE, Color(TIMBER))
		var m: BaseMaterial3D = base.duplicate()
		m.albedo_texture = ImageTexture.create_from_image(picture)
		m.roughness = 0.9
		out.append(m)
	return out

## Remplace la couleur d'une case en gardant son dégradé de haut en bas.
static func _repaint(picture: Image, tile: Vector2i, color: Color) -> void:
	var from := tile * Vector2i(32, 128)
	var top := maxf(0.01, picture.get_pixelv(from + Vector2i(16, 2)).get_luminance())
	for y in 128:
		var light := clampf(picture.get_pixelv(from + Vector2i(16, y)).get_luminance() / top, 0.72, 1.0)
		picture.fill_rect(Rect2i(from + Vector2i(0, y), Vector2i(32, 1)), color * Color(light, light, light))
