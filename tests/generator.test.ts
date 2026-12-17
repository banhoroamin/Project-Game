import { readdirSync, readFileSync } from 'node:fs';
import { describe, expect, test } from 'vitest';
import { locations, settings, texts, traits } from '../src/data';
import { climateOf, generateCountry, parseSeed, traitAllowed, MAX_SEED } from '../src/engine/generator/generate';
import { createRng } from '../src/engine/rng';

const many = Array.from({ length: 1000 }, (_, seed) => generateCountry(seed));
const share = (f: (c: (typeof many)[number]) => boolean) => many.filter(f).length / many.length;
const mean = (list: number[]) => list.reduce((a, b) => a + b, 0) / list.length;

describe('graine', () => {
  test('même graine, même pays', () => { for (const s of [0, 7, 2034, MAX_SEED]) expect(generateCountry(s)).toEqual(generateCountry(s)); });
  test('graines différentes, pays différents', () => {
    expect(new Set(many.map(c => JSON.stringify({ ...c, seed: 0 }))).size).toBe(1000);
    expect(new Set(many.slice(0, 20).map(c => c.name)).size).toBeGreaterThan(14);
  });
  test('lecture de la graine saisie', () => {
    expect([' 42 ', '0', '007'].map(parseSeed)).toEqual([42, 0, 7]);
    expect(['', 'abc', '-3', '1.5', '1e3', '9999999999'].map(parseSeed)).toEqual(Array(6).fill(null));
  });
  test('les flux de hasard sont indépendants', () => { expect(createRng(1, 'a').next()).not.toBe(createRng(1, 'b').next()); });
});

describe('aucune valeur absurde sur 1 000 pays', () => {
  test('bornes', () => {
    for (const c of many) {
      const scores = [...Object.values(c.resources), c.population.education, c.institutions.stability, c.institutions.corruption, c.difficulty.score];
      for (const v of scores) { expect(Number.isInteger(v)).toBe(true); expect(v).toBeGreaterThanOrEqual(0); expect(v).toBeLessThanOrEqual(100); }
      expect(c.area).toBeGreaterThanOrEqual(settings.area.min); expect(c.area).toBeLessThanOrEqual(c.location.maxArea);
      expect(c.population.total).toBeGreaterThanOrEqual(settings.population.min);
      expect(c.population.total / c.area).toBeLessThanOrEqual(settings.population.maxDensity * 1.01);
      expect(c.population.medianAge).toBeGreaterThanOrEqual(16); expect(c.population.medianAge).toBeLessThanOrEqual(50);
      expect(c.population.growth).toBeGreaterThanOrEqual(-1); expect(c.population.growth).toBeLessThanOrEqual(3.5);
      expect(c.economy.gdpPerCapita).toBeGreaterThanOrEqual(settings.gdp.min); expect(c.economy.gdpPerCapita).toBeLessThanOrEqual(settings.gdp.max);
      expect(c.economy.agriculture + c.economy.industry + c.economy.services).toBe(100);
      for (const v of [c.economy.agriculture, c.economy.industry, c.economy.services]) expect(v).toBeGreaterThan(0);
    }
  });
  test('un désert ne nourrit pas 200 millions de personnes', () => {
    for (const c of many) if (c.climate === 'aride') { expect(c.population.total).toBeLessThan(40e6); expect(c.economy.agriculture).toBeLessThan(30); }
  });
  test('2 avantages et 2 traits différents, aux conditions respectées', () => {
    for (const c of many) {
      expect(new Set(c.economy.advantages).size).toBe(2);
      expect(new Set(c.traits.map(t => t.id)).size).toBe(2);
      for (const t of c.traits) expect(traitAllowed(t, c)).toBe(true);
      if (!c.location.passage) expect(c.economy.advantages).not.toContain('commerce');
      if (c.economy.advantages.includes('hydrocarbures')) expect(c.resources.fossil).toBeGreaterThan(45);
    }
  });
  test('difficulté : 3 causes et un niveau connu', () => {
    for (const c of many) { expect(c.difficulty.causes).toHaveLength(3); expect(settings.difficulty.levels.map(l => l.label)).toContain(c.difficulty.label); }
  });
  test('la colère est masquée seulement en régime autoritaire', () => {
    for (const c of many) expect(c.institutions.angerHidden).toBe(c.institutions.regime === 'autoritaire');
  });
});

describe('variété et liens entre les étapes', () => {
  test('tous les lieux, climats, régimes, tempéraments, niveaux et traits apparaissent', () => {
    expect(new Set(many.map(c => c.location.id)).size).toBe(locations.length);
    expect(new Set(many.map(c => c.climate)).size).toBe(Object.keys(settings.climates).length);
    for (const r of Object.keys(settings.regimes)) expect(share(c => c.institutions.regime === r), r).toBeGreaterThan(0.06);
    for (const t of Object.keys(texts.tempers)) expect(share(c => c.population.temper === t), t).toBeGreaterThan(0.25);
    for (const l of settings.difficulty.levels) expect(share(c => c.difficulty.label === l.label), l.label).toBeGreaterThan(0.08);
    for (const t of traits) expect(share(c => c.traits.some(x => x.id === t.id)), t.id).toBeGreaterThan(0.02);
  });
  test("les pays éduqués sont en moyenne plus riches et plus âgés", () => {
    const high = many.filter(c => c.population.education > 65), low = many.filter(c => c.population.education < 35);
    expect(mean(high.map(c => c.economy.gdpPerCapita))).toBeGreaterThan(2 * mean(low.map(c => c.economy.gdpPerCapita)));
    expect(mean(high.map(c => c.population.medianAge))).toBeGreaterThan(mean(low.map(c => c.population.medianAge)) + 8);
  });
  test('un pays difficile est vraiment plus pauvre et plus instable', () => {
    const sorted = [...many].sort((a, b) => a.difficulty.score - b.difficulty.score), easy = sorted.slice(0, 200), hard = sorted.slice(-200);
    expect(mean(easy.map(c => c.economy.gdpPerCapita))).toBeGreaterThan(3 * mean(hard.map(c => c.economy.gdpPerCapita)));
    expect(mean(easy.map(c => c.institutions.stability))).toBeGreaterThan(mean(hard.map(c => c.institutions.stability)) + 20);
  });
  test('climat selon la latitude et l’humidité', () => {
    expect([[68, .6], [50, .8], [36, .4], [-38, .7], [15, .2], [5, .9]].map(([lat, h]) => climateOf(lat!, h!))).toEqual(['froid', 'oceanique', 'mediterraneen', 'subtropical', 'aride', 'tropical']);
  });
});

test('le moteur reste pur : ni React, ni hasard caché, ni date', () => {
  const files = readdirSync('src/engine', { recursive: true, encoding: 'utf8' }).filter(f => f.endsWith('.ts'));
  expect(files.length).toBeGreaterThan(2);
  for (const f of files) expect(readFileSync(`src/engine/${f}`, 'utf8'), f).not.toMatch(/from ['"]react|Math\.random|Date\b|\.\.\/ui/);
});

test('les difficultés occupent toute l’échelle, sans se tasser au milieu', () => {
  const between = (a: number, b: number) => share(c => c.difficulty.score >= a && c.difficulty.score < b);
  expect(between(0, 35)).toBeGreaterThan(0.2);
  expect(between(70, 101)).toBeGreaterThan(0.12);
  expect(between(45, 60)).toBeLessThan(0.3);
});

test('les causes de difficulté varient : aucune ne figure partout', () => {
  for (const id of Object.keys(texts.causes)) { const s = share(c => c.difficulty.causes.some(x => x === id)); expect(s, id).toBeGreaterThan(0.2); expect(s, id).toBeLessThan(0.8); }
});
