import { lazy, Suspense, useEffect, useMemo, useRef, useState, type ReactNode } from 'react';
import { DOMAINS, rules, type Ambition } from '../data/rules';
import t from '../data/game-texts.json';
import { ambitionProgress, startGame } from '../engine/game/ambitions';
import { gauges, newGame, type State } from '../engine/game/state';
import { act, type Action, type Report } from '../engine/game/turn';
import type { Country } from '../engine/generator/types';
import { forceText, GAUGE_LABELS, goalText, number, pointValue, signed, words } from '../text/labels';
import { AdminPanel } from './AdminPanel';
import { NoIsland } from './island/NoIsland';
import { piecesOf } from './island/progress';
import type { Focus } from './island/scene';
import { Arrival, CountryState, Decisions, Ending, EventCard, YearReport } from './panels';
import type { Session } from './save';

const IslandView = lazy(() => import('./island/IslandView').catch(() => ({ default: NoIsland })));
const NAMES = Object.fromEntries(rules.decisions.map(d => [d.id, words(d.id)!.name]));
const TABS = [...DOMAINS.map(id => [id, t.domains[id]] as const), ['pays', 'Pays'] as const];
type Tab = (typeof TABS)[number][0];

function TopBar({ s, report, onLeave }: { s: State; report: Report | null; onLeave: () => void }) {
  const g = gauges(s), hidden = s.country.institutions.angerHidden, goal = goalText(s), progress = ambitionProgress(s);
  const alarm = s.vars.anger + s.vars.grudge >= rules.tempers[s.country.population.temper].warnAt;
  return (
    <header className="topbar">
      <div className="where">
        <h1>{s.country.name}</h1>
        <p>{s.over ? `Fin ${s.year - 1}` : report ? `Fin ${report.year}` : s.year}{s.test && <span className="test">Partie test</span>}</p>
        <button type="button" className="link" onClick={onLeave}>Fiche du pays</button>
      </div>
      <dl className="gauges">
        {(['prosperity', 'autonomy', 'stability', 'anger'] as const).map(k => {
          const masked = k === 'anger' && hidden, change = report ? Math.round(g[k]) - Math.round(g[k] - report.entries.reduce((sum, e) => sum + e.impact[k], 0)) : 0;
          return (
            <div key={k} className={`${k}${k === 'anger' && !hidden && alarm ? ' alarm' : ''}`}>
              <dt>{GAUGE_LABELS[k]}</dt>
              {masked ? <dd className="masked">Non disponible</dd>
                : <dd>{Math.round(g[k])}{change !== 0 && <small className={(k === 'anger' ? change < 0 : change > 0) ? 'good' : 'bad'}> {signed(change)}</small>}</dd>}
              <div className="bar" aria-hidden="true">{!masked && <i style={{ width: `${g[k]}%` }} />}</div>
            </div>
          );
        })}
      </dl>
      {goal && progress && (
        <div className="promise">
          <p><strong>{goal.name}</strong></p><p>{goal.target}</p>
          <div className="bar" aria-hidden="true"><i style={{ width: `${progress.ratio * 100}%` }} /></div>
          <p className="soft">Aujourd’hui : {goal.now}</p>
        </div>
      )}
    </header>
  );
}

type Props = {
  country: Country; session: Session | null; admin: boolean; replaces: string | null;
  onChange: (session: Session) => void; onLeave: () => void; onReplay: () => void; onNew: () => void;
};

export function Game({ country, session, admin, replaces, onChange, onLeave, onReplay, onNew }: Props) {
  const fresh = useMemo(() => newGame(country), [country]);
  const s = session?.state ?? fresh, report = session?.report ?? null;
  const [tab, setTab] = useState<Tab>('politique'), [preview, setPreview] = useState<string | null>(null), [notice, setNotice] = useState('');
  const history = useRef<State[]>([]), panel = useRef<HTMLDivElement>(null), opened = useRef(false);
  const pieces = useMemo(() => piecesOf(s), [s]);

  const screen = !s.goal ? 'arrival' : report ? 'report' : s.over ? 'end' : s.event ? 'event' : 'play';
  useEffect(() => {
    setPreview(null);
    panel.current?.scrollTo(0, 0);
    if (opened.current) panel.current?.querySelector<HTMLElement>('h2')?.focus({ preventScroll: true }); else opened.current = true;
  }, [screen, s.year]);

  const start = (id: Ambition) => { history.current = []; setNotice(''); setTab('politique'); onChange({ state: startGame(country, id), report: null }); };
  const play = (action: Action) => {
    const next = act(s, action);
    if (action.type === 'end') history.current.push(s);
    setNotice(action.type === 'decide' ? `${action.mode === 'force' ? `${forceText(s, s.taken.filter(x => x.forced).length)} ` : ''}C’est décidé : ${NAMES[action.id]}.` : '');
    onChange(next);
  };

  let content: ReactNode;
  if (screen === 'arrival') content = <Arrival s={s} replaces={replaces} onChoose={start} />;
  else if (screen === 'report') content = <YearReport s={s} report={report!} onClose={() => onChange({ state: s, report: null })} />;
  else if (screen === 'end') content = <Ending s={s} onReplay={onReplay} onNew={onNew} />;
  else if (screen === 'event') content = <EventCard s={s} onAnswer={choice => play({ type: 'answer', choice })} />;
  else content = (
    <>
      <h2 className="sr-only" tabIndex={-1}>Décisions pour {s.year}</h2>
      <div className="purse">
        <p>Budget <strong className={s.vars.budget < 0 ? 'bad' : ''}>{s.unlimited ? 'illimité' : number(s.vars.budget)}</strong><small>1 point = {pointValue(s)}</small></p>
        <p>Capital politique <strong>{s.unlimited ? 'illimité' : number(s.vars.capital)}</strong><small>{s.nextElection ? `Élections fin ${s.nextElection - 1}` : 'Pas d’élections'}</small></p>
      </div>
      <nav className="tabs" aria-label="Domaines">
        {TABS.map(([id, label]) => <button key={id} type="button" aria-pressed={tab === id} onClick={() => { setTab(id); setPreview(null); }}>{label}</button>)}
      </nav>
      {tab === 'pays' ? <CountryState s={s} />
        : <Decisions s={s} domain={tab} onPreview={setPreview} onDecide={(id, mode) => play({ type: 'decide', id, mode })} />}
    </>
  );

  const focus: Focus = screen !== 'play' || tab === 'pays' ? 'all' : tab;
  return (
    <div className="game">
      <TopBar s={s} report={report} onLeave={onLeave} />
      <div className="panel">
        <div className="scroll" ref={panel}>{content}{admin && s.goal && <AdminPanel s={s} history={history.current} onChange={state => onChange({ state, report: null })} />}</div>
        <p className="news" role="status">{screen === 'play' ? notice : ''}</p>
        {screen === 'play' && <button type="button" className="main next" onClick={() => play({ type: 'end' })}>Terminer l’année {s.year}</button>}
      </div>
      <Suspense fallback={<div className="island"><p className="no-island">L’île arrive…</p></div>}>
        <IslandView country={country} pieces={pieces} preview={preview} names={NAMES} focus={focus} />
      </Suspense>
    </div>
  );
}
