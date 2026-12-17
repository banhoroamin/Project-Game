import { BLOCS, rules } from '../../../data/rules';
import { gauges, modifier, yearRng, type Change, type State } from '../state';

export function economy(s: State): Change[] {
  const r = rules.economy, v = s.vars, relations = BLOCS.reduce((sum, b) => sum + v[b], 0) / BLOCS.length;
  const growth = r.base + r.catchUp * (1 - gauges(s).prosperity / 100) + (r.education * (v.education - 50)) / 100 - (r.corruption * (v.corruption - 40)) / 100
    + (r.relations * (relations - 50)) / 50 + modifier(s, 'growth') + yearRng(s, 'economy').bell() * (r.noise + modifier(s, 'noise') * 0.4);
  const fossil = s.country.resources.fossil;
  const oil = fossil > r.oilFrom ? (((fossil - r.oilFrom) / (100 - r.oilFrom)) * r.oil * s.energyPrice) / 100 : 0;
  const revenue = Math.round(r.revenueBase + v.stability / r.revenueStability - v.corruption / r.revenueCorruption + oil + v.revenue + modifier(s, 'revenue'));
  return [{ source: growth < 0 ? 'recession' : 'growth', effects: { gdp: growth } }, { source: 'revenue', effects: { budget: revenue } }];
}
