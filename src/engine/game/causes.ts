import type { Entry, Report } from './turn';

const WEIGHTS: Record<keyof Entry['impact'], number> = { prosperity: 2.5, autonomy: 1.2, stability: 1, anger: 1, budget: 2, capital: 1 };
const weight = (e: Entry) => (Object.keys(WEIGHTS) as (keyof Entry['impact'])[]).reduce((sum, k) => sum + Math.abs(e.impact[k]) * WEIGHTS[k], 0);

/** Les 3 causes les plus importantes de l'année, puis les autres. Ignore les effets imperceptibles. */
export function mainCauses(report: Report, hideAnger: boolean, count = 3): { main: Entry[]; others: Entry[] } {
  const visible = report.entries.map(e => (hideAnger ? { ...e, impact: { ...e.impact, anger: 0 } } : e))
    .filter(e => weight(e) >= 0.3).sort((a, b) => weight(b) - weight(a));
  return { main: visible.slice(0, count), others: visible.slice(count) };
}
