import { z } from 'zod';
import { TEMPERS, traits } from './index';
import rulesJson from './rules.json';

export const BLOCS = ['nord', 'sud', 'est', 'ouest'] as const;
export const LAYERS = ['materials', 'chips', 'software'] as const;
export const AMBITIONS = ['independant', 'fortune', 'nettoyage', 'amis', 'tranquille', 'indeboulonnable'] as const;
export const DOMAINS = ['politique', 'economique', 'geopolitique'] as const;
/** Valeurs simulées. Dans un effet, `gdp` est un pourcentage ; tout le reste s'ajoute. */
export const VARS = ['population', 'medianAge', 'education', 'gdp', 'corruption', 'budget', 'capital', 'revenue', 'stability', 'anger', 'grudge', 'energy', ...LAYERS, ...BLOCS] as const;

const n = z.number(), text = z.string().min(1);
const bloc = z.enum(BLOCS), layer = z.enum(LAYERS);
const effects = z.partialRecord(z.enum(VARS), n);
const decision = z.strictObject({
  id: text, domain: z.enum(DOMAINS), budget: n.int(), capital: n.int(), delay: n.int().min(1), pause: n.int().positive().nullable(), effects,
  noForce: z.literal(true).optional(), democracy: z.literal(true).optional(), election: z.literal(true).optional(),
  supplier: z.strictObject({ layer, bloc }).optional(),
  followUp: z.strictObject({ event: text, after: n.int().positive(), unless: text }).optional(),
});
const event = z.strictObject({ id: text, a: effects, b: effects, ifBelow: effects.optional(), ifAbove: effects.optional(), trait: text.optional(), special: z.literal(true).optional() });
const modifier = z.strictObject({ growth: n, noise: n, revenue: n, anger: n, price: n, technology: n, relations: n, corruption: n, delay: n, diplomacy: n, events: n, base: n }).partial();
const temper = z.strictObject({ force: n, grudge: n, strikeAt: n.nullable(), crisisAt: n, crisisChance: n, warnAt: n });
const numbers = <K extends string>(...keys: K[]) => z.strictObject(Object.fromEntries(keys.map(k => [k, n])) as Record<K, typeof n>);

export const rules = z.strictObject({
  source: text, startYear: n.int(), turns: n.int().positive(), maxCapital: n.int(), pointShareOfGdp: n.positive(),
  start: numbers('budget', 'capital', 'anger'), force: numbers('base', 'step', 'memory', 'decree'),
  tempers: z.record(z.enum(TEMPERS), temper),
  elections: numbers('every', 'base', 'stability', 'growth', 'anger', 'grudge', 'luck', 'hybridBonus', 'capital'),
  eventChance: n, eventPause: n,
  demography: numbers('ageing', 'pensionAge', 'education'),
  economy: numbers('base', 'catchUp', 'education', 'corruption', 'relations', 'noise', 'revenueBase', 'revenueStability', 'revenueCorruption', 'oilFrom', 'oil'),
  energy: numbers('erosion', 'priceSwing', 'importDivisor', 'shockPrice', 'shockAnger'),
  technology: z.strictObject({ erosion: n, chance: n, spread: n, damage: n, difficulty: z.record(layer, n), suppliers: z.record(layer, bloc) }),
  politics: numbers('calm', 'recession', 'corruptionFrom', 'corruptionAnger', 'stabilityBase', 'stabilityAnger', 'stabilityCorruption', 'stabilitySpeed', 'capital', 'capitalBonusAt', 'strikeCost', 'debtStability'),
  diplomacy: z.strictObject({ return: n, noise: n, rivals: z.record(bloc, bloc), rivalFrom: n, rivalCost: n }),
  ambitions: z.strictObject({
    choices: n.int().positive(), independant: numbers('gain', 'max'), fortune: numbers('factor'), nettoyage: numbers('drop', 'min', 'stabilityMargin'),
    amis: numbers('relation'), tranquille: numbers('anger', 'years'), indeboulonnable: numbers('forced'),
  }),
  decisions: z.array(decision), events: z.array(event), traits: z.record(text, modifier),
}).superRefine((r, ctx) => {
  const fail = (message: string) => ctx.addIssue({ code: 'custom', message });
  for (const t of traits) if (!r.traits[t.id]) fail(`Trait sans effet : ${t.id}`);
  for (const e of r.events) {
    if ((e.b.budget ?? 0) < 0 || (e.b.capital ?? 0) < 0) fail(`${e.id} : la réponse b doit toujours être possible`);
    if (e.trait && !r.traits[e.trait]) fail(`${e.id} : trait inconnu`);
  }
  for (const d of r.decisions) if (d.followUp && !(r.events.some(e => e.id === d.followUp!.event) && r.decisions.some(x => x.id === d.followUp!.unless))) fail(`${d.id} : suite inconnue`);
}).parse(rulesJson);

export type Var = (typeof VARS)[number];
export type Ambition = (typeof AMBITIONS)[number];
export type Bloc = (typeof BLOCS)[number];
export type Layer = (typeof LAYERS)[number];
export type Effects = Partial<Record<Var, number>>;
export type Decision = z.infer<typeof decision>;
export type GameEvent = z.infer<typeof event>;
export type Modifier = z.infer<typeof modifier>;
