import { AMBITIONS, BLOCS, rules, type Ambition } from '../../data/rules';
import type { Country } from '../generator/types';
import { createRng } from '../rng';
import { gauges, isDemocracy, newGame, type State } from './state';

const r = rules.ambitions;

/** Valeur suivie par chaque ambition. */
export function ambitionValue(s: State, id: Ambition): number {
  switch (id) {
    case 'independant': return gauges(s).autonomy;
    case 'fortune': return s.vars.gdp;
    case 'nettoyage': return s.vars.corruption;
    case 'amis': return Math.min(...BLOCS.map(b => s.vars[b]));
    case 'tranquille': return s.calmYears;
    case 'indeboulonnable': return s.taken.filter(t => t.forced).length;
  }
}

function target(id: Ambition, start: number): number {
  switch (id) {
    case 'independant': return Math.min(r.independant.max, start + r.independant.gain);
    case 'fortune': return Math.round((start * r.fortune.factor) / 100) * 100;
    case 'nettoyage': return Math.max(r.nettoyage.min, start - r.nettoyage.drop);
    case 'amis': return r.amis.relation;
    case 'tranquille': return r.tranquille.years;
    case 'indeboulonnable': return r.indeboulonnable.forced;
  }
}

function suits(s: State, id: Ambition): boolean {
  if (id === 'independant') return gauges(s).autonomy <= r.independant.max - r.independant.gain;
  if (id === 'nettoyage') return s.vars.corruption >= r.nettoyage.min + r.nettoyage.drop;
  if (id === 'tranquille') return isDemocracy(s);                     // en régime autoritaire, la colère est masquée
  return true;
}

export function makeGoal(s: State, id: Ambition): NonNullable<State['goal']> {
  const start = ambitionValue(s, id);
  return { id, start, target: target(id, start) };
}

/** Les ambitions proposées à ce pays, toujours les mêmes pour une graine. */
export function proposeAmbitions(country: Country): NonNullable<State['goal']>[] {
  const s = newGame(country), rng = createRng(country.seed, 'ambitions');
  return AMBITIONS.filter(id => suits(s, id)).map(id => [id, rng.next()] as const).sort((a, b) => a[1] - b[1]).slice(0, r.choices).map(([id]) => makeGoal(s, id));
}

export function startGame(country: Country, ambition: Ambition): State {
  if (!proposeAmbitions(country).some(g => g.id === ambition)) throw new Error(`Ambition non proposée : ${ambition}`);
  const s = newGame(country);
  return { ...s, goal: makeGoal(s, ambition) };
}

export type Result = 'tenue' | 'moitie' | 'oubliee';
/** Avancement de 0 à 1. `blocked` : l'objectif est atteint, mais une condition manque. */
export function ambitionProgress(s: State): { value: number; ratio: number; blocked: boolean } | null {
  if (!s.goal) return null;
  const { id, start, target: end } = s.goal, value = ambitionValue(s, id);
  const ratio = end === start ? 1 : Math.max(0, Math.min(1, (value - start) / (end - start)));
  return { value, ratio, blocked: id === 'nettoyage' && s.vars.stability < s.startGauges.stability - r.nettoyage.stabilityMargin };
}

/** Une promesse n'est tenue que si le mandat va à son terme. */
export function ambitionResult(s: State): Result | null {
  const p = ambitionProgress(s);
  if (!p) return null;
  if (s.over === 'mandat' && p.ratio >= 1 && !p.blocked) return 'tenue';
  return p.ratio >= 0.5 ? 'moitie' : 'oubliee';
}
