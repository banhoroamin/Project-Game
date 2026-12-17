import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import type { Climate } from '../../data';
import type { Country } from '../../engine/generator/types';
import { createRng } from '../../engine/rng';
import { box, chartTexture, flag, house, IVORY, paint, ship, tent, tube, turbine } from './pieces';
import { FIRST_LAND, inside, LAND_STEP, LEVELS, makeFinder, makeTerrain, nearestCoast, SEA_STEP, SEA_TOP, topOf, type Coast, type Point } from './terrain';

/** État d'une construction. `progress` va de 0 à 1 pendant les travaux. */
export type PieceState = { stage: 'hidden' | 'site' | 'done'; progress: number };
export type Focus = 'politique' | 'economique' | 'geopolitique' | 'all';
export type Island = {
  update(pieces: Record<string, PieceState>, preview: string | null, names: Record<string, string>): void;
  focus(where: Focus): void; dispose(): void;
};

const SEA_COLORS = ['#cfe3e7', '#a8cfdb', '#7fb5cb'], MARK = new THREE.Color('#ab1560');
const PALETTES: Record<Climate, { land: string[]; tree: string; trees: number; roof: string }> = {
  froid: { land: ['#a3b59c', '#b9c5ae', '#ccd3c4', '#dfe4dd', '#eef1ee', '#fbfcfb'], tree: '#3f6656', trees: 420, roof: '#8c4a45' },
  oceanique: { land: ['#96ba7d', '#abc68a', '#c3d09a', '#cfc08a', '#b89a6d', '#f3efe4'], tree: '#4c7a50', trees: 640, roof: '#5d6f7d' },
  mediterraneen: { land: ['#b9c18a', '#cfca92', '#dfcb8f', '#d6b078', '#bf9163', '#f3efe4'], tree: '#5f8156', trees: 420, roof: '#b9654c' },
  subtropical: { land: ['#98bf7c', '#b1ca88', '#cbd193', '#d2bd80', '#b89464', '#f3efe4'], tree: '#4a8052', trees: 680, roof: '#b9654c' },
  aride: { land: ['#e3cf9c', '#dfc28a', '#d6b078', '#cb9c68', '#b98458', '#a8714c'], tree: '#7d9460', trees: 90, roof: '#d9c7a0' },
  tropical: { land: ['#7fb578', '#93c07a', '#aac97f', '#bcc07b', '#a89463', '#8f7a56'], tree: '#2f7a4c', trees: 860, roof: '#c4774a' },
};

export function createIsland(container: HTMLElement, country: Country): Island {
  const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const renderer = new THREE.WebGLRenderer({ antialias: true });
  const canvas = renderer.domElement;
  canvas.setAttribute('role', 'img'); canvas.setAttribute('aria-label', `Maquette de l'île : ${country.name}`);
  const tagLayer = document.createElement('div'); tagLayer.className = 'tags'; tagLayer.setAttribute('aria-hidden', 'true');
  container.append(canvas, tagLayer);
  renderer.setPixelRatio(Math.min(devicePixelRatio, 2));
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFShadowMap;

  const scene = new THREE.Scene(); scene.background = new THREE.Color('#37565f');
  const camera = new THREE.PerspectiveCamera(30, 1, 1, 300), controls = new OrbitControls(camera, canvas);
  Object.assign(controls, { enableDamping: !calm, minDistance: 16, maxDistance: 120, maxPolarAngle: 1.32, minPolarAngle: 0.15, enablePan: false });
  scene.add(new THREE.HemisphereLight('#f4fbff', '#8a927c', 1.75));
  const sun = new THREE.DirectionalLight('#fff1d6', 2.5);
  sun.position.set(-22, 27, 9); sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048);
  Object.assign(sun.shadow.camera, { left: -28, right: 28, top: 28, bottom: -28, near: 1, far: 90 });
  sun.shadow.bias = -0.0006; sun.shadow.normalBias = 0.04; scene.add(sun);

  const palette = PALETTES[country.climate], rng = createRng(country.seed, 'island'), next = rng.next;
  const scale = 0.72 + 0.4 * Math.min(1, Math.log(country.area / 1500) / Math.log(250));
  const terrain = makeTerrain(createRng(country.seed, 'terrain'), scale);

  const floor = new THREE.Mesh(new THREE.PlaneGeometry(400, 400), paint('#37565f'));
  floor.rotation.x = -Math.PI / 2; floor.position.y = -1.2; scene.add(floor);
  const board = box(44, 1, 44, 0, -1.01, 0, '#f7f9f6'), chart = new THREE.Mesh(new THREE.PlaneGeometry(44, 44), new THREE.MeshStandardMaterial({ roughness: 0.95 }));
  chart.rotation.x = -Math.PI / 2; scene.add(board, chart);
  const world = new THREE.Group(); scene.add(world);

  LEVELS.forEach((threshold, k) => {
    const loops = terrain.contours(threshold), toVector = (l: Point[]) => l.map(([x, z]) => new THREE.Vector2(x, -z)), outers: { loop: Point[]; shape: THREE.Shape }[] = [];
    for (const loop of loops) {
      const depth = loops.filter(o => o !== loop && inside(loop[0]!, o)).length;
      if (depth % 2 === 0) outers.push({ loop, shape: new THREE.Shape(toVector(loop)) });
      else outers.filter(o => inside(loop[0]!, o.loop)).pop()?.shape.holes.push(new THREE.Path(toVector(loop)));
    }
    if (!outers.length) return;
    const sea = k < FIRST_LAND, thick = sea ? SEA_STEP : LAND_STEP;
    const layer = new THREE.Mesh(new THREE.ExtrudeGeometry(outers.map(o => o.shape), { depth: thick, bevelEnabled: false }).rotateX(-Math.PI / 2), paint(sea ? SEA_COLORS[k]! : palette.land[k - FIRST_LAND]!));
    layer.position.y = topOf(k) - thick; world.add(layer);
  });

  const find = makeFinder(terrain, createRng(country.seed, 'places'));
  // Côté spectateur (z positif) : aucune montagne ne cache la capitale.
  const front = (x: number, z: number) => z * 0.14 - Math.abs(x) * 0.08, side = (_x: number, z: number) => z * 0.05;
  const capital = find(2.1, 0, front), plant = find(1.5, 6, side), town = find(1.4, 5.5, side), works = find(1.2, 4, side);
  const port = nearestCoast(terrain, capital), navy = nearestCoast(terrain, town, [port]);
  const group = (x = 0, y = 0, z = 0, turn = 0) => { const g = new THREE.Group(); g.position.set(x, y, z); g.rotation.y = turn; world.add(g); return g; };
  const homes = (p: typeof capital, count: number, from: number, to: number) => {
    const g = group(p.x, p.y, p.z);
    for (let placed = 0, tries = 0; placed < count && tries < 900; tries++) {
      const a = next() * 7, d = from + Math.sqrt(next()) * (to - from), x = Math.cos(a) * d, z = Math.sin(a) * d;
      if (Math.abs(terrain.top(p.x + x, p.z + z) - p.y) > 0.01 || g.children.some(c => Math.hypot(c.position.x - x, c.position.z - z) < 0.5)) continue;
      const s = 0.26 + next() * 0.16; g.add(house(s, s * (0.8 + next() * 0.9), s * 1.2, x, z, next() * 3, palette.roof)); placed++;
    }
  };
  // Plus le pays est dense, plus les villes sont grandes.
  const crowd = Math.min(1, country.population.density / 200), closed = country.institutions.angerHidden;
  const palace = group(capital.x, capital.y, capital.z);
  palace.add(box(1.5, 0.14, 1.1), box(1.2, 0.5, 0.8, 0, 0.14), tube(0.3, 0.34, 0.28, 0, 0.64),
    new THREE.Mesh(new THREE.SphereGeometry(0.3, 20, 10, 0, 7, 0, Math.PI / 2).translate(0, 0.92, 0), paint(closed ? '#c9a13f' : '#5f8f94')));
  for (let i = 0; i < 6; i++) palace.add(tube(0.045, 0.045, 0.46, -0.5 + i * 0.2, 0.14, 0.47, IVORY, 8));
  homes(capital, Math.round(8 + crowd * 24), 1.15, 2.9); homes(town, Math.round(4 + crowd * 10), 0.75, 1.7);
  const quay = group(port.x, SEA_TOP, port.z, -Math.atan2(port.dz, port.dx));
  quay.add(box(2.4, 0.2, 0.36, 0.8, 0, 0, '#d8c9a3'), box(0.5, 0.34, 0.5, -0.1, 0.2, -0.1), tube(0.03, 0.03, 0.8, 1.5, 0.2, 0, '#d9a441', 6), box(0.8, 0.05, 0.06, 1.75, 0.95, 0, '#d9a441'));

  const trees: [number, number, number, number][] = [], fx = next() * 9, fz = next() * 9;
  for (let n = 0; n < 9000 && trees.length < palette.trees; n++) {
    const x = (next() - 0.5) * 34, z = (next() - 0.5) * 34, k = terrain.level(x, z);
    if (k < FIRST_LAND || k > FIRST_LAND + 3 || Math.sin(x * 0.8 + fx) + Math.sin(z * 0.9 + fz) < 0.2) continue;
    if (([[capital, 3], [plant, 1.8], [town, 1.9], [works, 1.5]] as const).some(([p, r]) => Math.hypot(p.x - x, p.z - z) < r)) continue;
    if ([[0.2, 0], [-0.2, 0], [0, 0.2], [0, -0.2]].some(([a, b]) => terrain.level(x + a!, z + b!) !== k)) continue;
    trees.push([x, topOf(k), z, 0.7 + next() * 0.6]);
  }
  const round = country.climate === 'tropical' || country.climate === 'subtropical';
  const shape = round ? new THREE.IcosahedronGeometry(0.22, 1).scale(1, 0.85, 1).translate(0, 0.26, 0) : new THREE.ConeGeometry(0.17, 0.55, 7).translate(0, 0.27, 0);
  const forest = new THREE.InstancedMesh(shape, paint(palette.tree), Math.max(1, trees.length)), matrix = new THREE.Matrix4();
  trees.forEach(([x, y, z, s], i) => forest.setMatrixAt(i, matrix.makeScale(s, s, s).setPosition(x, y, z))); forest.count = trees.length; world.add(forest);

  /* Une construction par décision */
  const pieces: Record<string, THREE.Group> = {}, rotors: THREE.Group[] = [], spots: Record<string, THREE.Vector3> = {};
  const spot = (p: { x: number; z: number }, y: number) => new THREE.Vector3(p.x, y, p.z);
  const off = (p: Coast, out: number, side = 0) => ({ x: p.x + p.dx * out - p.dz * side, z: p.z + p.dz * out + p.dx * side });
  const add = (id: string, g: THREE.Group, parts: THREE.Object3D[], tag: THREE.Vector3) => { g.add(...parts); pieces[id] = g; spots[id] = tag; };
  const atCapital = () => group(capital.x, capital.y, capital.z);
  add('justice', atCapital(), [box(0.9, 0.55, 0.6, -1.15, 0, 0.95), box(1, 0.1, 0.7, -1.15, 0.55, 0.95), box(0.5, 0.18, 0.5, -1.15, 0.65, 0.95)], spot({ x: capital.x - 1.15, z: capital.z + 0.95 }, capital.y + 1.1));
  add('elections', atCapital(), [flag(-0.95, 0.75), flag(0.95, 0.75), flag(-0.95, -0.7), flag(0.95, -0.7), flag(0, 0.95, 1.5)], spot({ x: capital.x, z: capital.z + 0.95 }, capital.y + 1.7));
  add('debat', atCapital(), [tent(1.2, 1.1, 0.42, '#d9a441'), tent(1.75, 0.6, 0.3, IVORY), tent(0.6, 1.45, 0.3, '#7fb5cb')], spot({ x: capital.x + 1.2, z: capital.z + 1.1 }, capital.y + 0.9));
  add('regions', group(town.x, town.y, town.z), [box(0.9, 0.42, 0.6), tube(0.14, 0.14, 1.05), flag(0.34, 0.1, 1)], spot(town, town.y + 1.5));
  add('centrale', group(plant.x, plant.y, plant.z, next() * 3), [box(1.2, 0.5, 0.8, 0.1, 0, 0.5), tube(0.3, 0.48, 1.25, -0.55, 0, -0.4), tube(0.3, 0.48, 1.25, 0.5, 0, -0.4), tube(0.07, 0.08, 1.5, 0.95, 0, 0.5, '#c9573f', 10)], spot(plant, plant.y + 1.8));
  add('usines', group(works.x, works.y, works.z, next() * 3), [box(1.3, 0.42, 0.8, 0, 0, 0, '#d8c9a3'), box(0.3, 0.2, 0.8, -0.45, 0.42, 0), box(0.3, 0.2, 0.8, 0, 0.42, 0), box(0.3, 0.2, 0.8, 0.45, 0.42, 0), tube(0.08, 0.1, 1.1, 0.5, 0, -0.55, '#c9573f', 10), tube(0.08, 0.1, 0.9, 0.2, 0, -0.55, '#c9573f', 10)], spot(works, works.y + 1.3));
  const quarters: THREE.Object3D[] = [];
  for (let i = 0; i < 7; i++) { const a = i * 0.9 + 0.4, x = Math.cos(a) * 1.55, z = Math.sin(a) * 1.55; if (Math.abs(terrain.top(capital.x + x, capital.z + z) - capital.y) < 0.01) quarters.push(box(0.34, 0.7 + next() * 0.7, 0.34, x, 0, z)); }
  add('impots', atCapital(), quarters.length ? quarters : [flag(0, 1.2)], spot({ x: capital.x + 1.5, z: capital.z }, capital.y + 1.6));

  let shoal = { x: 15, z: 15 }, bestShoal = -Infinity;
  for (let n = 0; n < 900; n++) {
    const x = (next() - 0.5) * 34, z = (next() - 0.5) * 34, k = terrain.level(x, z); if (k < 0 || k > 1) continue;
    const v = Math.min(Math.hypot(x - port.x, z - port.z), 9) + Math.min(Math.hypot(x - navy.x, z - navy.z), 7) + next() * 3; if (v > bestShoal) { bestShoal = v; shoal = { x, z }; }
  }
  const farm: THREE.Object3D[] = [];
  for (let i = 0; i < 6; i++) {
    const x = shoal.x + ((i % 3) - 1) * 1.7, z = shoal.z + (i < 3 ? -0.9 : 0.9);
    if (terrain.level(x, z) >= FIRST_LAND || Math.max(Math.abs(x), Math.abs(z)) > 20) continue;
    const t = turbine(); t.group.position.set(x, terrain.top(x, z), z); t.group.rotation.y = 0.5; rotors.push(t.rotor); farm.push(t.group);
  }
  add('eoliennes', group(), farm, spot(shoal, 3.2));
  const moored = (p: Coast, out: number, side: number, color: string, kind: Parameters<typeof ship>[1], turn: number) => {
    const q = off(p, out, side), s = ship(color, kind);
    s.position.set(q.x, Math.min(terrain.top(q.x, q.z), SEA_TOP), q.z); s.rotation.y = -Math.atan2(p.dz, p.dx) + turn; s.visible = terrain.level(q.x, q.z) < FIRST_LAND; return s;
  };
  add('puces', group(), [moored(port, 1.2, 0.75, '#34506b', 'cargo', Math.PI), moored(port, 4, 1.2, '#34506b', 'cargo', 2.9)], spot(off(port, 2.4, 2.6), 1));
  add('achats', group(), [moored(port, 1.4, -0.8, '#b9654c', 'cargo', Math.PI), moored(port, 3.8, -1.6, '#4b7f63', 'cargo', 3.4), moored(port, 6, -0.4, '#d9a441', 'cargo', 3.1)], spot(off(port, 6.2, -0.4), 1.6));
  add('tournee', group(), [moored(port, 7.5, 2.2, IVORY, 'yacht', 0.2)], spot(off(port, 7.5, 2.2), 1.6));
  const dock = new THREE.Group(); dock.position.set(navy.x, SEA_TOP, navy.z); dock.rotation.y = -Math.atan2(navy.dz, navy.dx);
  dock.add(box(1.9, 0.2, 1.1, 0.6, 0, 0, '#c8d0cf'), box(0.7, 0.45, 0.6, 0.2, 0.2), tube(0.05, 0.05, 1.1, 1.1, 0.2, 0.3, IVORY, 6));
  add('base', group(), [dock, moored(navy, 2.6, 0.9, '#71848e', 'navy', 0.2), moored(navy, 2.9, -0.8, '#71848e', 'navy', -0.1)], spot(navy, 2));

  scene.traverse(o => { if (o instanceof THREE.Mesh) { o.receiveShadow = true; o.castShadow = o !== floor && o !== chart; } });
  for (const g of Object.values(pieces)) { g.visible = false; g.traverse(o => { if (o instanceof THREE.Mesh) o.userData.color = (o.material as THREE.MeshStandardMaterial).color.clone(); }); }

  const tags = new Map<string, { el: HTMLElement; at: THREE.Vector3; width: number }>();
  const addTag = (id: string, text: string, at: THREE.Vector3) => { const el = document.createElement('span'); el.className = 'tag'; el.textContent = text; el.hidden = id !== 'capital'; tagLayer.append(el); tags.set(id, { el, at, width: 0 }); };
  addTag('capital', country.capital, spot({ x: capital.x, z: capital.z + 3.4 }, capital.y));
  for (const [id, at] of Object.entries(spots)) addTag(id, '', at);

  /* Caméra et affichage : on ne redessine que si quelque chose bouge. */
  let dirty = true, moving = false, flight: { t: number; a: THREE.Vector3; b: THREE.Vector3; p: THREE.Vector3; q: THREE.Vector3 } | null = null;
  const distance = (d: number) => d * Math.max(1, 1.25 / camera.aspect);
  const overview = () => distance(37 + scale * 15);
  controls.target.set(0, 0.8, 0); controls.addEventListener('start', () => { flight = null; }); controls.addEventListener('change', () => { dirty = true; });
  let placed = false;
  const resize = () => {
    const w = container.clientWidth, h = container.clientHeight; if (!w || !h) return;
    renderer.setSize(w, h); camera.aspect = w / h; camera.updateProjectionMatrix(); dirty = true;
    if (!placed) { placed = true; camera.position.set(0.28, 0.78, 0.82).normalize().multiplyScalar(overview()).add(controls.target); }
  };
  const observer = new ResizeObserver(resize); observer.observe(container); resize();
  const setChart = () => { const m = chart.material as THREE.MeshStandardMaterial; m.map?.dispose(); m.map = chartTexture(country.location.place); m.needsUpdate = true; dirty = true; };
  let alive = true; setChart(); document.fonts?.load('italic 500 92px Alegreya').then(() => { if (alive) setChart(); }).catch(() => undefined);

  const v = new THREE.Vector3(); let last = performance.now();
  renderer.setAnimationLoop(now => {
    const dt = Math.min(0.05, (now - last) / 1000); last = now;
    if (flight) {
      flight.t = Math.min(1, flight.t + dt / 1.1); const k = flight.t * flight.t * (3 - 2 * flight.t);
      controls.target.lerpVectors(flight.a, flight.b, k); camera.position.lerpVectors(flight.p, flight.q, k); dirty = true; if (flight.t === 1) flight = null;
    }
    controls.update();
    if (moving && !calm) { for (const r of rotors) r.rotation.z -= dt * 1.1; dirty = true; }
    if (!dirty) return;
    dirty = false; renderer.render(scene, camera);
    const w = container.clientWidth, h = container.clientHeight;
    const shown = [...tags.values()].filter(tag => !tag.el.hidden).map(tag => {
      v.copy(tag.at).project(camera); tag.width ||= tag.el.offsetWidth;
      return { el: tag.el, half: tag.width / 2 + 2, x: ((v.x + 1) / 2) * w, y: ((1 - v.y) / 2) * h };
    }).sort((a, b) => b.y - a.y);
    // Une étiquette qui en recouvrirait une autre monte d'un cran.
    shown.forEach((tag, n) => {
      const near = shown.slice(0, n).filter(o => Math.abs(o.x - tag.x) < o.half + tag.half).sort((a, b) => b.y - a.y);
      for (const o of near) if (Math.abs(o.y - tag.y) < 30) tag.y = o.y - 30;
      tag.el.style.transform = `translate(${tag.x}px, ${tag.y}px) translate(-50%, -100%)`;
    });
  });

  return {
    update(states, preview, names) {
      for (const [id, g] of Object.entries(pieces)) {
        const s = states[id] ?? { stage: 'hidden', progress: 0 }, ghost = s.stage === 'hidden' && preview === id, done = s.stage === 'done';
        g.visible = s.stage !== 'hidden' || ghost;
        g.scale.y = s.stage === 'site' ? 0.45 + 0.55 * s.progress : 1;
        g.traverse(o => {
          if (!(o instanceof THREE.Mesh)) return;
          const m = o.material as THREE.MeshStandardMaterial; m.color.copy(done ? (o.userData.color as THREE.Color) : MARK);
          if (m.transparent !== ghost) { m.transparent = ghost; m.needsUpdate = true; }
          m.opacity = ghost ? 0.42 : 1; o.castShadow = !ghost;
        });
        const entry = tags.get(id)!, tag = entry.el;
        if (tag.textContent !== (names[id] ?? '')) { tag.textContent = names[id] ?? ''; entry.width = 0; }
        tag.hidden = !g.visible || done; tag.className = 'tag mine';
      }
      moving = pieces.eoliennes!.visible; dirty = true;
    },
    focus(where) {
      const target = { politique: spot(capital, capital.y), economique: spot({ x: (plant.x + capital.x + works.x) / 3, z: (plant.z + capital.z + works.z) / 3 }, plant.y), geopolitique: spot(off(port, 2), SEA_TOP), all: new THREE.Vector3(0, 0.8, 0) }[where];
      const away = where === 'all' ? overview() : distance(34), direction = camera.position.clone().sub(controls.target).normalize();
      flight = { t: calm ? 0.999 : 0, a: controls.target.clone(), b: target, p: camera.position.clone(), q: target.clone().addScaledVector(direction, away) };
    },
    dispose() {
      alive = false; renderer.setAnimationLoop(null); observer.disconnect(); controls.dispose();
      scene.traverse(o => { if (o instanceof THREE.Mesh) { o.geometry.dispose(); const m = o.material as THREE.MeshStandardMaterial; m.map?.dispose(); m.dispose(); } });
      renderer.dispose(); renderer.forceContextLoss(); canvas.remove(); tagLayer.remove();
    },
  };
}
