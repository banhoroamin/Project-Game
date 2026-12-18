/** Parties et tirages de référence : le moteur Godot doit retrouver exactement ces nombres. */
import { mkdirSync, writeFileSync } from 'node:fs';
import { createRng } from '../src/engine/rng';
import { generateCountry } from '../src/engine/generator/generate';
import { AMBITIONS, rules, type Ambition } from '../src/data/rules';
import { ambitionProgress, ambitionResult, proposeAmbitions, startGame } from '../src/engine/game/ambitions';
import { setUnlimited } from '../src/engine/game/admin';
import { mainCauses } from '../src/engine/game/causes';
import { gauges, newGame, type State } from '../src/engine/game/state';
import { act, forceAnger, options, profile, type Action, type Report } from '../src/engine/game/turn';
import { play, playFor } from '../sim/bots';
import { islandOf } from './island';
import { piecesOf } from '../src/ui/island/progress';
import { arrivalText, effectParts, forceCost, forceName, forceText, goalText, grudgeText, impactParts, number, pointValue, signalText, sourceLabel, story } from '../src/text/labels';

const dir = 'godot/tests/fixtures';
mkdirSync(dir, { recursive: true });
const save = (name: string, value: unknown) => writeFileSync(`${dir}/${name}.json`, JSON.stringify(value));

/* Hasard */
const rng: Record<string, unknown> = {};
for (const seed of [0, 1, 2034, 999_999_999]) for (const stream of ['game', 'terrain', 'é']) {
  const fresh = () => createRng(seed, stream);
  const repeat = <T>(n: number, f: () => T) => Array.from({ length: n }, f);
  const a = fresh(), b = fresh(), c = fresh(), d = fresh(), e = fresh();
  rng[`${seed}/${stream}`] = {
    next: repeat(1000, () => a.next() * 4294967296),  // entier exact : le lecteur JSON de Godot arrondit les décimales
    between: repeat(100, () => b.between(-3, 7)),
    bell: repeat(300, () => c.bell()),
    pick: repeat(100, () => d.pick(['a', 'b', 'c', 'd', 'e', 'f', 'g'])),
    weighted: repeat(100, () => e.weighted([['a', 1], ['b', 0], ['c', 2.5]] as const)),
  };
}
save('rng', rng);

/* Pays */
save('countries', [...Array.from({ length: 300 }, (_, i) => i), 999_999_999].map(generateCountry));
/* Ambitions proposées */
save('ambitions', Array.from({ length: 300 }, (_, seed) => proposeAmbitions(generateCountry(seed))));

/* Parties : actions jouées, et après chaque fin d'année tout ce que le joueur voit. */
type Game = { seed: number; ambition: Ambition | null; unlimited: boolean; actions: Action[]; checks: Record<string, unknown>[] };
const look = (s: State, report: Report | null) => {
  const { country: _, ...state } = s;
  return {
    state, report, gauges: gauges(s), forceAnger: forceAnger(s), profile: profile(s),
    progress: ambitionProgress(s), result: ambitionResult(s), pieces: piecesOf(s),
    options: s.over ? null : Object.fromEntries(rules.decisions.map(d => [d.id, options(s, d.id)])),
    causes: report ? mainCauses(report, s.country.institutions.angerHidden) : null,
    labels: {
      goal: goalText(s), point: pointValue(s), grudge: grudgeText(s), arrival: arrivalText(s), forceName: forceName(s), forceCost: forceCost(s),
      force: [0, 1, 2, 3, 4, 5, 6].map(n => forceText(s, n)),
      signals: report ? report.signals.map(x => signalText(x, s)) : [],
      entries: report ? report.entries.map(e => ({ source: sourceLabel(e.source), story: story(e.source, s), parts: impactParts(e) })) : [],
    },
  };
};
const record = (game: Omit<Game, 'actions' | 'checks'>, start: State, playing: (run: typeof act) => unknown): Game => {
  const g: Game = { ...game, actions: [], checks: [look(start, null)] };
  playing((state, action) => {
    const out = act(state, action);
    g.actions.push(action);
    if (action.type === 'end') g.checks.push({ at: g.actions.length - 1, ...look(out.state, out.report) });
    return out;
  });
  return g;
};
const games: Game[] = [];
for (let seed = 0; seed < 30; seed++) for (const strategy of ['negocier', 'forcer', 'hasard']) {
  const start = newGame(generateCountry(seed));
  games.push(record({ seed, ambition: null, unlimited: false }, start, run => play(strategy, seed, run, start)));
}
for (const id of AMBITIONS) {
  let found = 0;
  for (let seed = 0; found < 10; seed++) {
    const country = generateCountry(seed);
    if (!proposeAmbitions(country).some(g => g.id === id)) continue;
    found++;
    games.push(record({ seed, ambition: id, unlimited: false }, startGame(country, id), run => playFor(id, seed, run)));
  }
}
for (const seed of [3, 7, 12]) {
  const start = setUnlimited(newGame(generateCountry(seed)), true);
  games.push(record({ seed, ambition: null, unlimited: true }, start, run => play('forcer', seed, run, start)));
}
save('games', games);

/* Effets affichés de chaque mesure et de chaque réponse, colère montrée ou cachée */
save('labels', {
  numbers: [0, 0.04, 0.05, -0.05, 1.25, -3.25, 12345.6, 1234, 999.95, -0.3].map(v => number(v)),
  decisions: Object.fromEntries(rules.decisions.map(d => [d.id, [effectParts(d.effects, false), effectParts(d.effects, true)]])),
  events: Object.fromEntries(rules.events.map(e => [e.id, [effectParts(e.a, false), effectParts(e.a, true), effectParts(e.b, false), effectParts(e.b, true)]])),
});

/* Îles */
save('islands', [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 20, 34, 55, 89, 144, 2034, 999_999_999].map(seed => islandOf(generateCountry(seed))));

console.log('Références écrites dans godot/tests/fixtures.');
