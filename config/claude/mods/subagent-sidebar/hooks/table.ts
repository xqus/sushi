// Pure helpers for the sidebar: logo styles, palette, width maths and the
// table layout. No engine calls here, so it is easy to unit test.
import type { Finished, Running } from '../types'

export type Snap = { now: number; frame: number; total: number; running: Running[]; finished: Finished[] }
export type { Running, Finished }
// One drawn run of text. A line is a list of cells, padded to the table width.
export type Cell = { t: string; color?: string; dim?: boolean; bold?: boolean }
export type Line = Cell[]

// --- Colours: hex reads well on dark and light terminals. The terminal
// downgrades hex itself where truecolor is missing (nearest ANSI colour).
export const PALETTE = [
  '#D97757', // Claude coral
  '#2BB5A8', // teal
  '#9B7BE8', // violet
  '#E5A530', // amber
  '#4DA3E8', // sky blue
  '#E5647E', // rose
  '#8DBF3F', // lime
]

// --- Logo styles: each is a frame list, drawn in a 3-cell column. Add a style
// by appending { name, frames }; frames may be 1-3 cells wide (padded).
export const LOGOS: { name: string; frames: string[] }[] = [
  { name: 'spin', frames: ['│', '╱', '─', '╲'] },                           // rotating spokes
  { name: 'pulse', frames: ['·', '✢', '✳', '✶', '✻', '✽', '✻', '✶', '✳', '✢'] }, // breathe in/out
  { name: 'shimmer', frames: ['✶✻✻', '✻✶✻', '✻✻✶', '✻✶✻'] },               // highlight sweeps across
  { name: 'orbit', frames: ['⠁', '⠈', '⠐', '⠠', '⢀', '⡀', '⠄', '⠂'] },     // dot circling
  { name: 'bloom', frames: ['·', '∘', '○', '◎', '◉', '●', '◉', '◎', '○', '∘'] }, // grow and fade
  { name: 'ripple', frames: ['▁', '▂', '▃', '▄', '▅', '▆', '▇', '█', '▇', '▆', '▅', '▄', '▃', '▂'] },
]
const LOGO_W = 3
const IDLE = ['✻', '✻', '✻', '✽', '✻', '✻', '✻', '✢'] // calm, very slow

// Stable look per slot: the first N agents get distinct colour and style.
export const styleOf = (slot: number) => ({
  logo: LOGOS[slot % LOGOS.length]!,
  color: PALETTE[slot % PALETTE.length]!,
})
export const logoFrame = (slot: number, frame: number): string =>
  styleOf(slot).logo.frames[(frame + slot) % styleOf(slot).logo.frames.length]!

// --- Width maths: count terminal cells, not UTF-16 units.
const cpWidth = (c: number): number =>
  c < 32 || (c >= 0x7f && c < 0xa0) || (c >= 0x300 && c <= 0x36f) || c === 0x200d || (c >= 0xfe00 && c <= 0xfe0f)
    ? 0
    : (c >= 0x1100 && c <= 0x115f) || (c >= 0x2e80 && c <= 0xa4cf) || (c >= 0xac00 && c <= 0xd7a3) ||
        (c >= 0xf900 && c <= 0xfaff) || (c >= 0xfe30 && c <= 0xfe6f) || (c >= 0xff00 && c <= 0xff60) ||
        (c >= 0xffe0 && c <= 0xffe6) || (c >= 0x1f300 && c <= 0x1faff)
      ? 2
      : 1
export const width = (s: string): number => {
  let w = 0
  for (const ch of s) w += cpWidth(ch.codePointAt(0)!)
  return w
}
// Collapse whitespace/control characters so one description is one line.
export const clean = (s: string): string => (s ?? '').replace(/[\u0000-\u001f\u007f-\u009f\s]+/g, ' ').trim()
// Cut to `w` cells with an ellipsis, then pad with spaces to exactly `w`.
export const fit = (s: string, w: number): string => {
  s = clean(s)
  if (w <= 0) return ''
  let out = ''
  let used = 0
  const full = width(s) <= w
  const room = full ? w : w - 1
  for (const ch of s) {
    const cw = cpWidth(ch.codePointAt(0)!)
    if (used + cw > room) break
    out += ch
    used += cw
  }
  if (!full) { out += '…'; used += 1 }
  return out + ' '.repeat(Math.max(0, w - used))
}

// 1m 05s style duration.
export const fmt = (ms: number): string => {
  const s = Math.max(0, Math.floor(ms / 1000))
  const m = Math.floor(s / 60)
  const h = Math.floor(m / 60)
  const pad = (n: number) => String(n).padStart(2, '0')
  return h ? `${h}h ${pad(m % 60)}m` : m ? `${m}m ${pad(s % 60)}s` : `${s}s`
}

const ICON: Record<string, string> = { completed: '✔ done', failed: '✘ failed', killed: '⊘ killed' }
export const outcomeText = (o: string): string => ICON[o] ?? '✔ ' + o

// --- Cards: one small bordered table per subagent. `cols` is the width the
// card may use; no line is ever wider. `sel` draws a double-line border.
const dim = (t: string): Cell => ({ t, dim: true })

// Shortest useful label column, dropped when the card is too narrow for it.
const LABEL_W = 8

// A running subagent: title row (logo + description), then key/value rows.
export function buildCard(r: Running, now: number, frame: number, cols: number, sel: boolean): Line[] {
  const { color } = styleOf(r.slot)
  const [h, v, tl, tr, bl, br, ml, mr] = sel ? ['═', '║', '╔', '╗', '╚', '╝', '╠', '╣'] : ['─', '│', '┌', '┐', '└', '┘', '├', '┤']
  if (cols < 8) return [[{ t: fit(`${logoFrame(r.slot, frame)} ${r.description}`, cols), color, bold: sel }]]
  const iw = cols - 4 // inside the border and one space of padding each side
  const edge = (l: string, rr: string): Line => [{ t: l + h.repeat(cols - 2) + rr, color }]
  const row = (cells: Cell[]): Line => [{ t: v + ' ', color }, ...cells, { t: ' ' + v, color }]
  const logo = fit(logoFrame(r.slot, frame), LOGO_W)
  const title = row([{ t: logo, color }, { t: fit(r.description, iw - LOGO_W), color, bold: true }])
  const kv = (k: string, val: string, extra: Partial<Cell> = {}): Line =>
    iw >= LABEL_W + 6
      ? row([dim(fit(k, LABEL_W)), { t: fit(val, iw - LABEL_W), ...extra }])
      : row([{ t: fit(val, iw), ...extra }]) // too narrow: values only
  const rows: Line[] = []
  if (iw >= 22) rows.push(kv('Type', r.type)) // dropped first when narrow
  rows.push(kv('State', '● running', { color }))
  rows.push(kv('Elapsed', fmt(now - r.startTime), { bold: true }))
  if (r.doing) rows.push(kv('Doing', r.doing, { dim: true }))
  return [edge(tl, tr), title, edge(ml, mr), ...rows, edge(bl, br)]
}

// A finished subagent collapses to one dim line: mark, icon, task, duration.
export function buildDone(f: Finished, cols: number, sel: boolean): Line[] {
  const icon = outcomeText(f.outcome).split(' ')[0]!
  const dur = fmt(f.endTime - f.startTime)
  const mark = sel ? '▸ ' : '  '
  if (cols < 14) return [[{ t: fit(`${mark}${icon} ${f.description}`, cols), dim: true, bold: sel }]]
  const tw = cols - 2 - 2 - 8
  return [[{ t: mark + icon + ' ' + fit(f.description, tw) + ' ' + fit(dur, 7), dim: !sel, bold: sel }]]
}

// Header and footer lines. Counts animate with the pane's own frame.
export function buildHeader(s: Snap, cols: number): Line[] {
  const n = s.running.length
  const spin = n ? LOGOS[0]!.frames[s.frame % LOGOS[0]!.frames.length]! : IDLE[Math.floor(s.frame / 8) % IDLE.length]!
  const text = n ? `${spin} Subagents · ${n} running` : `${spin} Subagents · idle`
  return [[{ t: fit(text, cols), bold: true, color: PALETTE[0] }]]
}
export const buildFooter = (s: Snap, cols: number): Line[] => [
  [dim(fit(`${s.running.length} running, ${s.total} finished this session`, cols))],
]
export const emptyState = (s: Snap, cols: number): Line[] => [
  [{ t: fit(`${IDLE[Math.floor(s.frame / 8) % IDLE.length]!}  No subagents running`, cols), dim: true }],
]

// --- Detail view helpers (bounded: nothing here ever holds a whole transcript).
export const TAIL = 200 // activity lines kept per subagent
export const MAX_LINE = 300 // characters kept per activity line
export const MAX_RESULT_LINES = 40 // lines of a final result shown

// Bounded push: keeps the newest TAIL lines, each cut to MAX_LINE.
export function pushTail(list: string[], line: string): string[] {
  const l = clean(line)
  const out = list.length >= TAIL ? list.slice(list.length - TAIL + 1) : list.slice()
  out.push(l.length > MAX_LINE ? l.slice(0, MAX_LINE - 1) + '…' : l)
  return out
}

// The lines the body shows: activity, then the final result once there is one.
export function bodyLines(activity: string[], result: string | undefined): string[] {
  const out = activity.slice(-TAIL)
  if (result) {
    out.push('── result ──')
    const rl = result.split(/\r?\n/).slice(0, MAX_RESULT_LINES)
    for (const l of rl) out.push(l.length > MAX_LINE ? l.slice(0, MAX_LINE - 1) + '…' : l)
  }
  return out
}

// A window of `height` lines ending `scroll` lines above the newest (0 = follow).
export function tailWindow(all: string[], height: number, scroll: number): { lines: string[]; scroll: number } {
  const h = Math.max(1, height)
  const sc = Math.min(Math.max(0, scroll), Math.max(0, all.length - h))
  const end = all.length - sc
  return { lines: all.slice(Math.max(0, end - h), end), scroll: sc }
}

// Short, one-line description of a tool call for the activity feed.
export function describeCall(e: Record<string, any>): string {
  const keys = ['command', 'file_path', 'path', 'pattern', 'url', 'query', 'description', 'prompt']
  const k = keys.find(x => typeof e[x] === 'string' && e[x])
  return `${e.tool ?? 'tool'}${k ? ': ' + clean(String(e[k])) : ''}`.slice(0, MAX_LINE)
}
