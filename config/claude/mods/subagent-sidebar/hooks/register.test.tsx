import { expect, test } from 'claude-code/testing'
import { LOGOS, PALETTE, buildCard, buildDone, logoFrame, pushTail, styleOf, tailWindow, bodyLines, width, TAIL } from './table'

declare const setTimeout: (fn: (...a: any[]) => void, ms: number) => unknown

const PANE = { plugin: 'subagent-sidebar', component: 'Pane', requestId: 'subagents', surface: 'terminal',
  props: { title: 'Subagents', isFocused: false, bodyColumns: 100, placement: 'dock', scroll: { offset: 0, bodyRows: 30 }, view: {} } } as const
const agent = (taskStatus: string, id = 'a1', description = 'Fix bug') =>
  ({ id, kind: 'local_agent', description, type: 'general-purpose', taskStatus, startTime: Date.now() - 134000 })
const run = (id: string, slot: number, description = 'Fix the flaky login test') =>
  ({ id, description, type: 'general-purpose', startTime: 0, slot, doing: 'Bash: npm test' })
const flat = (lines: { t: string }[][]) => lines.map(l => l.map(c => c.t).join(''))
const wait = (ms: number) => new Promise(r => setTimeout(r, ms))

test('frames cycle with the clock, in every style', () => {
  for (let slot = 0; slot < LOGOS.length; slot++) {
    expect(new Set(LOGOS[slot]!.frames.map((_, f) => logoFrame(slot, f))).size).toBeGreaterThan(2)
    expect(logoFrame(slot, 1)).not.toBe(logoFrame(slot, 0))
  }
  expect(LOGOS.length).toBeGreaterThanOrEqual(5)
})

test('style and colour are stable and distinct for the first agents', () => {
  expect(new Set(PALETTE.map((_, i) => styleOf(i).color)).size).toBe(PALETTE.length)
  expect(new Set(LOGOS.map((_, i) => styleOf(i).logo.name)).size).toBe(LOGOS.length)
  expect(styleOf(3)).toEqual(styleOf(3))
  expect(styleOf(PALETTE.length).color).toBe(styleOf(0).color)
})

test('cards fit wide, medium and narrow panes', () => {
  const odd = 'multi\nline  日本語の説明がとても長い 🚀 ' + 'x'.repeat(200)
  for (const cols of [100, 44, 30, 20, 12, 5]) {
    for (const sel of [false, true]) {
      const lines = flat(buildCard(run('a', 0, odd), 134000, 3, cols, sel))
      for (const l of lines) { expect(width(l)).toBeLessThanOrEqual(cols); expect(l.includes('\n')).toBe(false) }
    }
  }
  const wide = flat(buildCard(run('a', 0), 134000, 0, 100, false)).join('\n')
  expect(wide).toMatch(/Type/); expect(wide).toMatch(/Elapsed\s+2m 14s/); expect(wide).toMatch(/Doing/)
  expect(flat(buildCard(run('a', 0), 134000, 0, 24, false)).join('\n')).not.toMatch(/Type/)
  expect(buildCard(run('a', 0), 0, 0, 40, true)[0]![0]!.t).toMatch(/^╔═*╗$/) // selected: double line
  expect(buildCard(run('a', 0), 0, 0, 40, false)[0]![0]!.color).toBe(styleOf(0).color)
})

test('finished cards collapse to one dim line with an outcome icon', () => {
  for (const [outcome, icon] of [['completed', '✔'], ['failed', '✘'], ['killed', '⊘']] as const) {
    const lines = buildDone({ ...run('f', 1, 'Old task'), outcome, endTime: 65000 }, 60, false)
    expect(lines).toHaveLength(1)
    expect(flat(lines)[0]).toContain(icon)
    expect(flat(lines)[0]).toMatch(/1m 05s/)
    expect(lines[0]!.every(c => c.dim)).toBe(true)
    expect(width(flat(lines)[0]!)).toBeLessThanOrEqual(60)
  }
})

test('the activity tail is bounded and scrollable', () => {
  let list: string[] = []
  for (let i = 0; i < 1000; i++) list = pushTail(list, 'line ' + i + ' ' + 'y'.repeat(1000))
  expect(list).toHaveLength(TAIL)
  expect(list[list.length - 1]!.startsWith('line 999')).toBe(true)
  expect(Math.max(...list.map(l => l.length))).toBeLessThanOrEqual(300)
  const all = bodyLines(list, 'a\nb')
  expect(tailWindow(all, 10, 0).lines.at(-1)).toBe('b')
  expect(tailWindow(all, 10, 5).lines.at(-1)).not.toBe('b')
  expect(tailWindow(all, 10, 1e9).lines).toHaveLength(10)
})

function setup($: any, on: any, getList: () => any[]) {
  on('command.register', () => ({ value: { command: 'subagents' } }))
  on('ui.open', () => ({ value: { isPlaced: true } }))
  on('session.start', (_: any, e: any) => ({ cwd: e.cwd }))
  // Stands for the engine's timer: each answer is one period, running the tick.
  on('clock.every', async () => { await wait(100); return { value: undefined } })
  on('agent.list', () => ({ value: getList() }))
}

test('start shows a card, a click opens the detail, Esc/Back restore the list, finish shows the banner', async ($, on) => {
  let list: any[] = []
  setup($, on, () => list)
  await $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })

  let ui = await $.ui.mount(PANE)
  expect(await ui.find({ type: 'Text', text: /No subagents running/ })).toBeDefined()
  await ui.unmount()

  list = [agent('running', 'a1', 'Fix bug'), agent('running', 'a2', 'Other job')]
  await wait(700)
  ui = await $.ui.mount(PANE)
  expect(await ui.find({ type: 'Text', text: /Fix bug/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /Other job/ })).toBeDefined()

  // Click on the first card: the list is hidden, only that agent shows.
  await ui.press({ key: 'card:a1' })
  expect(await ui.find({ type: 'Text', text: /Fix bug/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /Other job/ })).toBeUndefined()
  expect(await ui.find({ key: 'back' })).toBeDefined()

  // Back restores both cards.
  await ui.press({ key: 'back' })
  expect(await ui.find({ type: 'Text', text: /Other job/ })).toBeDefined()
  await ui.press({ key: 'card:a1' })

  // Finish while open: the detail stays and shows the banner.
  list = [agent('completed', 'a1', 'Fix bug'), agent('running', 'a2', 'Other job')]
  await wait(500)
  expect(await ui.find({ type: 'Text', text: /✔ done after/ })).toBeDefined()
  expect(await ui.find({ key: 'stop' })).toBeUndefined()
  await ui.unmount()
})

test('a subagent that vanished from the engine does not crash the detail view', async ($, on) => {
  let list: any[] = Array.from({ length: 7 }, (_, i) => agent('running', 'v' + i, 'Job ' + i))
  setup($, on, () => list)
  await $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })
  await wait(500)
  const ui = await $.ui.mount(PANE)
  await ui.press({ key: 'card:v6' })
  list = [] // all seven end at once; only 5 stay in "recently finished"
  await wait(500)
  expect(await ui.find({ type: 'Text', text: /no longer available/ })).toBeDefined()
  expect(await ui.find({ type: 'Text', text: /Job 6/ })).toBeDefined()
  await ui.unmount()
})
