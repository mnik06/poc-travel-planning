# Standing acceptance criteria

Reusable AC blocks, one per surface type. A feature that builds a surface **inherits that surface's
block**, pasted into the plan's `## Acceptance criteria` with real `AC-n` ids.

**Paste, never reference.** "Shared list behaviour is inherited from #N and is not restated here"
is how a screen ships with no empty state. Nothing in a shared component is automatic — every
affordance is an opt-in prop — so an AC that isn't written is a feature that isn't built.

**Excluding a block, or a criterion inside one, is allowed and must be explicit:** record it under
`## Non-goals` with a reason. Silence is not exclusion.

Mark each inherited criterion with its block so a reader can tell it apart from feature-specific
work: `- [ ] **AC-12** (standing: agent output) — …`

---

## Block: any UI surface

Applies to every screen, slideover, modal or step this feature adds.

- [ ] Loading, empty and error states each render a distinct, readable surface — never a blank
      region, a bare spinner with no context, or a silent failure.
- [ ] Every failure the user can cause is surfaced to them — inline on the field/region that caused
      it, or via a `useToast()` toast carrying the server's message, not a generic one.
- [ ] No caught error at an async or mutation boundary is swallowed by an empty `catch` — it is
      either shown to the user or rethrown so it reaches the console/server log.
- [ ] Every interactive control is reachable by keyboard, and focus is visible on it.
- [ ] Copy is English and uses the product's terms — the same words the rest of the app uses for the
      same thing (trip, day, stay, place, transport, planned). Nothing reads as booked, reserved, confirmed or
      paid.
- [ ] The surface works at phone width (375px) with no horizontal page scroll — the traveller opens
      it from a WhatsApp link.

## Block: table / list screen

Any page or tab whose primary content is a `UTable` or a list of records (days, items, preferences).

- [ ] Order is stable and meaningful (days by date/position, items by time/position) and survives a
      reload.
- [ ] Every column marked sortable actually sorts, and row order changes.
- [ ] Search/filters, when present, visibly reduce the row set and clearing them restores it.
- [ ] Row actions (edit / remove) take effect without a full page reload, and destructive ones ask
      for confirmation first.
- [ ] Long values truncate or wrap rather than widening the layout.

## Block: form

Includes forms inside modals and slideovers.

- [ ] Every validation rule fires on the field that caused it, with a message naming what to fix.
- [ ] Client validation matches the server's Zod Req schema — anything the server rejects shows its
      message on the form.
- [ ] Submit is blocked while the form is invalid, and the reason is visible without submitting.
- [ ] A failed submit preserves everything the user typed.
- [ ] Submitting twice quickly does not create two records (or start two agent runs).
- [ ] Closing a modal/slideover with unsaved changes warns, or the change is already persisted.

## Block: multi-step flow

Any flow the user walks through in order (e.g. trip request → acknowledgement → plan).

- [ ] Step order is fixed and the current step is visible at all times.
- [ ] Advancing is gated on the current step being complete, and the gate names what is missing.
- [ ] Going back preserves everything entered on the steps already passed.
- [ ] A step reached with incomplete upstream state (no trip, unknown trip id) shows why or redirects
      rather than rendering broken.
- [ ] The terminal state (plan ready / planning failed) is a distinct screen, not a silent return to
      the start.

## Block: detail page / slideover

Includes the plan page and the knowledge-graph view.

- [ ] The record's identity (trip destination + dates, person name) is visible without scrolling.
- [ ] Every section renders with real data, including the ones the feature did not change.
- [ ] A record that cannot be loaded (unknown or malformed id) shows why, using the backend's message
      rather than a generic alert.
- [ ] Edits are persisted and survive a reload.

## Block: background agent run

Any feature that starts, re-starts, or changes an agent run.

- [ ] Submitting the request shows the acknowledgement ("I'll plan and come back — I won't book or
      charge anything") in the conversation right away, before any planning has finished.
- [ ] Closing the page right after submitting does not stop the run: reopening the trip later shows
      `ready` or `failed`, not `planning`.
- [ ] While the run is going, the plan page shows a planning state and moves to the result on its
      own (refetch/poll) — no manual reload needed.
- [ ] A run that errors or times out ends as `failed` with a reason the traveller can read — never
      stuck in `planning`.
- [ ] Starting a run on a trip that is already `planning` does not start a second, parallel run.
- [ ] A re-run reads the trip as currently edited: removed items stay removed unless the agent
      re-adds them with a reason, edited days and notes are taken into account.
- [ ] The agent has no tool that books, reserves, pays, or contacts a provider — and no trace of one
      happening appears anywhere.

## Block: outbound WhatsApp notification

Any feature that sends, or changes when or what we send, over Twilio.

- [ ] A message is sent only when the traveller gave a number and opted in; without either, no
      message is sent and the run still finishes normally.
- [ ] Exactly one message per run's terminal state — a retry or re-delivery does not send a
      duplicate.
- [ ] The message says whether the plan is ready or failed, and its link opens that trip's plan page
      on a fresh browser.
- [ ] A failed send does not change the trip's status; it is logged with the trip id, never the
      phone number or message body.

## Block: agent output

Any feature that changes what the agent reads, its tools, its prompt, or how its plan is stored or
shown.

- [ ] Every place, time and price in the plan matches a catalogue entry or the trip — each item shows
      its source of fact.
- [ ] When the catalogue has nothing that fits (a day, a constraint, a budget), the plan says so in
      plain words instead of showing an invented item.
- [ ] No item violates a hard constraint of the person or party it applies to — options that break
      one are absent, not ranked low.
- [ ] Preferences change the order or choice among valid options, and "why chosen" names the
      preference it relied on.
- [ ] "Why chosen" never cites a preference the knowledge graph doesn't contain; with no matching
      preference it says so.
- [ ] Every item is shown with status *planned*.
