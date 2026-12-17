import { test } from 'node:test';
import assert from 'node:assert/strict';
import { simulate } from './bots.ts';
import type { Temper } from './engine.ts';

const AXES = ['pros', 'auto', 'stab'] as const;
test('aucune des 4 stratégies simples ne domine les trois axes dans les deux pays', () => {
  const names = ['rien', 'negocier', 'forcer', 'hasard'];
  const winners = (['docile', 'frondeuse'] as Temper[]).map(temper => {
    const r = names.map(n => simulate(n, temper));
    return names.filter((_, i) => AXES.every(k => r.every((o, j) => j === i || r[i][k] > o[k])));
  });
  assert.deepEqual(winners[0].filter(n => winners[1].includes(n)), []);
});
test('tout acheter reste rare', () => {
  for (const temper of ['docile', 'frondeuse'] as Temper[]) for (const n of ['negocier', 'forcer', 'mesure'])
    assert.ok(simulate(n, temper).all < 0.1, `${n} / ${temper}`);
});
