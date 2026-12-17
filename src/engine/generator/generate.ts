import { locations, settings, texts, traits, type Advantage, type Cause, type Climate, type Location, type Regime, type Temper, type Trait } from '../../data';
import { createRng, type Rng } from '../rng';
import type { Country, Difficulty, Economy, Institutions, Population, Resources } from './types';

export const MAX_SEED = 999_999_999;
const clamp = (v: number, min: number, max: number) => Math.max(min, Math.min(max, v));
const score = (v: number) => Math.round(clamp(v, 0, 100));
const round = (v: number, step: number) => Math.round(v / step) * step;
/** Position de `v` entre `min` et `max` sur une échelle logarithmique, de 0 à 1. */
const logRatio = (v: number, min: number, max: number) => clamp(Math.log(v / min) / Math.log(max / min), 0, 1);

export function parseSeed(input: string): number | null {
  const text = input.trim();
  return /^\d{1,9}$/.test(text) ? Number(text) : null;
}

export function climateOf(lat: number, humidity: number): Climate {
  const distance = Math.abs(lat);
  if (distance > 62) return 'froid';
  if (distance > 43) return 'oceanique';
  if (distance > 28) return humidity > 0.55 ? 'subtropical' : 'mediterraneen';
  return humidity < 0.35 ? 'aride' : 'tropical';
}

function makeArea(location: Location, rng: Rng): number {
  const { min } = settings.area, raw = min * Math.pow(location.maxArea / min, rng.next());
  return clamp(round(raw, raw < 10000 ? 10 : 100), min, location.maxArea);
}

function makeResources(location: Location, climate: Climate, rng: Rng): Resources {
  const c = settings.climates[climate];
  return {
    fossil: score(location.fossil * 85 + rng.bell() * 20),
    renewable: score((location.wind * 0.6 + c.solar * 0.5) * 75 + rng.bell() * 14),
    minerals: score(40 + rng.bell() * 25),
    farmland: score(c.farmland + rng.bell() * 13),
    water: score(c.water + rng.bell() * 11),
  };
}

function makePopulation(area: number, climate: Climate, r: Resources, rng: Rng, temperRng: Rng): Population {
  const p = settings.population, development = rng.next();   // tirage uniforme : autant de pays en retard que de pays avancés
  const fertility = 0.5 + (r.farmland + r.water) / 160;
  const density = Math.min(p.maxDensity, settings.climates[climate].density * fertility * Math.exp(rng.bell() * p.spread));
  const raw = Math.min(Math.max(area * density, p.min), area * p.maxDensity);
  const total = Math.max(p.min, round(raw, raw < 1e6 ? 1000 : 10000));
  return {
    total, density: Math.round((total / area) * 10) / 10,
    medianAge: Math.round(clamp(18 + development * 26 + rng.bell() * 2.5, 16, 50)),
    growth: Math.round(clamp(2.9 - development * 3 + rng.bell() * 0.35, -1, 3.5) * 10) / 10,
    education: score(8 + development * 84 + rng.bell() * 6),
    temper: temperRng.pick(Object.keys(texts.tempers) as Temper[]),
  };
}

function makeEconomy(location: Location, climate: Climate, r: Resources, p: Population, rng: Rng): Economy {
  const { min, max } = settings.gdp, people = p.total / 1e6;
  const oilRent = clamp((r.fossil - 45) / 55, 0, 1) / (1 + people / 12);
  const level = clamp((p.education / 100) * 0.82 + oilRent * 0.4 + (location.passage ? 0.05 : 0) + rng.bell() * 0.08, 0, 1);
  const gdpPerCapita = clamp(round(min * Math.pow(max / min, level), 100), min, max);
  const wealth = logRatio(gdpPerCapita, min, max);

  const agriculture = Math.round(clamp((2 + (1 - wealth) * 36) * (0.35 + r.farmland / 100), 1, 45));
  const industry = Math.round(clamp(16 + r.fossil * 0.14 + r.minerals * 0.1 + rng.bell() * 5, 8, 100 - agriculture - 20));

  const warm = climate === 'mediterraneen' || climate === 'tropical' || climate === 'subtropical';
  const strengths: [Advantage, number][] = [
    ['hydrocarbures', r.fossil > 45 ? r.fossil + 8 : 0],
    ['renouvelables', r.renewable - 8],
    ['mines', r.minerals + 4],
    ['agriculture', r.farmland],
    ['commerce', location.passage ? 60 : 0],
    ['tourisme', (warm ? 56 : 30) + p.education * 0.08],
    ['technologies', p.education > 60 ? p.education - 8 : 0],
    ['industrie', 34 + Math.min(people, 25) * 1.4],
    ['finance', p.education > 55 && people < 8 ? 34 + wealth * 34 : 0],
    ['peche', 46],
  ];
  const advantages = strengths.filter(([, s]) => s > 0).map(([id, s]) => [id, s + rng.bell() * 9] as const)
    .sort((a, b) => b[1] - a[1]).slice(0, 2).map(([id]) => id);
  return { gdpPerCapita, agriculture, industry, services: 100 - agriculture - industry, advantages };
}

function makeInstitutions(r: Resources, p: Population, e: Economy, rng: Rng): Institutions {
  const regime = rng.weighted((Object.entries(settings.regimes) as [Regime, (typeof settings.regimes)[Regime]][])
    .map(([id, w]) => [id, Math.max(0.1, w.base + (w.education * p.education) / 100 + (w.oil * r.fossil) / 100)] as const));
  const wealth = logRatio(e.gdpPerCapita, settings.gdp.min, settings.gdp.max);
  const fragile = regime === 'hybride' ? 12 : 0, closed = regime === 'autoritaire' || regime === 'hybride' ? 12 : 0;
  return {
    regime,
    stability: score(34 + wealth * 36 - fragile + rng.bell() * 13),
    corruption: score(72 - wealth * 30 - p.education * 0.2 + closed + rng.bell() * 12),
    angerHidden: regime === 'autoritaire',
  };
}

type TraitContext = Pick<Country, 'location' | 'resources' | 'population' | 'economy' | 'institutions'>;
export function traitAllowed(trait: Trait, c: TraitContext): boolean {
  const q = trait.requires ?? {}, atLeast = (v: number, min?: number) => min === undefined || v >= min, atMost = (v: number, max?: number) => max === undefined || v <= max;
  const democracy = c.institutions.regime !== 'autoritaire' && c.institutions.regime !== 'hybride';
  return atLeast(c.economy.gdpPerCapita, q.minGdp) && atMost(c.population.total, q.maxPopulation) && atLeast(c.population.education, q.minEducation)
    && atLeast(c.resources.fossil, q.minFossil) && atLeast(c.resources.farmland, q.minFarmland) && atLeast(c.resources.water, q.minWater)
    && atLeast(c.population.medianAge, q.minMedianAge) && atMost(c.population.medianAge, q.maxMedianAge)
    && (!q.passage || c.location.passage !== null) && (q.democracy === undefined || q.democracy === democracy);
}

function makeTraits(c: TraitContext, rng: Rng): Trait[] {
  // Un trait lié au pays a deux fois plus de chances d'être choisi qu'un trait général.
  const pool = traits.filter(t => traitAllowed(t, c)).map(t => [t, t.requires ? 2 : 1] as const);
  const first = rng.weighted(pool);
  return [first, rng.weighted(pool.filter(([t]) => t.id !== first.id))];
}

function rate(r: Resources, p: Population, e: Economy, i: Institutions): Difficulty {
  const { weights, levels, center, stretch } = settings.difficulty;
  const risks: Record<Cause, number> = {
    poverty: 1 - logRatio(e.gdpPerCapita, settings.gdp.min, settings.gdp.max),
    instability: 1 - i.stability / 100,
    corruption: i.corruption / 100,
    energy: 1 - Math.max(r.fossil, r.renewable) / 100,
    food: 1 - (r.farmland + r.water) / 200,
    education: 1 - p.education / 100,
  };
  const parts = (Object.entries(risks) as [Cause, number][]).map(([id, risk]) => [id, risk * weights[id]] as const);
  const total = Object.values(weights).reduce((a, b) => a + b, 0);
  const average = (parts.reduce((sum, [, v]) => sum + v, 0) / total) * 100;
  // Une moyenne de 6 risques se tasse au milieu : on l'étire pour utiliser toute l'échelle.
  const value = score(50 + (average - center) * stretch);
  return {
    score: value, label: (levels.find(l => value <= l.upTo) ?? levels.at(-1)!).label,
    // Classées par risque brut : pondérées, les mêmes causes reviendraient presque toujours.
    causes: (Object.entries(risks) as [Cause, number][]).sort((a, b) => b[1] - a[1]).slice(0, 3).map(([id]) => id),
  };
}

function makeNames(rng: Rng): Pick<Country, 'name' | 'capital' | 'motto'> {
  const start = rng.pick(texts.capitalStarts), end = rng.pick(start.endsWith('-') ? texts.capitalEnds.hyphen : texts.capitalEnds.joined);
  return { name: rng.pick(texts.nameStarts) + rng.pick(texts.nameEnds), capital: start + end, motto: rng.pick(texts.mottos) };
}

/** Crée un pays. Chaque étape lit les précédentes et possède son propre hasard. */
export function generateCountry(seed: number): Country {
  const rng = (stream: string) => createRng(seed, stream);
  const location = rng('location').pick(locations);
  const climate = climateOf(location.lat, location.humidity);
  const area = makeArea(location, rng('area'));
  const resources = makeResources(location, climate, rng('resources'));
  const population = makePopulation(area, climate, resources, rng('population'), rng('temper'));
  const economy = makeEconomy(location, climate, resources, population, rng('economy'));
  const institutions = makeInstitutions(resources, population, economy, rng('institutions'));
  const chosen = makeTraits({ location, resources, population, economy, institutions }, rng('traits'));
  return { seed, ...makeNames(rng('names')), location, climate, area, resources, population, economy, institutions, traits: chosen, difficulty: rate(resources, population, economy, institutions) };
}
