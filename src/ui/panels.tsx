import { settings, texts } from '../data';
import t from '../data/game-texts.json';
import { BLOCS, LAYERS, rules, type Ambition, type Decision, type Effects } from '../data/rules';
import { ambitionResult, proposeAmbitions } from '../engine/game/ambitions';
import { mainCauses } from '../engine/game/causes';
import { gauges, isDemocracy, type State } from '../engine/game/state';
import { canAnswer, capitalCost, currentEvent, delayOf, forceAnger, options, profile, type Mode, type Report } from '../engine/game/turn';
import { arrivalText, effectParts, eventWords, forceName, GAUGE_LABELS, goalText, grudgeText, impactParts, number, resultText, signalText, signed, sourceLabel, story, VAR_LABELS, words, type Part } from '../text/labels';

const masked = (s: State) => s.country.institutions.angerHidden;
const round = (v: number) => Math.round(v).toLocaleString('fr-FR');
const years = (n: number) => `${n} an${n > 1 ? 's' : ''}`;

function Parts({ parts, none }: { parts: Part[]; none?: string }) {
  if (!parts.length) return none ? <span className="parts">{none}</span> : null;
  return <span className="parts">{parts.map(p => <span key={p.key} className={p.good ? 'good' : 'bad'}>{p.text}</span>)}</span>;
}

export function Arrival({ s, replaces, onChoose }: { s: State; replaces: string | null; onChoose: (id: Ambition) => void }) {
  return (
    <>
      <p className="story">{arrivalText(s)}</p>
      <h2 tabIndex={-1}>Que promettez-vous au pays ?</h2>
      <p className="soft">Vous avez {rules.turns} ans pour tenir parole, si personne ne vous renverse avant.</p>
      {replaces && <p className="warning">{replaces}</p>}
      <ul className="choices">
        {proposeAmbitions(s.country).map(goal => {
          const w = goalText({ ...s, goal })!;
          return (
            <li key={goal.id}><button type="button" onClick={() => onChoose(goal.id)}>
              <strong>{w.name}</strong><span>{w.target}</span><span className="soft">Au départ : {w.now}</span><em>{w.pitch}</em>
            </button></li>
          );
        })}
      </ul>
    </>
  );
}

function DecisionCard({ s, d, onPreview, onDecide }: { s: State; d: Decision; onPreview: (id: string | null) => void; onDecide: (id: string, mode: Mode) => void }) {
  const o = options(s, d.id), w = words(d.id)!, capital = capitalCost(s, d), delay = delayOf(s, d);
  const work = s.pending.find(p => p.source === d.id), closed = o.reason === 'pause' || o.reason === 'regime';
  const status = o.reason === 'regime' ? 'Impossible sous ce régime.'
    : work ? `En cours, effet fin ${work.year - 1}.`
      : d.election && s.nextElection === s.year + 1 && closed ? `Vote à la fin de ${s.year}.`
        : o.until ? `De nouveau possible en ${o.until}.` : closed ? 'Déjà fait.' : '';
  if (closed) return <li className="decision closed"><h3>{w.name}</h3><p className="soft">{status}</p></li>;
  return (
    <li className="decision" onMouseEnter={() => onPreview(d.id)} onMouseLeave={() => onPreview(null)} onFocus={() => onPreview(d.id)} onBlur={() => onPreview(null)}>
      <h3>{w.name}</h3><p className="price">Budget {signed(d.budget)}</p>
      <p className="effects">{d.election
        ? <>Fin {s.year} : <span className="parts"><span className="good">victoire, capital {signed(rules.elections.capital)}</span><span className="bad">défaite, fin de partie</span></span></>
        : <>Dans {years(delay)} : <Parts parts={effectParts(d.effects, masked(s))} none="aucun effet officiel" /></>}</p>
      <p className="pitch">{w.pitch}</p>
      {o.reason === 'budget' ? <p className="soft">Budget insuffisant.</p> : (
        <div className="actions">
          <button type="button" disabled={!o.negotiate} onClick={() => onDecide(d.id, 'negotiate')}>
            {capital < 0 ? 'Négocier' : 'Décider'}<small>{capital ? `Capital ${signed(capital)}` : 'Sans débat'}</small>
          </button>
          {o.force && <button type="button" className="force" onClick={() => onDecide(d.id, 'force')}>
            {forceName(s)}<small>{masked(s) ? 'Aucune conséquence officielle' : `Colère +${forceAnger(s)}`}</small>
          </button>}
        </div>
      )}
    </li>
  );
}
export function Decisions({ s, domain, onPreview, onDecide }: { s: State; domain: Decision['domain']; onPreview: (id: string | null) => void; onDecide: (id: string, mode: Mode) => void }) {
  return <ul className="decisions">{rules.decisions.filter(d => d.domain === domain).map(d => <DecisionCard key={d.id} s={s} d={d} onPreview={onPreview} onDecide={onDecide} />)}</ul>;
}

export function EventCard({ s, onAnswer }: { s: State; onAnswer: (choice: 'a' | 'b') => void }) {
  const e = currentEvent(s)!, w = eventWords(e.id), view = (x: Effects) => <Parts parts={effectParts(x, masked(s))} none="Aucun effet officiel" />;
  return (
    <>
      <h2 tabIndex={-1}>Une affaire urgente</h2>
      <p className="story">{w.text}</p>
      <ul className="choices">
        {(['a', 'b'] as const).map(c => <li key={c}><button type="button" disabled={!canAnswer(s, c)} onClick={() => onAnswer(c)}><strong>{w[c]}</strong>{view(e[c])}{!canAnswer(s, c) && <span className="soft">Vous n’en avez pas les moyens.</span>}</button></li>)}
      </ul>
      <p className="soft">Budget {s.unlimited ? 'illimité' : number(s.vars.budget)}, capital politique {s.unlimited ? 'illimité' : number(s.vars.capital)}</p>
    </>
  );
}

export function YearReport({ s, report, onClose }: { s: State; report: Report; onClose: () => void }) {
  const { main, others } = mainCauses(report, masked(s));
  return (
    <>
      <h2 tabIndex={-1}>Ce qui a changé en {report.year}</h2>
      {report.signals.map(x => <p key={x} className={x === 'elections.win' ? 'warning happy' : 'warning'}>{signalText(x, s)}</p>)}
      <ul className="causes">
        {main.map(e => { const tale = story(e.source, s); return <li key={e.source}><h3>{sourceLabel(e.source)}</h3><Parts parts={impactParts(e)} />{tale && <p className="pitch">{tale}</p>}</li>; })}
      </ul>
      {others.length > 0 && <details><summary>Les autres causes ({others.length})</summary><ul className="causes small">{others.map(e => <li key={e.source}><h3>{sourceLabel(e.source)}</h3><Parts parts={impactParts(e)} /></li>)}</ul></details>}
      <button type="button" className="main" onClick={onClose}>{s.over ? 'Voir le bilan' : `Commencer ${s.year}`}</button>
    </>
  );
}

const Row = ({ label, value, note }: { label: string; value: string; note?: string }) => <div className="fact"><dt>{label}</dt><dd>{value}{note && <small>{note}</small>}</dd></div>;
export function CountryState({ s }: { s: State }) {
  const v = s.vars;
  return (
    <div className="state">
      <h3>Ce que le pays produit lui-même, sur 100</h3>
      <dl>
        <Row label={VAR_LABELS.energy!} value={round(v.energy)} note={`Prix mondial : ${s.energyPrice}`} />
        {LAYERS.map(l => <Row key={l} label={VAR_LABELS[l]!} value={round(v[l])} note={`Fournisseur : ${VAR_LABELS[s.suppliers[l]]}`} />)}
      </dl>
      <h3>Relations, sur 100</h3>
      <dl>{BLOCS.map(b => <Row key={b} label={VAR_LABELS[b]!} value={round(v[b])} />)}</dl>
      <h3>Population et économie</h3>
      <dl>
        <Row label="Richesse par habitant" value={`${round(v.gdp)} $`} /><Row label="Croissance" value={s.growth ? `${signed(s.growth)} %` : '0 %'} />
        <Row label="Éducation" value={round(v.education)} /><Row label="Corruption" value={round(v.corruption)} /><Row label="Âge médian" value={`${round(v.medianAge)} ans`} />
        {s.country.population.temper === 'rancuniere' && !masked(s) && <Row label="Rancune" value={grudgeText(s)} />}
      </dl>
      <h3>{settings.regimes[s.country.institutions.regime].label}, population {texts.tempers[s.country.population.temper].label.toLowerCase()}</h3>
      {masked(s) && <p className="warning">{texts.hiddenAnger}</p>}
      <ul>{s.country.traits.map(x => <li key={x.id}><strong>{x.name}</strong> : {x.effect}</li>)}</ul>
    </div>
  );
}

export function Ending({ s, onReplay, onNew }: { s: State; onReplay: () => void; onNew: () => void }) {
  const result = ambitionResult(s), goal = goalText(s), g = gauges(s), forced = s.taken.filter(x => x.forced).length;
  return (
    <>
      <h2 tabIndex={-1}>{s.over === 'mandat' ? `${rules.turns} ans plus tard` : `Votre pouvoir s’arrête en ${s.year - 1}`}</h2>
      <p className="story">{t.endings[s.over!]}</p>
      {result && goal && <section className={`result ${result}`}><h3>{resultText(result).title}</h3><p className="pitch">{resultText(result).text}</p><p>{goal.target}<br />Résultat : {goal.now}</p></section>}
      {s.over === 'mandat' && <p>Votre surnom : <strong>{t.profiles[profile(s)]}</strong></p>}
      <table>
        <thead><tr><th scope="col">Jauge</th><th scope="col">{rules.startYear}</th><th scope="col">Fin {s.year - 1}</th></tr></thead>
        <tbody>{(['prosperity', 'autonomy', 'stability', 'anger'] as const).map(k => <tr key={k}><th scope="row">{GAUGE_LABELS[k]}</th><td>{Math.round(s.startGauges[k])}</td><td>{Math.round(g[k])}</td></tr>)}</tbody>
      </table>
      {!isDemocracy(s) && <p className="soft">La colère a été retrouvée dans un tiroir du ministère.</p>}
      <p>{s.taken.length} mesure{s.taken.length > 1 ? 's' : ''}, dont {forced} en force.</p>
      {s.test && <p className="warning">Partie test : elle ne compte pas.</p>}
      <div className="actions"><button type="button" className="main" onClick={onNew}>Nouveau pays</button><button type="button" onClick={onReplay}>Rejouer {s.country.name}</button></div>
    </>
  );
}
