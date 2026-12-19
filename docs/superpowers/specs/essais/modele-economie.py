"""Essai jetable du modèle économique de la 0.5 : référence des formules et des valeurs.
Lancer : python3 docs/superpowers/specs/essais/modele-economie.py
Le reste du pays (technologie, relations, autonomie) est simplifié ici ; le jeu garde ses propres règles."""
import math
import random
import statistics

POSTS = ("school", "health", "social", "works", "security", "admin")
# Valeurs tirées des études (voir le catalogue de sources).
STUDY = dict(convergence=.02, school=.09, works=.106, taxElasticity=.25, spendingMultiplier=.8, okun=.4, debtRate=.00035)
# Réglages inventés.
GAME = dict(pace=3, world=.015, worldShare=.35, corruption=.006, openness=.6, worksWear=.05, baseRate=.02, mistrustRate=.0004,
            rateFrom=60, snowball=.011, wearFrom=1, wearMax=6, maxFall=-12, maxRise=14)


def clamp(v, low, high): return max(low, min(high, v))


def prosperity(gdp): return clamp(math.log(gdp / 1500) / math.log(70000 / 1500) * 100, 0, 100)


def needs(gdp):
    """Ce que les habitants attendent de chaque poste, en % du PIB : plus le pays est riche, plus ils attendent."""
    w = prosperity(gdp) / 100
    return dict(school=2.5 + 2.5 * w, health=1.5 + 6.5 * w, social=1 + 14 * w, works=2.5 + w, security=2.5 + .5 * w, admin=5 + w)


def over(c, post): return c["spending"][post] - needs(c["gdp"])[post]


def collected(c):
    """Part de l'impôt voté réellement encaissée."""
    return clamp(.55 + .12 * math.log(c["gdp"] / 1500) - .0025 * c["corruption"] + .03 * over(c, "admin"), .25, .97)


def base_level(c):
    """Logarithme du niveau de richesse que les politiques permettent, à une constante du pays près."""
    years = 2 + .12 * c["education"]
    return (STUDY["school"] * (years - 13) + STUDY["works"] * math.log(max(c["works"], 2) / 60)
            - GAME["corruption"] * (c["corruption"] - 20) + STUDY["taxElasticity"] * math.log((1 - clamp(c["taxes"] / 100, 0, .8)) / .65))


def debt_ceiling(c): return 70 + .9 * prosperity(c["gdp"]) + .6 * (c["trust"] - 50)


def interest_rate(c):
    return (GAME["baseRate"] + max(0, c["debt"] - GAME["rateFrom"]) * STUDY["debtRate"] + max(0, 50 - c["trust"]) * GAME["mistrustRate"])


def new_country(rng):
    w = rng.random()
    gdp = 1500 * (70000 / 1500) ** w
    c = dict(gdp=gdp, start=gdp, education=clamp(25 + 60 * w + rng.gauss(0, 8), 10, 95), corruption=clamp(72 - 45 * w + rng.gauss(0, 9), 3, 95),
             stability=clamp(34 + 36 * w + rng.gauss(0, 10), 10, 90), anger=20, trust=50, snowball=0, gap=0, growth=0, works=25 + 45 * w,
             debt=30 + 30 * w, spending=needs(gdp), year=0, idle=0, falls=0, defaults=0, relations=50, technology=35 + 30 * w, autonomy=45,
             taxMultiplier=rng.uniform(.5, 3))
    c["taxes"] = 30
    c["taxes"] = clamp((sum(c["spending"].values()) + c["debt"] * .02 - 1) / collected(c), 10, 60)
    c["lastTaxes"], c["lastSpending"] = c["taxes"], sum(c["spending"].values())
    c["fit"] = math.log(gdp) + .10 + .25 * (1 - w) - base_level(c)
    return c


def score(c):
    return .40 * prosperity(c["gdp"]) + .25 * c["stability"] + .15 * c["autonomy"] + .20 * (c["relations"] + c["technology"]) / 2


def year(c, policy, rng):
    reform = policy(c)
    c["idle"] = 0 if reform else c["idle"] + 1
    c["year"] += 1
    total = sum(c["spending"].values())
    more, tax = total - c["lastSpending"], c["taxes"] - c["lastTaxes"]
    c["lastSpending"], c["lastTaxes"] = total, c["taxes"]
    # Court terme : l'activité s'écarte de la normale, puis y revient.
    old = c["gap"]
    c["gap"] = clamp(.5 * old + GAME["openness"] * (STUDY["spendingMultiplier"] * more - .5 * c["taxMultiplier"] * tax) + rng.gauss(0, .8), -12, 12)
    # Long terme : le pays se rapproche de son niveau possible.
    level = c["fit"] + base_level(c) + c["snowball"] + GAME["world"] * GAME["pace"] * GAME["worldShare"] * c["year"]
    trend = clamp(STUDY["convergence"] * GAME["pace"] * (level - math.log(c["gdp"])) * 100, GAME["maxFall"], GAME["maxRise"])
    c["gdp"] = max(500, c["gdp"] * math.exp(trend / 100))
    c["growth"] = trend + c["gap"] - old
    unemployment = clamp(7 - STUDY["okun"] * c["gap"] + .4 * max(0, 1 - trend), 2, 45)
    # Ce que produisent les postes du budget, et l'usure d'un pays qu'on ne réforme plus.
    wear = clamp(c["idle"] - GAME["wearFrom"], 0, GAME["wearMax"])
    c["education"] = clamp(c["education"] + 1.2 * over(c, "school") - WEAR["education"] * wear, 0, 100)
    c["works"] = c["works"] * (1 - GAME["worksWear"]) / (1 + trend / 100) + c["spending"]["works"]
    c["corruption"] = clamp(c["corruption"] - .6 * over(c, "admin") - .7 * over(c, "security") + WEAR["corruption"] * wear
                            - .03 * (c["trust"] - 50) + c.pop("lessCorruption", 0), 2, 98)
    c["trust"] = clamp(c["trust"] + .54 * (c["growth"] - 2.5) + .04 * (45 - c["corruption"]) - .06 * (c["trust"] - 50)
                       + .35 * over(c, "health") + .175 * over(c, "social") - WEAR["trust"] * wear, 0, 100)
    c["snowball"] = clamp(c["snowball"] + GAME["pace"] * GAME["snowball"] * (c["trust"] - 50) / 50, -2.2, 2.2)
    c["technology"] = clamp(c["technology"] + .04 * (c["education"] - c["technology"]) + .5 * over(c, "school"), 2, 100)
    c["relations"] = clamp(c["relations"] + .05 * (50 - c["relations"]) + .04 * (c["trust"] - 50) + c.pop("friends", 0), 0, 100)
    c["autonomy"] = clamp(c["autonomy"] + c.pop("independence", 0), 0, 100)
    # Colère et stabilité.
    missing = -min(0, over(c, "health")) - .5 * min(0, over(c, "social"))
    c["anger"] = clamp(c["anger"] - 3 + (4 if c["growth"] < 0 else 0) + max(0, c["corruption"] - 50) / 12 + .5 * max(0, unemployment - 8)
                       + 1.5 * max(0, -more) + .4 * max(0, tax) + missing + .1 * max(0, -c["debt"] - 20), 0, 100)
    c["stability"] = clamp(c["stability"] + .18 * (74 - .5 * c["anger"] - .2 * c["corruption"] + .12 * (c["trust"] - 50)
                                                   + 2 * over(c, "security") - c["stability"]), 0, 100)
    # Dette : égalité comptable.
    primary = total - c["taxes"] * collected(c)
    c["debt"] = c["debt"] * (1 + interest_rate(c)) / (1 + c["growth"] / 100 + .01) + primary
    if c["debt"] > debt_ceiling(c):          # faillite
        c["defaults"] += 1
        c["debt"] *= .45
        c["trust"] = clamp(c["trust"] - 30, 0, 100)
        c["snowball"] = max(-2.2, c["snowball"] - .3)
        c["gdp"] *= .94
        c["anger"] = clamp(c["anger"] + 8, 0, 100)
        c["spending"] = {p: v * .85 for p, v in c["spending"].items()}
        c["lastSpending"] = sum(c["spending"].values())
    if c["anger"] >= 70 and rng.random() < .35:   # le dirigeant s'accroche au pouvoir
        c["falls"] += 1
        c["anger"] -= 25
        c["stability"] = clamp(c["stability"] - 12, 0, 100)
        c["trust"] = clamp(c["trust"] - 12, 0, 100)
        c["relations"] = clamp(c["relations"] - 8, 0, 100)
        c["gdp"] *= .96


WEAR = dict(education=.05, corruption=.1, trust=.2)


def balance(c, deficit): c["taxes"] = clamp((sum(c["spending"].values()) + c["debt"] * .02 - deficit) / collected(c), 10, 55)


def perfect(c):
    n, good = needs(c["gdp"]), c["year"] > 2 and c["debt"] < debt_ceiling(c) - 45
    c["spending"] = {p: n[p] * ((1.22 if good else 1) + (.25 if p in ("school", "admin", "works") else 0)) for p in POSTS}
    balance(c, 2 if good else -1)
    if c["year"] % 2 == 0:
        c["lessCorruption"], c["friends"], c["independence"] = -3, 3, 2
    return True


def decent(c):
    c["spending"] = needs(c["gdp"])
    balance(c, 1)
    if c["year"] % 3 == 0:
        c["lessCorruption"] = -1.5
    return c["year"] % 3 == 0


def worst(c):
    n = needs(c["gdp"])
    c["spending"] = {p: n[p] * (1.2 if p == "social" else .35) for p in POSTS}
    c["taxes"], c["lessCorruption"], c["friends"], c["independence"] = 12, 2, -2, -1
    return True


def scaled(factor, taxes=None):
    def policy(c):
        c["spending"] = {p: v * factor for p, v in needs(c["gdp"]).items()}
        if taxes:
            c["taxes"] = taxes
        return c["year"] < 2
    return policy


POLICIES = {"partie parfaite": perfect, "correcte": decent, "reconduire": lambda c: False, "tout couper": scaled(.6, 20),
            "tout dépenser": scaled(1.4), "pire partie": worst}

if __name__ == "__main__":
    tenth = lambda list_: [round(x, 1) for x in statistics.quantiles(list_, n=10)][::4]
    print("départ : score", tenth([score(new_country(random.Random(i))) for i in range(400)]))
    for name, policy in POLICIES.items():
        ends, hits = [], []
        for i in range(400):
            rng = random.Random(i)
            c, hit = new_country(rng), None
            for t in range(40):
                year(c, policy, rng)
                if hit is None and (score(c) <= 18 if policy is worst else score(c) >= 80):
                    hit = t + 1
            ends.append(c)
            hits += [hit] if hit else []
        print(f"{name:16} score {tenth([score(c) for c in ends])}  richesse x{tenth([c['gdp'] / c['start'] for c in ends])}  "
              f"faillites {tenth([c['defaults'] for c in ends])}  chutes {tenth([c['falls'] for c in ends])}  "
              f"extrême atteint : {len(hits) // 4} % des pays" + (f", an {statistics.median(hits):.0f}" if hits else ""))
