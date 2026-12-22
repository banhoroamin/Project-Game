## Un petit nuage de bruit répétable, partagé par le sol et la mer : bien moins cher à lire qu'à calculer.
class_name Grain
extends RefCounted

const CELLS := 64
const PIXELS := 256

static var _texture: ImageTexture

static func texture() -> ImageTexture:
	if _texture == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var table := PackedFloat32Array()
		for k in CELLS * CELLS:
			table.append(rng.randf())
		var data := PackedByteArray()
		data.resize(PIXELS * PIXELS)
		var step := float(CELLS) / PIXELS
		for y in PIXELS:
			var j := int(y * step)
			var v := smoothstep(0.0, 1.0, y * step - j)
			var below := (j + 1) % CELLS
			for x in PIXELS:
				var i := int(x * step)
				var u := smoothstep(0.0, 1.0, x * step - i)
				var right := (i + 1) % CELLS
				data[y * PIXELS + x] = int(255 * lerpf(lerpf(table[j * CELLS + i], table[j * CELLS + right], u), lerpf(table[below * CELLS + i], table[below * CELLS + right], u), v))
		var picture := Image.create_from_data(PIXELS, PIXELS, false, Image.FORMAT_L8, data)
		picture.generate_mipmaps()
		_texture = ImageTexture.create_from_image(picture)
	return _texture
