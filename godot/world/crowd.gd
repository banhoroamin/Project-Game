## Les habitants de l'île et leur humeur. Tout est visuel : rien ici ne modifie la partie.
class_name Crowd
extends Node3D

const NEAR := 24.0
## Distance à laquelle on peut parler à un habitant (touche E).
const TALK_RADIUS := 5.5
const THROW_EVERY := 1.6
const MAX_CITIZENS := 60

var popularity := 60
var hidden := false
var citizens: Array[Citizen] = []
var _leader: Leader
var _cooldown := 2.0
var _rng := RandomNumberGenerator.new()

## Fans à partir de 65, calme de 35 à 64 ; en dessous, hostile en démocratie, apeurée en dictature.
static func mood_for(pop: int, is_hidden: bool) -> String:
	if pop >= 65:
		return "fans"
	if pop >= 35:
		return "calm"
	return "afraid" if is_hidden else "hostile"

func setup(island: Island, leader: Leader, seed_value: int) -> void:
	_leader = leader
	_rng.seed = seed_value
	var k := 0
	for h in island.terrain.houses():
		for extra in 2:
			if citizens.size() >= MAX_CITIZENS:
				return
			var at := Vector3(h[0] + 4 + extra * 2, 0, h[1] + 3 - extra * 5)
			at.y = island.ground(at.x, at.z)
			if at.y < 0.5:
				continue
			var c := Citizen.new()
			add_child(c)
			c.setup(seed_value * 100 + k, at, island.ground)
			citizens.append(c)
			k += 1

## L'habitant le plus proche du dirigeant, à moins de `radius` mètres, ou null.
func nearest(p: Vector3, radius := 3.0) -> Citizen:
	var best: Citizen = null
	for c in citizens:
		var d := c.position.distance_to(p)
		if d < radius and (best == null or d < best.position.distance_to(p)):
			best = c
	return best

func _process(delta: float) -> void:
	if _leader == null:
		return
	var mood := mood_for(popularity, hidden)
	var where := _leader.global_position
	var throwers: Array[Citizen] = []
	for c in citizens:
		var near := c.position.distance_to(where) < NEAR
		c.think(delta, where, mood, near)
		var d := c.position.distance_to(where)
		if near and mood == "hostile" and d > 3 and d < 16:
			throwers.append(c)
		if near and mood == "fans" and _rng.randf() < delta * 0.15:
			c.flash()
	_cooldown -= delta
	if _cooldown <= 0 and not throwers.is_empty():
		_cooldown = THROW_EVERY + _rng.randf() * 1.5
		var who := throwers[_rng.randi() % throwers.size()]
		who.throw_gesture()
		Projectile.throw(get_parent(), "tomato" if _rng.randf() < 0.65 else "egg", who.position + Vector3(0, 1.8, 0), _leader)
		who.say("Tenez, c'est de saison !" if _rng.randf() < 0.5 else "Pour le budget !", 1.6)

## Pluie de confettis, par exemple pour une inauguration.
static func confetti(parent: Node, at: Vector3) -> void:
	var parts := CPUParticles3D.new()
	parts.one_shot = true
	parts.amount = 140
	parts.lifetime = 2.6
	parts.explosiveness = 0.9
	parts.direction = Vector3.UP
	parts.spread = 40
	parts.initial_velocity_min = 7
	parts.initial_velocity_max = 11
	parts.gravity = Vector3(0, -4, 0)
	parts.mesh = Shapes.box(Vector3(0.12, 0.02, 0.08))
	var colors := Gradient.new()
	colors.colors = PackedColorArray([Color("d9a441"), Color("ab1560"), Color("7fb5cb"), Color("4b7f63")])
	colors.offsets = PackedFloat32Array([0, 0.33, 0.66, 1])
	parts.color_initial_ramp = colors
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	parts.material_override = mat
	parts.position = at
	parts.emitting = true
	parent.add_child(parts)
	parts.finished.connect(parts.queue_free)
