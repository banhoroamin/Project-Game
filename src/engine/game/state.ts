import { settings } from '../../data';
import { BLOCS, LAYERS, rules, VARS, type Ambition, type Bloc, type Effects, type Layer, type Modifier, type Var } from '../../data/rules';
import type { Country } from '../generator/types';
import { createRng, type Rng } from '../rng';

export type Ending = 'censure' | 'revolte' | 'defaite' | 'effondrement' | 'mandat';
export type Gauges = { prosperity: number; autonomy: number; stability: number; anger: number };
export type Pending = { year: number; source: string; effects: Effects };
export type Change = { source: string; effects: Effects };
export type State = {
  country: Country; year: number; vars: Record<Var, number>;
  growth: number; energyPrice: number;
  suppliers: Record<Layer, Bloc>;
  taken: { id: string; year: number; forced: boolean }[];
  pending: Pending[]; followUps: { year: number; event: string; since: number; unless: string }[];
  nextElection: number | null;
  event: string | null; pastEvents: { id: string; year: number }[];
  /** Promesse faite en arrivant au pouvoir : valeur de départ et valeur à atteindre. */
  goal: { id: Ambition; start: number; target: number } | null;
  calmYears: number;
  startGauges: Gauges; over: Ending | null;
  /** Partie modifiée par le mode admin. */
  test: boolean; unlimited: boolean;
};

const clamp = (v: number, min: number, max: number) => Math.max(min, Math.min(max, v));
const average = (list: number[]) => list.reduce((a, b) => a + b, 0) / list.length;
const FREE: readonly Var[] = ['budget', 'revenue'];

/** Hasard d'une année et d'un système : indépendant de l'ordre des appels et des décisions. */
export const yearRng = (s: State, stream: string): Rng => createRng(s.country.seed, `${stream}:${s.year}`);

export function modifier(s: State, key: keyof Modifier): number {
  return s.country.traits.reduce((sum, t) => sum + (rules.traits[t.id]?.[key] ?? 0), 0);
}

export function isDemocracy(s: State): boolean { return s.country.institutions.regime !== 'autoritaire'; }

/** Autonomie réelle de chaque couche : une couche fragile affaiblit les suivantes. */
export function technologyLevels(v: State['vars']): Record<Layer, number> {
  const chips = v.chips * (0.6 + (0.4 * v.materials) / 100);
  return { materials: v.materials, chips, software: v.software * (0.6 + (0.4 * chips) / 100) };
}

export function gauges(s: State): Gauges {
  const v = s.vars, { min, max } = settings.gdp;
  // Dépendre, c'est pencher vers un seul bloc : être proche des quatre n'enlève pas d'autonomie.
  const ties = BLOCS.map(b => v[b]), balance = 100 - clamp((Math.max(...ties) - average(ties)) * 2, 0, 70);
  return {
    prosperity: clamp((Math.log(v.gdp / min) / Math.log(max / min)) * 100, 0, 100),
    autonomy: 0.4 * v.energy + 0.35 * average(Object.values(technologyLevels(v))) + 0.25 * balance,
    stability: v.stability, anger: v.anger,
  };
}

/** Modifie `s`. Les valeurs restent dans leurs bornes. */
export function apply(s: State, effects: Effects): void {
  for (const [k, delta] of Object.entries(effects) as [Var, number][]) {
    const v = s.vars;
    if (k === 'gdp') v.gdp = Math.max(500, v.gdp * (1 + delta / 100));
    else if (k === 'population') v.population = Math.max(1000, v.population + delta);
    else if (k === 'capital') v.capital = clamp(v.capital + delta, 0, rules.maxCapital);
    else if (k === 'medianAge') v.medianAge = clamp(v.medianAge + delta, 15, 60);
    else if (FREE.includes(k)) v[k] += delta;
    else v[k] = clamp(v[k] + delta, 0, 100);
  }
}

export function newGame(country: Country): State {
  const { resources: r, population: p, economy: e, institutions: i } = country, rng = createRng(country.seed, 'game');
  const level = (v: number) => clamp(v + rng.bell() * 6, 2, 95);
  const vars: State['vars'] = {
    population: p.total, medianAge: p.medianAge, education: p.education, gdp: e.gdpPerCapita, corruption: i.corruption,
    budget: rules.start.budget, capital: rules.start.capital, revenue: 0, stability: i.stability, anger: rules.start.anger, grudge: 0,
    energy: clamp(r.renewable * 0.45 + r.fossil * 0.6, 5, 100),
    materials: level(r.minerals * 0.7 + 12), chips: level(p.education * 0.6), software: level(p.education * 0.7 + 5),
    nord: level(50), sud: level(50), est: level(50), ouest: level(50),
  };
  const s: State = {
    country, year: rules.startYear, vars, growth: 0, energyPrice: 100, suppliers: { ...rules.technology.suppliers },
    taken: [], pending: [], followUps: [], nextElection: i.regime === 'autoritaire' ? null : rules.startYear + rules.elections.every,
    event: null, pastEvents: [], goal: null, calmYears: 0, startGauges: { prosperity: 0, autonomy: 0, stability: 0, anger: 0 }, over: null, test: false, unlimited: false,
  };
  s.startGauges = gauges(s);
  return s;
}
export { BLOCS, LAYERS, VARS };
