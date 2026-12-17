import type { Advantage, Cause, Climate, Location, Regime, Temper, Trait } from '../../data';

export type Resources = { fossil: number; renewable: number; minerals: number; farmland: number; water: number };
export type Population = { total: number; density: number; medianAge: number; growth: number; education: number; temper: Temper };
export type Economy = { gdpPerCapita: number; agriculture: number; industry: number; services: number; advantages: Advantage[] };
export type Institutions = { regime: Regime; stability: number; corruption: number; angerHidden: boolean };
export type Difficulty = { score: number; label: string; causes: Cause[] };
export type Country = {
  seed: number; name: string; capital: string; motto: string;
  location: Location; climate: Climate; area: number;
  resources: Resources; population: Population; economy: Economy; institutions: Institutions;
  traits: Trait[]; difficulty: Difficulty;
};
