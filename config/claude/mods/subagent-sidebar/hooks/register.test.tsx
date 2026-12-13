import { expect, test } from 'claude-code/testing'
declare const setTimeout: (fn: () => void, ms: number) => unknown

const PANE = { plugin: 'subagent-sidebar', component: 'Pane', requestId: 'subagents', surface: 'terminal',
  props: { title: 'Subagents', isFocused: false, bodyColumns: 40, placement: 'dock', scroll: { offset: 0, bodyRows: 20 }, view: {} } } as const
const agent = (taskStatus: string) => ({ id: 'a1', kind: 'local_agent', description: 'Fix bug', type: 'general-purpose', taskStatus, startTime: Date.now() - 134000 })

test('start shows an entry, stop moves it to finished', async ($, on) => {
  let list: any[] = []
  on('command.register', () => ({ value: { command: 'subagents' } }))
  on('ui.open', () => ({ value: { isPlaced: true } }))
  on('session.start', (_, e) => ({ cwd: e.cwd }))
  // Stands for the engine's 1s timer: each answer is one period, running the poll.
  on('clock.every', async () => { await new Promise(r => setTimeout(r, 200)); return { value: undefined } })
  on('agent.list', () => ({ value: list }))
  await $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })

  let ui = await $.ui.mount(PANE)
  expect((await ui.find({ type: 'Text', text: /No subagents/ }))?.text).toBe('No subagents running')
  await ui.unmount()

  list = [agent('running')]
  await new Promise(r => setTimeout(r, 700))
  ui = await $.ui.mount(PANE)
  expect((await ui.find({ type: 'Text', text: /general-purpose/ }))?.text).toMatch(/2m 1\ds/)
  await ui.unmount()

  list = [agent('completed')]
  await new Promise(r => setTimeout(r, 700))
  ui = await $.ui.mount(PANE)
  expect((await ui.find({ type: 'Text', text: /completed Fix bug/ }))?.text).toMatch(/completed Fix bug \(/)
  await ui.unmount()
})
