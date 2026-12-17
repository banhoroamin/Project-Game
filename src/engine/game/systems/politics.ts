import { rules } from '../../../data/rules';
import { modifier, type Change, type State } from '../state';

export function politics(s: State): Change[] {
  const r = rules.politics, v = s.vars, temper = rules.tempers[s.country.population.temper];
  const changes: Change[] = [{ source: 'calm', effects: {
    anger: -r.calm + modifier(s, 'anger'), capital: r.capital + (v.stability >= r.capitalBonusAt ? 1 : 0), corruption: modifier(s, 'corruption'),
  } }];
  if (s.growth < 0) changes.push({ source: 'recession', effects: { anger: r.recession } });
  if (v.corruption > r.corruptionFrom) changes.push({ source: 'corruption', effects: { anger: (v.corruption - r.corruptionFrom) / r.corruptionAnger } });
  const target = r.stabilityBase - v.anger * r.stabilityAnger - v.corruption * r.stabilityCorruption;
  changes.push({ source: 'climate', effects: { stability: (target - v.stability) * r.stabilitySpeed } });
  if (temper.strikeAt !== null && v.anger >= temper.strikeAt) changes.push({ source: 'strike', effects: { budget: -r.strikeCost } });
  if (v.budget < 0) changes.push({ source: 'debt', effects: { stability: -r.debtStability } });
  return changes;
}
