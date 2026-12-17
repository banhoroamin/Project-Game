import { rules } from '../../data/rules';
import type { State } from '../../engine/game/state';
import type { PieceState } from './scene';

/** Où en est chaque décision sur l'île : absente, en travaux ou terminée. */
export function piecesOf(s: State): Record<string, PieceState> {
  return Object.fromEntries(rules.decisions.map((d): [string, PieceState] => {
    const last = s.taken.findLast(t => t.id === d.id), work = s.pending.findLast(p => p.source === d.id);
    if (!last) return [d.id, { stage: 'hidden', progress: 0 }];
    if (d.election) return [d.id, { stage: last.year === s.year ? 'site' : 'hidden', progress: 1 }];
    if (!work) return [d.id, { stage: 'done', progress: 1 }];
    return [d.id, { stage: 'site', progress: (s.year - last.year) / Math.max(1, work.year - last.year) }];
  }));
}
