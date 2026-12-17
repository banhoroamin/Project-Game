import { useEffect, useMemo, useState, type FormEvent } from 'react';
import { generateCountry, parseSeed } from '../engine/generator/generate';
import { CountrySheet } from './CountrySheet';

const seedFromAddress = () => parseSeed(location.hash.slice(1));
/** Hors moteur : choisit seulement une graine. */
const randomSeed = () => Math.floor(Math.random() * 1_000_000);

export function App() {
  const [seed, setSeed] = useState(() => seedFromAddress() ?? randomSeed());
  const [draft, setDraft] = useState(String(seed));
  const [invalid, setInvalid] = useState(false);
  const country = useMemo(() => generateCountry(seed), [seed]);

  useEffect(() => {
    setDraft(String(seed)); setInvalid(false);
    if (seedFromAddress() !== seed) history.pushState(null, '', `#${seed}`);
    document.title = `${country.name} — Souveraineté`;
  }, [seed, country.name]);
  useEffect(() => {
    const follow = () => { const s = seedFromAddress(); if (s !== null) setSeed(s); };
    addEventListener('popstate', follow); addEventListener('hashchange', follow);
    return () => { removeEventListener('popstate', follow); removeEventListener('hashchange', follow); };
  }, []);

  const submit = (e: FormEvent) => {
    e.preventDefault();
    const next = parseSeed(draft);
    if (next === null) setInvalid(true); else { setInvalid(false); setDraft(String(next)); setSeed(next); }
  };

  return (
    <>
      <div className="controls">
        <form onSubmit={submit} noValidate>
          <label htmlFor="seed">Graine</label>
          <input id="seed" inputMode="numeric" autoComplete="off" maxLength={12} value={draft} aria-invalid={invalid}
            aria-describedby={invalid ? 'seed-error' : undefined} onChange={e => { setDraft(e.target.value); setInvalid(false); }} />
          <button type="submit" className="quiet">Ouvrir</button>
        </form>
        <button type="button" className="main" onClick={() => setSeed(randomSeed())}>Nouveau pays</button>
        {invalid && <p id="seed-error" role="alert">Écris un nombre entier de 1 à 9 chiffres, par exemple 2034.</p>}
      </div>
      <main><CountrySheet country={country} /></main>
    </>
  );
}
