# subagent-sidebar

A Claude Code mod that docks a "Subagents" pane beside the chat: one small
bordered card per running subagent, each with its own animated logo style and
colour, a live elapsed time and what it is doing right now. Click a card (or
select it with the keyboard) to open that subagent alone in the pane.

```
│ Subagents · 2 running                 <- animated logo + counts
╔══════════════════════════════════════╗   <- double line = keyboard selection
║ │  Fix flaky login test              ║   <- logo (spins) + task, in the agent's colour
╠══════════════════════════════════════╣
║ Type    general-purpose              ║   <- Type is dropped first on narrow panes
║ State   ● running                    ║
║ Elapsed 2m 14s                       ║   <- ticks live
║ Doing   Bash: npm test               ║   <- latest tool call
╚══════════════════════════════════════╝
┌──────────────────────────────────────┐
│ ✻  Survey API routes                 │
...
Recently finished                          <- last 5, dimmed, one line each
  ✔ Write release notes          1m 05s
2 running, 7 finished this session
```
Empty state: a calm slow logo and "No subagents running".

## Logos and colours
Six styles (spin, pulse, shimmer, orbit, bloom, ripple) and seven hex colours
(coral #D97757, teal, violet, amber, sky, rose, lime). A subagent gets the next
slot when first seen and keeps it; style = slot mod 6, colour = slot mod 7.
Add a style: append `{ name, frames }` to `LOGOS` in `hooks/table.ts`; add a
colour: append a hex string to `PALETTE`. Hex is downgraded to the nearest
ANSI colour by the terminal where truecolor is missing; glyphs are plain Unicode.

## How it works
- Detection: `$.agent.list()` (the engine's task state, includes background
  subagents) is polled on a 250 ms `$.clock.every`. `taskStatus` running/pending
  is running; anything that stops or vanishes moves to "finished". No files or
  transcripts are read.
- Animation: 4 fps while something runs. Idle, the pane only redraws on a change
  or every 2 s.
- Activity: the API has no transcript accessor, so the mod records what it sees
  while loaded: a `tool.call` hook notes each tool call of a subagent (one line
  each) and an `agent.report` hook keeps its final result. Bounds: last 200
  lines per agent, 300 chars per line, final result 4000 chars / 40 lines,
  activity for the last 30 agents only. Calls made before the mod loaded are
  not shown (the "Doing" row falls back to the agent's progress label).

## Detail view
Click a card (running or finished), or Up/Down then Enter. It hides the list
and shows: `← Back`, logo, description, type, state, elapsed; the activity tail
(newest at the bottom, follows live) and, once finished, a banner
(done/failed/killed + duration) with the final result. If the agent is gone
from the engine you see what was last known plus "no longer available".
- Back: click `← Back`, Esc, Backspace (or hotkey `b`). The list is restored.
- Scroll: PgUp/PgDn, Up/Down, Home/End.
- Stop: `Stop` then `Really stop?` (two steps), done by calling the TaskStop tool.
- Message: the input line sends text to a running subagent (`$.session.send`).
- `Full transcript`: opens the agent's own transcript in the main view (`$.ui.view`).

## Keys and focus
Keys reach the pane only while it has focus: click the pane, or run
`/subagents` (opens it focused), or use the engine's focus chord. List view:
Up/Down (or j/k) select, Enter opens.

## Enable / disable
`install.sh` registers this folder as the local marketplace `sushi-mods` and
installs the plugin; then `/reload-plugins` or restart. Disable with
`claude plugin disable subagent-sidebar`. A pane opened unasked docks from 144
columns (110 with `/subagents`).

## Test
`claude plugin validate <dir>` and `claude plugin test <dir>` (runs
`hooks/register.test.tsx`: frame cycling, stable style/colour, cards at several
widths, collapsed finished cards, bounded tail, click-to-open, Back, finish
banner, vanished agent). The harness cannot send keys to a pane, so the
keyboard handler is not covered by tests.
