# subagent-sidebar

A Claude Code mod that docks a "Subagents" pane beside the chat. It lists every
subagent that is running right now (most recent first) with its Agent-tool
description, agent type and a live elapsed time such as `2m 14s`, plus a dimmed
"Recently finished" list of the last 5 with outcome and duration. Empty state:
"No subagents running".

## How it detects subagents
A `$.clock.every(1000)` timer calls `$.agent.list()` (the engine's own task
state, includes background subagents that outlive a turn). Entries whose
`taskStatus` is running/pending are shown; one that changes to completed,
failed or killed, or vanishes from the list, moves to "finished". No files or
transcripts are read.

## Enable / disable
Install as a local marketplace plugin (done by `install.sh`):
`claude plugin marketplace add ~/code/sushi/config/claude/mods` then
`claude plugin install subagent-sidebar@sushi-mods`; run `/reload-plugins` or
restart. Disable: `claude plugin disable subagent-sidebar`. The pane opens at
session start; `/subagents` reopens it. A pane opened unasked docks from 144
columns wide (110 once opened with `/subagents`).

## Test
`claude plugin validate <dir>` and `claude plugin test <dir>` (runs
`hooks/register.test.tsx`: fake start, ticking time, fake stop).
