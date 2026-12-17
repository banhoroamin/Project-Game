import { createInterface } from 'node:readline';
import { settings, texts as countryTexts } from '../src/data';
import t from '../src/data/game-texts.json';
import { BLOCS, rules, VARS, type Decision, type Effects } from '../src/data/rules';
import { generateCountry, parseSeed } from '../src/engine/generator/generate';
import { isVar, setUnlimited, setVar, triggerEvent } from '../src/engine/game/admin';
import { mainCauses } from '../src/engine/game/causes';
import { gauges, isDemocracy, newGame, type State } from '../src/engine/game/state';
import { act, canAnswer, capitalCost, currentEvent, delayOf, forceAnger, options, profile, type Action, type Entry, type Report } from '../src/engine/game/turn';

const color = process.stdout.isTTY && !process.env.NO_COLOR;
const paint = (code: number) => (x: string) => (color ? `\x1b[${code}m${x}\x1b[0m` : x);
const bold = paint(1), dim = paint(2), red = paint(31), green = paint(32), yellow = paint(33), magenta = paint(35);
const say = (x = '') => console.log(x);
const number = (v: number) => (Math.round(v * 10) / 10).toLocaleString('fr-FR');
const signed = (v: number) => `${v > 0 ? '+' : '−'}${number(Math.abs(v))}`;

const GAUGES: Record<keyof Entry['impact'], string> = { prosperity: 'Prospérité', autonomy: 'Autonomie', stability: 'Stabilité', anger: 'Colère', budget: 'Budget', capital: 'Capital' };
const NAMES: Partial<Record<keyof Effects, string>> = { gdp: 'Richesse', corruption: 'Corruption', budget: 'Budget', capital: 'Capital', revenue: 'Recettes par an', stability: 'Stabilité', anger: 'Colère', energy: 'Énergie locale',
  materials: 'Matériaux', chips: 'Puces', software: 'Logiciels', nord: 'Bloc Nord', sud: 'Bloc Sud', est: 'Bloc Est', ouest: 'Bloc Ouest' };
const BAD = new Set(['anger', 'corruption']);
const tint = (k: string, v: number, x: string) => ((BAD.has(k) ? v < 0 : v > 0) ? green(x) : red(x));
/** En régime autoritaire, aucun effet sur la colère n'est montré. */
const showEffects = (e: Effects) => (Object.entries(e) as [keyof Effects, number][]).filter(([k]) => !(hidden && k === 'anger')).map(([k, v]) => tint(k, v, `${NAMES[k] ?? k} ${signed(v)}${k === 'gdp' ? ' %' : ''}`)).join(', ');
const showImpact = (e: Entry) => (Object.entries(e.impact) as [keyof Entry['impact'], number][]).filter(([, v]) => Math.abs(v) >= 0.05).map(([k, v]) => tint(k, v, `${GAUGES[k]} ${signed(v)}`)).join(', ');

type Words = { name: string; pitch: string; done: string };
const words = (id: string): Words | undefined => (t.decisions as Record<string, Words>)[id];
const label = (source: string) => (t.sources as Record<string, string>)[source] ?? words(source)?.name ?? source;

const seedArg = process.argv[2], seed = seedArg === undefined ? Math.floor(Math.random() * 1e6) : parseSeed(seedArg);   // hors moteur
if (seed === null) { console.error('Utilisation : npm run play -- [graine, un nombre de 1 à 9 chiffres]'); process.exit(1); }
const country = generateCountry(seed), hidden = country.institutions.angerHidden, temper = country.population.temper;
const pick = (list: string[], s: State) => list[(s.year + seed) % list.length]!;

const rl = createInterface({ input: process.stdin, output: process.stdout, terminal: !!process.stdin.isTTY, prompt: '> ' });
const lines = rl[Symbol.asyncIterator]();
async function ask(): Promise<string> {
  for (;;) {
    rl.prompt();
    const { value, done } = await lines.next(), text = done ? 'quitter' : value.trim().toLowerCase().replace(/\s+/g, ' ');
    if (text === 'quitter') { say(`\nPartie interrompue. ${country.name} continuera sans vous, et probablement aussi bien.`); rl.close(); process.exit(0); }
    if (text) return text;
  }
}

function status(s: State): void {
  const g = gauges(s), v = s.vars, point = rules.pointShareOfGdp * v.gdp * v.population;
  const money = point >= 1e9 ? `${number(point / 1e9)} Md $` : `${number(point / 1e6)} M $`;
  say(); say(bold(`═══ ${country.name.toUpperCase()}, ${s.year} ═══`) + (s.test ? magenta('  [partie test]') : ''));
  say(`Budget ${bold(s.unlimited ? 'illimité' : number(v.budget))} ${dim(`(1 point = ${money})`)}   Capital politique ${bold(s.unlimited ? 'illimité' : number(v.capital))}`);
  const anger = hidden ? dim('Colère : donnée non disponible') : (v.anger >= rules.tempers[temper].warnAt ? red : (x: string) => x)(`Colère ${Math.round(v.anger)}`);
  say(`Prospérité ${Math.round(g.prosperity)}   Autonomie ${Math.round(g.autonomy)}   Stabilité ${Math.round(g.stability)}   ${anger}`);
  const notes = [`Prix de l'énergie ${s.energyPrice}`, s.nextElection ? `Élections fin ${s.nextElection - 1}` : 'Pas d’élections'];
  if (temper === 'rancuniere' && !hidden) notes.push(`Rancune ${t.grudge[v.grudge <= 0 ? 0 : v.grudge < 10 ? 1 : v.grudge < 25 ? 2 : 3]}`);
  say(dim(notes.join('   ')));
}
function details(s: State): void {
  const v = s.vars, i = (x: number) => Math.round(x);
  say(`Énergie locale ${i(v.energy)}   Matériaux ${i(v.materials)} (${NAMES[s.suppliers.materials]})   Puces ${i(v.chips)} (${NAMES[s.suppliers.chips]})   Logiciels ${i(v.software)} (${NAMES[s.suppliers.software]})`);
  say(`Relations : ${BLOCS.map(b => `${NAMES[b]} ${i(v[b])}`).join(', ')}`);
  say(`Éducation ${i(v.education)}   Corruption ${i(v.corruption)}   Âge médian ${i(v.medianAge)} ans   Croissance ${number(s.growth)} %`);
}
function line(s: State, d: Decision, n: number): void {
  const o = options(s, d.id), w = words(d.id)!, capital = capitalCost(s, d);
  const coming = s.pending.filter(p => p.source === d.id).map(p => p.year - 1);
  if (o.reason === 'pause' || o.reason === 'regime') return say(dim(` ${n}. ${w.name} : ${o.reason === 'regime' ? 'impossible sous ce régime' : o.until ? `de nouveau possible en ${o.until}` : 'déjà fait'}${coming.length ? `, effet fin ${coming.join(', ')}` : ''}`));
  const note = o.reason === 'budget' ? dim(' (budget insuffisant)') : o.reason === 'capital' ? yellow(o.force ? ` (${forceName} seulement)` : ' (capital insuffisant)') : '';
  say(` ${n}. ${bold(w.name)}   Budget ${signed(d.budget)}${capital ? `, Capital ${signed(capital)}` : ''}${note}`);
  const delay = delayOf(s, d);
  say(`    ${d.election ? `fin ${s.year} : victoire, Capital ${signed(rules.elections.capital)} ; défaite, fin de partie` : `dans ${delay} an${delay > 1 ? 's' : ''} : ${showEffects(d.effects)}`}`);
  say(dim(`    ${w.pitch}`));
}
const forceName = isDemocracy(newGame(country)) ? '49.3' : 'décret';
function menu(s: State): void {
  let domain = '';
  rules.decisions.forEach((d, i) => { if (d.domain !== domain) { domain = d.domain; say(); say(bold((t.domains as Record<string, string>)[domain]!)); } line(s, d, i + 1); });
  say(); say(`Passer en force (${forceName}) : ${hidden ? 'aucune conséquence, selon le ministère' : red(`Colère +${forceAnger(s)}`)}`); help();
}
const help = () => say(dim(`Commandes : 5 = négocier la mesure 5, 5! = passer en force, menu, détails, fin = année suivante, quitter${admin ? ', admin = liste des outils' : ''}`));
const adminHelp = () => say(magenta('Outils : infini · fixer <valeur> <nombre> · événement <nom> · avancer <années> · retour') + dim(`\n  Valeurs : ${VARS.join(', ')}\n  Événements : ${rules.events.map(e => e.id).join(', ')}`));

function showReport(s: State, r: Report): void {
  const { main, others } = mainCauses(r, hidden);
  say(); say(bold(`Ce qui a changé en ${r.year}`));
  for (const e of main) {
    say(` • ${label(e.source)} : ${showImpact(e)}`);
    const story = words(e.source)?.done || (e.source.startsWith('rupture') ? pick(t.rupture, s) : e.source === 'strike' ? pick(t.strike, s) : e.source === 'debt' ? pick(t.debt, s) : '');
    if (story) say(dim(`   ${story}`));
  }
  if (others.length) say(dim('   Aussi : ') + others.map(e => `${label(e.source)} (${showImpact(e)})`).join(' ; '));
  for (const signal of r.signals) {
    if (signal === 'elections.win') say(green(` ! ${pick(t['elections.win'], s)}`));
    else say(yellow(` ! ${pick(hidden ? t.hidden : t[signal][temper], s)}`));
  }
}

say(t.intro[0]);
say(bold(`\n${country.name}`) + `, « ${country.motto} »`);
say(`${country.location.place}. ${settings.regimes[country.institutions.regime].label}. Difficulté ${country.difficulty.score} : ${country.difficulty.label}.`);
say(`Population ${countryTexts.tempers[temper].label.toLowerCase()} : ${countryTexts.tempers[temper].text}`);
if (hidden) say(yellow(countryTexts.hiddenAnger));
for (const trait of country.traits) say(`${bold(trait.name)} : ${trait.effect}.`);
say(dim(`Graine ${seed}`));

let s = newGame(country), admin = false;
const history: State[] = [];
const play = (a: Action) => { const r = act(s, a); s = r.state; return r.report; };

/** Renvoie vrai si la commande était un outil d'administration. */
function runAdmin(input: string): boolean {
  const [name, a, b] = input.normalize('NFD').replace(/[̀-ͯ]/g, '').split(' ');
  if (name === 'admin') { if (!admin) say(magenta(t.adminOn)); admin = true; adminHelp(); return true; }
  if (!['infini', 'fixer', 'evenement', 'avancer', 'retour'].includes(name!)) return false;
  if (!admin) { say('Cet outil demande le mode admin : tapez admin.'); return true; }
  try {
    if (name === 'infini') { s = setUnlimited(s, !s.unlimited); say(magenta(`Ressources illimitées : ${s.unlimited ? 'oui' : 'non'}`)); }
    else if (name === 'fixer') { const key = VARS.find(v => v.toLowerCase() === a); if (!key || !isVar(key) || b === undefined) throw new Error('Exemple : fixer budget 50'); s = setVar(s, key, Number(b.replace(',', '.'))); say(magenta(`${key} = ${b}`)); }
    else if (name === 'evenement') s = triggerEvent(s, a ?? '');
    else if (name === 'retour') { const last = history.pop(); if (!last) throw new Error('Aucune année précédente'); s = { ...structuredClone(last), test: true, unlimited: s.unlimited }; }
    else {
      const n = Number(a); if (!Number.isInteger(n) || n < 1) throw new Error('Exemple : avancer 5');
      s = { ...s, test: true };
      for (let i = 0; i < n && !s.over; i++) { if (s.event) play({ type: 'answer', choice: 'b' }); history.push(s); const r = play({ type: 'end' }); if (r) showReport(s, r); }
    }
    if (!s.over) status(s);
  } catch (e) { say(red((e as Error).message)); }
  return true;
}

let shown = -1;
while (!s.over) {
  const event = currentEvent(s);
  if (event) {
    const w = (t.events as Record<string, { text: string; a: string; b: string }>)[event.id]!, view = (e: Effects) => showEffects(e) || 'aucun effet officiel';
    if (shown !== s.year) status(s);
    say(); say(yellow(w.text)); say(` a. ${w.a} : ${view(event.a)}${canAnswer(s, 'a') ? '' : dim(' (trop cher)')}`); say(` b. ${w.b} : ${view(event.b)}`);
    const before = s;
    while (s.event && s === before) {
      const a = await ask();
      if (a === 'a' || a === 'b') { if (canAnswer(s, a)) play({ type: 'answer', choice: a }); else say('Vous n’en avez pas les moyens.'); }
      else if (!runAdmin(a)) say('Je n’ai pas compris. Répondez a ou b.');
    }
    shown = -1; continue;
  }
  if (shown !== s.year) { status(s); menu(s); shown = s.year; }
  const a = await ask();
  if (a === 'fin') { history.push(s); const r = play({ type: 'end' })!; showReport(s, r); continue; }
  if (a === 'menu') { status(s); menu(s); continue; }
  if (a === 'détails' || a === 'details') { details(s); continue; }
  if (runAdmin(a)) { shown = s.year; continue; }
  const m = /^(\d+) ?(!?)$/.exec(a), d = m && rules.decisions[Number(m[1]) - 1];
  if (!m || !d) { say('Je n’ai pas compris.'); help(); continue; }
  const mode = m[2] ? 'force' : 'negotiate', o = options(s, d.id), anger = forceAnger(s);
  if (o.reason === 'regime') say('Impossible sous ce régime. Les électeurs ont été remplacés par un sondage interne.');
  else if (o.reason === 'pause') say(o.until ? `Trop tôt : de nouveau possible en ${o.until}.` : 'C’est déjà fait.');
  else if (o.reason === 'budget') say('Pas assez de budget.');
  else if (!o[mode]) say(mode === 'force' ? 'Le passage en force ne s’applique pas à cette mesure.' : `Pas assez de capital politique.${o.force ? ` Le passage en force reste possible : ${m[1]}!` : ''}`);
  else {
    const uses = s.taken.filter(x => x.forced).length;
    play({ type: 'decide', id: d.id, mode });
    if (mode === 'force') say(yellow(pick(isDemocracy(s) ? t.force[Math.min(uses, t.force.length - 1)]! : t.decree, s)));
    say(`C’est décidé : ${bold(words(d.id)!.name)}.${mode === 'force' && !hidden ? ` ${red(`Colère +${anger}`)}` : ''}`);
    say(`Budget ${s.unlimited ? 'illimité' : number(s.vars.budget)}   Capital politique ${s.unlimited ? 'illimité' : number(s.vars.capital)}${hidden ? '' : `   Colère ${Math.round(s.vars.anger)}`}`);
  }
}

const g = gauges(s), from = s.startGauges, path = (k: 'prosperity' | 'autonomy' | 'stability') => `${GAUGES[k]} ${Math.round(from[k])} à ${Math.round(g[k])}`;
say(); say(bold('═══ BILAN ═══')); say(t.endings[s.over!]);
say(`De ${rules.startYear} à fin ${s.year - 1} : ${path('prosperity')}, ${path('autonomy')}, ${path('stability')}`);
say(`Colère finale : ${Math.round(s.vars.anger)}${hidden ? ' (chiffre retrouvé dans un tiroir du ministère)' : ''}`);
say(`Mesures prises : ${s.taken.length}, dont ${s.taken.filter(x => x.forced).length} en force`);
if (s.over === 'mandat') say(bold(`Votre surnom : ${t.profiles[profile(s)]}`));
if (s.test) say(magenta('Partie test : elle ne compte pas.'));
say(dim(`Pour rejouer ce pays : npm run play -- ${seed}`));
rl.close();
