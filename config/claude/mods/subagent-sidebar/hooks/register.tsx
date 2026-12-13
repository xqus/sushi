import { atom, read, update } from 'claude-code'
import type { Register } from 'claude-code'

import type { Finished, Nav, Running, Snapshot } from '../types'
import {
  bodyLines, buildCard, buildDone, buildFooter, buildHeader, describeCall, emptyState,
  fit, fmt, logoFrame, outcomeText, pushTail, styleOf, tailWindow,
} from './table'
import type { Line } from './table'

const PANE = 'subagents'
const KEEP = 5 // finished entries shown
const TICK_MS = 250 // animation clock: 4 fps while anything runs
const IDLE_EVERY = 8 // idle: poll and redraw only every 2 s
const MAX_AGENTS = 30 // agents whose activity / result we remember
const MAX_RESULT = 4000 // characters of a final result kept

const snapshot = atom(
  { plugin: 'subagent-sidebar', key: 'snapshot' } as const,
  { now: 0, frame: 0, total: 0, running: [], finished: [] } as Snapshot,
  { shape: 'snapshot-2' },
)
const nav = atom(
  { plugin: 'subagent-sidebar', key: 'nav' } as const,
  { view: 'list', sel: '', detailId: '', scroll: 0, confirm: false, note: '' } as Nav,
  { shape: 'nav-1' },
)

// Subagents the last poll saw running; whatever vanishes from the engine's
// list or stops running is moved to "finished" with its outcome.
let seen = new Map<string, Running>()
let nextSlot = 0 // hands each new subagent its logo style and colour in turn
let tick = 0
// Bounded memory of what each subagent did (fed by tool.call / agent.report
// hooks; the engine offers no transcript accessor to plugins).
const activity = new Map<string, string[]>()
const results = new Map<string, string>()
const lastKnown = new Map<string, Running | Finished>()

// Drop the oldest entries so a map never holds more than MAX_AGENTS ids.
function cap<V>(m: Map<string, V>) {
  while (m.size > MAX_AGENTS) m.delete(m.keys().next().value as string)
}

async function poll($: any) {
  const now = Date.now()
  const agents: any[] = await $.agent.list()
  const live = new Map<string, Running>()
  const ended: Finished[] = []
  const status = new Map<string, string>()
  for (const a of agents) {
    if (a.kind !== 'local_agent') continue
    status.set(a.id, a.taskStatus)
    if (a.taskStatus === 'running' || a.taskStatus === 'pending') {
      // Keep the slot a subagent got when first seen: its look never changes.
      const slot = seen.get(a.id)?.slot ?? nextSlot++
      const act = activity.get(a.id)
      const doing = act?.[act.length - 1] ?? (a.label ? String(a.label) : undefined)
      live.set(a.id, { id: a.id, description: a.description || a.label || '?', type: a.type, startTime: a.startTime, slot, doing })
    }
  }
  for (const [id, r] of seen) {
    if (live.has(id)) continue
    // Gone from the list (task dropped) counts as finished.
    ended.push({ ...r, outcome: status.get(id) ?? 'completed', endTime: now })
  }
  // Idle and nothing changed: skip the write, so the pane redraws only every 2 s.
  const changed = ended.length > 0 || live.size !== seen.size || [...live.keys()].some(k => !seen.has(k))
  seen = live
  for (const r of live.values()) lastKnown.set(r.id, r)
  for (const f of ended) lastKnown.set(f.id, f)
  cap(lastKnown)
  if (!changed && live.size === 0 && tick % IDLE_EVERY !== 0) return
  await update($, snapshot, s => ({
    now,
    frame: tick,
    total: s.total + ended.length,
    running: [...live.values()].sort((a, b) => b.startTime - a.startTime),
    finished: [...ended, ...s.finished].slice(0, KEEP),
  }))
}

// Animation clock tick (4 per second): always asks the engine (cheap, so a new
// subagent shows up within 250 ms); redraws every tick while something runs,
// and idle only on a change or every IDLE_EVERY ticks (the calm logo).
async function onTick($: any) {
  tick++
  await poll($)
}

// --- Navigation ------------------------------------------------------------
const order = (s: Snapshot): string[] => [...s.running.map(r => r.id), ...s.finished.map(f => f.id)]

async function open($: any, id: string) {
  await update($, nav, (): Nav => ({ view: 'detail', sel: id, detailId: id, scroll: 0, confirm: false, note: '' }))
}
async function back($: any) {
  await update($, nav, (n): Nav => ({ ...n, view: 'list', scroll: 0, confirm: false, note: '' }))
}
async function patch($: any, p: Partial<Nav>) {
  await update($, nav, n => ({ ...n, ...p }))
}
// Stop needs two steps: the first press arms it, "Yes, stop" runs it.
async function stopAgent($: any, id: string) {
  try {
    const r = await $.agent.call({ tool: 'TaskStop', input: { task_id: id } })
    await patch($, { confirm: false, note: r?.deny ? `Stop refused: ${r.deny}` : 'Stop requested.' })
  } catch (err) {
    await patch($, { confirm: false, note: 'Stop failed.' })
  }
}
async function sendMessage($: any, id: string, text: string) {
  if (!text.trim()) return
  try {
    const r = await $.session.send({ to: { agentId: id }, text: text.slice(0, 2000) })
    await patch($, { note: r?.deny ? `Not sent: ${r.deny}` : 'Message sent.' })
  } catch (err) {
    await patch($, { note: 'Send failed.' })
  }
}
async function viewTranscript($: any, id: string) {
  const r = await $.ui.view({ agentId: id })
  if (r?.deny) await patch($, { note: `Cannot open: ${r.deny}` })
}

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    await $.command.register({ name: 'subagents', description: 'Open the running-subagents sidebar' })
    void $.ui.open({ id: PANE, title: 'Subagents' })
    $.clock.every(TICK_MS, () => onTick($))
    return next(e)
  })

  on('command.run', { command: 'subagents' }, async $ => {
    await $.ui.open({ id: PANE, title: 'Subagents', focus: true })
    return { text: 'Subagents pane opened (focused: Up/Down, Enter, Esc).' }
  })

  // What a subagent does, as it does it: one bounded line per tool call.
  on('tool.call', async ($, e, next) => {
    const id = (e as any).agentId as string | undefined
    if (id) {
      activity.set(id, pushTail(activity.get(id) ?? [], describeCall(e as any)))
      cap(activity)
    }
    return next(e)
  })

  // A subagent's final report: kept (bounded) for the detail view.
  on('agent.report', async ($, e, next) => {
    results.set(e.agentId, `${e.status}\n${String(e.text ?? '').slice(0, MAX_RESULT)}`)
    cap(results)
    return next(e)
  })

  // Keys while the pane has the focus (click it, or /subagents).
  on('ui.key', { component: 'Pane', requestId: PANE }, async ($, e, next) => {
    const s = await read($, snapshot)
    const n = await read($, nav)
    const k = e.key
    if (n.view === 'list') {
      const ids = order(s)
      const i = ids.indexOf(n.sel)
      if (k === 'down' || k === 'j') await patch($, { sel: ids[Math.min(ids.length - 1, i + 1)] ?? '' })
      else if (k === 'up' || k === 'k') await patch($, { sel: ids[Math.max(0, i - 1)] ?? '' })
      else if (k === 'return' && ids.includes(n.sel)) await open($, n.sel)
      else return next(e)
      return {}
    }
    if (k === 'escape' || k === 'backspace') await back($)
    else if (k === 'pageup') await patch($, { scroll: n.scroll + 10 })
    else if (k === 'pagedown') await patch($, { scroll: Math.max(0, n.scroll - 10) })
    else if (k === 'up') await patch($, { scroll: n.scroll + 1 })
    else if (k === 'down') await patch($, { scroll: Math.max(0, n.scroll - 1) })
    else if (k === 'home') await patch($, { scroll: 1e6 })
    else if (k === 'end') await patch($, { scroll: 0 })
    else return next(e)
    return {}
  })

  on('ui.render', { component: 'Pane', requestId: PANE }, async ($, e) => {
    const { Box, Text, Button, Input } = $.ui.resolve(e)
    const s = await read($, snapshot)
    const n = await read($, nav)
    const cols = Math.max(1, (e.props?.bodyColumns ?? 40) - 1) // one column for the focus bar
    const rows = e.props?.scroll?.bodyRows ?? e.viewport?.rows ?? 24

    const draw = (lines: Line[]) =>
      lines.map(line => (
        <Text>
          {line.map(c => (
            <Text color={c.color} dimColor={c.dim} bold={c.bold}>{c.t}</Text>
          ))}
        </Text>
      ))

    // ---- Detail view: only the chosen subagent ----
    if (n.view === 'detail') {
      const live = s.running.find(r => r.id === n.detailId)
      const done = s.finished.find(f => f.id === n.detailId)
      const known = live ?? done ?? lastKnown.get(n.detailId)
      if (!known) {
        return (
          <Box flexDirection="column">
            <Button key="back" onPress={() => back($)}>← Back</Button>
            <Text dimColor>No longer available</Text>
          </Box>
        )
      }
      const isLive = !!live
      const fin = 'outcome' in known ? (known as Finished) : undefined
      const { color } = styleOf(known.slot)
      const gone = !live && !done
      const state = isLive ? '● running' : fin ? outcomeText(fin.outcome) : '… unknown'
      const time = fmt((fin ? fin.endTime : s.now) - known.startTime)
      const res = results.get(known.id)
      const all = bodyLines(activity.get(known.id) ?? [], res ? res.split('\n').slice(1).join('\n') : undefined)
      const win = tailWindow(all, Math.max(3, rows - 9), n.scroll)
      return (
        <Box flexDirection="column">
          <Box flexDirection="row">
            <Button key="back" hotkey="b" onPress={() => back($)}>← Back</Button>
            <Text> </Text>
            <Text color={color} bold>{logoFrame(known.slot, s.frame)} {fit(known.description, Math.max(1, cols - 12)).trimEnd()}</Text>
          </Box>
          <Text color={color}>{fit(`${known.type} · ${state} · ${time}`, cols)}</Text>
          {!isLive && (
            <Text color={color} bold>{fit(`${fin ? outcomeText(fin.outcome) : 'ended'} after ${time}${gone ? ' · no longer available' : ''}`, cols)}</Text>
          )}
          <Text dimColor>{'─'.repeat(cols)}</Text>
          {win.lines.length === 0 && <Text dimColor>No activity captured yet.</Text>}
          {win.lines.map(l => <Text dimColor={!l.startsWith('──')}>{fit(l, cols).trimEnd()}</Text>)}
          <Text dimColor>{'─'.repeat(cols)}</Text>
          {n.note !== '' && <Text color={color}>{fit(n.note, cols)}</Text>}
          <Box flexDirection="row">
            {isLive && !n.confirm && <Button key="stop" hotkey="s" onPress={() => patch($, { confirm: true })}>Stop</Button>}
            {isLive && n.confirm && <Button key="stop-yes" variant="primary" onPress={() => stopAgent($, known.id)}>Really stop?</Button>}
            {isLive && n.confirm && <Button key="stop-no" onPress={() => patch($, { confirm: false })}>No</Button>}
            <Text> </Text>
            <Button key="transcript" hotkey="t" onPress={() => viewTranscript($, known.id)}>Full transcript</Button>
          </Box>
          {isLive && (
            <Input key="msg" label="Message" placeholder="send to this subagent" submitLabel="Send"
              onSubmit={(v: string) => sendMessage($, known.id, v)} />
          )}
        </Box>
      )
    }

    // ---- List view: one card per running subagent ----
    const out: any[] = [...draw(buildHeader(s, cols))]
    if (s.running.length === 0) out.push(...draw(emptyState(s, cols)))
    for (const r of s.running) {
      out.push(
        <Button key={'card:' + r.id} plain onPress={() => open($, r.id)}>
          <Box flexDirection="column">{draw(buildCard(r, s.now, s.frame, cols, n.sel === r.id))}</Box>
        </Button>,
      )
    }
    if (s.finished.length > 0) {
      out.push(<Text dimColor>{fit('Recently finished', cols)}</Text>)
      for (const f of s.finished) {
        out.push(
          <Button key={'done:' + f.id} plain onPress={() => open($, f.id)}>
            <Box flexDirection="column">{draw(buildDone(f, cols, n.sel === f.id))}</Box>
          </Button>,
        )
      }
    }
    out.push(...draw(buildFooter(s, cols)))
    return <Box flexDirection="column">{out}</Box>
  })
}
