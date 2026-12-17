import { AMBITIONS, rules, type Ambition } from '../src/data/rules';
import { ambitionProgress, ambitionResult, proposeAmbitions, startGame } from '../src/engine/game/ambitions';
import { generateCountry } from '../src/engine/generator/generate';
import { newGame, gauges, type State } from '../src/engine/game/state';
import { act, canAnswer, options, type Mode } from '../src/engine/game/turn';
import { createRng } from '../src/engine/rng';

type Choose = (s: State, id: string, roll: () => number) => Mode | null;
const negotiate: Choose = (s, id) => (options(s, id).negotiate ? 'negotiate' : null);
export const STRATEGIES: Record<string, Choose> = {
  rien: () => null,
  negocier: negotiate,
  forcer: (s, id, roll) => (options(s, id).force ? 'force' : negotiate(s, id, roll)),
  hasard: (s, id, roll) => { const o = options(s, id), m = (['negotiate', 'force'] as Mode[]).filter(x => o[x]); return roll() < 0.6 || !m.length ? null : m[Math.floor(roll() * m.length)]!; },
  // Prudent : garde une réserve, évite la colère et ne force que si la population est calme.
  prudent: (s, id) => {
    const o = options(s, id), d = rules.decisions.find(x => x.id === id)!;
    if (d.election || d.id === 'base' || d.id === 'puces' || (d.budget < 0 && s.vars.budget + d.budget < 2)) return null;
    return o.negotiate ? 'negotiate' : o.force && s.vars.anger < 22 ? 'force' : null;
  },
};

/** `run` : par défaut le moteur ; les références de Godot l'enregistrent au passage. */
export function play(strategy: string, seed: number, run: typeof act = act, start?: State): State {
  const rng = createRng(seed, `bot:${strategy}`), choose = STRATEGIES[strategy]!;
  let s = start ?? newGame(generateCountry(seed));
  while (!s.over) {
    if (s.event) s = run(s, { type: 'answer', choice: canAnswer(s, 'a') && (strategy === 'prudent' || rng.next() < 0.5) ? 'a' : 'b' }).state;
    const ids = rules.decisions.map(d => [d.id, rng.next()] as const).sort((a, b) => a[1] - b[1]);
    for (const [id] of ids) { const mode = choose(s, id, rng.next); if (mode) s = run(s, { type: 'decide', id, mode }).state; }
    s = run(s, { type: 'end' }).state;
  }
  return s;
}

/** Moyennes : progression des jauges pour les parties terminées, et causes de fin. */
export function simulate(strategy: string, n = 500, keep: (s: State) => boolean = () => true) {
  const games = Array.from({ length: n }, (_, seed) => play(strategy, seed)).filter(keep), done = games.filter(s => s.over === 'mandat');
  const mean = (list: number[]) => (list.length ? list.reduce((a, b) => a + b, 0) / list.length : 0);
  const delta = (k: 'prosperity' | 'autonomy' | 'stability') => mean(done.map(s => gauges(s)[k] - s.startGauges[k]));
  const rate = (end: string) => mean(games.map(s => (s.over === end ? 100 : 0)));
  return { prosperity: delta('prosperity'), autonomy: delta('autonomy'), stability: delta('stability'), mandat: rate('mandat'), defaite: rate('defaite'),
    censure: rate('censure'), revolte: rate('revolte'), effondrement: rate('effondrement'), decisions: mean(games.map(s => s.taken.length / (s.year - rules.startYear))), budget: mean(done.map(s => s.vars.budget)) };
}

/** Décisions utiles à chaque ambition, par priorité. */
const PLANS: Record<Ambition, string[]> = {
  independant: ['achats', 'eoliennes', 'centrale', 'usines'],
  fortune: ['puces', 'usines', 'impots', 'regions', 'achats'],
  nettoyage: ['justice', 'debat', 'regions'],
  amis: ['tournee', 'achats'],
  tranquille: ['debat', 'impots', 'justice', 'regions'],
  indeboulonnable: ['tournee', 'achats', 'eoliennes', 'regions', 'justice', 'usines', 'debat'],
};

/** Un joueur simple qui vise son ambition et calme la population quand il le faut. */
export function playFor(id: Ambition, seed: number, run: typeof act = act): State | null {
  const country = generateCountry(seed);
  if (!proposeAmbitions(country).some(g => g.id === id)) return null;
  let s = startGame(country, id);
  while (!s.over) {
    if (s.event) s = run(s, { type: 'answer', choice: canAnswer(s, 'a') ? 'a' : 'b' }).state;
    const wanted = s.vars.anger > 30 ? ['debat', 'impots', ...PLANS[id]] : PLANS[id];
    for (const d of wanted) {
      const o = options(s, d), calm = s.vars.anger + s.vars.grudge < (id === 'indeboulonnable' ? 24 : 18);
      const pushing = id === 'indeboulonnable' && calm && o.force && ambitionProgress(s)!.ratio < 1;
      const mode: Mode | null = pushing ? 'force' : o.negotiate ? (id === 'indeboulonnable' && d !== 'debat' && d !== 'impots' ? null : 'negotiate') : o.force && calm ? 'force' : null;
      if (mode) s = run(s, { type: 'decide', id: d, mode }).state;
    }
    s = run(s, { type: 'end' }).state;
  }
  return s;
}
export function chase(id: Ambition, n = 500) {
  const games = Array.from({ length: n }, (_, seed) => playFor(id, seed)).filter(s => s !== null);
  const rate = (f: (s: State) => boolean) => (100 * games.filter(f).length) / games.length;
  return { parties: games.length, tenue: rate(s => ambitionResult(s) === 'tenue'), moitie: rate(s => ambitionResult(s) === 'moitie'), oubliee: rate(s => ambitionResult(s) === 'oubliee'), mandat: rate(s => s.over === 'mandat') };
}

if (process.argv[1]?.endsWith('bots.ts')) {
  console.log('Ambitions, pour un joueur simple qui les vise (% des parties)');
  console.table(Object.fromEntries(AMBITIONS.map(id => [id, Object.fromEntries(Object.entries(chase(id)).map(([k, v]) => [k, Math.round(v)]))])));
  const table = (keep?: (s: State) => boolean) => console.table(Object.fromEntries(Object.keys(STRATEGIES).map(name =>
    [name, Object.fromEntries(Object.entries(simulate(name, 500, keep)).map(([k, v]) => [k, +v.toFixed(1)]))])));
  console.log('Tous les pays (jauges : évolution sur 20 ans ; fins : % des parties ; décisions : par an)'); table();
  for (const t of Object.keys(rules.tempers)) { console.log(`\nPopulation ${t}`); table(s => s.country.population.temper === t); }
  for (const [label, min, max] of [['facile', 0, 35], ['difficile', 65, 101]] as const) { console.log(`\nDépart ${label}`); table(s => s.country.difficulty.score >= min && s.country.difficulty.score < max); }
}
