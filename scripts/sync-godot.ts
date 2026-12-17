/** Copie les données du jeu (src/data) dans le projet Godot, avec leurs empreintes. */
import { createHash } from 'node:crypto';
import { mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const from = 'src/data', to = 'godot/data', hashes: Record<string, string> = {};
rmSync(to, { recursive: true, force: true }); mkdirSync(to, { recursive: true });
for (const file of readdirSync(from).filter(f => f.endsWith('.json')).sort()) {
  const bytes = readFileSync(join(from, file));
  writeFileSync(join(to, file), bytes);
  hashes[file] = createHash('sha256').update(bytes).digest('hex');
}
mkdirSync('godot/tests/fixtures', { recursive: true });
writeFileSync('godot/tests/fixtures/data-hashes.json', JSON.stringify(hashes, null, 2) + '\n');
console.log(`Données copiées dans Godot : ${Object.keys(hashes).length} fichiers.`);
