import { rules } from '../../../data/rules';
import { modifier, yearRng, type Change, type State } from '../state';

export const energyPrice = (s: State): number =>
  Math.round(Math.max(45, 100 + yearRng(s, 'energy').bell() * rules.energy.priceSwing * (1 + modifier(s, 'price') * 0.3)));

export function energy(s: State): Change[] {
  const r = rules.energy, imported = 1 - s.vars.energy / 100;
  const changes: Change[] = [{ source: 'energy.ageing', effects: { energy: -r.erosion } }];
  const bill = Math.round((imported * s.energyPrice) / r.importDivisor);
  if (bill > 0) changes.push({ source: 'energy.import', effects: { budget: -bill } });
  if (s.energyPrice >= r.shockPrice && imported > 0.45) changes.push({ source: 'energy.shock', effects: { anger: r.shockAnger } });
  return changes;
}
