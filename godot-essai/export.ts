/** Essai jetable : le moteur TypeScript fabrique l'île, Godot l'affiche. */
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { settings } from '../src/data';
import { rules } from '../src/data/rules';
import { newGame } from '../src/engine/game/state';
import { delayOf } from '../src/engine/game/turn';
import { generateCountry, parseSeed } from '../src/engine/generator/generate';
import { createRng } from '../src/engine/rng';
import { effectParts, words } from '../src/text/labels';
import { FIRST_LAND, HALF, LEVELS, makeFinder, makeTerrain, nearestCoast, type Coast } from '../src/ui/island/terrain';

const seed = parseSeed(process.argv[2] ?? '2034');
if (seed === null) { console.error('Utilisation : npx tsx godot-essai/export.ts [graine]'); process.exit(1); }
const country = generateCountry(seed), state = newGame(country);

// Mêmes calculs que l'île du navigateur, à l'échelle d'une personne : 1 unité = 10 mètres.
const scale = 0.72 + 0.4 * Math.min(1, Math.log(country.area / 1500) / Math.log(250));
const terrain = makeTerrain(createRng(seed, 'terrain'), scale);
const METERS = 10, STEP = 3.4, N = 201, LAND = LEVELS.slice(FIRST_LAND);
const smooth = (t: number) => t * t * (3 - 2 * t);
const landLevel = (h: number) => { let k = 0; while (k + 1 < LAND.length && h >= LAND[k + 1]!) k++; return k; };
/** Terrasses aux bords en pente douce, pour qu'on puisse y marcher. */
function elevation(x: number, z: number): number {
  const h = terrain.height(x, z);
  if (h < 0) return Math.max(h * 30, -14);
  const k = landLevel(h), top = LAND[k + 1] ?? LAND[k]! + 0.12, t = Math.min(1, (h - LAND[k]!) / (top - LAND[k]!));
  return 0.5 + (k + smooth(Math.max(0, (t - 0.45) / 0.55))) * STEP;
}

const heights: number[] = [], levels: number[] = [];
for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) {
  const x = -HALF + (i * 2 * HALF) / (N - 1), z = -HALF + (j * 2 * HALF) / (N - 1), h = terrain.height(x, z);
  heights.push(Math.round(elevation(x, z) * 100) / 100); levels.push(h < 0 ? -1 : landLevel(h));
}

const front = (x: number, z: number) => z * 0.14 - Math.abs(x) * 0.08, side = (_x: number, z: number) => z * 0.05;
const find = makeFinder(terrain, createRng(seed, 'places'));
const capital = find(2.1, 0, front), plant = find(1.5, 6, side), town = find(1.4, 5.5, side), works = find(1.2, 4, side);
const port = nearestCoast(terrain, capital), navy = nearestCoast(terrain, town, [port]);
const off = (p: Coast, out: number, sideways = 0) => ({ x: p.x + p.dx * out - p.dz * sideways, z: p.z + p.dz * out + p.dx * sideways });
const at = (p: { x: number; z: number }) => ({ x: Math.round(p.x * METERS * 10) / 10, z: Math.round(p.z * METERS * 10) / 10 });

const rng = createRng(seed, 'godot'), crowd = Math.min(1, country.population.density / 200);
const houses: number[][] = [];
const homes = (p: typeof capital, count: number, from: number, to: number) => {
  const level = terrain.level(p.x, p.z);
  for (let placed = 0, tries = 0; placed < count && tries < 2000; tries++) {
    const a = rng.next() * 7, d = from + Math.sqrt(rng.next()) * (to - from), x = p.x + Math.cos(a) * d, z = p.z + Math.sin(a) * d;
    const plaza = p === capital && Math.abs(x - p.x) < 1.6 && z > p.z - 1 && z < p.z + 3.2;
    if (plaza || terrain.level(x, z) !== level || houses.some(([hx, hz]) => Math.hypot(hx! / METERS - x, hz! / METERS - z) < 0.72)) continue;
    const { x: wx, z: wz } = at({ x, z }); houses.push([wx, wz, Math.round(rng.next() * 314) / 100, Math.round((3.6 + rng.next() * 1.8) * 10) / 10]); placed++;
  }
};
homes(capital, Math.round(10 + crowd * 22), 1.4, 3.6); homes(town, Math.round(5 + crowd * 10), 0.8, 2.2);

const trees: number[][] = [], busy = [[capital, 4], [plant, 2], [town, 2.4], [works, 1.8]] as const;
for (let n = 0; n < 20000 && trees.length < 1400; n++) {
  const x = (rng.next() - 0.5) * 34, z = (rng.next() - 0.5) * 34, k = terrain.level(x, z);
  if (k < FIRST_LAND || k > FIRST_LAND + 4 || terrain.height(x, z) < 0.03 || busy.some(([p, r]) => Math.hypot(p.x - x, p.z - z) < r)) continue;
  if (Math.sin(x * 0.8 + 3) + Math.sin(z * 0.9 + 1) < -0.2) continue;
  const p = at({ x, z }); trees.push([p.x, p.z, Math.round((0.7 + rng.next() * 0.7) * 100) / 100]);
}
const turbines = [-1.5, -0.5, 0.5, 1.5].map(k => off(navy, 3.2, k * 1.7)).filter(p => terrain.height(p.x, p.z) < -0.05).map(at);

const PALETTES: Record<string, { land: string[]; tree: string; roof: string }> = {
  froid: { land: ['#a3b59c', '#b9c5ae', '#ccd3c4', '#dfe4dd', '#eef1ee', '#fbfcfb'], tree: '#3f6656', roof: '#8c4a45' },
  oceanique: { land: ['#96ba7d', '#abc68a', '#c3d09a', '#cfc08a', '#b89a6d', '#f3efe4'], tree: '#4c7a50', roof: '#5d6f7d' },
  mediterraneen: { land: ['#b9c18a', '#cfca92', '#dfcb8f', '#d6b078', '#bf9163', '#f3efe4'], tree: '#5f8156', roof: '#b9654c' },
  subtropical: { land: ['#98bf7c', '#b1ca88', '#cbd193', '#d2bd80', '#b89464', '#f3efe4'], tree: '#4a8052', roof: '#b9654c' },
  aride: { land: ['#e3cf9c', '#dfc28a', '#d6b078', '#cb9c68', '#b98458', '#a8714c'], tree: '#7d9460', roof: '#d9c7a0' },
  tropical: { land: ['#7fb578', '#93c07a', '#aac97f', '#bcc07b', '#a89463', '#8f7a56'], tree: '#2f7a4c', roof: '#c4774a' },
};
const decisions = ['usines', 'eoliennes', 'centrale'].map(id => {
  const d = rules.decisions.find(x => x.id === id)!, w = words(id)!;
  return { id, name: w.name, pitch: w.pitch, done: w.done, budget: d.budget, delay: delayOf(state, d), effects: effectParts(d.effects, country.institutions.angerHidden).map(p => p.text).join(', ') };
});

const out = {
  seed, name: country.name, capital: country.capital, motto: country.motto, regime: settings.regimes[country.institutions.regime].label,
  hidden: country.institutions.angerHidden, round: country.climate === 'tropical' || country.climate === 'subtropical',
  popularity: Math.round(Math.max(5, Math.min(95, 100 - state.vars.anger * 1.2 - (100 - state.vars.stability) * 0.3))),
  budget: state.vars.budget, capitalPoints: state.vars.capital, year: rules.startYear,
  grid: { n: N, half: HALF * METERS }, heights, levels, palette: PALETTES[country.climate],
  places: { capital: at(capital), town: at(town), works: at(works), plant: at(plant), port: { ...at(port), dx: port.dx, dz: port.dz }, navy: at(navy), turbines },
  houses, trees, decisions,
};
const file = join(dirname(fileURLToPath(import.meta.url)), 'data', 'pays.json');
mkdirSync(dirname(file), { recursive: true }); writeFileSync(file, JSON.stringify(out));
console.log(`${country.name} exporté (graine ${seed}) : ${houses.length} maisons, ${trees.length} arbres, ${turbines.length} éoliennes possibles.`);
