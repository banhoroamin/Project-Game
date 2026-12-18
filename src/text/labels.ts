import t from '../data/game-texts.json';
import { rules, type Effects } from '../data/rules';
import { ambitionProgress, type Result } from '../engine/game/ambitions';
import { isDemocracy, type State } from '../engine/game/state';
import { forceAnger, type Entry, type Signal } from '../engine/game/turn';

/** Textes communs au navigateur et au terminal. */
export const GAUGE_LABELS: Record<keyof Entry['impact'], string> = { prosperity: 'Prospérité', autonomy: 'Autonomie', stability: 'Stabilité', anger: 'Colère', budget: 'Budget', capital: 'Capital' };
export const VAR_LABELS: Partial<Record<keyof Effects, string>> = {
  gdp: 'Richesse', corruption: 'Corruption', budget: 'Budget', capital: 'Capital', revenue: 'Recettes par an', stability: 'Stabilité', anger: 'Colère', energy: 'Énergie locale',
  materials: 'Matériaux', chips: 'Puces', software: 'Logiciels', nord: 'Bloc Nord', sud: 'Bloc Sud', est: 'Bloc Est', ouest: 'Bloc Ouest',
};
export type Part = { key: string; text: string; good: boolean };
export type Words = { name: string; pitch: string; done: string };
type EventWords = { text: string; a: string; b: string };

const BAD = new Set(['anger', 'corruption']);
export const number = (v: number) => (Math.round(v * 10) / 10).toLocaleString('fr-FR');
export const signed = (v: number) => `${v > 0 ? '+' : '−'}${number(Math.abs(v))}`;
const part = (key: string, label: string, v: number, unit = ''): Part => ({ key, text: `${label} ${signed(v)}${unit}`, good: BAD.has(key) ? v < 0 : v > 0 });

/** Effets d'une mesure. En régime autoritaire, l'effet sur la colère n'est jamais montré. */
export function effectParts(effects: Effects, hideAnger: boolean): Part[] {
  const list = (Object.entries(effects) as [keyof Effects, number][]).filter(([k]) => !(hideAnger && k === 'anger'));
  const blocs = list.filter(([k]) => k === 'nord' || k === 'sud' || k === 'est' || k === 'ouest');
  const same = blocs.length === 4 && blocs.every(([, v]) => v === blocs[0]![1]);
  const parts = (same ? list.filter(e => !blocs.includes(e)) : list).map(([k, v]) => part(k, VAR_LABELS[k] ?? k, v, k === 'gdp' ? ' %' : ''));
  if (same) parts.push(part('blocs', 'Les 4 blocs', blocs[0]![1]));
  return parts;
}
export const impactParts = (e: Entry): Part[] => (Object.entries(e.impact) as [keyof Entry['impact'], number][])
  .filter(([, v]) => Math.abs(v) >= 0.05).map(([k, v]) => part(k, GAUGE_LABELS[k], v));

export const words = (id: string): Words | undefined => (t.decisions as Record<string, Words>)[id];
export const eventWords = (id: string): EventWords => (t.events as Record<string, EventWords>)[id]!;
export const sourceLabel = (source: string) => (t.sources as Record<string, string>)[source] ?? words(source)?.name ?? source;
/** Varie les textes sans toucher au hasard du moteur. */
export const pick = (list: string[], s: State) => list[(s.year + s.country.seed) % list.length]!;
export const story = (source: string, s: State): string => words(source)?.done
  || (source.startsWith('rupture') ? pick(t.rupture, s) : source === 'strike' ? pick(t.strike, s) : source === 'debt' ? pick(t.debt, s) : '');
export const forceName = (s: State) => (isDemocracy(s) ? '49.3' : 'Décret');
/** Ce que coûte le passage en force, tel qu'on l'annonce au joueur. */
export const forceCost = (s: State) => (s.country.institutions.angerHidden ? pick(t.forceHidden, s) : `Colère +${forceAnger(s)}`);
export const forceText = (s: State, uses: number) => pick(isDemocracy(s) ? t.force[Math.min(uses, t.force.length - 1)]! : t.decree, s);
export const signalText = (signal: Signal, s: State) =>
  pick(signal === 'elections.win' ? t['elections.win'] : isDemocracy(s) ? t[signal][s.country.population.temper] : t.hidden, s);
export const arrivalText = (s: State) => { const list = t.arrival[s.country.institutions.regime]; return list[s.country.seed % list.length]!; };
export const grudgeText = (s: State) => t.grudge[s.vars.grudge <= 0 ? 0 : s.vars.grudge < 10 ? 1 : s.vars.grudge < 25 ? 2 : 3]!;
export const resultText = (r: Result) => t.results[r];

export function pointValue(s: State): string {
  const v = rules.pointShareOfGdp * s.vars.gdp * s.vars.population;
  return v >= 1e9 ? `${number(v / 1e9)} Md $` : `${number(v / 1e6)} M $`;
}

/** Promesse et avancement, en clair. */
export function goalText(s: State): { name: string; pitch: string; target: string; now: string } | null {
  const g = s.goal, p = ambitionProgress(s);
  if (!g || !p) return null;
  const n = (v: number) => Math.round(v).toLocaleString('fr-FR'), w = t.ambitions[g.id], a = rules.ambitions;
  const [target, now] = {
    independant: [`Autonomie à ${n(g.target)}`, n(p.value)],
    fortune: [`Richesse par habitant à ${n(g.target)} $`, `${n(p.value)} $`],
    nettoyage: [`Corruption à ${n(g.target)}, sans perdre plus de ${a.nettoyage.stabilityMargin} de stabilité`, `${n(p.value)}${p.blocked ? ', mais stabilité trop basse' : ''}`],
    amis: [`Les 4 blocs à ${n(g.target)} en même temps`, `le plus froid est à ${n(p.value)}`],
    tranquille: [`${g.target} années avec une colère de ${a.tranquille.anger} au plus`, `${p.value} année${p.value > 1 ? 's' : ''}`],
    indeboulonnable: [`${g.target} passages en force, et rester au pouvoir`, n(p.value)],
  }[g.id] as [string, string];
  return { name: w.name, pitch: w.pitch, target, now };
}
