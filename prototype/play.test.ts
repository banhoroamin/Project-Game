import { test } from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { data } from './engine.ts';

const run = (input: string, args: string[] = ['docile', '7']) => spawnSync(process.execPath, ['play.ts', ...args], { input, encoding: 'utf8', cwd: import.meta.dirname, timeout: 10000 });
const count = (text: string, part: string) => text.split(part).length - 1;

test('une partie complète se joue par entrée redirigée, et se reproduit', () => {
  const input = 'b\nfin\n'.repeat(30), a = run(input), b = run(input);
  assert.equal(a.status, 0, a.stderr);
  assert.match(a.stdout, /Fin du mandat/);
  assert.match(a.stdout, /Graine 7/);
  assert.equal(a.stdout, b.stdout);
});
test('saisies invalides : message clair et aucun changement', () => {
  const { stdout, status } = run('\nbanane\n42\n0\n4\n3!\nquitter\n');
  assert.equal(status, 0);
  assert.equal(count(stdout, 'Je n’ai pas compris'), 3);          // banane, 42, 0 ; la ligne vide est ignorée
  assert.match(stdout, /Pas assez de capital politique/);          // 4 : négocier coûte 4
  assert.match(stdout, /49\.3 ne s’applique pas/);
  assert.doesNotMatch(stdout, /C’est décidé/);
});
test('le 49.3 accepte les espaces et affiche son effet à part', () => {
  const { stdout } = run(' 1 ! \nquitter\n');
  assert.match(stdout, /49\.3 !/);
  assert.match(stdout, /Colère \+5/);
});
test("entrée fermée en cours de partie : sortie propre", () => {
  const { status, stderr, stdout } = run('7\n');
  assert.equal(status, 0); assert.equal(stderr, ''); assert.match(stdout, /Partie interrompue/);
});
test('paramètres invalides : explication', () => {
  assert.equal(run('', ['martienne', '7']).status, 1);
  assert.equal(run('', ['docile', 'abc']).status, 1);
});
test('chaque décision et chaque événement a ses textes', () => {
  const t = JSON.parse(readFileSync(new URL('./texts.json', import.meta.url), 'utf8'));
  for (const d of data.decisions) { assert.ok(t.decisions[d.id].name && t.decisions[d.id].pitch, d.id); if (!d.vote) assert.ok(t.decisions[d.id].done, d.id); }
  for (const e of data.events) assert.ok(t.events[e.id].text && t.events[e.id].a && t.events[e.id].b, e.id);
  assert.equal(t.force.length, data.decisions.filter(d => d.capital < 0 && !d.noForce).length);
});
