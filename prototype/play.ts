import { createInterface } from 'node:readline';
import texts from './texts.json' with { type: 'json' };
import { answerEvent, canAnswer, currentEvent, data, decide, endYear, forceAnger, newGame, options, profile,
  type Decision, type Effects, type Entry, type Key, type State, type Temper } from './engine.ts';

const color = process.stdout.isTTY && !process.env.NO_COLOR;
const paint = (code: number) => (t: string) => (color ? `\x1b[${code}m${t}\x1b[0m` : t);
const bold = paint(1), dim = paint(2), red = paint(31), green = paint(32), yellow = paint(33);
const say = (t = '') => console.log(t);
const LABELS: Record<Key, string> = { budget: 'Budget', capital: 'Capital politique', pros: 'Prospérité', auto: 'Autonomie', stab: 'Stabilité', anger: 'Colère' };
const signed = (n: number) => (n > 0 ? `+${n}` : `−${Math.abs(n)}`);
const years = (n: number) => `${n} an${n > 1 ? 's' : ''}`;
const show = (e: Effects) => (Object.entries(e) as [Key, number][]).map(([k, v]) => {
  const t = `${LABELS[k]} ${signed(v)}${k === 'budget' ? ' Md' : ''}`; return (k === 'anger' ? v < 0 : v > 0) ? green(t) : red(t); }).join(', ');
/** Varie les textes sans toucher au hasard du moteur. */
const pick = (list: string[], s: State) => list[(s.year + seed) % list.length];
const words = (id: string) => (texts.decisions as Record<string, { name: string; pitch: string; done: string }>)[id];

function status(s: State): void {
  const a = s.anger >= data.tempers[s.temper].warnAt ? red : (t: string) => t;
  say(); say(bold(`═══ ISVARNE, ${s.year} ═══`));
  say(`Budget ${bold(`${s.budget} Md`)}   Capital politique ${bold(String(s.capital))}`);
  say(`Prospérité ${s.pros}   Autonomie ${s.auto}   Stabilité ${s.stab}   ${a(`Colère ${s.anger}`)}`);
}
function effectsOf(d: Decision): string {
  const parts = [show(d.effects)];
  if (d.vote) parts.push(`si colère < ${d.vote.angerBelow} : ${show(d.vote.win)} ; sinon : ${show(d.vote.lose)}`);
  if (d.income) parts.push(red(`recettes ${signed(d.income)} Md par an`));
  return `dans ${years(d.delay)} : ${parts.filter(Boolean).join(', ')}`;
}
function menu(s: State): void {
  let domain = '';
  data.decisions.forEach((d, i) => {
    if (d.domain !== domain) { domain = d.domain; say(); say(bold((texts.domains as Record<string, string>)[domain])); }
    const w = words(d.id), n = `${i + 1}.`;
    if (d.id in s.taken) return say(dim(` ${n} ${w.name} : ${s.year >= s.taken[d.id] + d.delay ? 'fait' : `prêt en ${s.taken[d.id] + d.delay}`}`));
    const o = options(s, d.id), price = [`Budget ${signed(d.budget)} Md`, d.capital ? `Capital ${signed(d.capital)}` : ''].filter(Boolean).join(', ');
    const note = o.reason === 'budget' ? dim(' (budget insuffisant)') : o.reason === 'capital' ? yellow(o.force ? ' (49.3 seulement)' : ' (capital insuffisant)') : '';
    say(` ${n} ${bold(w.name)}   ${price}${note}`); say(`    ${effectsOf(d)}`); say(dim(`    ${w.pitch}`));
  });
  say(); say(`Un 49.3 coûterait : ${red(`Colère +${forceAnger(s)}`)}, mais aucun capital politique.`); help();
}
const help = () => say(dim('Commandes : 5 = négocier la mesure 5, 5! = la passer au 49.3, menu, fin = année suivante, quitter'));

function reportYear(s: State, report: Entry[]): void {
  const t = texts as unknown as Record<string, Record<string, string[]> & string[]>;
  const weight = (e: Entry) => Object.entries(e.effects).reduce((n, [k, v]) => n + Math.abs(v) * (k === 'budget' ? 2 : 1), 0);
  const changes = report.filter(e => weight(e) > 0).sort((a, b) => weight(b) - weight(a));
  const label = (e: Entry) => (texts.sources as Record<string, string>)[e.source] ?? words(e.source)?.name ?? 'Élections';
  const story = (e: Entry) => words(e.source)?.done ?? (Array.isArray(t[e.source]) ? pick(t[e.source], s) : '');
  say(); say(bold(`Ce qui a changé en ${s.year - 1}`));
  for (const e of changes.slice(0, 3)) { say(` • ${label(e)} : ${show(e.effects)}`); if (story(e)) say(dim(`   ${story(e)}`)); }
  if (changes.length > 3) say(`   Aussi : ${changes.slice(3).map(e => `${label(e)} (${show(e.effects)})`).join(' ; ')}`);
  for (const e of report) if (e.source === 'warn' || e.source === 'crisis') say(yellow(` ! ${pick(t[e.source][s.temper] as unknown as string[], s)}`));
}

const [temperArg, seedArg] = process.argv.slice(2);
if ((temperArg && !(temperArg in data.tempers)) || (seedArg && !/^\d{1,9}$/.test(seedArg))) {
  console.error('Utilisation : npm run play -- [docile|frondeuse] [graine, un nombre]'); process.exit(1);
}
const seed = seedArg ? Number(seedArg) : Math.floor(Math.random() * 10000);   // hors moteur : choisit seulement la graine
const rl = createInterface({ input: process.stdin, output: process.stdout, terminal: !!process.stdin.isTTY, prompt: '> ' });
const lines = rl[Symbol.asyncIterator]();
async function ask(): Promise<string> {
  for (;;) {
    rl.prompt();
    const { value, done } = await lines.next();
    const text = done ? 'quitter' : value.toLowerCase().replace(/\s/g, '');
    if (text === 'quitter') { say('\nPartie interrompue. L’Isvarne continuera sans vous, et probablement aussi bien.'); rl.close(); process.exit(0); }
    if (text) return text;
  }
}
const confused = () => say('Je n’ai pas compris.');

texts.intro.forEach(l => say(l));
let temper = temperArg as Temper | undefined;
if (!temper) {
  say('\n1. ' + texts.tempers.docile); say('2. ' + texts.tempers.frondeuse); say('Quel peuple voulez-vous gouverner ? (1 ou 2)');
  while (!temper) { const a = await ask(); temper = a === '1' ? 'docile' : a === '2' ? 'frondeuse' : undefined; if (!temper) confused(); }
} else say(texts.tempers[temper]);
say(dim(`Graine ${seed}`));

let s = newGame(seed, temper);
while (!s.over) {
  status(s);
  const event = currentEvent(s);
  if (event) {
    const t = (texts.events as Record<string, { text: string; a: string; b: string }>)[event.id];
    say(); say(yellow(t.text));
    say(` a. ${t.a} : ${show(event.a)}${canAnswer(s, 'a') ? '' : dim(' (trop cher)')}`); say(` b. ${t.b} : ${show(event.b)}`);
    while (s.event) {
      const a = await ask();
      if (a !== 'a' && a !== 'b') { confused(); say('Répondez a ou b.'); }
      else if (!canAnswer(s, a)) say('Vous n’en avez pas les moyens.');
      else s = answerEvent(s, a);
    }
    status(s);
  }
  menu(s);
  for (;;) {
    const a = await ask(); if (a === 'fin') break; if (a === 'menu') { status(s); menu(s); continue; }
    const m = /^([1-9])(!?)$/.exec(a), d = m && data.decisions[Number(m[1]) - 1];
    if (!m || !d) { confused(); help(); continue; }
    const force = m[2] === '!', o = options(s, d.id), cost = forceAnger(s);
    if (o.reason === 'taken') say('C’est déjà fait.');
    else if (o.reason === 'budget') say('Pas assez de budget.');
    else if (force && !o.force) say('Le 49.3 ne s’applique pas à cette mesure.');
    else if (!force && !o.negotiate) say(`Pas assez de capital politique.${o.force ? ` Le 49.3 reste possible : ${m[1]}!` : ''}`);
    else {
      if (force) say(yellow(pick(texts.force[s.uses49], s)));
      s = decide(s, d.id, force ? 'force' : 'negotiate');
      say(`C’est décidé : ${bold(words(d.id).name)}, effet en ${s.year + d.delay}.${force ? ` ${red(`Colère +${cost}`)}` : ''}`);
      say(`Budget ${s.budget} Md   Capital politique ${s.capital}   Colère ${s.anger}`);
    }
  }
  const r = endYear(s); s = r.state; reportYear(s, r.report);
}

say(); say(bold('═══ BILAN ═══')); say(texts.endings[s.over]);
say(`Prospérité ${s.pros}   Autonomie ${s.auto}   Stabilité ${s.stab}   Colère ${s.anger}`);
say(`Mesures prises : ${Object.keys(s.taken).length} sur ${data.decisions.length}   49.3 utilisés : ${s.uses49}`);
if (s.over === 'mandat') say(bold(`Votre surnom : ${texts.profiles[profile(s)]}`));
say(dim(`Pour rejouer le même pays : npm run play -- ${temper} ${seed}`));
rl.close();
