import { z } from 'zod';
import fieldJson from './field.json';
import generatorJson from './generator.json';
import locationsJson from './locations.json';
import textsJson from './texts.json';
import traitsJson from './traits.json';

const ratio = z.number().min(0).max(1), score = z.number().min(0).max(100), text = z.string().min(1);
const source = z.string().min(1);

export const CLIMATES = ['froid', 'oceanique', 'mediterraneen', 'subtropical', 'aride', 'tropical'] as const;
export const REGIMES = ['parlementaire', 'presidentiel', 'monarchie', 'hybride', 'autoritaire'] as const;
export const TEMPERS = ['docile', 'frondeuse', 'rancuniere'] as const;
export const ADVANTAGES = ['hydrocarbures', 'renouvelables', 'mines', 'agriculture', 'commerce', 'tourisme', 'technologies', 'industrie', 'finance', 'peche'] as const;
export const CAUSES = ['poverty', 'instability', 'corruption', 'energy', 'food', 'education'] as const;

const locationSchema = z.strictObject({
  id: text, place: text, lat: z.number().min(-90).max(90), lon: z.number().min(-180).max(180),
  neighbours: z.array(text).min(1), passage: text.nullable(), maxArea: z.number().positive(),
  humidity: ratio, fossil: ratio, wind: ratio,
});
const traitSchema = z.strictObject({
  id: text, name: text, text, effect: text,
  requires: z.strictObject({
    minGdp: z.number(), maxPopulation: z.number(), minEducation: score, minFossil: score, minFarmland: score, minWater: score,
    minMedianAge: z.number(), maxMedianAge: z.number(), passage: z.literal(true), democracy: z.boolean(),
  }).partial().optional(),
});
const generatorSchema = z.strictObject({
  source,
  area: z.strictObject({ min: z.number().positive() }),
  climates: z.record(z.enum(CLIMATES), z.strictObject({ label: text, density: z.number().positive(), farmland: score, water: score, solar: ratio })),
  population: z.strictObject({ min: z.number().positive(), maxDensity: z.number().positive(), spread: z.number().positive() }),
  gdp: z.strictObject({ min: z.number().positive(), max: z.number().positive() }),
  regimes: z.record(z.enum(REGIMES), z.strictObject({ label: text, base: z.number(), education: z.number(), oil: z.number() })),
  difficulty: z.strictObject({
    center: score, stretch: z.number().positive(),
    weights: z.record(z.enum(CAUSES), z.number().positive()),
    levels: z.array(z.strictObject({ upTo: score, label: text })).min(1),
  }),
});
const textsSchema = z.strictObject({
  nameStarts: z.array(text), nameEnds: z.array(text), capitalStarts: z.array(text),
  capitalEnds: z.strictObject({ hyphen: z.array(text), joined: z.array(text) }), mottos: z.array(text),
  tempers: z.record(z.enum(TEMPERS), z.strictObject({ label: text, text })),
  hiddenAnger: text, advantages: z.record(z.enum(ADVANTAGES), text), causes: z.record(z.enum(CAUSES), text),
});

export const { locations } = z.strictObject({ source, note: text, locations: z.array(locationSchema).length(12) }).parse(locationsJson);
export const { traits } = z.strictObject({ source, traits: z.array(traitSchema).min(2) }).parse(traitsJson);
export const settings = generatorSchema.parse(generatorJson);
export const texts = textsSchema.parse(textsJson);
/** Jeu sur le terrain : seule la version Godot s'en sert, mais ses chiffres sont vérifiés ici. */
export const field = z.strictObject({
  source, note: text, sites: z.array(text).min(1), inauguration: z.strictObject({ capital: z.number().int() }),
  shortageChance: ratio, seasonSeconds: z.number().positive(), reminderSeconds: z.number().positive(),
}).parse(fieldJson);

export type Location = z.infer<typeof locationSchema>;
export type Trait = z.infer<typeof traitSchema>;
export type Climate = (typeof CLIMATES)[number];
export type Regime = (typeof REGIMES)[number];
export type Temper = (typeof TEMPERS)[number];
export type Advantage = (typeof ADVANTAGES)[number];
export type Cause = (typeof CAUSES)[number];
