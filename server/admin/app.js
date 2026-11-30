// The admin panel: the shell (navigation, theme, the live feed) and the router.

import { render } from 'preact'
import { useState, useEffect, useRef } from 'preact/hooks'
import { api, setCsrf, onUnauthorized, BASE } from './api.js'
import { html, bus, LiveContext, MeContext, useRoute, Icon, Toasts, toast, canOf } from './ui.js'
import { Login } from './login.js'
import { Dashboard } from './dashboard.js'
import { Events } from './events.js'
import { Accounts, AccountPage } from './accounts.js'
import { Games, GamePage } from './games.js'
import { Messages, Chats } from './messages.js'
import { Packs } from './packs.js'
import { Bots } from './bots.js'
import { Settings, InviteKeys } from './settings.js'
import { Tournaments, TournamentPage } from './tournaments.js'
import { Ladder } from './ladder.js'
import { VersionTag, ReplayDock } from './extra.js'
import { Stats } from './stats.js'
import { Subservers, Limits, Claim } from './subservers.js'
import { Roles } from './roles.js'
import { Audit } from './audit.js'
import { Reports, ReportPage, useReportCounts } from './reports.js'

// (path, label, icon, the permission that shows it)
const NAV = [
  ['', 'Dashboard', 'dashboard', 'dashboard.view'],
  ['events', 'Event log', 'events', 'server.view'],
  ['games', 'Matches', 'games', 'replays.view'],
  ['stats', 'Statistics', 'stats', 'stats.view'],
  ['tournaments', 'Tournaments', 'tournaments', 'tournaments.view'],
  ['ladder', 'Ladder', 'star', 'players.view'],
  ['packs', 'Games', 'packs', 'packs.view'],
  ['bots', 'Bots', 'bots', 'bots.view'],
  ['accounts', 'Accounts', 'accounts', 'players.view'],
  ['invites', 'Invite keys', 'key', 'invites.view'],
  ['messages', 'Messages', 'messages', 'chats.view'],
  ['chats', 'Chats', 'messages', 'chats.view'],
  ['reports', 'Problem reports', 'report', 'reports.view'],
  ['settings', 'Settings', 'settings', 'settings.view'],
  ['roles', 'Roles', 'roles', 'roles.view'],
  ['audit', 'Audit log', 'audit', 'audit.view'],
  ['subservers', 'Servers', 'live', 'subservers.view'],
  ['limits', 'Limits', 'stats', 'limits.view']
]

// --- theme: system (default), light or dark; remembered -------------------------------

function useTheme () {
  const [theme, set] = useState(() => { try { return localStorage.getItem('chs-theme') || 'system' } catch (e) { return 'system' } })
  useEffect(() => {
    const root = document.documentElement
    if (theme === 'system') delete root.dataset.theme
    else root.dataset.theme = theme
    try { localStorage.setItem('chs-theme', theme) } catch (e) { /* private mode */ }
  }, [theme])
  return [theme, set]
}

function ThemeSwitch () {
  const [theme, set] = useTheme()
  return html`<div class="seg" role="radiogroup" aria-label="Theme">
    ${[['system', 'System'], ['light', 'Light'], ['dark', 'Dark']].map(([k, label]) => html`
      <button role="radio" aria-checked=${theme === k} class=${theme === k ? 'on' : ''} title=${label} onClick=${() => set(k)}>
        <${Icon} name=${k === 'system' ? 'system' : k === 'light' ? 'sun' : 'moon'} size=${15} /></button>`)}
  </div>`
}

// --- the live feed: /admin/ws, reconnecting ------------------------------------------

function useFeed (me) {
  const [live, setLive] = useState({ online: [], queue: [], games: [] })
  const [conn, setConn] = useState('connecting')
  const wsRef = useRef(null)
  useEffect(() => {
    if (!me) return
    if (!canOf(me)('dashboard.view')) { setConn('offline'); return } // (the feed needs it)
    let closed = false
    let delay = 500
    let timer = 0
    const open = () => {
      setConn('connecting')
      const ws = new WebSocket((location.protocol === 'https:' ? 'wss://' : 'ws://') + location.host + BASE + '/ws')
      wsRef.current = ws
      let hello = false
      ws.onmessage = (m) => {
        const v = JSON.parse(m.data)
        if (v.t === 'hello') {
          hello = true
          delay = 500
          setConn('live')
          setLive(v.live)
          bus.emit({ resync: true })
        } else if (v.t === 'live') setLive(v.live)
        else if (v.t === 'event') bus.emit(v.e)
        else if (v.t === 'resync') bus.emit({ resync: true })
        else if (v.t === 'pack_stage') dispatchEvent(new CustomEvent('pack_stage', { detail: v }))  // (an upload's stage: packs.js)
      }
      ws.onclose = () => {
        if (closed) return
        setConn('offline')
        // Refused before hello: maybe the session is gone.
        if (!hello) api('me').catch(() => {})
        timer = setTimeout(open, delay)
        delay = Math.min(delay * 2, 10000)
      }
    }
    open()
    return () => { closed = true; clearTimeout(timer); wsRef.current && wsRef.current.close() }
  }, [me])
  return { live, conn }
}

// --- the shell ------------------------------------------------------------------------------

function Shell ({ me, onLogout }) {
  const route = useRoute()
  const feed = useFeed(me)
  const reports = useReportCounts()
  const [top] = route.path
  const qkey = JSON.stringify(route.query)
  const can = canOf(me)
  const nav = NAV.filter((n) => can(n[3]))
  const need = (NAV.find((n) => n[0] === (top || '')) || [])[3]
  let page
  // a page one lacks: the first one he has (none: just the shell)
  if (need && !can(need)) page = nav.length ? html`<${Redirect} to=${nav[0][0]} />` : html`<div class="page"><h1>Nothing to show</h1><p class="muted">You have no permission to view any page here.</p></div>`
  else switch (top) {
    case undefined: page = html`<${Dashboard} />`; break
    case 'events': page = html`<${Events} query=${route.query} key=${qkey} />`; break
    case 'games': page = route.path[1] ? html`<${GamePage} id=${route.path[1]} key=${route.path[1]} />` : html`<${Games} query=${route.query} key=${qkey} />`; break
    case 'accounts': page = route.path[1] ? html`<${AccountPage} id=${route.path[1]} key=${route.path[1]} />` : html`<${Accounts} query=${route.query} key=${qkey} />`; break
    case 'tournaments': page = route.path[1] ? html`<${TournamentPage} id=${route.path[1]} key=${route.path[1]} />` : html`<${Tournaments} query=${route.query} key=${qkey} />`; break
    case 'stats': page = html`<${Stats} query=${route.query} />`; break
    case 'ladder': page = html`<${Ladder} />`; break
    case 'packs': page = html`<${Packs} />`; break
    case 'bots': page = html`<${Bots} />`; break
    case 'invites': page = html`<${InviteKeys} />`; break
    case 'settings': page = html`<${Settings} />`; break
    case 'subservers': page = html`<${Subservers} />`; break
    case 'limits': page = html`<${Limits} />`; break
    case 'chats': page = html`<${Chats} channel=${route.path[1]} />`; break
    case 'reports': page = route.path[1] ? html`<${ReportPage} id=${route.path[1]} key=${route.path[1]} />` : html`<${Reports} query=${route.query} key=${qkey} />`; break
    case 'messages': page = html`<${Messages} a=${route.path[1]} b=${route.path[2]} query=${route.query} />`; break
    case 'roles': page = html`<${Roles} />`; break
    case 'audit': page = html`<${Audit} query=${route.query} key=${qkey} />`; break
    default: page = html`<div class="page"><h1>Not found</h1><p><a href="#/">Back to the dashboard</a></p></div>`
  }
  const counts = { '': null, games: feed.live.games.length || null, accounts: feed.live.online.length || null, reports: reports.new + reports.answers || null }
  return html`<${MeContext.Provider} value=${me}><${LiveContext.Provider} value=${feed}>
    <div class="shell">
      <aside class="side">
        <a class="brand" href="#/"><span class="logo">◆</span><span><b>Classic HS</b><small>server admin</small></span></a>
        <nav>
          ${nav.map(([p, label, icon]) => html`<a href=${'#/' + p} class=${(top || '') === p ? 'on' : ''}>
            <${Icon} name=${icon} /><span>${label}</span>${counts[p] ? html`<em class="count">${counts[p]}</em>` : ''}</a>`)}
        </nav>
        <div class="side-foot">
          <div class=${'conn ' + feed.conn} title="The live feed (/admin/ws)"><i></i>${feed.conn === 'live' ? 'Live' : feed.conn === 'connecting' ? 'Connecting…' : 'Reconnecting…'}</div>
          <${ThemeSwitch} />
          <div class="whoami">
            <span><b>${me.user}</b><small>${me.role === 'super' ? 'superuser' : 'admin'}</small></span>
            <button class="btn ghost icon-only" title="Log out" aria-label="Log out" onClick=${onLogout}><${Icon} name="logout" /></button>
          </div>
        </div>
      </aside>
      <main class="main">${page}</main>
    </div>
    <${VersionTag} /><${ReplayDock} />
    <${Toasts} />
  </${LiveContext.Provider}></${MeContext.Provider}>`
}

function Redirect ({ to }) {
  useEffect(() => { location.replace('#/' + to) }, [to])
  return null
}

function App () {
  const [me, setMe] = useState(undefined) // undefined = checking, null = logged out
  useEffect(() => {
    onUnauthorized(() => setMe(null))
    api('me').then((m) => { setCsrf(m.csrf); setMe(m) }, () => setMe(null))
  }, [])
  // an admin invite's link (#/claim?key=…), logged in or not
  if (location.hash.startsWith('#/claim')) return html`<${Claim} />`
  if (me === undefined) return html`<div class="boot"><span class="logo pulse">◆</span></div>`
  // (the login's answer has no permissions: then /me)
  if (!me) return html`<${Login} onIn=${(m) => { setCsrf(m.csrf); api('me').then(setMe, () => setMe(null)) }} />`
  const logout = async () => {
    try { await api('logout', { method: 'POST' }) } catch (e) { toast(e.message, 'err') }
    setCsrf('')
    setMe(null)
  }
  return html`<${Shell} me=${me} onLogout=${logout} />`
}

render(html`<${App} />`, document.getElementById('app'))
