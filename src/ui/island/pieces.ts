import * as THREE from 'three';

export const IVORY = '#fbf6e9';
export const paint = (color: string, options: THREE.MeshStandardMaterialParameters = {}) => new THREE.MeshStandardMaterial({ color, roughness: 0.92, ...options });

export function box(w: number, h: number, d: number, x = 0, y = 0, z = 0, color = IVORY) {
  const m = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), paint(color)); m.position.set(x, y + h / 2, z); return m;
}
export function tube(top: number, bottom: number, h: number, x = 0, y = 0, z = 0, color = IVORY, sides = 20) {
  const m = new THREE.Mesh(new THREE.CylinderGeometry(top, bottom, h, sides), paint(color)); m.position.set(x, y + h / 2, z); return m;
}
export function house(w: number, h: number, d: number, x: number, z: number, turn: number, roofColor: string) {
  const g = new THREE.Group(), roof = new THREE.Mesh(new THREE.ConeGeometry(Math.SQRT1_2, 1, 4, 1).rotateY(Math.PI / 4), paint(roofColor, { flatShading: true }));
  roof.scale.set(w * 1.12, h * 0.6, d * 1.12); roof.position.y = h * 1.3;
  g.add(box(w, h, d), roof); g.position.set(x, 0, z); g.rotation.y = turn; return g;
}
export function flag(x: number, z: number, h = 1.1, color = '#d9a441') {
  const g = new THREE.Group(); g.add(tube(0.025, 0.025, h, 0, 0, 0, IVORY, 6), box(0.42, 0.25, 0.03, 0.22, h - 0.26, 0, color)); g.position.set(x, 0, z); return g;
}
export function tent(x: number, z: number, size: number, color: string) {
  const m = new THREE.Mesh(new THREE.ConeGeometry(size, size * 1.1, 8), paint(color, { flatShading: true })); m.position.set(x, size * 0.55, z); return m;
}
export function ship(color: string, kind: 'cargo' | 'navy' | 'yacht') {
  const g = new THREE.Group(), outline = new THREE.Shape([[-0.75, -0.2], [0.5, -0.2], [0.85, 0], [0.5, 0.2], [-0.75, 0.2]].map(([x, y]) => new THREE.Vector2(x, y)));
  g.add(new THREE.Mesh(new THREE.ExtrudeGeometry(outline, { depth: 0.2, bevelEnabled: false }).rotateX(-Math.PI / 2), paint(color)));
  if (kind === 'cargo') { g.add(box(0.2, 0.34, 0.3, -0.56, 0.2)); ['#d9a441', IVORY, '#4d8196'].forEach((c, i) => g.add(box(0.25, 0.16, 0.3, -0.24 + i * 0.28, 0.2, 0, c))); }
  else if (kind === 'navy') g.add(box(0.2, 0.34, 0.3, -0.56, 0.2), box(0.5, 0.12, 0.2, 0.05, 0.2, 0, '#9fb0b8'), tube(0.02, 0.02, 0.5, -0.1, 0.2));
  else g.add(box(0.85, 0.16, 0.28, -0.2, 0.2), box(0.45, 0.14, 0.22, -0.28, 0.36), tube(0.015, 0.015, 0.4, 0.1, 0.36), box(0.28, 0.17, 0.02, 0.25, 0.6, 0, '#d9a441'));
  return g;
}
export function turbine(): { group: THREE.Group; rotor: THREE.Group } {
  const group = new THREE.Group(), rotor = new THREE.Group();
  for (let i = 0; i < 3; i++) { const b = new THREE.Mesh(new THREE.BoxGeometry(0.07, 0.95, 0.03).translate(0, 0.48, 0), paint(IVORY)); b.rotation.z = (i * Math.PI * 2) / 3; rotor.add(b); }
  rotor.position.set(0, 2.1, 0.1);
  group.add(tube(0.16, 0.2, 0.18, 0, 0, 0, '#d9a441'), tube(0.04, 0.075, 2.1), rotor);
  return { group, rotor };
}

/** Carte marine gradué sur laquelle la maquette est posée. */
export function chartTexture(sea: string): THREE.CanvasTexture {
  const c = document.createElement('canvas'), S = (c.width = c.height = 2048), x = c.getContext('2d')!;
  x.fillStyle = '#e9f1ef'; x.fillRect(0, 0, S, S);
  x.strokeStyle = '#9db9c0'; x.lineWidth = 2;
  for (let i = 1; i < 6; i++) { const p = 60 + (i * (S - 120)) / 6; x.beginPath(); x.moveTo(p, 60); x.lineTo(p, S - 60); x.moveTo(60, p); x.lineTo(S - 60, p); x.stroke(); }
  x.strokeStyle = x.fillStyle = '#1b2c3d'; x.lineWidth = 3; x.strokeRect(38, 38, S - 76, S - 76); x.strokeRect(60, 60, S - 120, S - 120);
  const step = (S - 120) / 36;
  for (let i = 0; i < 36; i += 2) { const p = 60 + i * step; x.fillRect(p, 38, step, 22); x.fillRect(p, S - 60, step, 22); x.fillRect(38, p, 22, step); x.fillRect(S - 60, p, 22, step); }
  x.font = 'italic 500 92px Alegreya, Georgia, serif'; x.fillStyle = '#4d8196'; x.fillText(sea, 130, S - 130);
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t;
}
