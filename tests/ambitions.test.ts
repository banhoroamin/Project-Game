import { expect, test } from 'vitest';
import t from '../src/data/game-texts.json';
import { AMBITIONS, rules } from '../src/data/rules';
import { ambitionProgress, ambitionResult, proposeAmbitions, startGame } from '../src/engine/game/ambitions';
import { act } from '../src/engine/game/turn';
import { generateCountry } from '../src/engine/generator/generate';
import { chase } from '../sim/bots';

const countries = Array.from({ length: 300 }, (_, i) => generateCountry(i));

test('3 ambitions différentes par pays, stables pour une graine, jamais « tranquille » en régime autoritaire', () => {
  const seen = new Set<string>();
  for (const c of countries) {
    const goals = proposeAmbitions(c); goals.forEach(g => seen.add(g.id));
    expect(new Set(goals.map(g => g.id)).size).toBe(3); expect(proposeAmbitions(c)).toEqual(goals);
    if (c.institutions.regime === 'autoritaire') expect(goals.some(g => g.id === 'tranquille')).toBe(false);
  }
  expect(seen.size).toBe(AMBITIONS.length);
});
test('ambition non proposée : refusée', () => {
  const c = countries[0]!, other = AMBITIONS.find(a => !proposeAmbitions(c).some(g => g.id === a))!;
  expect(() => startGame(c, other)).toThrow();
});
test('promesse tenue seulement au bout du mandat', () => {
  const c = countries.find(x => proposeAmbitions(x).some(g => g.id === 'fortune'))!, s = startGame(c, 'fortune');
  expect(ambitionProgress(s)!.ratio).toBe(0);
  const rich = { ...s, vars: { ...s.vars, gdp: s.goal!.target } };
  expect([ambitionResult({ ...rich, over: 'mandat' }), ambitionResult({ ...rich, over: 'revolte' }), ambitionResult({ ...s, over: 'mandat' })]).toEqual(['tenue', 'moitie', 'oubliee']);
});
test('le Grand Nettoyage exige aussi la stabilité', () => {
  const c = countries.find(x => proposeAmbitions(x).some(g => g.id === 'nettoyage'))!, s = startGame(c, 'nettoyage');
  const clean = { ...s, over: 'mandat' as const, vars: { ...s.vars, corruption: s.goal!.target, stability: 1 } };
  expect([ambitionProgress(clean)!.blocked, ambitionResult(clean)]).toEqual([s.startGauges.stability > 6, s.startGauges.stability > 6 ? 'moitie' : 'tenue']);
});
test('années calmes et passages en force sont comptés', () => {
  const c = countries.find(x => proposeAmbitions(x).some(g => g.id === 'tranquille'))!; let s = startGame(c, 'tranquille');
  s = act({ ...s, vars: { ...s.vars, anger: 5 } }, { type: 'end' }).state; expect(ambitionProgress(s)!.value).toBe(1);
  s = act({ ...s, event: null, over: null, vars: { ...s.vars, anger: 60 } }, { type: 'end' }).state; expect(s.calmYears).toBe(1);
});
test('chaque ambition est possible sans être automatique, pour un joueur qui la vise', { timeout: 60000 }, () => {
  for (const id of AMBITIONS) { const kept = chase(id, 300).tenue; expect(kept, id).toBeGreaterThan(20); expect(kept, id).toBeLessThan(75); }
});
test('12 actions, 15 événements, et tous les textes', () => {
  expect(rules.decisions).toHaveLength(12); expect(rules.events).toHaveLength(15);
  for (const d of ['politique', 'economique', 'geopolitique']) expect(rules.decisions.filter(x => x.domain === d)).toHaveLength(4);
  for (const id of AMBITIONS) expect(t.ambitions[id].name && t.ambitions[id].pitch).toBeTruthy();
  for (const list of Object.values(t.arrival)) expect(list.length).toBeGreaterThan(1);
});
