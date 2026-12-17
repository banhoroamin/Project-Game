import { useState, type FormEvent } from 'react';
import { rules, VARS } from '../data/rules';
import { setUnlimited, setVar, triggerEvent } from '../engine/game/admin';
import type { State } from '../engine/game/state';
import { act, canAnswer } from '../engine/game/turn';
import { eventWords, number } from '../text/labels';

/** Outils de test, visibles seulement avec ?admin dans l'adresse. */
export function AdminPanel({ s, history, onChange }: { s: State; history: State[]; onChange: (s: State) => void }) {
  const [name, setName] = useState<string>('budget'), [value, setValue] = useState(''), [event, setEvent] = useState(rules.events[0]!.id), [error, setError] = useState('');
  const run = (f: () => State) => { try { onChange(f()); setError(''); } catch (e) { setError((e as Error).message); } };
  const fix = (e: FormEvent) => { e.preventDefault(); run(() => { if (!value.trim()) throw new Error('Écris un nombre.'); return setVar(s, name, Number(value.replace(',', '.'))); }); };
  const advance = (n: number) => run(() => {
    let x: State = { ...s, test: true };
    for (let i = 0; i < n && !x.over; i++) { if (x.event) x = act(x, { type: 'answer', choice: canAnswer(x, 'b') ? 'b' : 'a' }).state; history.push(x); x = act(x, { type: 'end' }).state; }
    return x;
  });
  const back = () => run(() => { const last = history.pop(); if (!last) throw new Error('Aucune année précédente.'); return { ...last, test: true, unlimited: s.unlimited }; });
  return (
    <details className="admin">
      <summary>Mode admin</summary>
      <label><input type="checkbox" checked={s.unlimited} onChange={e => run(() => setUnlimited(s, e.target.checked))} /> Ressources illimitées</label>
      <form onSubmit={fix}>
        <select aria-label="Valeur à modifier" value={name} onChange={e => setName(e.target.value)}>{VARS.map(v => <option key={v} value={v}>{v} ({number(s.vars[v])})</option>)}</select>
        <input aria-label="Nouvelle valeur" inputMode="decimal" value={value} onChange={e => setValue(e.target.value)} /><button type="submit">Modifier</button>
      </form>
      <div className="row">
        <select aria-label="Événement" value={event} onChange={e => setEvent(e.target.value)}>{rules.events.map(e => <option key={e.id} value={e.id}>{e.id} : {eventWords(e.id).text.slice(0, 40)}…</option>)}</select>
        <button type="button" onClick={() => run(() => triggerEvent(s, event))}>Déclencher</button>
      </div>
      <div className="row"><button type="button" disabled={!!s.over} onClick={() => advance(1)}>+1 an</button><button type="button" disabled={!!s.over} onClick={() => advance(5)}>+5 ans</button><button type="button" onClick={back}>Année précédente</button></div>
      {error && <p role="alert" className="bad">{error}</p>}
    </details>
  );
}
