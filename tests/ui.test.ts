import { expect, test } from 'vitest';
import { rules } from '../src/data/rules';
import { proposeAmbitions, startGame } from '../src/engine/game/ambitions';
import { act } from '../src/engine/game/turn';
import { generateCountry } from '../src/engine/generator/generate';
import { piecesOf } from '../src/ui/island/progress';
import { read, write } from '../src/ui/save';

const country = generateCountry(2034), start = startGame(country, proposeAmbitions(country)[0]!.id);
const store = () => { const m = new Map<string, string>(); return { getItem: (k: string) => m.get(k) ?? null, setItem: (k: string, v: string) => void m.set(k, v), removeItem: (k: string) => void m.delete(k) }; };
const KEY = 'souverainete.partie';

test('une partie sauvegardée reprend à l’identique', () => {
  const st = store(); expect(read(st)).toBeNull();
  const session = act(start, { type: 'end' }); write(st, session); expect(read(st)).toEqual(session);
});
test('sauvegarde abîmée ou ancienne : ignorée sans erreur', () => {
  const st = store(); write(st, { state: start, report: null }); const good = JSON.parse(st.getItem(KEY)!);
  const bad = [{ ...good, version: 0 }, { ...good, state: null }, { ...good, state: { ...start, vars: { ...start.vars, budget: null } } }, { ...good, state: { ...start, event: 'inconnu' } },
    { ...good, state: { ...start, country: { ...country, name: 'Autre' } } }, { ...good, report: { year: 1 } }];
  for (const x of ['{', 'null', '3', ...bad.map(b => JSON.stringify(b))]) { st.setItem(KEY, x); expect(read(st), x.slice(0, 60)).toBeNull(); }
});
test('l’île suit les travaux : absents, en cours, terminés', () => {
  expect(Object.values(piecesOf(start)).every(p => p.stage === 'hidden')).toBe(true); expect(Object.keys(piecesOf(start))).toHaveLength(rules.decisions.length);
  let s = act({ ...start, unlimited: true }, { type: 'decide', id: 'eoliennes', mode: 'negotiate' }).state;
  expect(piecesOf(s).eoliennes).toEqual({ stage: 'site', progress: 0 });
  const seen: string[] = [];
  for (let i = 0; i < 3; i++) { s = act({ ...s, event: null, over: null }, { type: 'end' }).state; const p = piecesOf(s).eoliennes!; seen.push(p.stage); expect(p.progress).toBeGreaterThan(0); }
  expect(seen[0]).toBe('site'); expect(seen.at(-1)).toBe('done');
});
