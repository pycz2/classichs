// The public ladders (server/src/ladder.rs): the ranked one of each game version and format this season and the
// Arena one of each version, by page, with the names (players see only the tags).

import { useState } from 'preact/hooks'
import { api, qs } from './api.js'
import { html, useLoad, Card, ErrorBox, Empty, UserLink } from './ui.js'

const rankText = (r) => r.legend != null ? 'Legend ' + r.legend : `Rank ${r.rank}, ${r.stars}★`

export function Ladder () {
  const [ladders, error, reload] = useLoad(() => api('ladders'), [])
  const [pick, setPick] = useState(0)
  const [offset, setOffset] = useState(0)
  const l = ladders && ladders.list[pick]
  const [data, error2, reload2, loading] = useLoad(() => l ? api('ladder?' + qs({ mode: l.mode, key: l.key, offset })) : Promise.resolve(null), [l && l.key, l && l.mode, offset])
  const arena = l && l.mode === 'arena'
  return html`<div class="page">
    <header class="page-head"><h1>Ladder</h1>${ladders && html`<span class="muted">Season ${ladders.season}</span>`}</header>
    <${ErrorBox} error=${error || error2} onRetry=${() => { reload(); reload2() }} />
    ${ladders && !ladders.list.length && html`<${Empty}>Nobody has played ranked or finished an Arena run yet</${Empty}>`}
    ${ladders && ladders.list.length > 0 && html`<div class="filters">
      <label class="field-inline">Ladder<select value=${pick} onChange=${(e) => { setPick(Number(e.target.value)); setOffset(0) }}>
        ${ladders.list.map((x, i) => html`<option value=${i}>${x.mode === 'arena' ? 'Arena' : 'Ranked'}: ${x.label}</option>`)}
      </select></label>
      ${data && html`<span class="muted">${data.total} players${arena ? `; ${data.min_runs} finished runs to rank` : ''}</span>`}
      ${data && data.offset > 0 && html`<button class="btn ghost sm" onClick=${() => setOffset(Math.max(0, data.offset - data.page))}>Previous</button>`}
      ${data && data.offset + data.page < data.total && html`<button class="btn ghost sm" onClick=${() => setOffset(data.offset + data.page)}>Next</button>`}
    </div>`}
    ${data && html`<${Card} pad=${false} cls=${loading ? 'loading' : ''}>
      <div class="table-wrap"><table class="table">
        <thead><tr><th class="num">Place</th><th>Account</th><th>Tag</th>${arena
          ? html`<th class="num">Average wins</th><th class="num">Best run</th><th class="num">12 wins</th><th class="num">Runs</th>`
          : html`<th>Rank</th>`}</tr></thead>
        <tbody>${data.list.map((r) => html`<tr key=${r.account}>
          <td class="num">${r.place ?? html`<span class="muted">not ranked yet</span>`}</td><td><${UserLink} id=${r.account} user=${r.name} /></td><td class="mono">${r.tag}</td>
          ${arena ? html`<td class="num">${r.avg}</td><td class="num">${r.best}</td><td class="num">${r.twelve}</td><td class="num">${r.runs}</td>` : html`<td>${rankText(r)}</td>`}
        </tr>`)}</tbody>
      </table></div>
    </${Card}>`}
  </div>`
}
