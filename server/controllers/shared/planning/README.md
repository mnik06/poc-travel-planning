# Planning run

The background agent run: from a queued `trip_runs` row to a `ready` or `failed` trip. Product rules live in
`plans/planning-core.md`; this file covers why the code is shaped the way it is.

## Lifecycle

```
POST /api/trips | replan ──tx──▶ trip planning + run queued ──after commit──▶ pg-boss job (singletonKey = trip id)
                                                                                  │
worker (startPlanningWorker, in the web process) ◀───────────────────────────────┘
  run queued → running (startedAt, unverifiedFacts snapshot)   or   running → resume from LangGraph checkpoint
  pre-checks (no destination entries / no stay survives) ──▶ failRun
  agent (thread_id = run id, abort at startedAt + agentRunTimeoutSeconds)
  draftPlan saved by save_plan ──▶ finishRun (one tx)          else ──▶ failRun
  after commit: onRunFinished(tripId, status)
```

## Invariants

- **Every exit settles the run.** `runPlanTripJob` catches everything and calls `failRun`; the job then completes, so a
  planning failure (error, timeout, two rejected plans) is never retried. Only a dead process leaves a job `active`.
- **`finishTripRun` is the guard.** Both `finishRun` and `failRun` start their tx with a conditional update
  (`status in (queued, running)`); the loser of a race writes nothing. Don't write trip status outside these two.
- **One run per trip.** `markTripPlanning` flips a trip only when it isn't `planning` (409 otherwise), and the
  `singleton` queue policy keeps at most one active job per trip key.
- **The agent can't author facts.** Tools return catalogue rows with hard-constraint violators already removed;
  `save_plan` takes refs only and `validatePlan` re-checks every rule. `finishRun` copies name, price and times from the
  catalogue row. Messages are templated (`runMessages.ts`), so no agent text reaches the conversation.
- **Exclusions are disclosed in full.** At start every candidate entry is run through the hard rules and the removals
  are stored, not only those the agent happened to search. Candidates: the destination, both legs, and day-trip towns
  (train/bus legs of 2 h at most from the destination, never flights, or every city it flies to would count).
- **Run records outlive the profile.** Exclusions and cited facts carry the fact's kind, domain and subject name
  (`toExclusions`, `toCitedFact`), so the plan's aside still reads right after a fact or companion is deleted.
- **A traveller's note is never lost.** `finishRun` carries each live item's note to the first new item for the same
  catalogue entry, else appends it to that day's note as "Note on <name>: <note>" (`carryItemNotes`). Day titles the
  traveller set (`titleSetByTraveller`) are never overwritten; `fillTripDayTitle` only fills empty ones.
- **Day edits can't race a run.** `updateTripDay` locks the trip row (`findTripByIdForUpdate`) and rejects a `planning`
  trip with 409, so `markTripPlanning` waits for the save to commit and the next run reads the edited trip.
- **Planning runs on the traveller's clock.** The trip stores the request's IANA `timeZone`; `planningClock` gives "now"
  there. A run for a trip whose start date has passed fails (`tripStarted`); when the trip starts today, nothing but
  the stay may start before now + 1 h (rounded up to the quarter hour) — told to the agent and enforced in `placeItems`.
  Catalogue times are local to their city, and the traveller is assumed to be in their request's zone.
- **A re-plan says so.** With an earlier succeeded run, the ack (`REPLAN_ACK_MESSAGE`), ready and failed messages use
  re-plan wording; "Try again" after a failed first run keeps the first-plan wording.
- **Removed items stay.** `deleteLiveTripItemsByTripId` skips `removedAt` rows; that's why `trip_items`' position
  uniqueness is a partial index over live items.

## Crash recovery

The `plan-trip` queue has `heartbeatSeconds: 30`; the worker refreshes it while a job runs. When the process dies the
heartbeat stops and pg-boss fails the job within 30 s: it goes to retry (our worker resumes the run from its
checkpoint, the timeout still counting from the original `startedAt`) or, with the one retry used up, to
`plan-trip-dead`, whose worker fails the trip with "Planning stopped unexpectedly". Queue expiry
(`max(600, timeout + 120)` s) is the backstop. At boot, every open run without any job (crash between the trip commit
and the send) gets one re-sent.

After a timeout or the final rejection the tools that write (`search_catalogue`, `save_plan`) turn into no-ops, so an
agent that ignores the abort signal can't touch a settled run.

## Failure modes

| Symptom | Where it comes from |
|---|---|
| `Planning couldn't start` right after a request | `sendPlanTripJob` threw or returned no id (`enqueuePlanRun`) |
| `Planning took too long` | deadline in `runWithDeadline`; the race returns even if a layer ignores the abort signal |
| `The plan didn't pass our checks twice` | second `save_plan` rejection aborts the agent (`onRejectedOut`) |
| `Planning stopped unexpectedly` | dead-letter worker: the process died twice mid-run, or pg-boss expired the job |
| `The catalogue changed while planning` | a saved plan's catalogue row was gone when the plan was written |
| Trip stuck in `planning` | the worker hasn't started — the plugin retries with backoff; look for `[planning] worker failed to start` in the server log |
