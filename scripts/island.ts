/** Île de la version Godot, en mètres : référence que godot/engine/terrain.gd doit retrouver exactement.
 *  Reprend le relief de l'île du navigateur (src/ui/island/terrain.ts), à l'échelle d'une personne. */
import type { Country } from '../src/engine/generator/types';
import { createRng } from '../src/engine/rng';
import { FIRST_LAND, HALF, LEVELS, makeFinder, makeTerrain, nearestCoast, type Coast, type Spot } from '../src/ui/island/terrain';

export const METERS = 10, STEP = 3.4, N = 201;
const LAND = LEVELS.slice(FIRST_LAND);
const smooth = (t: number) => t * t * (3 - 2 * t);
const landLevel = (h: number) => { let k = 0; while (k + 1 < LAND.length && h >= LAND[k + 1]!) k++; return k; };

export function islandOf(country: Country) {
  const seed = country.seed;
  const scale = 0.72 + 0.4 * Math.min(1, Math.log(country.area / 1500) / Math.log(250));
  const terrain = makeTerrain(createRng(seed, 'terrain'), scale);
  /** Hauteur en mètres ; terrasses aux bords en pente douce, pour qu'on puisse y marcher. */
  const elevation = (x: number, z: number) => {
    const h = terrain.height(x, z);
    if (h < 0) return Math.max(h * 30, -14);
    const k = landLevel(h), top = LAND[k + 1] ?? LAND[k]! + 0.12, t = Math.min(1, (h - LAND[k]!) / (top - LAND[k]!));
    return 0.5 + (k + smooth(Math.max(0, (t - 0.45) / 0.55))) * STEP;
  };
  const front = (x: number, z: number) => z * 0.14 - Math.abs(x) * 0.08, side = (_x: number, z: number) => z * 0.05;
  const find = makeFinder(terrain, createRng(seed, 'places'));
  const capital = find(2.1, 0, front), plant = find(1.5, 6, side), town = find(1.4, 5.5, side), works = find(1.2, 4, side);
  const port = nearestCoast(terrain, capital), navy = nearestCoast(terrain, town, [port]);
  const off = (p: Coast, out: number, sideways = 0) => ({ x: p.x + p.dx * out - p.dz * sideways, z: p.z + p.dz * out + p.dx * sideways });
  const at = (p: { x: number; z: number }) => ({ x: Math.round(p.x * METERS * 10) / 10, z: Math.round(p.z * METERS * 10) / 10 });

  const rng = createRng(seed, 'godot'), crowd = Math.min(1, country.population.density / 200);
  const houses: number[][] = [];
  const homes = (p: Spot, count: number, from: number, to: number) => {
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
  const c = at(capital);
  /** Esplanade aplanie devant le palais (mètres) : sol du palais, raccordé au relief sur 6 m. */
  const plaza = { x: c.x, z: c.z + 11, width: 32, depth: 42 }, floor = elevation(c.x / METERS, c.z / METERS);
  const ground = (x: number, z: number) => {
    const h = elevation(x, z);
    const out = Math.max(Math.abs(x * METERS - plaza.x) - plaza.width / 2, Math.abs(z * METERS - plaza.z) - plaza.depth / 2, 0);
    const w = smooth(Math.max(0, 1 - out / 6));
    return h < 0 || w === 0 ? h : h + (floor - h) * w;
  };
  const heights: number[] = [], levels: number[] = [];
  for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) {
    const x = -HALF + (i * 2 * HALF) / (N - 1), z = -HALF + (j * 2 * HALF) / (N - 1), h = terrain.height(x, z);
    heights.push(ground(x, z)); levels.push(h < 0 ? -1 : landLevel(h));
  }
  return {
    half: HALF * METERS, n: N, heights, levels,
    places: {
      capital: c, town: at(town), works: at(works), plant: at(plant),
      port: { ...at(port), dx: port.dx, dz: port.dz }, navy: { ...at(navy), dx: navy.dx, dz: navy.dz }, turbines,
      plaza,
    },
    houses, trees,
  };
}
