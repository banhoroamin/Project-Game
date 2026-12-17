import raw from './data.json' with { type: 'json' };
import { nextRandom } from './rng.ts';

export type Temper = 'docile' | 'frondeuse';
export type Mode = 'negotiate' | 'force';
export type Key = 'budget' | 'capital' | 'pros' | 'auto' | 'stab' | 'anger';
export type Effects = Partial<Record<Key, number>>;
export type Ending = 'censure' | 'revolte' | 'effondrement' | 'mandat';
export type Entry = { source: string; effects: Effects };

export type Decision = {
  id: string; domain: string; budget: number; capital: number; delay: number; effects: Effects;
  income?: number; noForce?: boolean; vote?: { angerBelow: number; win: Effects; lose: Effects };
};
export type GameEvent = { id: string; a: Effects; b: Effects; ifAutoBelow?: number; special?: boolean };
type TemperRules = {
  forceFactor: number; strikeAt: number | null; strikeCost: number;
  crisisAt: number; fallChance: number; warnAt: number; fall: Ending;
};

export type State = Record<Key, number> & {
  year: number; rng: number; temper: Temper; uses49: number;
  taken: Record<string, number>;      // décision -> année où elle a été prise
  event: string | null; events: string[]; over: Ending | null;
};

export const data = raw as unknown as Omit<typeof raw, 'decisions' | 'events' | 'tempers'> & {
  decisions: Decision[]; events: GameEvent[]; tempers: Record<Temper, TemperRules>;
};
const GAUGES: Key[] = ['pros', 'auto', 'stab', 'anger'];

export function newGame(seed: number, temper: Temper): State {
  return { ...data.start, rng: seed | 0, temper, uses49: 0, taken: {}, event: null, events: [], over: null };
}

const findDecision = (id: string): Decision => {
  const d = data.decisions.find(x => x.id === id);
  if (!d) throw new Error(`Décision inconnue : ${id}`);
  return d;
};
export const currentEvent = (s: State): GameEvent | null => data.events.find(e => e.id === s.event) ?? null;

/** Modifie `s` et renvoie les effets réels, une fois les bornes appliquées. */
function apply(s: State, effects: Effects): Effects {
  const real: Effects = {};
  for (const [k, v] of Object.entries(effects) as [Key, number][]) {
    const before = s[k];
    s[k] = GAUGES.includes(k) ? Math.max(0, Math.min(100, before + v))
      : k === 'capital' ? Math.max(0, Math.min(data.maxCapital, before + v)) : before + v;
    if (s[k] !== before) real[k] = s[k] - before;
  }
  return real;
}

const canPay = (s: State, e: Effects) =>
  ((e.budget ?? 0) >= 0 || s.budget + e.budget! >= 0) && ((e.capital ?? 0) >= 0 || s.capital + e.capital! >= 0);

export const forceAnger = (s: State): number =>
  Math.ceil((data.force.base + data.force.step * s.uses49) * data.tempers[s.temper].forceFactor);

export function options(s: State, id: string): { negotiate: boolean; force: boolean; reason: string | null } {
  const d = findDecision(id), no = (reason: string) => ({ negotiate: false, force: false, reason });
  if (s.over) return no('over');
  if (s.event) return no('event');
  if (d.id in s.taken) return no('taken');
  if (!canPay(s, { budget: d.budget })) return no('budget');
  const negotiate = canPay(s, { capital: d.capital });
  return { negotiate, force: d.capital < 0 && !d.noForce, reason: negotiate ? null : 'capital' };
}

export function decide(state: State, id: string, mode: Mode): State {
  const d = findDecision(id), o = options(state, id);
  if (!o[mode]) throw new Error(`Décision impossible : ${id} (${o.reason ?? mode})`);
  const s = structuredClone(state);
  apply(s, { budget: d.budget });
  if (mode === 'negotiate') apply(s, { capital: d.capital });
  else { apply(s, { anger: forceAnger(s) }); s.uses49++; }
  s.taken[id] = s.year;
  return s;
}

export function canAnswer(s: State, choice: 'a' | 'b'): boolean {
  const e = currentEvent(s);
  return !s.over && e !== null && canPay(s, e[choice]);
}

export function answerEvent(state: State, choice: 'a' | 'b'): State {
  if (!canAnswer(state, choice)) throw new Error('Réponse impossible');
  const s = structuredClone(state);
  apply(s, currentEvent(s)![choice]);
  s.event = null;
  return s;
}

const yearIncome = (s: State): number => data.yearly.incomeBase + Math.floor(s.pros / data.yearly.prosPerIncome)
  + data.decisions.reduce((sum, d) => sum + (d.income && d.id in s.taken && s.year >= s.taken[d.id] + d.delay ? d.income : 0), 0);

export function endYear(state: State): { state: State; report: Entry[] } {
  if (state.over) throw new Error('La partie est terminée');
  if (state.event) throw new Error("Il faut d'abord répondre à l'événement");
  const s = structuredClone(state), report: Entry[] = [], rules = data.tempers[s.temper];
  const log = (source: string, effects: Effects) => { report.push({ source, effects: apply(s, effects) }); };
  const roll = () => { const [v, next] = nextRandom(s.rng); s.rng = next; return v; };
  s.year++;

  for (const d of data.decisions) if (s.taken[d.id] !== undefined && s.taken[d.id] + d.delay === s.year) {
    if (d.vote) { const won = s.anger < d.vote.angerBelow; log(won ? 'elections.win' : 'elections.lose', won ? d.vote.win : d.vote.lose); }
    else log(d.id, d.effects);
  }
  log('income', { budget: yearIncome(s), capital: data.yearly.capital });
  log('calm', { anger: data.yearly.anger });
  if (rules.strikeAt !== null && s.anger >= rules.strikeAt) log('strike', { budget: -rules.strikeCost });
  if (s.budget < 0) log('debt', { stab: data.yearly.debtStab });

  if (s.anger >= rules.crisisAt) {
    if (roll() < rules.fallChance) s.over = rules.fall; else log('crisis', {});
  } else if (s.anger >= rules.warnAt) log('warn', {});
  if (!s.over && s.stab <= 0) s.over = 'effondrement';
  if (!s.over && s.year > data.lastYear) s.over = 'mandat';
  if (!s.over) drawEvent(s, roll);
  return { state: s, report };
}

function drawEvent(s: State, roll: () => number): void {
  const b = data.blackmail;
  if (s.taken[b.trigger] !== undefined && s.taken[b.trigger] + b.after === s.year && !(b.cancel in s.taken)) s.event = b.event;
  else if (roll() < data.eventChance) {
    const pool = data.events.filter(e => !e.special && !s.events.includes(e.id) && (e.ifAutoBelow === undefined || s.auto < e.ifAutoBelow));
    if (pool.length) s.event = pool[Math.floor(roll() * pool.length)].id;
  }
  if (s.event) s.events.push(s.event);
}

/** Profil du bilan final : aucun score unique. */
export function profile(s: State): 'equilibre' | 'desastre' | 'pros' | 'auto' | 'stab' {
  const axes = ['pros', 'auto', 'stab'] as const;
  if (axes.every(k => s[k] >= 60)) return 'equilibre';
  if (axes.every(k => s[k] < 45)) return 'desastre';
  return axes.reduce((best, k) => (s[k] > s[best] ? k : best));
}
