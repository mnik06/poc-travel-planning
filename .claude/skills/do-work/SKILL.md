---
name: do-work
description: "Execute a unit of work end-to-end: implement it, then validate with lint + type-check. Works off a `plans/*.md` plan when given one — ticks its AC-n boxes and appends to its Decisions taken. Does not touch the browser — UI verification belongs to the plan's `## Verify` pass. Use when user wants to do work, build a feature, fix a bug, or implement a slice of a plan."
---

# Do Work

Execute a complete unit of work: build it, validate it, record it in the plan.

**Do not open a browser.** UI verification belongs to the plan's `## Verify` pass, run by a separate
agent with a fresh context that has not seen this implementation — the check is only worth anything if
its author did not write the code. Finish here and hand off.

## Workflow

### 1. Understand the task

Read the referenced plan (`plans/<slug>.md`) in full, or the slice of it you were given: the
acceptance criteria you own, `## Architecture` (schema, API contract, screen layout), `### Reuse — do
not reimplement`, `## Key decisions`, `## Non-goals`, and anything already in `## Decisions taken`.
The plan is binding on product behaviour, schema and API contract; how a module is written inside is
yours to decide.

Read the project guides for every layer you touch: `CLAUDE.md`, `app/CLAUDE.md` + `app/agent-docs/*`,
`server/CLAUDE.md` + `server/agent-docs/*`. Explore the code around the change to match its patterns.

If the task is ambiguous and neither the plan nor the code settles it, ask the user before proceeding.

Building UI? Nuxt UI (`U*` components, `useToast`), the theme in `app/app.config.ts` +
`app/assets/styles/main.css`, the modals system (`useModals()`), any shared components in
`app/components/`, and the nearest existing screen under `app/pages/` (conversation page, plan page,
knowledge-graph view once they exist) are the shipped design — consume them rather than rebuild. The
plan's `### Screen layout` says where things go.

### 2. Implement

Implement the task end-to-end, across every layer it needs: schema + migration
(`pnpm db:migration:generate`, never hand-written SQL), shared Zod schemas, repos, controllers,
routes, services, stores, composables, components.

Anything listed under the plan's `### Reuse — do not reimplement` is consumed, never re-built. A
second implementation of something already owned is a defect.

**Never run scripts against a non-local database** — `pnpm db:migration:run` with a deployed
`NUXT_DATABASE_URL`, or anything else pointed away from `127.0.0.1`, even read-only or dry-run. Hand
the user the exact command and what to look for in its output.

**Never send real messages or burn model credits to prove it works** — no live Twilio send, no full
agent run against a paid model provider unless the user asked for it. Say what needs running.

### 3. Document what the code cannot say

A module a reader cannot follow from the code alone gets a `<module>.md` beside it, or a `README.md`
for a folder that only makes sense as a whole. State machines, multi-step async flows (the background
agent run, the WhatsApp notification), non-obvious invariants.

Write **why it is shaped this way, the invariants that must hold, what breaks if you change them, how
its failure modes surface, and what was tried and rejected.** Never restate the API — the signatures
are the API, and a paraphrase of them rots on the first refactor while still looking authoritative.

Touching a module that already has one? Update it in the same change. A stale engineering doc is
worse than none, because it gets believed.

Most work needs no doc. Say which it is rather than writing one out of duty.

### 4. Validate

Run the feedback loop and fix every issue until it passes cleanly:

```bash
pnpm lint
pnpm type-check
```

Fix every reported error — don't triage "mine" vs "pre-existing". Never silence a rule with a
disable comment, `as any`, or `@ts-ignore` to get a green run — fix the code.

### 5. Record it in the plan

Working off a plan:

- Tick `- [x]` on every `AC-n` your change satisfies **in code** — and only those. A criterion that
  also needs a browser to confirm is still ticked here; `## Verify` re-drives the full list.
- Append to `## Decisions taken` every fork the plan left open that you resolved, one line each:
  `- **<decision>** — <why> (AC-n / area)`. Replace the `_(populated during the build)_` placeholder
  on the first entry. The PR body carries this section verbatim.
- Never edit acceptance criteria, architecture or key decisions. If the plan is wrong, stop and ask.

## When you're done

Report what you built, the files you touched, which `AC-n` you ticked, and any decisions you
appended. Name what needs driving in the UI and any command the user must run themselves (e.g.
`pnpm db:reset` after a seed change, or a live agent run / WhatsApp send); leave the browser to
`## Verify`.

Don't commit unless asked.
