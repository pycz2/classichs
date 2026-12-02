// Beside the pages (server/src/admin_extra.rs): the server's version in the corner (it opens the changelog), the
// database and pack store sizes, and the replay player docked at the bottom of the page.

import { useState, useEffect } from 'preact/hooks'
import { api, BASE } from './api.js'
import { html, useMe, useLoad, Card, Icon, ErrorBox, Modal, bytes, num } from './ui.js'

/** The server's release version, always in the top right corner; a click opens the changelog. */
export function VersionTag () {
  const me = useMe()
  const [open, setOpen] = useState(false)
  if (!me || !me.version) return null
  return html`<button class="version-tag" title="The server's version: open the changelog" onClick=${() => setOpen(true)}>v${me.version}</button>
    ${open && html`<${Modal} title="Changelog" wide onClose=${() => setOpen(false)}><${Changelog} /></${Modal}>`}`
}

/** The game's change history (built into the server: /admin/api/changelog), newest first. */
function Changelog () {
  const [c, error, reload] = useLoad(() => api('changelog'), [])
  if (!c) return html`<${ErrorBox} error=${error} onRetry=${reload} />`
  const blocks = []  // a version, a section, a paragraph or a run of "- " items
  for (const line of c.text.slice(c.text.indexOf('\n## ') + 1).replace(/^## \[Unreleased\]\s*(?=^## )/m, '').split('\n')) {
    const last = blocks[blocks.length - 1]
    if (line.startsWith('- ')) last && last.items ? last.items.push(line.slice(2)) : blocks.push({ items: [line.slice(2)] })
    else if (line.trim()) blocks.push({ line })
  }
  return html`<div class="changelog">${blocks.map((b) => {
    if (b.items) return html`<ul>${b.items.map((i) => html`<li>${inline(i)}</li>`)}</ul>`
    const v = /^## \[(.*?)\](?: - (.*))?/.exec(b.line)
    if (v) return html`<h3>${v[1]} <span class="muted small">${v[2]}</span></h3>`
    return b.line.startsWith('### ') ? html`<h4>${b.line.slice(4)}</h4>` : html`<p class="muted">${inline(b.line)}</p>`
  })}</div>`
}

/** **bold**, `code` and [links](…) (as their text) inside a line. */
const inline = (s) => s.split(/(\*\*.+?\*\*|`[^`]+`|\[[^\]]*\]\([^)]*\))/).map((p, i) => i % 2 === 0 ? p
  : p.startsWith('**') ? html`<b>${p.slice(2, -2)}</b>` : p.startsWith('`') ? html`<code>${p.slice(1, -1)}</code>` : p.slice(1, p.indexOf(']')))

/** The dashboard's "Storage": the SQLite file and its WAL, the pack store. */
export function StorageCard () {
  const [s, error, reload] = useLoad(() => api('storage'), [])
  return html`<${Card} title="Storage" actions=${html`<button class="btn ghost sm" onClick=${reload}>Refresh</button>`}>
    <${ErrorBox} error=${error} onRetry=${reload} />
    ${s && html`<dl class="kv">
      <dt>Database</dt><dd><b>${bytes(s.db.total)}</b> <span class="muted small">file ${bytes(s.db.file)} · WAL ${bytes(s.db.wal)}</span>
        ${s.db.path ? html`<div class="muted small mono">${s.db.path}</div>` : html`<div class="muted small">in memory</div>`}</dd>
      <dt>Pack store</dt><dd>${s.packs.error ? html`<span class="badge bad">${s.packs.error}</span>`
        : html`<b>${bytes(s.packs.bytes)}</b> <span class="muted small">${num(s.packs.files)} files</span>`}
        <div class="muted small mono">${s.packs.what}</div></dd>
    </dl>`}
  </${Card}>`
}

// --- the replay player ----------------------------------------------------------------------

let open = () => {}
/** Opens the player at the bottom of the page with that game's replay. */
export const playReplay = (id) => open(id)

/** The docked player: the client's replay view (/admin/replay/, a cut-down web build) in a
 * frame. Closed by its button, the player's Back, or going to another page. */
export function ReplayDock () {
  const [id, setId] = useState(null)
  useEffect(() => {
    open = setId
    const close = () => setId(null)
    const onMsg = (e) => { if (e.origin === location.origin && e.data === 'chs-replay-close') close() }
    addEventListener('hashchange', close)
    addEventListener('message', onMsg)
    return () => { open = () => {}; removeEventListener('hashchange', close); removeEventListener('message', onMsg) }
  }, [])
  if (!id) return null
  return html`<section class="replay-dock" aria-label="Replay player">
    <header><b>Replay</b><span class="muted small mono">${id}</span>
      <button class="btn ghost sm icon-only" title="Close" aria-label="Close the replay" onClick=${() => setId(null)}><${Icon} name="x" /></button>
    </header>
    <iframe key=${id} src=${BASE + '/replay/index.html?game=' + encodeURIComponent(id)} title="Replay player" allow="fullscreen"></iframe>
  </section>`
}
