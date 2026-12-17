import { BLOCS, rules, type Effects } from '../../../data/rules';
import { modifier, yearRng, type Change, type State } from '../state';

export function diplomacy(s: State): Change[] {
  const r = rules.diplomacy, rng = yearRng(s, 'diplomacy'), effects: Effects = {};
  for (const bloc of BLOCS) {
    const jealous = s.vars[r.rivals[bloc]] > r.rivalFrom ? r.rivalCost : 0;
    effects[bloc] = (50 - s.vars[bloc]) * r.return + rng.bell() * r.noise - jealous + modifier(s, 'relations');
  }
  return [{ source: 'blocs', effects }];
}
