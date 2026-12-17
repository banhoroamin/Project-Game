import type { ReactNode } from 'react';
import { settings, texts } from '../data';
import type { Country } from '../engine/generator/types';
import { coordinates, integer, list, oneDecimal, people, signedPercent } from './format';

function Gauge({ label, value }: { label: string; value: number }) {
  return (
    <div className="gauge">
      <dt>{label}</dt><dd>{value}</dd>
      <div className="bar" aria-hidden="true"><i style={{ width: `${value}%` }} /></div>
    </div>
  );
}
const Fact = ({ label, children }: { label: string; children: ReactNode }) => <div className="fact"><dt>{label}</dt><dd>{children}</dd></div>;

export function CountrySheet({ country: c }: { country: Country }) {
  const temper = texts.tempers[c.population.temper], { economy: e, population: p, institutions: i, resources: r } = c;
  const sectors = [['Agriculture', e.agriculture, 'farm'], ['Industrie', e.industry, 'factory'], ['Services', e.services, 'desk']] as const;
  return (
    <article className="sheet" aria-labelledby="name">
      <header>
        <div>
          <h1 id="name">{c.name}</h1>
          <p className="motto">« {c.motto} »</p>
        </div>
        <div className="difficulty">
          <p>Difficulté {c.difficulty.score} sur 100</p>
          <strong>{c.difficulty.label}</strong>
          <p>Surtout : {list(c.difficulty.causes.map(id => texts.causes[id]))}</p>
        </div>
      </header>

      <div className="columns">
        <section aria-labelledby="land">
          <h2 id="land">Territoire</h2>
          <dl>
            <Fact label="Position">{c.location.place}<small>{coordinates(c.location.lat, c.location.lon)}</small></Fact>
            <Fact label="Voisins">{list(c.location.neighbours)}</Fact>
            <Fact label="Passage stratégique">{c.location.passage ?? 'Aucun'}</Fact>
            <Fact label="Capitale">{c.capital}</Fact>
            <Fact label="Climat">{settings.climates[c.climate].label}</Fact>
            <Fact label="Superficie">{integer(c.area)} km²</Fact>
          </dl>
          <h3>Ressources, sur 100</h3>
          <dl>
            <Gauge label="Hydrocarbures" value={r.fossil} /><Gauge label="Énergies renouvelables" value={r.renewable} />
            <Gauge label="Minerais" value={r.minerals} /><Gauge label="Terres agricoles" value={r.farmland} /><Gauge label="Eau" value={r.water} />
          </dl>
        </section>

        <section aria-labelledby="people">
          <h2 id="people">Population</h2>
          <dl>
            <Fact label="Total">{people(p.total)}</Fact>
            <Fact label="Densité">{oneDecimal(p.density)} hab./km²</Fact>
            <Fact label="Âge médian">{p.medianAge} ans</Fact>
            <Fact label="Croissance">{signedPercent(p.growth)} par an</Fact>
            <Gauge label="Éducation" value={p.education} />
          </dl>
          <h3>Tempérament : {temper.label.toLowerCase()}</h3>
          <p>{temper.text}</p>
          <h2>Institutions</h2>
          <dl>
            <Fact label="Régime">{settings.regimes[i.regime].label}</Fact>
            <Gauge label="Stabilité" value={i.stability} /><Gauge label="Corruption" value={i.corruption} />
          </dl>
          {i.angerHidden && <p className="notice">{texts.hiddenAnger}</p>}
        </section>

        <section aria-labelledby="money">
          <h2 id="money">Économie</h2>
          <dl>
            <Fact label="Richesse par habitant">{integer(e.gdpPerCapita)} $ par an</Fact>
            <Fact label="Points forts">{list(e.advantages.map((a, n) => (n ? texts.advantages[a].toLowerCase() : texts.advantages[a])))}</Fact>
          </dl>
          <h3>Répartition de l’économie</h3>
          <div className="sectors" aria-hidden="true">{sectors.map(([label, v, kind]) => <i key={label} className={kind} style={{ width: `${v}%` }} />)}</div>
          <ul className="legend">{sectors.map(([label, v, kind]) => <li key={label}><i className={kind} aria-hidden="true" />{label} {v} %</li>)}</ul>
          <h2>Particularités</h2>
          <ul className="traits">
            {c.traits.map(t => <li key={t.id}><strong>{t.name}</strong><p>{t.text}</p><p className="effect">{t.effect}</p></li>)}
          </ul>
        </section>
      </div>
      <p className="source">Pays fictif. Tous les chiffres sont inventés.</p>
    </article>
  );
}
