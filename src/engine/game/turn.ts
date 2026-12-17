import { rules, type Decision, type Effects, type GameEvent } from '../../data/rules';
import { apply, gauges, isDemocracy, modifier, yearRng, type Change, type Gauges, type State } from './state';
import { demography } from './systems/demography';
import { diplomacy } from './systems/diplomacy';
import { economy } from './systems/economy';
import { energy, energyPrice } from './systems/energy';
import { politics } from './systems/politics';
import { technology } from './systems/technology';

export type Mode = 'negotiate' | 'force';
export type Reason = 'over' | 'event' | 'regime' | 'pause' | 'budget' | 'capital';
export type Action = { type: 'decide'; id: string; mode: Mode } | { type: 'answer'; choice: 'a' | 'b' } | { type: 'end' };
/** Un changement de l'année, avec ce qu'il a fait aux jauges, au budget et au capital. */
export type Entry = { source: string; impact: Gauges & { budget: number; capital: number } };
export type Signal = 'warn' | 'crisis' | 'elections.win';
export type Report = { year: number; entries: Entry[]; signals: Signal[] };

export const SYSTEMS = [demography, economy, energy, technology, politics, diplomacy] as const;

export function findDecision(id: string): Decision {
  const d = rules.decisions.find(x => x.id === id);
  if (!d) throw new Error(`Décision inconnue : ${id}`);
  return d;
}
export const currentEvent = (s: State): GameEvent | null => rules.events.find(e => e.id === s.event) ?? null;
export const capitalCost = (s: State, d: Decision): number => (d.capital < 0 && d.domain === 'geopolitique' ? Math.min(0, d.capital - modifier(s, 'diplomacy')) : d.capital);
export const delayOf = (s: State, d: Decision): number => d.delay + modifier(s, 'delay');

function canPay(s: State, e: Effects): boolean {
  const ok = (cost: number, have: number) => cost >= 0 || have + cost >= 0;
  return s.unlimited || (ok(e.budget ?? 0, s.vars.budget) && ok(e.capital ?? 0, s.vars.capital));
}

/** Colère que provoquerait un passage en force maintenant. */
export function forceAnger(s: State): number {
  const { base, step, memory, decree } = rules.force, temper = s.country.population.temper;
  const uses = s.taken.filter(t => t.forced && (temper === 'rancuniere' || t.year > s.year - memory)).length;
  return Math.ceil((base + step * uses) * rules.tempers[temper].force * (isDemocracy(s) ? 1 : decree));
}

export function options(s: State, id: string): { negotiate: boolean; force: boolean; reason: Reason | null; until: number | null } {
  const d = findDecision(id), no = (reason: Reason, until: number | null = null) => ({ negotiate: false, force: false, reason, until });
  if (s.over) return no('over');
  if (s.event) return no('event');
  if (d.democracy && !isDemocracy(s)) return no('regime');
  const last = s.taken.findLast(t => t.id === id);
  if (last && d.pause === null) return no('pause');
  if (last && s.year < last.year + d.pause!) return no('pause', last.year + d.pause!);
  if (!canPay(s, { budget: d.budget })) return no('budget');
  const negotiate = canPay(s, { capital: capitalCost(s, d) });
  return { negotiate, force: capitalCost(s, d) < 0 && !d.noForce, reason: negotiate ? null : 'capital', until: null };
}

function decide(s: State, id: string, mode: Mode): void {
  const d = findDecision(id), o = options(s, id);
  if (!o[mode]) throw new Error(`Décision impossible : ${id} (${o.reason ?? mode})`);
  if (!s.unlimited) apply(s, { budget: d.budget });
  if (mode === 'force') { const anger = forceAnger(s); apply(s, { anger, grudge: anger * rules.tempers[s.country.population.temper].grudge }); }
  else if (!s.unlimited || d.capital > 0) apply(s, { capital: capitalCost(s, d) });
  s.taken.push({ id, year: s.year, forced: mode === 'force' });
  if (d.election) s.nextElection = s.year + 1;
  else s.pending.push({ year: s.year + delayOf(s, d), source: id, effects: { ...d.effects } });
  if (d.supplier) s.suppliers[d.supplier.layer] = d.supplier.bloc;
  if (d.followUp) s.followUps.push({ year: s.year + d.followUp.after, event: d.followUp.event, since: s.year, unless: d.followUp.unless });
}

export function canAnswer(s: State, choice: 'a' | 'b'): boolean {
  const e = currentEvent(s);
  return !s.over && e !== null && canPay(s, e[choice]);
}
function answer(s: State, choice: 'a' | 'b'): void {
  if (!canAnswer(s, choice)) throw new Error('Réponse impossible');
  const effects = { ...currentEvent(s)![choice] };
  if (s.unlimited) { effects.budget = Math.max(0, effects.budget ?? 0); effects.capital = Math.max(0, effects.capital ?? 0); }
  apply(s, effects);
  s.event = null;
}

/** Applique un changement et mesure son effet : c'est la base des « causes » montrées au joueur. */
function applyMeasured(s: State, change: Change): Entry {
  const before = { ...gauges(s), budget: s.vars.budget, capital: s.vars.capital };
  apply(s, change.effects);
  const after = { ...gauges(s), budget: s.vars.budget, capital: s.vars.capital };
  const impact = Object.fromEntries(Object.entries(after).map(([k, v]) => [k, v - before[k as keyof typeof before]])) as Entry['impact'];
  return { source: change.source, impact };
}

/** Réunit les changements de même cause, par exemple deux effets d'une récession. */
function merge(entries: Entry[]): Entry[] {
  const bySource = new Map<string, Entry>();
  for (const e of entries) {
    const known = bySource.get(e.source);
    if (!known) bySource.set(e.source, { source: e.source, impact: { ...e.impact } });
    else for (const k of Object.keys(e.impact) as (keyof Entry['impact'])[]) known.impact[k] += e.impact[k];
  }
  return [...bySource.values()];
}

export function electionScore(s: State): number {
  const r = rules.elections, v = s.vars;
  return r.base + (v.stability - 50) * r.stability + s.growth * r.growth - (v.anger - 25) * r.anger - v.grudge * r.grudge + (s.country.institutions.regime === 'hybride' ? r.hybridBonus : 0);
}

function endYear(s: State): Report {
  if (s.event) throw new Error("Il faut d'abord répondre à l'événement");
  const report: Report = { year: s.year, entries: [], signals: [] }, temper = rules.tempers[s.country.population.temper];
  const startGdp = s.vars.gdp;
  s.year++;
  s.energyPrice = energyPrice(s);

  for (const p of s.pending.filter(x => x.year === s.year)) report.entries.push(applyMeasured(s, p));
  s.pending = s.pending.filter(x => x.year > s.year);

  const snapshot = structuredClone(s);
  for (const system of SYSTEMS) for (const change of system(snapshot)) report.entries.push(applyMeasured(s, change));
  report.entries = merge(report.entries);
  s.growth = (s.vars.gdp / startGdp - 1) * 100;
  if (s.unlimited) { s.vars.budget = Math.max(s.vars.budget, 0); }

  if (s.vars.anger <= rules.ambitions.tranquille.anger) s.calmYears++;

  const tension = s.vars.anger + s.vars.grudge;
  if (tension >= temper.crisisAt) {
    if (yearRng(s, 'crisis').next() < temper.crisisChance) s.over = isDemocracy(s) && s.country.population.temper === 'frondeuse' ? 'censure' : 'revolte';
    else report.signals.push('crisis');
  } else if (tension >= temper.warnAt) report.signals.push('warn');
  if (!s.over && s.vars.stability < 5) s.over = 'effondrement';
  if (!s.over && s.year >= rules.startYear + rules.turns) s.over = 'mandat';
  if (!s.over && s.nextElection === s.year) {
    if (electionScore(s) + yearRng(s, 'election').bell() * rules.elections.luck >= 50) {
      report.entries.push(applyMeasured(s, { source: 'elections.win', effects: { capital: rules.elections.capital, grudge: -s.vars.grudge / 2 } }));
      report.signals.push('elections.win');
      s.nextElection = s.year + rules.elections.every;
    } else s.over = 'defaite';
  }
  if (!s.over) drawEvent(s);
  return report;
}

function drawEvent(s: State): void {
  const due = s.followUps.find(f => f.year === s.year && !s.taken.some(t => t.id === f.unless && t.year >= f.since));
  const rng = yearRng(s, 'event'), happens = rng.next() < rules.eventChance + modifier(s, 'events');
  if (due) s.event = due.event;
  else if (happens) {
    const pool = rules.events.filter(e => !e.special && (!e.trait || s.country.traits.some(t => t.id === e.trait))
      && !s.pastEvents.some(p => p.id === e.id && s.year < p.year + rules.eventPause)
      && Object.entries(e.ifBelow ?? {}).every(([k, max]) => s.vars[k as keyof State['vars']] < max)
      && Object.entries(e.ifAbove ?? {}).every(([k, min]) => s.vars[k as keyof State['vars']] > min));
    if (pool.length) s.event = rng.pick(pool).id;
  }
  s.followUps = s.followUps.filter(f => f.year > s.year);
  if (s.event) s.pastEvents.push({ id: s.event, year: s.year });
}

/** Seule porte d'entrée du moteur : ne modifie jamais l'état reçu. */
export function act(state: State, action: Action): { state: State; report: Report | null } {
  if (state.over) throw new Error('La partie est terminée');
  const s = structuredClone(state);
  if (action.type === 'decide') { decide(s, action.id, action.mode); return { state: s, report: null }; }
  if (action.type === 'answer') { answer(s, action.choice); return { state: s, report: null }; }
  return { report: endYear(s), state: s };
}

/** Bilan : on juge le chemin parcouru, car tous les pays ne partent pas du même point. */
export function profile(s: State): 'equilibre' | 'desastre' | 'pros' | 'auto' | 'stab' {
  const end = gauges(s), d = { pros: end.prosperity - s.startGauges.prosperity, auto: end.autonomy - s.startGauges.autonomy, stab: end.stability - s.startGauges.stability };
  const values = Object.values(d);
  if (values.every(v => v >= 3)) return 'equilibre';
  if (values.every(v => v < 0)) return 'desastre';
  return (Object.keys(d) as (keyof typeof d)[]).reduce((best, k) => (d[k] > d[best] ? k : best));
}
