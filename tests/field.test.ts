import { describe, expect, it } from 'vitest';
import { field } from '../src/data';
import texts from '../src/data/game-texts.json';
import { rules } from '../src/data/rules';

describe('jeu sur le terrain', () => {
  it('ne propose d\'inaugurer que des mesures qui existent', () => {
    const ids = rules.decisions.map(d => d.id);
    for (const site of field.sites) expect(ids).toContain(site);
    expect(field.sites).not.toContain('elections');
  });
  it('a des indices sans aucun chiffre, pour chaque situation', () => {
    for (const key of ['crisis', 'crisisHidden', 'shortage', 'event', 'calm'] as const) {
      expect(texts.hints[key].length).toBeGreaterThan(0);
      for (const line of texts.hints[key]) expect(line).not.toMatch(/\d/);
    }
  });
});
