const whole = new Intl.NumberFormat('fr-FR', { maximumFractionDigits: 0 });
const decimal = new Intl.NumberFormat('fr-FR', { maximumFractionDigits: 1 });

export const integer = (v: number) => whole.format(v);
export const oneDecimal = (v: number) => decimal.format(v).replace('-', '−');
export const signedPercent = (v: number) => `${v > 0 ? '+' : ''}${oneDecimal(v)} %`;
export const people = (v: number) => {
  if (v < 1e6) return `${whole.format(v)} habitants`;
  const millions = Math.round(v / 1e5) / 10;
  return `${decimal.format(millions)} million${millions >= 2 ? 's' : ''} d’habitants`;
};
const degrees = (v: number) => { const a = Math.abs(v), d = Math.floor(a), m = Math.round((a - d) * 60); return `${d}°${String(m).padStart(2, '0')}′`; };
export const coordinates = (lat: number, lon: number) => `${degrees(lat)} ${lat >= 0 ? 'N' : 'S'}, ${degrees(lon)} ${lon >= 0 ? 'E' : 'O'}`;
/** « France, Espagne et Italie » */
export const list = (items: string[]) => new Intl.ListFormat('fr').format(items);
