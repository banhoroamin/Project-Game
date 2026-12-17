import { expect, test } from 'vitest';
import { coordinates, list, people, signedPercent } from '../src/ui/format';

const plain = (s: string) => s.replace(/[  ]/g, ' ');
test('population', () => {
  expect([80000, 999000, 1000000, 1940000, 1960000, 13190000].map(v => plain(people(v)))).toEqual(
    ['80 000 habitants', '999 000 habitants', '1 million d’habitants', '1,9 million d’habitants', '2 millions d’habitants', '13,2 millions d’habitants']);
});
test('coordonnées, pourcentages et listes', () => {
  expect(coordinates(45.5, -6)).toBe('45°30′ N, 6°00′ O');
  expect(coordinates(-34, 161)).toBe('34°00′ S, 161°00′ E');
  expect([1.5, 0, -0.4].map(signedPercent)).toEqual(['+1,5 %', '0 %', '−0,4 %']);
  expect(list(['Italie', 'Grèce', 'Libye'])).toBe('Italie, Grèce et Libye');
});
