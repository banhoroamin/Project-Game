import { describe, expect, test } from 'vitest';
import gameTexts from '../src/data/game-texts.json';
import { rules, LAYERS } from '../src/data/rules';
import { setUnlimited, setVar, triggerEvent } from '../src/engine/game/admin';
import { gauges, newGame, technologyLevels, type State } from '../src/engine/game/state';
import { act, canAnswer, currentEvent, forceAnger, options, profile, SYSTEMS, type Action } from '../src/engine/game/turn';
import { diplomacy } from '../src/engine/game/systems/diplomacy';
import { energy } from '../src/engine/game/systems/energy';
import { politics } from '../src/engine/game/systems/politics';
import { layerRisk, technology } from '../src/engine/game/systems/technology';
import { economy } from '../src/engine/game/systems/economy';
import { demography } from '../src/engine/game/systems/demography';
import { mainCauses } from '../src/engine/game/causes';
import { simulate } from '../sim/bots';
import { generateCountry } from '../src/engine/generator/generate';

const countries = Array.from({ length: 400 }, (_, i) => generateCountry(i));
const find = (f: (c: (typeof countries)[number]) => boolean) => countries.find(f)!;
const plain = (temper: string) => find(c => c.population.temper === temper && c.institutions.regime === 'presidentiel' && !c.traits.some(t => ['occupation', 'paperasse', 'fromage'].includes(t.id)));
const game = (vars: Partial<State['vars']> = {}, country = plain('frondeuse')): State => { const s = newGame(country); return { ...s, vars: { ...s.vars, budget: 20, capital: 10, anger: 20, stability: 55, corruption: 40, ...vars } }; };
const skip = (s: State): State => act(s.event ? act(s, { type: 'answer', choice: 'b' }).state : s, { type: 'end' }).state;
const decide = (s: State, id: string, mode: 'negotiate' | 'force' = 'negotiate') => act(s, { type: 'decide', id, mode }).state;
const total = (changes: { source: string; effects: object }[], source: string) => changes.filter(c => c.source === source);

describe('partie', () => {
  test('toute partie se termine en 20 ans au plus, sans valeur invalide', () => {
    for (const c of countries) {
      let s = newGame(c), turns = 0;
      while (!s.over) { s = skip(s); turns++; for (const v of [...Object.values(s.vars), ...Object.values(gauges(s))]) expect(Number.isFinite(v)).toBe(true); }
      expect(turns).toBeLessThanOrEqual(20);
      if (s.over === 'mandat') expect(turns).toBe(20);
    }
  });
  test('même graine et mêmes décisions : même partie', () => {
    const journal: Action[] = []; let s = newGame(generateCountry(12));
    while (!s.over) {
      const go = (a: Action) => { journal.push(a); s = act(s, a).state; };
      if (s.event) go({ type: 'answer', choice: 'b' });
      for (const d of rules.decisions) { const o = options(s, d.id); if (o.negotiate) go({ type: 'decide', id: d.id, mode: 'negotiate' }); else if (o.force && s.vars.anger < 30) go({ type: 'decide', id: d.id, mode: 'force' }); }
      go({ type: 'end' });
    }
    expect(journal.reduce((x, a) => act(x, a).state, newGame(generateCountry(12)))).toEqual(s);
  });
  test("l'état reçu n'est jamais modifié, et survit à un passage en JSON", () => {
    const s = game(), copy = structuredClone(s);
    act(decide(s, 'puces'), { type: 'end' });
    expect(s).toEqual(copy); expect(JSON.parse(JSON.stringify(s))).toEqual(s);
    expect(skip(JSON.parse(JSON.stringify(s)))).toEqual(skip(s));
  });
  test("l'ordre des systèmes ne change pas leurs propositions", () => {
    const s = game(), copy = structuredClone(s), a = SYSTEMS.map(f => f(s)), b = [...SYSTEMS].reverse().map(f => f(s)).reverse();
    expect(a).toEqual(b); expect(s).toEqual(copy);
  });
});

describe('décisions', () => {
  test('négocier paie tout de suite, les effets arrivent plus tard', () => {
    const s = decide(game(), 'centrale');
    expect([s.vars.budget, s.vars.capital, s.pending[0]!.year]).toEqual([10, 6, s.year + 6]);
    expect(options(s, 'centrale')).toMatchObject({ negotiate: false, force: false, reason: 'pause', until: s.year + 6 });
  });
  test('le 49.3 épargne le capital et coûte de plus en plus cher', () => {
    const s = game(), cost = forceAnger(s), after = decide(s, 'justice', 'force');
    expect([cost, after.vars.capital, after.vars.anger, forceAnger(after)]).toEqual([13, 10, 33, 20]);
  });
  test('après 5 ans, seule une population rancunière se souvient du 49.3', () => {
    for (const [temper, forgets] of [['frondeuse', true], ['docile', true], ['rancuniere', false]] as const) {
      const s = game({}, plain(temper)), base = forceAnger(s), later = { ...decide(s, 'justice', 'force'), year: s.year + 5 };
      expect(forceAnger(later) === base, temper).toBe(forgets);
      expect(decide(s, 'justice', 'force').vars.grudge > 0, temper).toBe(!forgets);
    }
  });
  test('refus : budget, régime, partie finie, événement en attente, nom inconnu', () => {
    expect(options(game({ budget: 2 }), 'justice').reason).toBe('budget');
    const closed = game({}, find(c => c.institutions.regime === 'autoritaire'));
    expect(options(closed, 'elections').reason).toBe('regime'); expect(closed.nextElection).toBeNull();
    expect(options({ ...game(), event: 'tempete' }, 'justice').reason).toBe('event');
    expect(() => act({ ...game(), event: 'tempete' }, { type: 'end' })).toThrow();
    expect(() => act({ ...game(), over: 'mandat' }, { type: 'end' })).toThrow();
    expect(() => decide(game(), 'licorne')).toThrow();
    expect(() => decide(game({ capital: 0 }), 'justice')).toThrow();
  });
  test('accepter les puces change de fournisseur, puis mène au chantage sauf si les achats sont diversifiés', () => {
    const run = (diversify: boolean) => { let s = decide(game({ budget: 60 }), 'puces'); expect(s.suppliers.chips).toBe('nord'); if (diversify) s = decide(s, 'achats');
      for (let i = 0; i < 3; i++) s = skip({ ...s, vars: { ...s.vars, anger: 0, stability: 60 } }); return s.event; };
    expect(run(false)).toBe('chantage'); expect(run(true)).not.toBe('chantage');
  });
});

describe('systèmes', () => {
  test('énergie : la facture suit la dépendance et le prix', () => {
    const bill = (e: number, price: number) => Math.abs((total(energy({ ...game({ energy: e }), energyPrice: price }), 'energy.import')[0]?.effects as { budget?: number })?.budget ?? 0);
    expect(bill(0, 150)).toBe(2); expect(bill(100, 150)).toBe(0); expect(bill(20, 160)).toBeGreaterThan(bill(80, 160));
    expect(total(energy({ ...game({ energy: 20 }), energyPrice: 130 }), 'energy.shock')).toHaveLength(1);
    expect(total(energy({ ...game({ energy: 90 }), energyPrice: 130 }), 'energy.shock')).toHaveLength(0);
  });
  test('technologie : le risque suit dépendance et tension ; une couche faible fragilise les suivantes', () => {
    const risk = (chips: number, est: number) => layerRisk(game({ chips, est, materials: 50 }), 'chips');
    expect(risk(10, 10)).toBeGreaterThan(risk(90, 10)); expect(risk(10, 10)).toBeGreaterThan(risk(10, 90));
    const level = (materials: number) => technologyLevels(game({ materials, chips: 60, software: 60 }).vars).software;
    expect(level(5)).toBeLessThan(level(95));
  });
  test('technologie : les ruptures sont plus fréquentes chez les pays dépendants', () => {
    const count = (level: number) => { let n = 0; for (let y = 0; y < 400; y++) { const s = game({ materials: level, chips: level, software: level, est: 20, sud: 20, ouest: 20 }); if (technology({ ...s, year: y }).some(c => c.source.startsWith('rupture'))) n++; } return n; };
    expect(count(10)).toBeGreaterThan(count(80) * 3); expect(LAYERS).toHaveLength(3);
  });
  test('politique : grève des frondeurs, récession, corruption, dette', () => {
    const has = (s: State, source: string) => politics(s).some(c => c.source === source);
    expect(has(game({ anger: 50 }), 'strike')).toBe(true); expect(has(game({ anger: 49 }), 'strike')).toBe(false);
    expect(has(game({ anger: 90 }, plain('docile')), 'strike')).toBe(false);
    expect(has({ ...game(), growth: -1 }, 'recession')).toBe(true); expect(has(game({ corruption: 80 }), 'corruption')).toBe(true); expect(has(game({ budget: -1 }), 'debt')).toBe(true);
  });
  test('relations : se rapprocher d’un bloc éloigne son rival', () => {
    const sud = (nord: number) => diplomacy(game({ nord, sud: 50 }))[0]!.effects.sud!;
    expect(sud(90)).toBeLessThan(sud(50));
  });
  test('économie et démographie : éducation, corruption et âge comptent', () => {
    const growth = (v: Partial<State['vars']>) => economy(game(v))[0]!.effects.gdp!;
    expect(growth({ education: 90 })).toBeGreaterThan(growth({ education: 10 })); expect(growth({ corruption: 90 })).toBeLessThan(growth({ corruption: 10 }));
    expect(total(demography(game({ medianAge: 50 })), 'pensions')).toHaveLength(1); expect(total(demography(game({ medianAge: 25 })), 'pensions')).toHaveLength(0);
  });
});

describe('fins', () => {
  const rate = (over: string, vars: Partial<State['vars']>, extra: Partial<State> = {}, pickCountry = (c: State['country']) => c.population.temper === 'frondeuse' && c.institutions.regime !== 'autoritaire') => {
    const list = countries.filter(pickCountry); return list.filter(c => skip({ ...game(vars, c), ...extra }).over === over).length / list.length; };
  test('colère extrême : motion de censure chez les frondeurs, révolte ailleurs', () => {
    expect(rate('censure', { anger: 95 })).toBeGreaterThan(0.2); expect(rate('censure', { anger: 95 })).toBeLessThan(0.5);
    expect(rate('revolte', { anger: 70 }, {}, c => c.population.temper === 'docile')).toBeGreaterThan(0.35);
    expect(rate('censure', { anger: 30 })).toBe(0);
  });
  test('élections : gagnées quand tout va bien, perdues quand la colère monte', () => {
    const soon = { nextElection: rules.startYear + 1 };
    expect(rate('defaite', { anger: 5, stability: 85 }, soon)).toBeLessThan(0.05); expect(rate('defaite', { anger: 60, stability: 30 }, soon)).toBeGreaterThan(0.6);
  });
  test('stabilité presque nulle : effondrement', () => { expect(skip(game({ stability: 0, anger: 30, corruption: 100, budget: -50 })).over).toBe('effondrement'); });
  test('bilan selon le chemin parcouru', () => {
    const s = game(), g = gauges(s), from = (d: number) => ({ ...s, startGauges: { prosperity: g.prosperity - d, autonomy: g.autonomy - d, stability: g.stability - d, anger: 0 } });
    expect([profile(from(10)), profile(from(-10))]).toEqual(['equilibre', 'desastre']);
    expect(profile({ ...from(-2), startGauges: { ...from(-2).startGauges, autonomy: g.autonomy - 8 } })).toBe('auto');
  });
});

describe('mode admin', () => {
  test('marque la partie, rend les décisions gratuites et borne les valeurs', () => {
    const s = setUnlimited(game({ budget: 0, capital: 0 }), true);
    expect(s.test).toBe(true);
    const after = decide(s, 'centrale'); expect([after.vars.budget, after.vars.capital]).toEqual([0, 0]);
    expect(setVar(game(), 'anger', 80).vars.anger).toBe(80);
    for (const [k, v] of [['anger', 101], ['licorne', 3], ['gdp', -5], ['budget', NaN]] as const) expect(() => setVar(game(), k, v)).toThrow();
    expect(triggerEvent(game(), 'tempete').event).toBe('tempete'); expect(() => triggerEvent(game(), 'licorne')).toThrow();
    expect(game().test).toBe(false);
  });
});

test('la réponse b de chaque événement est toujours possible, et chaque texte existe', () => {
  const t = gameTexts as unknown as { decisions: Record<string, { name: string; pitch: string }>; events: Record<string, { text: string; a: string; b: string }>; endings: Record<string, string>; sources: Record<string, string> };
  for (const e of rules.events) { const s = { ...game({ budget: -9, capital: 0 }), event: e.id }; expect(currentEvent(s)).not.toBeNull(); expect(canAnswer(s, 'b'), e.id).toBe(true); expect(t.events[e.id]?.text && t.events[e.id]?.a && t.events[e.id]?.b, e.id).toBeTruthy(); }
  for (const d of rules.decisions) expect(t.decisions[d.id]?.name && t.decisions[d.id]?.pitch, d.id).toBeTruthy();
  for (const end of ['censure', 'revolte', 'defaite', 'effondrement', 'mandat']) expect(t.endings[end], end).toBeTruthy();
  const seen = new Set<string>();
  for (const c of countries) { let s = newGame(c); while (!s.over) { if (s.event) s = act(s, { type: 'answer', choice: 'b' }).state; const r = act(s, { type: 'end' }); s = r.state; r.report!.entries.forEach(x => seen.add(x.source)); } }
  for (const source of seen) expect(t.sources[source], source).toBeTruthy();
});

test('la difficulté affichée prédit la réussite', () => {
  const success = (min: number, max: number) => simulate('prudent', 300, s => s.country.difficulty.score >= min && s.country.difficulty.score < max).mandat;
  expect(success(0, 35)).toBeGreaterThan(success(65, 101) + 10);
});

test('causes principales : triées, limitées, et muettes sur la colère quand elle est masquée', () => {
  const impact = { prosperity: 0, autonomy: 0, stability: 0, anger: 0, budget: 0, capital: 0 };
  const report = { year: 2027, signals: [], entries: [
    { source: 'calm', impact: { ...impact, anger: -3 } }, { source: 'centrale', impact: { ...impact, autonomy: 11 } },
    { source: 'growth', impact: { ...impact, prosperity: 0.01 } }, { source: 'revenue', impact: { ...impact, budget: 3 } }, { source: 'strike', impact: { ...impact, budget: -2 } }] };
  const open = mainCauses(report, false);
  expect([open.main.map(e => e.source), open.others.map(e => e.source)]).toEqual([['centrale', 'revenue', 'strike'], ['calm']]);
  const hidden = mainCauses(report, true); expect([...hidden.main, ...hidden.others].some(e => e.source === 'calm' || e.impact.anger !== 0)).toBe(false);
});
