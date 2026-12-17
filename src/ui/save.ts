import { rules } from '../data/rules';
import type { State } from '../engine/game/state';
import { gauges } from '../engine/game/state';
import { options, type Report } from '../engine/game/turn';
import { mainCauses } from '../engine/game/causes';
import { generateCountry } from '../engine/generator/generate';

/** Partie en cours. `report` : bilan de l'année que le joueur n'a pas encore fermé. */
export type Session = { state: State; report: Report | null };
type Store = Pick<Storage, 'getItem' | 'setItem' | 'removeItem'>;

const KEY = 'souverainete.partie', VERSION = 1;

export function write(store: Store, session: Session): void { store.setItem(KEY, JSON.stringify({ version: VERSION, ...session })); }

/** Une sauvegarde abîmée, ou faite avec d'autres règles, est ignorée plutôt que de bloquer le jeu. */
export function read(store: Store): Session | null {
  try {
    const data = JSON.parse(store.getItem(KEY) ?? 'null');
    if (data?.version !== VERSION) return null;
    const state: State = data.state, report: Report | null = data.report ?? null;
    if (JSON.stringify(generateCountry(state.country.seed)) !== JSON.stringify(state.country) || !state.goal) return null;
    if (![...Object.values(gauges(state)), ...Object.values(state.vars), state.year].every(Number.isFinite)) return null;
    if (state.event && !rules.events.some(e => e.id === state.event)) return null;
    rules.decisions.forEach(d => options(state, d.id));
    if (report) mainCauses(report, false);
    return { state, report };
  } catch { return null; }
}

/** Le stockage du navigateur peut être interdit (navigation privée) : on joue alors sans sauvegarde. */
export const save = (session: Session): void => { try { write(localStorage, session); } catch { /* partie non sauvegardée */ } };
export const load = (): Session | null => { try { return read(localStorage); } catch { return null; } };
