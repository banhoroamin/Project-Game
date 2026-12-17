import { LAYERS, rules, type Layer } from '../../../data/rules';
import { modifier, technologyLevels, yearRng, type Change, type State } from '../state';

/** Risque = dépendance × tension avec le fournisseur × difficulté à le remplacer. */
export function layerRisk(s: State, layer: Layer): number {
  return (1 - technologyLevels(s.vars)[layer] / 100) * (1 - s.vars[s.suppliers[layer]] / 100) * rules.technology.difficulty[layer];
}

export function technology(s: State): Change[] {
  const r = rules.technology, rng = yearRng(s, 'technology'), slip = -r.erosion + (s.vars.education > 60 ? 0.6 : 0) + modifier(s, 'technology');
  const changes: Change[] = [{ source: 'tech.ageing', effects: { materials: slip / 2, chips: slip, software: slip } }];
  const rolls = LAYERS.map(() => rng.next());                          // toujours 3 tirages, pour rester reproductible
  const broken = LAYERS.findIndex((layer, i) => rolls[i]! < layerRisk(s, layer) * r.chance);
  if (broken >= 0) {
    // La rupture se propage : chaque couche suivante est touchée, de moins en moins fort.
    const damage = LAYERS.slice(broken).reduce((sum, layer, i) => sum + r.damage * Math.pow(r.spread, i) * (1 - technologyLevels(s.vars)[layer] / 100), 0);
    changes.push({ source: `rupture.${LAYERS[broken]}`, effects: { gdp: -damage, stability: -2 } });
  }
  return changes;
}
