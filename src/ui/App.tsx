import { useEffect, useMemo, useState, type FormEvent } from 'react';
import { generateCountry, parseSeed } from '../engine/generator/generate';
import { CountrySheet } from './CountrySheet';
import { Game } from './Game';
import { load, save, type Session } from './save';

const seedFromAddress = () => parseSeed(location.hash.slice(1));
/** Hors moteur : choisit seulement une graine. */
const randomSeed = () => Math.floor(Math.random() * 1_000_000);
const admin = new URLSearchParams(location.search).has('admin');

export function App() {
  const [session, setSession] = useState<Session | null>(load);
  const saved = session?.state.country.seed;
  const [seed, setSeed] = useState(() => seedFromAddress() ?? saved ?? randomSeed());
  /** `play` : la partie sauvegardée. `new` : l'arrivée au pouvoir, avant le choix de la promesse. */
  const [view, setView] = useState<'sheet' | 'new' | 'play'>(() => (saved === seed ? 'play' : 'sheet'));
  const [draft, setDraft] = useState(String(seed));
  const [invalid, setInvalid] = useState(false);
  const country = useMemo(() => generateCountry(seed), [seed]);
  const running = session && !session.state.over ? session.state : null;

  useEffect(() => {
    setDraft(String(seed)); setInvalid(false);
    if (seedFromAddress() !== seed) history.pushState(null, '', `#${seed}`);
    document.title = `${country.name} — Souveraineté`;
  }, [seed, country.name]);
  useEffect(() => {
    const follow = () => { const s = seedFromAddress(); if (s !== null && s !== seed) { setSeed(s); setView('sheet'); } };
    addEventListener('popstate', follow); addEventListener('hashchange', follow);
    return () => { removeEventListener('popstate', follow); removeEventListener('hashchange', follow); };
  }, [seed]);
  useEffect(() => { scrollTo(0, 0); }, [view]);

  const open = (next: number) => { setSeed(next); setView('sheet'); };
  const submit = (e: FormEvent) => {
    e.preventDefault();
    const next = parseSeed(draft);
    if (next === null) setInvalid(true); else { setDraft(String(next)); open(next); }
  };
  const change = (next: Session) => { setSession(next); save(next); setView('play'); };
  const resume = () => { if (saved !== undefined) { setSeed(saved); setView('play'); } };

  if (view !== 'sheet') return (
    <Game key={seed} country={country} session={view === 'play' ? session : null} admin={admin}
      replaces={running ? `Votre partie en cours (${running.country.name}, ${running.year}) sera remplacée.` : null}
      onChange={change} onLeave={() => setView('sheet')} onReplay={() => setView('new')} onNew={() => open(randomSeed())} />
  );
  return (
    <>
      <div className="controls">
        <form onSubmit={submit} noValidate>
          <label htmlFor="seed">Graine</label>
          <input id="seed" inputMode="numeric" autoComplete="off" maxLength={12} value={draft} aria-invalid={invalid}
            aria-describedby={invalid ? 'seed-error' : undefined} onChange={e => { setDraft(e.target.value); setInvalid(false); }} />
          <button type="submit" className="quiet">Ouvrir</button>
        </form>
        <div className="go">
          {running && <button type="button" className="quiet" onClick={resume}>Reprendre {running.country.name}, {running.year}</button>}
          <button type="button" className="quiet" onClick={() => open(randomSeed())}>Nouveau pays</button>
          <button type="button" className="main" onClick={() => setView('new')}>Prendre le pouvoir</button>
        </div>
        {invalid && <p id="seed-error" role="alert">Écris un nombre entier de 1 à 9 chiffres, par exemple 2034.</p>}
      </div>
      <main><CountrySheet country={country} /></main>
    </>
  );
}
