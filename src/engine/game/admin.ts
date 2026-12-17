import { rules, VARS, type Var } from '../../data/rules';
import type { State } from './state';

/** Outils de développement. Toute partie modifiée est marquée « test ». */
const edit = (state: State, change: (s: State) => void): State => { const s = structuredClone(state); s.test = true; change(s); return s; };

export const isVar = (name: string): name is Var => (VARS as readonly string[]).includes(name);
export const setUnlimited = (state: State, on: boolean): State => edit(state, s => { s.unlimited = on; });
export function setVar(state: State, name: string, value: number): State {
  if (!isVar(name)) throw new Error(`Valeur inconnue : ${name}`);
  const free = name === 'budget' || name === 'revenue', max = name === 'population' || name === 'gdp' ? Infinity : name === 'capital' ? rules.maxCapital : 100;
  const min = name === 'gdp' ? 500 : name === 'population' ? 1000 : 0;
  if (!Number.isFinite(value) || (!free && (value < min || value > max))) throw new Error(`Valeur hors limites : ${name}`);
  return edit(state, s => { s.vars[name] = value; });
}
export function triggerEvent(state: State, id: string): State {
  if (!rules.events.some(e => e.id === id)) throw new Error(`Événement inconnu : ${id}`);
  if (state.over) throw new Error('La partie est terminée');
  return edit(state, s => { s.event = id; });
}
