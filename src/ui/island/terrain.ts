import type { Rng } from '../../engine/rng';

/** Relief en couches découpées, comme une maquette posée sur une carte marine. */
export type Point = [x: number, z: number];
export type Spot = { x: number; z: number; y: number };
export type Coast = { x: number; z: number; dx: number; dz: number };

export const HALF = 21;
const CELLS = 150, SEA = [-0.46, -0.28, -0.12], LAND = [0, 0.11, 0.22, 0.34, 0.46, 0.58];
export const LEVELS = [...SEA, ...LAND];
export const SEA_STEP = 0.2, LAND_STEP = 0.42, FIRST_LAND = SEA.length;
export const SEA_TOP = FIRST_LAND * SEA_STEP;
export const topOf = (level: number) => (level < 0 ? 0 : level < FIRST_LAND ? (level + 1) * SEA_STEP : SEA_TOP + (level - FIRST_LAND + 1) * LAND_STEP);

export type Terrain = {
  height(x: number, z: number): number; level(x: number, z: number): number; top(x: number, z: number): number;
  /** Contours de chaque niveau : boucles triées de la plus grande à la plus petite. */
  contours(threshold: number): Point[][];
};

export function makeTerrain(rng: Rng, scale: number): Terrain {
  const table = Array.from({ length: 256 }, () => rng.next() * 2 - 1);
  const ox = Math.floor(rng.next() * 200), oz = Math.floor(rng.next() * 200), angle = rng.next() * Math.PI, stretch = 1.1 + rng.next() * 0.35;
  const at = (i: number, j: number) => table[(Math.imul(i + ox, 73) ^ Math.imul(j + oz, 151) ^ (i * j)) & 255]!;
  const ease = (t: number) => t * t * t * (t * (t * 6 - 15) + 10);
  const noise = (x: number, z: number) => {
    const i = Math.floor(x), j = Math.floor(z), u = ease(x - i), v = ease(z - j);
    return (at(i, j) * (1 - u) + at(i + 1, j) * u) * (1 - v) + (at(i, j + 1) * (1 - u) + at(i + 1, j + 1) * u) * v;
  };
  const height = (x: number, z: number) => {
    const a = (x * Math.cos(angle) + z * Math.sin(angle)) / stretch, b = (-x * Math.sin(angle) + z * Math.cos(angle)) * stretch * 0.9;
    const n = noise(x * 0.15, z * 0.15) * 0.62 + noise(x * 0.33 + 50, z * 0.33) * 0.26 + noise(x * 0.7, z * 0.7 + 50) * 0.09;
    const h = 0.36 - 0.62 * Math.pow(Math.hypot(a, b) / (11 * scale), 1.8) + n * 0.52, edge = Math.max(Math.abs(x), Math.abs(z));
    return edge > 16 ? h - (edge - 16) * 0.35 : h;              // la mer profonde touche toujours le bord
  };
  const level = (x: number, z: number) => { const h = height(x, z); let k = -1; while (k + 1 < LEVELS.length && h >= LEVELS[k + 1]!) k++; return k; };

  const size = (2 * HALF) / CELLS, grid = new Float32Array((CELLS + 1) ** 2);
  for (let j = 0; j <= CELLS; j++) for (let i = 0; i <= CELLS; i++) grid[j * (CELLS + 1) + i] = height(-HALF + i * size, -HALF + j * size);
  const g = (i: number, j: number) => grid[j * (CELLS + 1) + i]!;

  return { height, level, top: (x, z) => topOf(level(x, z)), contours: t => trace(t, g, size) };
}

/** Marching squares : relie les points où le relief croise le seuil `t`. */
function trace(t: number, g: (i: number, j: number) => number, size: number): Point[][] {
  const points = new Map<string, Point>(), links = new Map<string, string[]>();
  const cross = (key: string, i1: number, j1: number, i2: number, j2: number): string => {
    if (!points.has(key)) {
      const a = g(i1, j1), f = (t - a) / (g(i2, j2) - a);
      points.set(key, [-HALF + (i1 + (i2 - i1) * f) * size, -HALF + (j1 + (j2 - j1) * f) * size]); links.set(key, []);
    }
    return key;
  };
  for (let j = 0; j < CELLS; j++) for (let i = 0; i < CELLS; i++) {
    const a = g(i, j) >= t, b = g(i + 1, j) >= t, c = g(i + 1, j + 1) >= t, d = g(i, j + 1) >= t, e: string[] = [];
    if (a !== b) e.push(cross(`h${i},${j}`, i, j, i + 1, j));
    if (b !== c) e.push(cross(`v${i + 1},${j}`, i + 1, j, i + 1, j + 1));
    if (c !== d) e.push(cross(`h${i},${j + 1}`, i, j + 1, i + 1, j + 1));
    if (d !== a) e.push(cross(`v${i},${j}`, i, j, i, j + 1));
    for (let k = 0; k + 1 < e.length; k += 2) { links.get(e[k]!)!.push(e[k + 1]!); links.get(e[k + 1]!)!.push(e[k]!); }
  }
  const seen = new Set<string>(), loops: { loop: Point[]; area: number }[] = [];
  for (const start of points.keys()) {
    const loop: Point[] = [];
    for (let key: string | undefined = start; key !== undefined && !seen.has(key); key = links.get(key)!.find(k => !seen.has(k))) { seen.add(key); loop.push(points.get(key)!); }
    const area = Math.abs(loop.reduce((sum, p, i) => { const q = loop[(i + 1) % loop.length]!; return sum + p[0] * q[1] - q[0] * p[1]; }, 0));
    if (area > 0.7) loops.push({ loop, area });
  }
  return loops.sort((a, b) => b.area - a.area).map(l => l.loop);
}

export function inside([x, z]: Point, loop: Point[]): boolean {
  let hit = false;
  for (let i = 0, j = loop.length - 1; i < loop.length; j = i++) {
    const [xi, zi] = loop[i]!, [xj, zj] = loop[j]!;
    if (zi > z !== zj > z && x < ((xj - xi) * (z - zi)) / (zj - zi) + xi) hit = !hit;
  }
  return hit;
}

/** Cherche des emplacements plats et éloignés les uns des autres. */
export function makeFinder(terrain: Terrain, rng: Rng) {
  const used: Spot[] = [];
  return (radius: number, gap: number, score: (x: number, z: number) => number = () => 0): Spot => {
    for (let r = radius, far = gap; r > 0.3; r *= 0.8, far *= 0.85) {
      let best: Spot | null = null, top = -Infinity;
      for (let n = 0; n < 1200; n++) {
        const x = (rng.next() - 0.5) * 30, z = (rng.next() - 0.5) * 30, k = terrain.level(x, z);
        if (k < FIRST_LAND || k > FIRST_LAND + 2 || used.some(u => Math.hypot(u.x - x, u.z - z) < far)) continue;
        let flat = true;
        for (let a = 0; a < 12 && flat; a++) flat = terrain.level(x + Math.cos(a * 0.5236) * r, z + Math.sin(a * 0.5236) * r) === k;
        const value = score(x, z) + rng.next() * 0.5;
        if (flat && value > top) { top = value; best = { x, z, y: topOf(k) }; }
      }
      if (best) { used.push(best); return best; }
    }
    const fallback = { x: 0, z: 0, y: terrain.top(0, 0) };
    used.push(fallback); return fallback;
  };
}

export function nearestCoast(terrain: Terrain, p: Spot, avoid: Coast[] = []): Coast {
  let best: (Coast & { d: number }) | null = null;
  for (let a = 0; a < 64; a++) {
    const dx = Math.cos((a / 64) * 2 * Math.PI), dz = Math.sin((a / 64) * 2 * Math.PI);
    for (let d = 0.3; d < 22; d += 0.15) {
      const x = p.x + dx * d, z = p.z + dz * d;
      if (terrain.height(x, z) >= 0) continue;
      const open = [1.5, 3, 4.5].every(e => terrain.height(x + dx * e, z + dz * e) < -0.02);
      if (open && !avoid.some(s => Math.hypot(s.x - x, s.z - z) < 5) && (!best || d < best.d)) best = { x, z, dx, dz, d };
      break;
    }
  }
  return best ?? { x: 14, z: 0, dx: 1, dz: 0 };
}
