export type Running = { id: string; description: string; type: string; startTime: number; slot: number; doing?: string }
export type Finished = Running & { outcome: string; endTime: number }
// frame: animation tick; total: subagents finished this session.
export type Snapshot = { now: number; frame: number; total: number; running: Running[]; finished: Finished[] }

// Navigation: which view, which card is highlighted, which agent is open.
export type Nav = { view: 'list' | 'detail'; sel: string; detailId: string; scroll: number; confirm: boolean; note: string }

declare module 'claude-code' {
  interface PluginState {
    'subagent-sidebar': { snapshot: Shaped<Snapshot>; nav: Shaped<Nav> }
  }
}
