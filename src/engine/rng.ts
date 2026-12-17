export type Rng = {
  next(): number;
  between(min: number, max: number): number;
  /** Tirage en cloche, centré sur 0, borné à ±2,5. */
  bell(): number;
  pick<T>(list: readonly T[]): T;
  weighted<T>(entries: readonly (readonly [T, number])[]): T;
};

/** Chaque étape (`stream`) a son propre hasard : modifier l'une ne change pas les autres. */
export function createRng(seed: number, stream: string): Rng {
  let state = 2166136261 ^ seed;
  for (const char of stream) state = Math.imul(state ^ char.charCodeAt(0), 16777619);
  const next = (): number => {
    state = (state + 0x6d2b79f5) | 0;
    let t = Math.imul(state ^ (state >>> 15), 1 | state);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
  next(); next();
  const pick = <T>(list: readonly T[]): T => {
    if (!list.length) throw new Error('Liste vide');
    return list[Math.floor(next() * list.length)]!;
  };
  return {
    next, pick,
    between: (min, max) => min + next() * (max - min),
    bell: () => Math.max(-2.5, Math.min(2.5, Math.sqrt(-2 * Math.log(1 - next())) * Math.cos(2 * Math.PI * next()))),
    weighted: entries => {
      const usable = entries.filter(([, w]) => w > 0);
      let left = next() * usable.reduce((sum, [, w]) => sum + w, 0);
      for (const [value, w] of usable) { left -= w; if (left < 0) return value; }
      const last = usable.at(-1); if (!last) throw new Error('Aucun choix possible');
      return last[0];
    },
  };
}
