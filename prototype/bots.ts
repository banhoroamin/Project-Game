import { answerEvent, canAnswer, data, decide, endYear, newGame, options, type Mode, type State, type Temper } from './engine.ts';
import { nextRandom } from './rng.ts';

/** Renvoie le mode choisi pour une décision, ou null pour y renoncer. */
type Choose = (s: State, id: string, roll: () => number) => Mode | null;
export const STRATEGIES: Record<string, Choose> = {
  rien: () => null,
  negocier: (s, id) => (options(s, id).negotiate ? 'negotiate' : null),
  forcer: (s, id) => (options(s, id).force ? 'force' : options(s, id).negotiate ? 'negotiate' : null),
  hasard: (s, id, roll) => {
    const o = options(s, id), modes = (['negotiate', 'force'] as Mode[]).filter(m => o[m]);
    return roll() < 0.5 || !modes.length ? null : modes[Math.floor(roll() * modes.length)];
  },
  // Pour comparer : négocie d'abord, et n'utilise le 49.3 que deux fois.
  mesure: (s, id) => (options(s, id).negotiate ? 'negotiate' : options(s, id).force && s.uses49 < 2 ? 'force' : null),
};

export function play(strategy: string, seed: number, temper: Temper): State {
  let s = newGame(seed, temper), rng = seed ^ 0x5bd1e995;
  const roll = () => { const [v, next] = nextRandom(rng); rng = next; return v; };
  while (!s.over) {
    if (s.event) s = answerEvent(s, canAnswer(s, 'a') && roll() < 0.5 ? 'a' : 'b');
    const ids = data.decisions.map(d => ({ id: d.id, order: roll() })).sort((a, b) => a.order - b.order);
    for (const { id } of ids) { const mode = STRATEGIES[strategy](s, id, roll); if (mode) s = decide(s, id, mode); }
    s = endYear(s).state;
  }
  return s;
}

export type Summary = { pros: number; auto: number; stab: number; falls: number; taken: number; all: number; uses49: number };
/** Moyennes sur n parties. Une partie perdue compte 0 sur les trois axes. */
export function simulate(strategy: string, temper: Temper, n = 1000): Summary {
  const t: Summary = { pros: 0, auto: 0, stab: 0, falls: 0, taken: 0, all: 0, uses49: 0 };
  for (let seed = 0; seed < n; seed++) {
    const s = play(strategy, seed, temper), count = Object.keys(s.taken).length;
    if (s.over === 'mandat') { t.pros += s.pros; t.auto += s.auto; t.stab += s.stab; } else t.falls++;
    t.taken += count; t.uses49 += s.uses49; if (count === data.decisions.length) t.all++;
  }
  for (const k of Object.keys(t) as (keyof Summary)[]) t[k] /= n;
  return t;
}

if (import.meta.main ?? process.argv[1]?.endsWith('bots.ts')) {
  for (const temper of ['docile', 'frondeuse'] as Temper[]) {
    console.log(`\nPopulation ${temper}, 1 000 parties par stratégie`);
    console.table(Object.fromEntries(Object.keys(STRATEGIES).map(name => {
      const r = simulate(name, temper);
      return [name, { prospérité: +r.pros.toFixed(1), autonomie: +r.auto.toFixed(1), stabilité: +r.stab.toFixed(1),
        'chutes %': +(r.falls * 100).toFixed(1), décisions: +r.taken.toFixed(1), 'tout pris %': +(r.all * 100).toFixed(1), '49.3': +r.uses49.toFixed(1) }];
    })));
  }
}
