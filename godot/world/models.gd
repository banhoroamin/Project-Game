## Modèles 3D libres (Kenney, CC0) : chargement, mise à l'échelle, animations.
## Les sources sont notées dans assets/CREDITS.md.
class_name Models
extends RefCounted

const CHARACTERS := [
	"res://assets/characters/character-male-a.glb", "res://assets/characters/character-male-b.glb",
	"res://assets/characters/character-male-c.glb", "res://assets/characters/character-male-d.glb",
	"res://assets/characters/character-male-e.glb", "res://assets/characters/character-male-f.glb",
	"res://assets/characters/character-male-g.glb", "res://assets/characters/character-female-a.glb",
	"res://assets/characters/character-female-b.glb", "res://assets/characters/character-female-c.glb",
	"res://assets/characters/character-female-d.glb", "res://assets/characters/character-female-e.glb",
	"res://assets/characters/character-female-f.glb",
]
const LEADER := "res://assets/characters/character-male-d.glb"
const HOUSES := [
	"res://assets/houses/building-type-a.glb", "res://assets/houses/building-type-b.glb",
	"res://assets/houses/building-type-c.glb", "res://assets/houses/building-type-d.glb",
	"res://assets/houses/building-type-e.glb", "res://assets/houses/building-type-f.glb",
	"res://assets/houses/building-type-g.glb", "res://assets/houses/building-type-h.glb",
]
const TOWERS := [
	"res://assets/city/building-skyscraper-a.glb", "res://assets/city/building-skyscraper-b.glb",
	"res://assets/city/building-skyscraper-c.glb", "res://assets/city/building-skyscraper-d.glb",
	"res://assets/city/building-skyscraper-e.glb",
]
const BOATS := [
	"res://assets/boats/boat-fishing-small.glb", "res://assets/boats/boat-sail-a.glb",
	"res://assets/boats/boat-tug-a.glb", "res://assets/boats/ship-small.glb",
]
## Arbres des pays chauds, puis des pays tempérés.
const PALMS := ["res://assets/nature/tree_palmTall.glb", "res://assets/nature/tree_palmBend.glb", "res://assets/nature/tree_palmShort.glb"]
const LEAFY := ["res://assets/nature/tree_default.glb", "res://assets/nature/tree_oak.glb", "res://assets/nature/tree_fat.glb", "res://assets/nature/tree_detailed.glb"]
const TREES := PALMS + LEAFY
const FURNITURE := {
	"desk": "res://assets/furniture/desk.glb", "chair": "res://assets/furniture/chairDesk.glb",
	"bookcase": "res://assets/furniture/bookcaseClosedWide.glb", "plant": "res://assets/furniture/pottedPlant.glb",
	"lamp": "res://assets/furniture/lampSquareFloor.glb",
}

static var _meshes := {}

static func all() -> Array:
	return CHARACTERS + HOUSES + TOWERS + BOATS + TREES + FURNITURE.values()

## Le modèle `path`, mis à l'échelle pour mesurer `tall` mètres de haut (0 : taille d'origine).
static func spawn(path: String, tall := 0.0) -> Node3D:
	var scene := load(path) as PackedScene
	if scene == null:
		return null
	var n := scene.instantiate() as Node3D
	if tall > 0.0:
		var h := height(n)
		if h > 0.0:
			n.scale = Vector3.ONE * (tall / h)
	return n

## Hauteur du modèle en mètres, échelle comprise.
static func height(n: Node3D) -> float:
	return bounds(n).size.y

## Boîte englobante du modèle, dans le repère de son parent.
static func bounds(n: Node3D) -> AABB:
	return _bounds(n, Transform3D())

static func _bounds(n: Node, parent: Transform3D) -> AABB:
	var t: Transform3D = parent * ((n as Node3D).transform if n is Node3D else Transform3D())
	var box := AABB()
	var empty := true
	if n is MeshInstance3D:
		box = t * (n as MeshInstance3D).get_aabb()
		empty = false
	for c in n.get_children():
		var b := _bounds(c, t)
		if b.size != Vector3.ZERO:
			box = b if empty else box.merge(b)
			empty = false
	return box

static func player(n: Node) -> AnimationPlayer:
	var found := n.find_children("*", "AnimationPlayer", true, false)
	return found[0] if found.size() > 0 else null

## Joue une animation ; marche, course, attente et gestes de la foule tournent en boucle.
static func play(n: Node, move: String, speed := 1.0) -> void:
	var p := player(n)
	if p == null or not p.has_animation(move):
		return
	if move in ["idle", "walk", "sprint", "crouch", "emote-yes", "emote-no"]:
		p.get_animation(move).loop_mode = Animation.LOOP_LINEAR
	if p.current_animation != move:
		p.play(move, 0.2, speed)
	else:
		p.speed_scale = speed

## Le maillage d'un modèle sans animation, pour en poser des centaines (arbres).
static func mesh(path: String) -> Mesh:
	if not _meshes.has(path):
		var n := spawn(path)
		var found := n.find_children("*", "MeshInstance3D", true, false) if n else []
		_meshes[path] = (found[0] as MeshInstance3D).mesh if found.size() > 0 else null
		if n:
			n.free()
	return _meshes[path]
