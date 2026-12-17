import { rules } from '../../../data/rules';
import type { Change, State } from '../state';

export function demography(s: State): Change[] {
  const r = rules.demography, v = s.vars, years = s.year - rules.startYear;
  const growth = s.country.population.growth - years * 0.03;          // la croissance ralentit avec le temps
  const changes: Change[] = [{ source: 'demography', effects: {
    population: (v.population * growth) / 100, medianAge: r.ageing - growth * 0.08, education: v.budget >= 0 ? r.education : -r.education,
  } }];
  if (v.medianAge > r.pensionAge) changes.push({ source: 'pensions', effects: { budget: -1 } });
  return changes;
}
