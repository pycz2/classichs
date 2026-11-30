// Games: the game packs (.cardpack) the server offers, the players' own packs, uploads
// (drag and drop), enable/disable, delete; live from the event log.

import { useState, useEffect, useRef } from 'preact/hooks'
import { api, upload } from './api.js'
import { html, useCan, useEvents, useLoad, useDebounced, useTick, toast, Card, UserLink, ErrorBox, Empty, Icon, Modal, ago, fullDate, num, bytes } from './ui.js'
import { FeedRow } from './dashboard.js'
import { Confirm } from './accounts.js'

const PACK_KINDS = ['pack_upload', 'pack_import', 'pack_default', 'pack_enable', 'pack_disable', 'pack_delete', 'pack_rejected', 'pack_download']
/** The activity card leaves the downloads out (the counts show them). */
const FEED_KINDS = PACK_KINDS.filter((k) => k !== 'pack_download')

/** The pack's name in the panel's language, else English, else any. */
function title (p) {
  const n = p.name || {}
  const lang = (navigator.language || 'en').slice(0, 2)
  return n[lang] || n.en || Object.values(n)[0] || p.pack_id
}

/** A cover tile coloured from the content hash (packs have no picture the server reads yet). */
function Cover ({ p }) {
  const h = parseInt(p.content_hash.slice(0, 6), 16)
  const a = h % 360
  const b = (a + 40 + (h >> 9) % 80) % 360
  const letter = (title(p).match(/[\p{L}\p{N}]/u) || ['?'])[0].toUpperCase()
  return html`<span class="cover" style=${`--h1:${a};--h2:${b}`} aria-hidden="true">${letter}</span>`
}

function Hash ({ value, label }) {
  const copy = async (e) => {
    e.stopPropagation()
    try { await navigator.clipboard.writeText(value); toast(label + ' copied') } catch (err) { toast('Copy failed: ' + err.message, 'err') }
  }
  return html`<button class="hash" title=${label + ': ' + value + ' (click to copy)'} onClick=${copy}>${value.slice(0, 10)}<span>…</span></button>`
}

function Switch ({ on, onChange, label, busy }) {
  return html`<button role="switch" aria-checked=${on} aria-label=${label} title=${label} disabled=${busy}
    class=${'switch' + (on ? ' on' : '')} onClick=${() => onChange(!on)}><i></i></button>`
}

/** The server's stages of taking a pack (server/src/packs.rs STAGES), as the game shows them too. */
const STAGES = { receiving: 'Receiving', checking: 'Checking', trial: 'Trial game', storing: 'Storing', done: 'Done' }

/** Drop .cardpack files here (or anywhere on the page) or pick them; uploads one by one with the
 * server's stages: receiving (with a bar), checking, the trial game, storing, done. */
function DropZone ({ limit, onDone }) {
  const [over, setOver] = useState(false)
  const [job, setJob] = useState(null) // {name, i, n, p, id, stage}
  useEffect(() => {
    const on = ({ detail: e }) => setJob((j) => j && j.id === e.upload ? { ...j, stage: e.stage, p: e.stage === 'receiving' && e.total ? e.done / e.total : j.p } : j)
    addEventListener('pack_stage', on)
    return () => removeEventListener('pack_stage', on)
  }, [])
  const input = useRef(null)
  const depth = useRef(0)
  const send = async (files) => {
    files = [...files].filter((f) => f.size > 0)
    if (!files.length || job) return
    for (let i = 0; i < files.length; i++) {
      const f = files[i]
      if (!/\.(cardpack|zip)$/i.test(f.name)) { toast(f.name + ': not a .cardpack', 'err'); continue }
      if (limit && f.size > limit) { toast(`${f.name}: over ${bytes(limit)}`, 'err'); continue }
      const id = Math.random().toString(36).slice(2)
      setJob({ name: f.name, i, n: files.length, p: 0, id, stage: 'receiving' })
      try {
        const r = await upload('packs', f, (p) => setJob((j) => j && { ...j, p: Math.max(j.p, p) }), id)
        toast(`${title(r.pack)} ${r.pack.version} is on the server`)
      } catch (err) { toast(`${f.name}: ${err.message}`, 'err') }
    }
    setJob(null)
    onDone()
  }
  useEffect(() => {
    const has = (e) => [...(e.dataTransfer?.types || [])].includes('Files')
    const enter = (e) => { if (has(e)) { depth.current++; setOver(true) } }
    const leave = () => { depth.current = Math.max(0, depth.current - 1); if (!depth.current) setOver(false) }
    const overFn = (e) => { if (has(e)) e.preventDefault() }
    const drop = (e) => { if (!has(e)) return; e.preventDefault(); depth.current = 0; setOver(false); send(e.dataTransfer.files) }
    addEventListener('dragenter', enter); addEventListener('dragleave', leave); addEventListener('dragover', overFn); addEventListener('drop', drop)
    return () => { removeEventListener('dragenter', enter); removeEventListener('dragleave', leave); removeEventListener('dragover', overFn); removeEventListener('drop', drop) }
  })
  return html`<div class=${'dropzone' + (over ? ' over' : '') + (job ? ' busy' : '')} onClick=${() => !job && input.current.click()}
      role="button" tabindex="0" onKeyDown=${(e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); input.current.click() } }}>
    <input ref=${input} type="file" accept=".cardpack,.zip" multiple hidden onChange=${(e) => { send(e.target.files); e.target.value = '' }} />
    <span class="dz-icon"><${Icon} name="upload" size=${26} /></span>
    ${job
      ? html`<div class="dz-text"><b>Uploading ${job.name}</b>${job.n > 1 ? html` <span class="muted">(${job.i + 1} of ${job.n})</span>` : ''}
          <div class="progress"><i style=${`width:${Math.round(job.p * 100)}%`}></i></div>
          <span class="muted small">${Object.keys(STAGES).map((s) => s === job.stage
            ? html`<b>${STAGES[s]}${s === 'receiving' ? ' ' + Math.round(job.p * 100) + ' %' : '…'}</b>`
            : STAGES[s]).reduce((a, b) => [...a, ' · ', b], []).slice(1)}</span></div>`
      : html`<div class="dz-text"><b>${over ? 'Drop to upload' : 'Drop .cardpack files here'}</b>
          <span class="muted">or <span class="link">choose files</span> · up to ${bytes(limit)} · enabled for players at once</span></div>`}
  </div>`
}

/** The default game's name (the starred server pack, else the server's built-in Classic rules). */
function defaultName (data) {
  const d = data.server.find((p) => p.default && p.enabled)
  return d ? `${title(d)} ${d.version}` : 'built-in Classic'
}

/** A game: its name and id. A media pack (docs/packs/format.md §14): whose pictures and sounds, under its game. */
function PackCell ({ p }) {
  if (!p.extends) return html`<div class="pack-cell"><${Cover} p=${p} /><span><b>${title(p)}</b><small class="mono">${p.pack_id}</small></span></div>`
  return html`<div class="pack-cell"><span class="branch" aria-hidden="true">└</span><${Cover} p=${p} /><span>
    <b>Pictures and sounds for ${p.game ? title(p.game) : p.extends}</b><small>${title(p)} · <span class="mono">${p.pack_id}</span></small></span></div>`
}

/** The rows in order: each game, then the media packs under it (`game`: the game row the server picked for each, see
 * packs_list in server/src/admin.rs); media packs whose game is in another list or the common library go last under a
 * row with that game's name; those whose game is not on this server go after them under a warning. */
function rows (list) {
  const media = list.filter((p) => p.extends)
  const of = (id) => media.filter((m) => m.game && m.game.id === id)
  const out = []
  for (const p of list) if (!p.extends) out.push(p, ...of(p.id))
  for (const m of media) {
    if (m.game && !out.includes(m) && !out.some((r) => r.head && r.head.id === m.game.id)) out.push({ head: m.game }, ...of(m.game.id))
  }
  const lost = media.filter((m) => !m.game)
  if (lost.length) out.push({ head: null }, ...lost)
  return out
}

/** The row above media packs whose game is not in this list (or not on this server). */
function GroupRow ({ g }) {
  if (!g) {
    return html`<tr class="group lost"><td></td><td colspan="11"><span class="warn-mark"><${Icon} name="alert" size=${15} /></span>
      <b>No game on this server</b> <span class="muted small">these pictures and sounds belong to no game here: upload their game or delete them</span></td></tr>`
  }
  return html`<tr class="group"><td></td><td colspan="11"><b>${title(g)}</b> <span class="ver">${g.version}</span>
    <span class="muted small">${g.library ? 'in the common library' : g.owner ? "the player's own game" : 'a server pack (listed above)'}</span></td></tr>`
}

/** The default game's star: on for the default, a button that makes a server pack the default. */
function DefaultStar ({ p, onDefault }) {
  const can = useCan()
  if (p.default) return html`<span class="default-star on" title="The default game: requests without a pack play it"><${Icon} name="star" size=${17} /></span>`
  if (!can('packs.default') || p.extends) return null
  return html`<button class="btn ghost sm icon-only default-star" disabled=${!p.enabled} title=${p.enabled ? 'Make it the default game' : 'Enable it first'}
    aria-label=${'Make ' + title(p) + ' the default game'} onClick=${() => onDefault(p)}><${Icon} name="star" size=${17} /></button>`
}

/** A checkbox for a row, or for a whole list (on when all are picked, a dash when some are). */
function Pick ({ list, sel, onSel, label }) {
  const n = list.filter((p) => sel.has(p.id)).length
  return html`<input type="checkbox" aria-label=${label} title=${label} checked=${n > 0 && n === list.length} indeterminate=${n > 0 && n < list.length}
    onChange=${(e) => onSel(list.map((p) => p.id), e.target.checked)} />`
}

function PackTable ({ list, players, busy, sel, onSel, onToggle, onDelete, onDefault }) {
  const can = useCan()
  if (!list.length) return html`<${Empty}>${players ? 'No player has uploaded a pack yet' : 'No server packs: drop one above, or put *.cardpack files into --packs-dir'}</${Empty}>`
  return html`<div class="table-wrap"><table class="table packs">
    <thead><tr>
      <th class="pick-cell">${can('packs.delete') && html`<${Pick} list=${list} sel=${sel} onSel=${onSel} label=${'Select all ' + (players ? "players' packs" : 'server packs')} />`}</th>
      ${players ? html`<th>Player</th>` : html`<th title="The default game">Default</th>`}<th>Pack</th><th>Version</th><th class="num">Size</th><th>Rules hash</th><th>Content hash</th>
      <th class="num" title="Finished games in these rules (and live now)">Games</th><th class="num">Downloads</th><th>${players ? 'Uploaded' : 'Added'}</th><th>${players ? 'Shared' : 'Enabled'}</th><th></th>
    </tr></thead>
    <tbody>${rows(list).map((p) => 'head' in p ? html`<${GroupRow} key=${'g' + (p.head ? p.head.id : '-')} g=${p.head} />` : html`<tr key=${p.id} class=${(p.enabled ? '' : 'off') + (sel.has(p.id) ? ' picked' : '') + (p.extends ? ' media' : '')}>
      <td class="pick-cell">${can('packs.delete') && html`<${Pick} list=${[p]} sel=${sel} onSel=${onSel} label=${'Select ' + title(p)} />`}</td>
      ${players ? html`<td><${UserLink} ...${p.owner} /></td>` : html`<td><${DefaultStar} p=${p} onDefault=${onDefault} /></td>`}
      <td><${PackCell} p=${p} /></td>
      <td><span class="ver">${p.version}</span></td>
      <td class="num nowrap">${bytes(p.size)}</td>
      <td>${p.extends ? html`<span class="muted" title="Pictures and sounds have no rules">—</span>` : html`<${Hash} value=${p.rules_hash} label="Rules hash" />`}</td>
      <td><${Hash} value=${p.content_hash} label="Content hash" /></td>
      <td class="num nowrap">${num(p.games || 0)}${p.live ? html` <span class="live-count" title="Live now">· ${p.live} live</span>` : ''}</td>
      <td class="num">${num(p.downloads)}</td>
      <td class="nowrap" title=${fullDate(p.created * 1000)}>${ago(p.created * 1000)}</td>
      <td><${Switch} on=${p.enabled} busy=${busy === p.id || !can('packs.enable')} label=${p.enabled ? 'Disable' : 'Enable'} onChange=${(on) => onToggle(p, on)} /></td>
      <td class="right-cell">${can('packs.delete') && html`<button class="btn ghost sm icon-only danger-hover" title="Delete" aria-label=${'Delete ' + title(p)} onClick=${() => onDelete(p)}><${Icon} name="trash" size=${16} /></button>`}</td>
    </tr>`)}</tbody>
  </table></div>`
}

export function Packs () {
  const can = useCan()
  const [data, error, reload, loading] = useLoad(() => api('packs'), [])
  const [recent, , reloadRecent] = useLoad(() => api('events?size=10&kind=' + FEED_KINDS.join(',')), [])
  const [feed, setFeed] = useState([])
  const [busy, setBusy] = useState(null)
  const [del, setDel] = useState(null)
  const [sel, setSel] = useState(() => new Set())
  const [bulk, setBulk] = useState(false) // the "Delete selected" confirmation is open
  const [deleting, setDeleting] = useState(false)
  useEffect(() => { if (recent) setFeed(recent.list) }, [recent])
  const later = useDebounced(reload, 300)
  useEvents((e) => {
    if (e.resync) { reload(); reloadRecent(); return }
    if (!PACK_KINDS.includes(e.kind)) return
    if (FEED_KINDS.includes(e.kind)) setFeed((f) => [e, ...f].slice(0, 10))
    later()
  })
  useTick(15000)
  const toggle = async (p, on) => {
    setBusy(p.id)
    try { const r = await api(`packs/${p.id}/${on ? 'enable' : 'disable'}`, { method: 'POST' }); toast(r.text); reload() } catch (err) { toast(err.message, 'err') }
    setBusy(null)
  }
  const makeDefault = async (p) => {
    try { const r = await api(`packs/${p.id}/default`, { method: 'POST' }); toast(r.text); reload() } catch (err) { toast(err.message, 'err') }
  }
  const remove = async () => {
    const p = del
    setDel(null)
    try { const r = await api(`packs/${p.id}/delete`, { method: 'POST' }); toast(r.text); reload() } catch (err) { toast(err.message, 'err') }
  }
  const all = data ? [...data.server, ...data.players] : []
  const picked = all.filter((p) => sel.has(p.id)) // packs gone meanwhile drop out of the count
  const onSel = (ids, on) => setSel((old) => {
    const n = new Set(old)
    for (const id of ids) on ? n.add(id) : n.delete(id)
    return n
  })
  /** One request per pack, so the server's own rules apply to each; what fails stays selected. */
  const removeMany = async () => {
    const list = [...picked].sort((a, b) => !!b.extends - !!a.extends) // media packs first: a game they need is not deleted
    setBulk(false)
    setDeleting(true)
    const failed = []
    for (const p of list) {
      try { await api(`packs/${p.id}/delete`, { method: 'POST' }) } catch (err) { failed.push([p, err.message]) }
    }
    setDeleting(false)
    setSel(new Set(failed.map(([p]) => p.id)))
    const done = `Deleted ${list.length - failed.length} of ${list.length} pack${list.length === 1 ? '' : 's'}`
    if (failed.length) toast(`${done}. Not deleted: ${failed.map(([p, why]) => `${title(p)} ${p.version} (${why})`).join('; ')}`, 'err')
    else toast(done)
    reload()
  }
  const s = data && data.stats
  return html`<div class="page">
    <header class="page-head"><h1>Games</h1><span class="muted">Game packs (.cardpack): what the server offers and what players uploaded · updates live</span></header>
    <${ErrorBox} error=${error} onRetry=${reload} />
    ${s ? html`<div class="tiles">
      <div class="tile accent"><span class="tile-label">Server packs</span><span class="tile-value">${num(s.server)}</span><span class="tile-sub">${s.enabled} enabled · offered to every player</span></div>
      <div class="tile"><span class="tile-label">Players' packs</span><span class="tile-value">${num(s.players)}</span><span class="tile-sub">by ${s.uploaders} player${s.uploaders === 1 ? '' : 's'} · ${s.limits.per_player} each at most</span></div>
      <div class="tile"><span class="tile-label">Games played</span><span class="tile-value">${num(s.games || 0)}</span><span class="tile-sub">${num(s.live || 0)} live now · default: ${defaultName(data)}</span></div>
      <div class="tile"><span class="tile-label">Stored</span><span class="tile-value">${bytes(s.bytes)}</span><span class="tile-sub" title=${s.storage}>${s.files} file${s.files === 1 ? '' : 's'} · ${num(s.downloads)} downloads · ${s.storage}</span></div>
    </div>` : html`<div class="tiles">${[0, 1, 2, 3].map(() => html`<div class="tile skel-tile"></div>`)}</div>`}
    ${can('packs.upload') && html`<${DropZone} limit=${s ? s.limits.server : 0} onDone=${reload} />`}
    ${all.length > 0 && can('packs.delete') && html`<div class="pick-bar">
      <label class="check"><${Pick} list=${all} sel=${sel} onSel=${onSel} label="Select all packs" />Select all</label>
      <span class="muted small">${picked.length ? `${picked.length} of ${all.length} selected` : 'Nothing selected'}</span>
      ${picked.length > 0 && html`<button class="btn ghost sm" onClick=${() => setSel(new Set())}>Clear</button>`}
      <button class="btn danger sm" disabled=${!picked.length || deleting} onClick=${() => setBulk(true)}>
        <${Icon} name="trash" size=${15} />${deleting ? 'Deleting…' : `Delete selected${picked.length ? ' (' + picked.length + ')' : ''}`}</button>
    </div>`}
    <${Card} title=${`Server packs${data ? ' (' + data.server.length + ')' : ''}`} pad=${false} cls=${loading ? 'loading' : ''}
      actions=${html`<span class="muted small">Only server packs go to the queues · the starred one is the default game</span>`}>
      ${data && html`<${PackTable} list=${data.server} busy=${busy} sel=${sel} onSel=${onSel} onToggle=${toggle} onDelete=${setDel} onDefault=${makeDefault} />`}
    </${Card}>
    <${Card} title=${`Players' packs${data ? ' (' + data.players.length + ')' : ''}`} pad=${false} cls=${loading ? 'loading' : ''}
      actions=${html`<span class="muted small">For friendly games with friends; ${s ? bytes(s.limits.player) : '1 GiB'} each · off = not shared</span>`}>
      ${data && html`<${PackTable} list=${data.players} players busy=${busy} sel=${sel} onSel=${onSel} onToggle=${toggle} onDelete=${setDel} />`}
    </${Card}>
    <${Card} title="Pack activity" pad=${false} actions=${html`<a class="btn ghost sm" href=${'#/events?kind=' + PACK_KINDS.join(',')}>All, with downloads</a>`}>
      ${feed.length ? html`<ul class="feed">${feed.map((e) => html`<${FeedRow} key=${e.id} e=${e} />`)}</ul>` : html`<${Empty}>Nothing yet</${Empty}>`}
    </${Card}>
    ${del && html`<${Confirm} title=${`Delete ${title(del)} ${del.version}?`} kind="danger" button="Delete" onClose=${() => setDel(null)} onYes=${remove}
      text=${del.owner
        ? `This is ${del.owner.user}'s pack. It goes from the server and from their list; games that have it keep their copy.`
        : 'Players will no longer get it from this server; games that have it keep their copy. Bundled packs are not installed again.'} />`}
    ${bulk && html`<${Modal} title=${`Delete ${picked.length} pack${picked.length === 1 ? '' : 's'}?`} onClose=${() => setBulk(false)}>
      <ul class="del-list">${picked.map((p) => html`<li key=${p.id}><b>${title(p)}</b> <span class="ver">${p.version}</span>
        <span class="muted small">${p.owner ? p.owner.user + "'s pack" : 'server pack'}${p.default ? ' · the default game' : ''}</span></li>`)}</ul>
      <p>Players will no longer get them from this server${picked.some((p) => p.owner) ? "; players' packs go from their lists too" : ''}. Games that have them keep their copy. Bundled packs are not installed again.</p>
      <div class="form-actions"><button class="btn ghost" onClick=${() => setBulk(false)}>Cancel</button><button class="btn danger" onClick=${removeMany} autofocus>Delete ${picked.length}</button></div>
    </${Modal}>`}
  </div>`
}
