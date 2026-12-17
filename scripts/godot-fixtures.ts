/** Parties et tirages de référence : le moteur Godot doit retrouver exactement ces nombres. */
import { mkdirSync, writeFileSync } from 'node:fs';
import { createRng } from '../src/engine/rng';
import { generateCountry } from '../src/engine/generator/generate';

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
console.log('Références écrites dans godot/tests/fixtures.');
