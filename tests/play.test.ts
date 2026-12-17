import { spawnSync } from 'node:child_process';
import { expect, test } from 'vitest';
import { generateCountry } from '../src/engine/generator/generate';

const run = (input: string, seed = '12') => spawnSync(process.execPath, ['--import', 'tsx', 'sim/play.ts', seed], { input: `1\n${input}`, encoding: 'utf8', timeout: 20000 });
const seedWhere = (f: (c: ReturnType<typeof generateCountry>) => boolean) => { for (let i = 0; ; i++) if (f(generateCountry(i))) return String(i); };

test('une partie entière se joue et se reproduit', { timeout: 30000 }, () => {
  const input = 'b\nfin\n'.repeat(60), a = run(input);
  expect([a.status, a.stderr]).toEqual([0, '']); expect(a.stdout).toContain('BILAN'); expect(run(input).stdout).toBe(a.stdout);
});
test('saisies invalides, entrée fermée et graine invalide', { timeout: 30000 }, () => {
  const { stdout, status, stderr } = run('banane\n42\ninfini\n');
  expect([status, stderr]).toEqual([0, '']); expect(stdout.split('Je n’ai pas compris').length - 1).toBe(2);
  expect(stdout).toContain('tapez admin'); expect(stdout).toContain('Partie interrompue'); expect(run('', 'abc').status).toBe(1);
});
test('mode admin : ressources, valeur, événement, avance et retour', { timeout: 30000 }, () => {
  const { stdout, stderr } = run('admin\ninfini\nfixer stability 90\nfixer anger 5\nfixer licorne 3\nfixer anger 900\névénement tempete\na\navancer 2\nretour\nquitter\n');
  expect(stderr).toBe('');
  for (const part of ['Ressources illimitées : oui', 'stability = 90', 'Exemple : fixer', 'hors limites', 'tempête', 'Ce qui a changé en 2028', '[partie test]']) expect(stdout).toContain(part);
  expect(stdout.lastIndexOf(', 2028 ═══')).toBeGreaterThan(stdout.indexOf('Ce qui a changé en 2028'));
});
test('régime autoritaire : la colère n’est jamais montrée avant le bilan', { timeout: 30000 }, () => {
  const { stdout } = run(`1!\n${'b\nfin\n'.repeat(60)}`, seedWhere(c => c.institutions.regime === 'autoritaire'));
  const before = stdout.split('═══ BILAN')[0]!;
  expect(before).not.toMatch(/Colère( [+−]?\d|.*\+\d)/); expect(before).toContain('donnée non disponible');
});
