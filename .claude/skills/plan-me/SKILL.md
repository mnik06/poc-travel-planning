---
name: plan-me
description: Grill the user relentlessly about a task — the product decisions, then the screen layout, then the architecture — then write a lean plan file to `plans/<feature-slug>.md`. The plan carries acceptance criteria, the architecture, and the decisions behind them; implementation inside high-level modules is left to the build. Use when the user hands over a task/feature description and wants it grilled into a plan, or says "plan me", "grill me then plan it", or "turn this into a plan".
---

# Plan Me

Take a task description or ticket, **grill the user** until every **product** and **architecture** decision is resolved, then write the plan to `plans/`.

**Grey box is the governing principle.** The plan settles *what the feature must do* and *how it is put together*. It does not settle how a high-level module is written inside. A build session is trusted to pick its components, hooks, file layout, and internal helpers.

| Plan decides — 100% | Plan does NOT decide |
|---|---|
| Product behaviour, rules, roles, states, edge cases | Which components/hooks a screen is built from |
| Acceptance criteria — the binding checklist | File layout, file names, function names |
| DB schema and migrations | Internal helpers, local state shape |
| API endpoints and their payload contracts | Ordered build steps |
| Low-level and shared modules that other code depends on | Unit-test lists |
| New libraries and new approaches | Anything reversible inside one module |

Input: a **task description**, a **Jira ticket** (`TP-13` or URL), or a **GitHub issue**. Thin input → grill harder; never invent requirements. **If the input contradicts the truth sources, stop and ask before grilling.**

**Everything lands locally.** `plans/<feature-slug>.md` is the only store — no GitHub issues, labels or sub-issues are created. A GitHub issue may still be read as *input*.

## What it produces

```
plans/<feature-slug>.md
├─ plan sections (AC, architecture, decisions, …)
└─ ## Verify — whole-feature browser pass   (only when the feature has a screen)
```

Build slices are worked off this one file; they tick `AC-n` boxes and append to `## Decisions taken`.

**There is no test-case document.** The plan's `## Acceptance criteria` *are* the test script: each criterion is driven in a browser — by the build slice that owns it, and by the `## Verify` pass over the whole feature. A criterion that cannot be checked that way is not observable enough — rewrite it until it is.

**Unit tests are not planned here.** They are mandatory in the session that writes the code, which decides what to cover. The plan never lists them.

**The `## Verify` section is automatic:** the feature touches a screen → include it; no screen at all (migration, agent tool, WhatsApp notification, seed/fixture data, tooling) → don't. Say which, don't ask.

## Truth sources — consult before asking

Never ask the user something these already answer:

1. **The codebase** — current architecture, patterns, integration layers, what already exists.
2. **Project guides** — `CLAUDE.md`, `app/CLAUDE.md` + `app/agent-docs/*`, `server/CLAUDE.md` + `server/agent-docs/*`, and the plans under `plans/`. There is no product spec: current shipped behavior is the product source of truth, and the guides set the conventions the plan must honor.
3. **The shipped UI** — Nuxt UI, the theme (`app/app.config.ts`, `app/assets/styles/main.css`), the modals system, any shared components in `app/components/`, and the nearest existing screen under `app/pages/` (conversation page, plan page, knowledge-graph view) are the design for anything that exists. A Figma link or mockup, when the user supplies one, carries the intent for screens that do not exist yet; it never overrules a shipped surface.
4. **Local stack** — `supabase/seed/local.sql` + README: the fixture traveller, companions, knowledge graph and catalogue the demo runs on. Demo login: `olena@local.test` (password in the README; never inline it into a plan). Reference fixtures by name; never assume data the seed doesn't carry.
5. **The client brief** — the PoC's product rules in `CLAUDE.md` (`## Domain Rules`): nothing booked or paid, grounded output, hard constraints remove / preferences rank, never invent preferences, edits feed the next run. A plan that bends one of them stops and asks.

They inform the plan; they never override the user's stated intent. If they don't settle it, ask.

## Id scheme

`AC-n` — acceptance criterion, the binding checklist, and the only id the plan carries. Everything the ticket asks for is expressed as a criterion; nothing else is tracked.

## Phase 0 — Intake

**Jira ticket** (key/URL, or the input references one, or the user calls it a PRD) → fetch via Atlassian MCP (`getJiraIssue`, following links / `getTeamworkGraphContext` for related items). Read the whole description, acceptance criteria, and **all comments** — don't skim. Then:

1. **Enumerate every acceptance criterion the ticket states**, verbatim, into a working list. Nothing may be dropped — **every one MUST end up as an `AC-n` in the plan.**
2. Note every behavior the ticket asks for that its criteria do **not** cover — those become the first grill questions and turn into criteria of their own.
3. **Classify:** **PRD / feature ticket** (defines product behavior) → every round that applies. **Plain task / tech ticket** (scoped implementation, no new product behavior) → skip round A, go to round B.
4. Carry the ticket key forward — it prefixes the plan's file name and appears in its refs line.

**GitHub issue** → `gh issue view <n> --json title,body,comments`. **Plain text** → the task is the text.

### Blockers & dependencies — capture whenever referenced

Any time the user says this work is **blocked by**, **depends on**, or **waits for** another issue (GitHub number/URL, Jira key, or described work), record **what** it blocks on and **why** (e.g. "plan-page editing needs the `trip_items` table from `plans/trip-model.md`"). Each one lands in `## Blockers & dependencies`. Don't invent blockers.

## Phase 1 — Recon

Dispatch **one** `Explore` agent — the only broad sweep worth delegating:

> "For the feature `<summary>`: map the current architecture in the areas it touches. Return: existing modules/routes/components that already do part of this, the patterns and conventions in force there, the data-layer shape, the concrete type/schema names and signatures I would have to honor, and anything already implemented that would make part of this task a no-op. `file:line` refs. No suggestions, no fixes."

What it returns about **what already exists** goes into `### Reuse — do not reimplement`, by symbol and path. This is the section that stops a second implementation of something you already own — a build that is never told which components, composables, services and repos to consume will build parallel ones.

Read the project guides yourself, inline, plus any Figma/mockup the user supplied when the feature adds a screen that does not exist yet. Note every place the ticket **conflicts** with current shipped behavior or an existing `plans/*.md`, quoting both sides.

## Phase 2 — The grill: three rounds

Ask **exactly ONE question at a time**. **IMPORTANT — use `AskUserQuestion` for every question to the user, from the first one.** Before each, verify the answer isn't already in the recon, guides, design, or code.

Question format:

- **Context:** why this matters.
- **Question:** the specific uncertainty.
- **Recommendation:** your preferred answer, given the current stack.
- **Tradeoff:** what we give up by choosing it.

### Round A — product (skip only for a plain tech ticket)

Resolve, in this order:

- **Uncovered behavior** — anything the ticket asks for that no concrete, observable criterion states yet.
- **Vague acceptance criteria** — any criterion that can't be objectively checked as done. Rewrite it with the user until it can be.
- **Behavior mismatches** — the ticket contradicts what the app does today or an existing `plans/*.md`. State both sides; ask which wins and whether the existing behavior is being replaced.
- **Gaps** — behavior left unspecified (states, roles, edge cases, empty/error paths).
- **Ambiguities** — wording admitting more than one product reading.

Round A exits when every behavior the ticket asks for is stated as a criterion and no criterion is ambiguous.

### Round B — screen layout (only when the feature adds or reworks a screen)

**Start from what exists.** For a reworked screen, read the current page; for a new one, read the
supplied Figma/mockup if any, else the nearest sibling screen (every page shares the `Default.vue` shell:
header + modals host). That is the opening proposal — regions, hierarchy, which controls
exist and how they group. Never skip straight to your own layout.

Then **align it with the user, for this feature specifically.** Walk them through what the starting point
proposes and settle:

- **Regions** — what the page is made of and how they stack: header, summary, status, day list,
  item cards, slideover, modal, footer.
- **What leads** — the primary object on screen, and what is secondary or behind a click.
- **Inline vs slideover vs modal** — where each piece of information and each action lives.
- **Toolbar** — which controls sit there, and which are per-day or per-item.
- **Entry point** — where the screen is reached from, and what it does with no data.
- **Where the starting point is wrong for this feature** — the sibling screen or mockup may not fit
  what the ticket asks. Say so, propose the change, get the ruling.

**Do not align on how it looks.** Components, tokens, type scale, spacing, color, density, states —
all of that is settled by Nuxt UI + the app theme and shared components, and the plan names the kit pieces the layout uses
rather than describing an appearance. A styling question is never a grill question.

Round B exits when the user has signed off on the regions and what lives in each. The result is
written into the plan as `### Screen layout` and, for anything observable, as `AC-n`.

### Round C — architecture

Lay out the branches first, then resolve each. Mark ones already settled by recon so they're not re-litigated. Prioritize by blast radius:

- **Data model** — tables, columns, constraints, Drizzle migration (generated via `pnpm db:migration:generate`), what the grain is, whether trip data or knowledge-graph data owns it, and what fixtures `supabase/seed/local.sql` needs.
- **API surface** — `server/api/*` endpoints, Zod Req/Res schemas in `shared/schemas/<domain>/`, and what a caller must hold to use them (signed-in user; trip-scoped data is filtered by the owner, 404 otherwise).
- **Low-level and shared modules** — anything other code will depend on; where the logic lives (FE vs server route vs background agent run vs Twilio service), and how the FE learns of a change (refetch / poll — there is no realtime).
- **Agent surface** — which tools the agent gets, what each reads or writes, how every fact in its output is traced to a tool result or the trip, and what ends a run as `failed`.
- **New libraries / new approaches** — anything not already in the stack, and why the stack can't do it.
- **Control flow** — the path a request or a job takes end to end, including failure paths.

**Align, don't decide, on anything with more than one viable architecture.** Lay out the concrete approach (schema, endpoints, flow, key libs), name the credible alternatives and why you'd reject them, and get **explicit sign-off**.

**Do not grill implementation inside a high-level module.** Which component, which hook, which file, how a screen is decomposed — not a question for the user. Decide it silently or leave it to the build.

**Risk-budget every round.** Interview only high-blast-radius branches. Batch everything low-stakes and reversible into ONE *"Decisions I made — object now"* block.

Exit when every criterion and every architecture branch is resolved, or the user says "stop" / "plan now" / "draft it".

## Phase 3 — Draft the plan

Write it yourself, inline, per `<plan-template>`. No drafting sub-agent — you hold the decisions.

**Apply the standing AC blocks.** Read [ac-library.md](ac-library.md) and decide which surface types this feature builds — table/list screen, form, modal/slideover, multi-step flow, detail page, background agent run, outbound WhatsApp notification, agent output. **Paste** every criterion from each applicable block into `## Acceptance criteria` with real `AC-n` ids, tagged `(standing: <block>)`. Announce which blocks you applied; don't ask. Dropping a criterion is allowed and must be recorded under `## Non-goals` with a reason.

**Never write "inherited from #N".** A plan may not defer behaviour to another issue, another plan, or a shared kit. Nothing in a shared component is automatic — every affordance is an opt-in prop — so behaviour that is referenced instead of restated ships as an absence. If shared behaviour applies here, it becomes explicit `AC-n` in *this* plan.

**`## Architecture` is the depth lever, and it is bounded.** Write:

- **How it works** — the end-to-end flow in prose, 10–20 lines. Which layer owns what, what happens on the failure path. No component trees, no file lists, no module inventories.
- **Screen layout** — for a feature with a screen: the regions round B settled and the kit pieces they use. Placement, never appearance.
- **Schema changes** — the real tables, columns, types, constraints, migration.
- **API contract** — the real endpoint signatures and payload shapes, **using the type and field names recon returned**, pasted as code. A described contract is worthless; a pasted one makes the build converge.
- **New libs / approaches** — only when there are any.
- **Reuse — do not reimplement** — the symbols and paths this feature consumes.

If any of those can't be written without a decision, that decision isn't resolved — go back to round C. Everything *below* that line — internal helpers, file names, component choices — stays out of the plan on purpose.

## Phase 4 — check the criteria are drivable

Walk your own `## Acceptance criteria` once and ask of each: **could an agent with a browser, this sentence, and nothing else decide whether it holds?**

- Not observable from the screen → rewrite it until it is, or drop it with a `## Non-goals` line.
- Needs state nobody can reach → say how the state is reached, in the criterion.
- Two readings → pick one with the user.

Every hole this surfaces patches the plan and gets noted in `## Key decisions`. (Skip for a feature with no screen at all.)

## Phase 5 — Self-check, then preview — **the only gate**

Before showing anything, verify mechanically:

- every acceptance criterion the ticket stated appears as an `AC-n`, and every behavior it asks for is covered by one
- every `AC-n` is observable — a build agent can tell whether it holds
- every applicable standing AC block is pasted in full, and every omission is recorded under `## Non-goals`
- the plan contains no "inherited from", "as in #N", or "not restated here" clause for behaviour
- `## Architecture` states schema, API contract and flow concretely — nothing marked TBD
- `### Reuse — do not reimplement` names what this feature consumes rather than rebuilds
- a feature with a screen carries a `### Screen layout` the user signed off on, naming the kit pieces it uses
- every captured blocker appears in `## Blockers & dependencies`
- the plan lists no build steps, no file paths to create, and no unit tests

Then run the **unknowns hunter**: one `general-purpose` sub-agent, clean context, handed the plan draft and the recon output.

> "Here is a build plan and the codebase recon behind it. List every **product or architecture** decision this plan leaves open — unspecified behaviour, a role or state nobody defined, an acceptance criterion that admits two readings, an undecided data-model or API shape, a shared/low-level module whose ownership or signature is undecided, an existing component the plan neither consumes nor replaces, a new dependency introduced without justification. **Ignore implementation detail inside a module** — component choice, file layout, naming, internal helpers and test structure are deliberately left to the build session; do not report them. Return ONLY the list, one line each, most load-bearing first. Do NOT answer any of them, do not propose designs, do not review the plan's quality."

Every item it returns is grilled with the user via `AskUserQuestion`, one at a time, exactly like a Phase 2 question. Resolve each into the plan before the preview. This exists because build sessions make architectural decisions mid-flight whenever the plan left the fork open — the cheapest place to catch that is here.

Add what's missing; **never drop**. Then show the user the **full plan inline, exactly as it will be written**. Invite edits. **Do not write the file until the user approves.** Apply changes, re-show the affected parts, then write it.

## Phase 6 — Write the plan file

Plans live in the repo, never on GitHub. Write the approved plan to **`plans/<feature-slug>.md`** (kebab-case, prefixed with the Jira key when one exists: `plans/tp-42-edit-plan-day.md`).

- **Look before writing.** If the file already exists, read it and ask whether to overwrite, merge, or pick another name — never clobber silently.
- When the feature touches a screen, the file ends with the `## Verify` section per `<verify-template>`; otherwise omit it and say why.
- Don't commit. Leave the file in the working tree for the user to review and commit.

**Report:** the file path, whether `## Verify` was included (or why not), and any blocker that points at work with no plan or issue yet.

---

<plan-template>
# Plan: <Feature Name>

_Refs: Jira <KEY> · <nearest existing screen> · <`plans/*.md` if any>_

## Overview

One or two sentences on what this delivers and why.

## Acceptance criteria

**The source of truth for this plan.** The checklist the build is measured against — the feature is done when every box is ticked. Each states an observable condition that must hold, not what to build. Covers everything the ticket asks for plus the criteria derived during the grill.

- [ ] **AC-<n>** — <observable condition that must hold>
- [ ] **AC-<n>** (standing: <block>) — <criterion pasted verbatim from ac-library.md>

## Architecture

### How it works

10–20 lines of prose: the end-to-end flow, which layer owns what, what happens on the failure path. Grey box — no component trees, no file lists, no module inventories.

### Screen layout

Only when the feature has a screen. The regions the user signed off on in round B and what lives in
each, plus the kit pieces they are built from. Placement only — never an appearance. Omit the
subsection for a feature with no screen.

- `<region>` — <what it holds> · built from `<Nuxt UI / app component>`

### Schema changes

Tables, columns, types, constraints, migrations, indexes, enums. "None" if untouched.

- `<table.column>` — <change, type, constraint>

### API contract

The real endpoint signatures and payload shapes, pasted — real type names and field names from the codebase. "None" if no endpoint changes.

```ts
// METHOD /path — purpose, who calls it
// request / response shapes
```

### New libs / approaches

Anything not already in the stack, with the reason the stack can't do it. Omit the subsection when there are none.

- `<lib>` — <why>

### Reuse — do not reimplement

What this feature **consumes** rather than rebuilds, from recon. A second implementation of anything listed here is a defect, not a design choice.

- `<exported symbol>` (`path/to/file`) — <what it already provides>

## Key decisions

The product and architecture choices this plan commits to, each with a one-line rationale — the ones the user signed off on and the executive ones made on their behalf.

- **<decision>** — <why>

## Non-goals

Explicitly out of scope — stops scope drift in the slices. Every standing criterion dropped from a pasted block is recorded here with its reason.

- <non-goal>

## Blockers & dependencies

"None" if there are no blockers.

- **Blocked by** <`plans/*.md`, Jira key, GitHub issue, or described work> — <what it provides and why this needs it>

## Decisions taken

Empty when written. Build sessions append here whenever they resolve a fork this plan left open. The PR body carries this section verbatim, so it is the first thing the reviewer reads.

_(populated during the build)_
</plan-template>

<verify-template>
## Verify

Runs last, after every build slice is done.

An orchestrator session: a fresh sub-agent drives the **entire** `## Acceptance criteria` list in a
browser against the local stack, blind to the diff; a second reviews the whole branch; then one fix
agent per finding. Findings are appended below before anything is fixed.

### Findings

_(populated during verify)_
</verify-template>
