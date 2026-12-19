## Palier du pays, de la ruine à la superpuissance, et rang parmi les 195 pays du monde.
## Les autres pays ne sont pas simulés : leurs scores suivent une liste fixe.
class_name Tiers
extends RefCounted

static func score(s: Dictionary) -> float:
	var g := State.gauges(s)
	var blocs := 0.0
	for b in State.BLOCS:
		blocs += s.vars[b] / State.BLOCS.size()
	var layers := 0.0
	for l in State.LAYERS:
		layers += s.vars[l] / State.LAYERS.size()
	var w: Dictionary = GameData.tiers().weights
	return w.prosperity * g.prosperity + w.stability * g.stability + w.autonomy * g.autonomy + w.influence * (blocs + layers) / 2

## Palier d'un score. On descend seulement si on passe nettement sous le seuil, pour éviter le clignotement.
## `current` : palier actuel, ou -1.
static func tier_for(value: float, current: int) -> int:
	var from: Array = GameData.tiers().from
	var tier := 0
	for i in from.size():
		if value >= from[i]:
			tier = i
	if tier < current and value >= from[current] - GameData.tiers().margin:
		return current
	return tier

static func index(s: Dictionary) -> int:
	return int(s.tier)

static func id_of(i: int) -> String:
	return GameData.tiers().ids[i]

static func rank_for(value: float) -> int:
	var w: Dictionary = GameData.tiers().world
	var others := int(w.countries) - 1
	var above := 0
	for i in others:
		if w.low + (w.high - w.low) * pow(i / float(others - 1), w.curve) > value:
			above += 1
	return 1 + above

static func rank(s: Dictionary) -> int:
	return rank_for(score(s))

static func setup(s: Dictionary) -> void:
	s.tier = tier_for(score(s), -1)
	s.bestRank = rank(s)
	s.worstRank = s.bestRank
	s.titles = []

## Met à jour le palier et les records. Renvoie les annonces à faire au bilan.
static func year_end(s: Dictionary) -> Array:
	var signals := []
	var next := tier_for(score(s), int(s.tier))
	if next != int(s.tier):
		signals.append("tier.up" if next > s.tier else "tier.down")
	s.tier = next
	var now := rank(s)
	s.bestRank = mini(int(s.bestRank), now)
	s.worstRank = maxi(int(s.worstRank), now)
	for title in [["title.first", 1], ["title.last", int(GameData.tiers().world.countries)]]:
		if now == title[1] and title[0] not in s.titles:
			s.titles.append(title[0])
			signals.append(title[0])
	return signals
