export type Running = { id: string; description: string; type: string; startTime: number }
export type Finished = Running & { outcome: string; endTime: number }
export type Snapshot = { now: number; running: Running[]; finished: Finished[] }

declare module 'claude-code' {
  interface PluginState {
    'subagent-sidebar': { snapshot: Shaped<Snapshot> }
  }
}
