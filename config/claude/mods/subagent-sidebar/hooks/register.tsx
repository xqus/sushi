import { atom, read, update } from 'claude-code'
import type { Register } from 'claude-code'

import type { Finished, Running, Snapshot } from '../types'

const PANE = 'subagents'
const KEEP = 5 // finished entries remembered
const snapshot = atom(
  { plugin: 'subagent-sidebar', key: 'snapshot' } as const,
  { now: 0, running: [], finished: [] } as Snapshot,
  { shape: 'snapshot-1' },
)

// 1m 05s style duration.
export const fmt = (ms: number): string => {
  const s = Math.max(0, Math.floor(ms / 1000))
  const m = Math.floor(s / 60)
  const h = Math.floor(m / 60)
  const pad = (n: number) => String(n).padStart(2, '0')
  return h ? `${h}h ${pad(m % 60)}m` : m ? `${m}m ${pad(s % 60)}s` : `${s}s`
}

// Subagents the last poll saw running; whatever vanishes from the engine's
// list or stops running is moved to "finished" with its outcome.
let seen = new Map<string, Running>()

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
      live.set(a.id, { id: a.id, description: a.description || a.label, type: a.type, startTime: a.startTime })
    }
  }
  for (const [id, r] of seen) {
    if (live.has(id)) continue
    // Gone from the list (task dropped) counts as finished.
    ended.push({ ...r, outcome: status.get(id) ?? 'finished', endTime: now })
  }
  seen = live
  await update($, snapshot, s => ({
    now,
    running: [...live.values()].sort((a, b) => b.startTime - a.startTime),
    finished: [...ended, ...s.finished].slice(0, KEEP),
  }))
}

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    await $.command.register({ name: 'subagents', description: 'Open the running-subagents sidebar' })
    void $.ui.open({ id: PANE, title: 'Subagents' })
    // One poll a second keeps the elapsed times ticking and catches finishes.
    $.clock.every(1000, () => poll($))
    return next(e)
  })

  on('command.run', { command: 'subagents' }, async $ => {
    await $.ui.open({ id: PANE, title: 'Subagents' })
    return { text: 'Subagents pane opened.' }
  })

  on('ui.render', { component: 'Pane', requestId: PANE }, async ($, e) => {
    const { Box, Text } = $.ui.resolve(e)
    const s = await read($, snapshot)
    const now = s.now
    return (
      <Box flexDirection="column">
        {s.running.length === 0 && <Text dimColor>No subagents running</Text>}
        {s.running.map(r => (
          <Box flexDirection="column">
            <Text bold>{r.description}</Text>
            <Text>  {r.type} · {fmt(now - r.startTime)}</Text>
          </Box>
        ))}
        {s.finished.length > 0 && <Text dimColor>Recently finished</Text>}
        {s.finished.map(f => (
          <Text dimColor>{f.outcome} {f.description} ({fmt(f.endTime - f.startTime)})</Text>
        ))}
      </Box>
    )
  })
}
