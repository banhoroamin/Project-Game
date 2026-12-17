import { test } from 'node:test';
import assert from 'node:assert/strict';
import { newGame, options, decide, answerEvent, canAnswer, endYear, forceAnger, profile, type State, type Temper } from './engine.ts';

const game = (over: Partial<State> = {}, temper: Temper = 'frondeuse'): State => ({ ...newGame(1, temper), budget: 10, capital: 5, ...over });
const pass = (s: State): State => endYear(s.event ? answerEvent(s, 'b') : s).state;

test('état de départ', () => {
  const s = newGame(1, 'docile');
  assert.deepEqual([s.year, s.budget, s.capital, s.pros, s.auto, s.stab, s.anger, s.event, s.over], [2034, 10, 2, 50, 45, 52, 20, null, null]);
});

test('même graine et mêmes décisions : même partie', () => {
  const run = (seed: number) => { let s = decide(newGame(seed, 'frondeuse'), 'centrale', 'force'); while (!s.over) s = pass(s); return s; };
  assert.deepEqual(run(7), run(7));
  assert.equal(new Set(Array.from({ length: 10 }, (_, i) => JSON.stringify(run(i).events))).size > 1, true);
});

test("le moteur ne modifie pas l'état reçu, qui reste du JSON", () => {
  const s = newGame(1, 'docile'), copy = structuredClone(s);
  endYear(decide(s, 'puces', 'negotiate'));
  assert.deepEqual(s, copy);
  assert.deepEqual(JSON.parse(JSON.stringify(s)), s);
});

test('négocier coûte budget et capital, une seule fois', () => {
  const s = decide(game(), 'justice', 'negotiate');
  assert.deepEqual([s.budget, s.capital, s.anger], [7, 1, 20]);
  assert.equal(options(s, 'justice').reason, 'taken');
  assert.throws(() => decide(s, 'justice', 'negotiate'));
});

test('le 49.3 épargne le capital, mais la colère grandit à chaque usage', () => {
  let s = game();
  assert.equal(forceAnger(s), 15);
  s = decide(s, 'justice', 'force');
  assert.deepEqual([s.budget, s.capital, s.anger], [7, 5, 35]);
  assert.equal(forceAnger(s), 23);                       // 15 × 1,5 = 22,5
  const d = decide(game({}, 'docile'), 'justice', 'force');
  assert.deepEqual([d.anger, forceAnger(d)], [25, 8]);   // 15 × 0,5 = 7,5
});

test('le 49.3 ne sert ni aux élections ni aux mesures sans coût politique', () => {
  for (const id of ['elections', 'impots', 'puces']) assert.equal(options(game(), id).force, false, id);
  for (const id of ['justice', 'regions', 'centrale', 'eoliennes', 'achats', 'base']) assert.equal(options(game(), id).force, true, id);
});

test('sans capital, seul le 49.3 reste possible', () => {
  assert.deepEqual(options(game({ capital: 0 }), 'centrale'), { negotiate: false, force: true, reason: 'capital' });
});

test('budget négatif : dépenses bloquées, gains permis, stabilité −5', () => {
  const s = game({ budget: -4 });
  assert.equal(options(s, 'justice').reason, 'budget');
  assert.equal(options(s, 'justice').force, false);
  assert.equal(options(s, 'puces').negotiate, true);
  const { state, report } = endYear(s);
  assert.equal(state.stab, 47);
  assert.ok(report.some(e => e.source === 'debt'));
});

test('recettes, capital et apaisement annuels', () => {
  const s = endYear(game()).state;
  assert.deepEqual([s.year, s.budget, s.capital, s.anger], [2035, 12, 6, 17]);
  assert.equal(endYear(game({ capital: 10 })).state.capital, 10);
});

test('les effets arrivent après le délai prévu', () => {
  let s = decide(game(), 'centrale', 'negotiate');
  while (s.year < 2039) { s = pass(s); assert.equal(s.taken.centrale, 2034); }
  const before = s.event ? answerEvent(s, 'b') : s;
  assert.equal(endYear(before).state.auto, Math.min(100, before.auto + 12));
});

test('baisser les impôts réduit les recettes chaque année', () => {
  const s = endYear(decide(game(), 'impots', 'negotiate')).state;
  assert.deepEqual([s.budget, s.capital, s.pros], [9, 8, 54]);   // 8 + 2 − 1
});

test('les régions coûtent chaque année une fois en place', () => {
  const s = game({ taken: { regions: 2032 } });
  assert.equal(endYear(s).state.budget, 11);
});

test('élections gagnées ou perdues selon la colère', () => {
  assert.equal(endYear(decide(game({ anger: 39 }), 'elections', 'negotiate')).state.capital, 7);
  const lost = endYear(decide(game({ anger: 40 }), 'elections', 'negotiate')).state;
  assert.deepEqual([lost.capital, lost.stab], [4, 44]);
});

test('chantage trois ans après les puces, sauf si les achats sont diversifiés', () => {
  const at = (diversify: boolean) => {
    let s = decide(game(), 'puces', 'negotiate'); if (diversify) s = decide(s, 'achats', 'negotiate');
    while (s.year < 2037) s = pass(s); return s.event; };
  assert.equal(at(false), 'chantage');
  assert.notEqual(at(true), 'chantage');
});

test('événement : réponse obligatoire, réponse trop chère refusée', () => {
  const s = game({ event: 'tempete', budget: 2 });
  assert.equal(canAnswer(s, 'a'), false);
  assert.equal(canAnswer(s, 'b'), true);
  assert.throws(() => answerEvent(s, 'a'));
  assert.throws(() => endYear(s));
  assert.throws(() => decide(s, 'puces', 'negotiate'));
  const after = answerEvent(s, 'b');
  assert.deepEqual([after.event, after.pros, after.anger], [null, 46, 25]);
});

test("chaque événement arrive une fois, et l'énergie seulement si l'autonomie est faible", () => {
  for (let seed = 0; seed < 200; seed++) {
    let s = game({ auto: 80, rng: seed }, 'docile'); const seen: string[] = [];
    while (!s.over) { if (s.event) seen.push(s.event); if (s.auto >= 50) assert.notEqual(s.event, 'energie'); s = pass(s); }
    assert.equal(new Set(seen).size, seen.length);
  }
});

test('grève dès 50 de colère chez les frondeurs, jamais chez les dociles', () => {
  const strike = (anger: number, t: Temper) => endYear(game({ anger }, t)).report.some(e => e.source === 'strike');
  assert.deepEqual([strike(53, 'frondeuse'), strike(52, 'frondeuse'), strike(90, 'docile')], [true, false, false]);
});

test('crise : taux de chute proche des règles, jamais sous le seuil', () => {
  const falls = (anger: number, t: Temper) => { let n = 0; for (let rng = 0; rng < 2000; rng++) if (endYear(game({ anger, rng }, t)).state.over) n++; return n / 2000; };
  assert.ok(Math.abs(falls(73, 'frondeuse') - .35) < .04);
  assert.ok(Math.abs(falls(53, 'docile') - .5) < .04);
  assert.equal(falls(72, 'frondeuse'), 0);
  assert.equal(falls(52, 'docile'), 0);
});

test('stabilité à 0 : effondrement', () => {
  assert.equal(endYear(game({ stab: 4, budget: -9 })).state.over, 'effondrement');
});

test('la partie dure 10 tours, puis tout est refusé', () => {
  let s = game({}, 'docile'), n = 0;
  while (!s.over) { s = pass({ ...s, anger: 0 }); n++; }
  assert.deepEqual([n, s.over, s.year], [10, 'mandat', 2044]);
  assert.throws(() => endYear(s)); assert.throws(() => decide(s, 'puces', 'negotiate'));
});

test('jauges et capital restent dans leurs bornes', () => {
  const high = endYear(decide(game({ stab: 98, pros: 99, anger: 1 }), 'justice', 'negotiate')).state;
  assert.deepEqual([high.stab, high.pros, high.anger], [100, 100, 0]);
  assert.equal(decide(game({ anger: 95 }), 'base', 'force').anger, 100);
});

test('profil du bilan', () => {
  assert.equal(profile(game({ pros: 60, auto: 60, stab: 60 })), 'equilibre');
  assert.equal(profile(game({ pros: 40, auto: 40, stab: 40 })), 'desastre');
  assert.equal(profile(game({ pros: 70, auto: 40, stab: 50 })), 'pros');
});

test('décision inconnue refusée', () => { assert.throws(() => decide(game(), 'licorne', 'negotiate')); });
