## Générateur de pays, traduit de src/engine/generator/generate.ts. Chaque étape a son propre hasard.
class_name Generator
extends RefCounted

const MAX_SEED := 999_999_999

## Graine tapée par le joueur : 1 à 9 chiffres, sinon −1.
static func parse_seed(input: String) -> int:
	var text := input.strip_edges()
	var re := RegEx.create_from_string("^\\d{1,9}$")
	return int(text) if re.search(text) else -1

static func climate_of(lat: float, humidity: float) -> String:
	var distance := absf(lat)
	if distance > 62: return "froid"
	if distance > 43: return "oceanique"
	if distance > 28: return "subtropical" if humidity > 0.55 else "mediterraneen"
	return "aride" if humidity < 0.35 else "tropical"

## Position de `v` entre `min` et `max` sur une échelle logarithmique, de 0 à 1.
static func log_ratio(v: float, min_value: float, max_value: float) -> float:
	return Calc.clamp_num(log(v / min_value) / log(max_value / min_value), 0, 1)

static func _area(location: Dictionary, rng: Rng) -> float:
	var min_area: float = GameData.generator().area.min
	var raw := min_area * pow(location.maxArea / min_area, rng.next())
	return Calc.clamp_num(Calc.round_to(raw, 10 if raw < 10000 else 100), min_area, location.maxArea)

static func _resources(location: Dictionary, climate: String, rng: Rng) -> Dictionary:
	var c: Dictionary = GameData.generator().climates[climate]
	var r := {}
	r.fossil = Calc.score(location.fossil * 85 + rng.bell() * 20)
	r.renewable = Calc.score((location.wind * 0.6 + c.solar * 0.5) * 75 + rng.bell() * 14)
	r.minerals = Calc.score(40 + rng.bell() * 25)
	r.farmland = Calc.score(c.farmland + rng.bell() * 13)
	r.water = Calc.score(c.water + rng.bell() * 11)
	return r

static func _population(area: float, climate: String, r: Dictionary, rng: Rng, temper_rng: Rng) -> Dictionary:
	var p: Dictionary = GameData.generator().population
	var development := rng.next()
	var fertility: float = 0.5 + (r.farmland + r.water) / 160.0
	var density := minf(p.maxDensity, GameData.generator().climates[climate].density * fertility * exp(rng.bell() * p.spread))
	var raw := minf(maxf(area * density, p.min), area * p.maxDensity)
	var total := maxf(p.min, Calc.round_to(raw, 1000 if raw < 1e6 else 10000))
	var out := {}
	out.total = total
	out.density = Calc.js_round((total / area) * 10) / 10
	out.medianAge = Calc.js_round(Calc.clamp_num(18 + development * 26 + rng.bell() * 2.5, 16, 50))
	out.growth = Calc.js_round(Calc.clamp_num(2.9 - development * 3 + rng.bell() * 0.35, -1, 3.5) * 10) / 10
	out.education = Calc.score(8 + development * 84 + rng.bell() * 6)
	out.temper = temper_rng.pick(GameData.texts().tempers.keys())
	return out

static func _economy(location: Dictionary, climate: String, r: Dictionary, p: Dictionary, rng: Rng) -> Dictionary:
	var g: Dictionary = GameData.generator().gdp
	var people: float = p.total / 1e6
	var oil_rent := Calc.clamp_num((r.fossil - 45) / 55.0, 0, 1) / (1 + people / 12)
	var level := Calc.clamp_num((p.education / 100.0) * 0.82 + oil_rent * 0.4 + (0.05 if location.passage else 0.0) + rng.bell() * 0.08, 0, 1)
	var gdp := Calc.clamp_num(Calc.round_to(g.min * pow(g.max / g.min, level), 100), g.min, g.max)
	var wealth := log_ratio(gdp, g.min, g.max)
	var agriculture := Calc.js_round(Calc.clamp_num((2 + (1 - wealth) * 36) * (0.35 + r.farmland / 100.0), 1, 45))
	var industry := Calc.js_round(Calc.clamp_num(16 + r.fossil * 0.14 + r.minerals * 0.1 + rng.bell() * 5, 8, 100 - agriculture - 20))
	var warm := climate in ["mediterraneen", "tropical", "subtropical"]
	var strengths := [
		["hydrocarbures", r.fossil + 8 if r.fossil > 45 else 0.0],
		["renouvelables", r.renewable - 8],
		["mines", r.minerals + 4],
		["agriculture", r.farmland],
		["commerce", 60.0 if location.passage else 0.0],
		["tourisme", (56.0 if warm else 30.0) + p.education * 0.08],
		["technologies", p.education - 8 if p.education > 60 else 0.0],
		["industrie", 34 + minf(people, 25) * 1.4],
		["finance", 34 + wealth * 34 if p.education > 55 and people < 8 else 0.0],
		["peche", 46.0],
	]
	var noisy := strengths.filter(func(s): return s[1] > 0).map(func(s): return [s[0], s[1] + rng.bell() * 9])
	var best := Calc.sort_desc(noisy, func(s): return s[1]).slice(0, 2).map(func(s): return s[0])
	return {gdpPerCapita = gdp, agriculture = agriculture, industry = industry, services = 100 - agriculture - industry, advantages = best}

static func _institutions(r: Dictionary, p: Dictionary, e: Dictionary, rng: Rng) -> Dictionary:
	var regimes: Dictionary = GameData.generator().regimes
	var entries := []
	for id in regimes:
		var w: Dictionary = regimes[id]
		entries.append([id, maxf(0.1, w.base + (w.education * p.education) / 100.0 + (w.oil * r.fossil) / 100.0)])
	var regime: String = rng.weighted(entries)
	var g: Dictionary = GameData.generator().gdp
	var wealth := log_ratio(e.gdpPerCapita, g.min, g.max)
	var fragile := 12.0 if regime == "hybride" else 0.0
	var closed := 12.0 if regime in ["autoritaire", "hybride"] else 0.0
	var out := {regime = regime}
	out.stability = Calc.score(34 + wealth * 36 - fragile + rng.bell() * 13)
	out.corruption = Calc.score(72 - wealth * 30 - p.education * 0.2 + closed + rng.bell() * 12)
	out.angerHidden = regime == "autoritaire"
	return out

static func trait_allowed(t: Dictionary, c: Dictionary) -> bool:
	var q: Dictionary = t.get("requires", {})
	var at_least := func(v: float, key: String) -> bool: return not q.has(key) or v >= q[key]
	var at_most := func(v: float, key: String) -> bool: return not q.has(key) or v <= q[key]
	var democracy: bool = c.institutions.regime not in ["autoritaire", "hybride"]
	return at_least.call(c.economy.gdpPerCapita, "minGdp") and at_most.call(c.population.total, "maxPopulation") \
		and at_least.call(c.population.education, "minEducation") and at_least.call(c.resources.fossil, "minFossil") \
		and at_least.call(c.resources.farmland, "minFarmland") and at_least.call(c.resources.water, "minWater") \
		and at_least.call(c.population.medianAge, "minMedianAge") and at_most.call(c.population.medianAge, "maxMedianAge") \
		and (not q.get("passage", false) or c.location.passage != null) \
		and (not q.has("democracy") or q.democracy == democracy)

static func _traits(c: Dictionary, rng: Rng) -> Array:
	# Un trait lié au pays a deux fois plus de chances d'être choisi qu'un trait général.
	var pool := GameData.traits().filter(func(t): return trait_allowed(t, c)).map(func(t): return [t, 2 if t.has("requires") else 1])
	var first: Dictionary = rng.weighted(pool)
	return [first, rng.weighted(pool.filter(func(e): return e[0].id != first.id))]

static func _rate(r: Dictionary, p: Dictionary, e: Dictionary, i: Dictionary) -> Dictionary:
	var d: Dictionary = GameData.generator().difficulty
	var g: Dictionary = GameData.generator().gdp
	var risks := {
		poverty = 1 - log_ratio(e.gdpPerCapita, g.min, g.max),
		instability = 1 - i.stability / 100.0,
		corruption = i.corruption / 100.0,
		energy = 1 - maxf(r.fossil, r.renewable) / 100.0,
		food = 1 - (r.farmland + r.water) / 200.0,
		education = 1 - p.education / 100.0,
	}
	var total := 0.0
	var weighted := 0.0
	for id in risks:
		weighted += risks[id] * d.weights[id]
	for w in d.weights.values():
		total += w
	var average := (weighted / total) * 100
	# Une moyenne de 6 risques se tasse au milieu : on l'étire pour utiliser toute l'échelle.
	var value := Calc.score(50 + (average - d.center) * d.stretch)
	var label: String = d.levels[-1].label
	for level in d.levels:
		if value <= level.upTo:
			label = level.label
			break
	var causes := Calc.sort_desc(risks.keys(), func(id): return risks[id]).slice(0, 3)
	return {score = value, label = label, causes = causes}

static func _names(rng: Rng) -> Dictionary:
	var t := GameData.texts()
	var start: String = rng.pick(t.capitalStarts)
	var end: String = rng.pick(t.capitalEnds.hyphen if start.ends_with("-") else t.capitalEnds.joined)
	var country_name: String = rng.pick(t.nameStarts) + rng.pick(t.nameEnds)
	return {name = country_name, capital = start + end, motto = rng.pick(t.mottos)}

## Crée un pays. Chaque étape lit les précédentes et possède son propre hasard.
static func generate(seed: int) -> Dictionary:
	var location: Dictionary = Rng.create(seed, "location").pick(GameData.locations())
	var climate := climate_of(location.lat, location.humidity)
	var area := _area(location, Rng.create(seed, "area"))
	var resources := _resources(location, climate, Rng.create(seed, "resources"))
	var population := _population(area, climate, resources, Rng.create(seed, "population"), Rng.create(seed, "temper"))
	var economy := _economy(location, climate, resources, population, Rng.create(seed, "economy"))
	var institutions := _institutions(resources, population, economy, Rng.create(seed, "institutions"))
	var context := {location = location, resources = resources, population = population, economy = economy, institutions = institutions}
	var chosen := _traits(context, Rng.create(seed, "traits"))
	var country := {seed = seed, climate = climate, area = area, traits = chosen, difficulty = _rate(resources, population, economy, institutions)}
	country.merge(context)
	country.merge(_names(Rng.create(seed, "names")))
	return country.duplicate(true)
