import { buildPlanningTools } from './buildPlanningTools'
import { exclusionKey, findViolatedFacts, splitRunFacts, toExclusions } from './factRules'
import { failRun } from './failRun'
import { finishRun } from './finishRun'
import { buildPlanningMessage, PLANNING_SYSTEM_PROMPT } from './planningPrompt'
import { listTripDates, planningClock } from './planTime'
import { RUN_FAILURE } from './runMessages'

import { repos } from '~~/server/repos'
import { useAgentService } from '~~/server/services/agent/agent.service'
import type { IPlanTripJob } from '~~/server/services/queue/queue.service'
import type { TRunExclusion } from '~~/shared/schemas/trips/RunExclusionSchema'
import type { TTrip } from '~~/server/types/trips/Trip'
import type { TTripRun } from '~~/server/types/trips/TripRun'
import { EItemKind } from '~~/shared/schemas/trips/ItemKind'
import { ERunStatus } from '~~/shared/schemas/trips/RunStatus'

class RunStop extends Error {
  constructor (readonly reason: string) {
    super(reason)
  }
}

// Destination entries, both trip legs, and every city one hop from the destination (excursions + their way back)
const loadCandidates = async (trip: TTrip) => {
  const near = await repos.catalogueEntriesRepo.findCatalogueEntriesByCities([trip.origin.id, trip.destination.id])
  const excursionCityIds = [...new Set(near.flatMap(entry => entry.kind === EItemKind.TRANSPORT &&
    entry.cityId === trip.destination.id &&
    entry.attributes.toCityId !== trip.origin.id
    ? [entry.attributes.toCityId]
    : []))]
  const far = await repos.catalogueEntriesRepo.findCatalogueEntriesByCities(excursionCityIds)

  // Origin-city entries other than transport to the destination are not trip options
  return [...near, ...far].filter(entry => entry.cityId !== trip.origin.id ||
    (entry.kind === EItemKind.TRANSPORT && entry.attributes.toCityId === trip.destination.id))
}

const loadRunInputs = async (trip: TTrip) => {
  const travellerIds = await repos.tripTravellersRepo.findTripTravellerIdsByTripId(trip.id)
  const [people, facts, candidates, user] = await Promise.all([
    repos.peopleRepo.findPeopleByIds(trip.userId, travellerIds),
    repos.profileFactsRepo.findProfileFactsForTravellers(trip.userId, travellerIds),
    loadCandidates(trip),
    repos.usersRepo.findUserById(trip.userId)
  ])

  const travellers = people.map(person => ({ person, name: person.name ?? user?.fullName ?? 'Traveller' }))

  return {
    travellers,
    facts: splitRunFacts(facts, new Map(travellers.map(t => [t.person.id, t.name]))),
    candidates
  }
}

const startOrResume = async (run: TTripRun, unverifiedFacts: TTripRun['unverifiedFacts']) => {
  if (run.status === ERunStatus.RUNNING) return { run, resume: true }

  const started = await repos.tripRunsRepo.markTripRunRunning(run.id, unverifiedFacts)

  return started ? { run: started, resume: false } : undefined
}

const runWithDeadline = async <T>(
  work: (signal: AbortSignal) => Promise<T>,
  remainingMs: number,
  controller: AbortController
) => {
  const timer = setTimeout(() => {
    controller.abort(new RunStop(RUN_FAILURE.timeout))
  }, remainingMs)
  // Don't rely on every layer honouring the signal: the race guarantees the run returns at the deadline
  const aborted = new Promise<never>((_, reject) => {
    controller.signal.addEventListener('abort', () => {
      const { reason } = controller.signal as { reason: unknown }
      reject(reason instanceof Error ? reason : new RunStop(RUN_FAILURE.error))
    }, { once: true })
  })

  try {
    return await Promise.race([work(controller.signal), aborted])
  } finally {
    clearTimeout(timer)
  }
}

const plan = async ({ tripId, runId }: IPlanTripJob) => {
  const [run, trip] = await Promise.all([
    repos.tripRunsRepo.findTripRunById(runId),
    repos.tripsRepo.findTripByIdUnscoped(tripId)
  ])
  if (!run || !trip || run.status === ERunStatus.SUCCEEDED || run.status === ERunStatus.FAILED) return

  const inputs = await loadRunInputs(trip)
  const unverified = inputs.facts.unenforceable.map(fact => ({ id: fact.id, kind: fact.kind, value: fact.value }))
  const started = await startOrResume(run, unverified)
  if (!started) return

  const { agentRunTimeoutSeconds } = useRuntimeConfig()
  const remainingMs = started.run.startedAt!.getTime() + agentRunTimeoutSeconds * 1000 - Date.now()
  if (remainingMs <= 0) throw new RunStop(RUN_FAILURE.timeout)

  const clock = planningClock(trip)
  if (clock.now.date > trip.startDate) throw new RunStop(RUN_FAILURE.tripStarted)

  const dates = listTripDates(trip.startDate, trip.endDate)
  const destinationEntries = inputs.candidates.filter(entry => entry.cityId === trip.destination.id)
  if (destinationEntries.length === 0) throw new RunStop(RUN_FAILURE.noDestinationOptions)

  // Every candidate removed by a hard constraint is disclosed, not only the ones the agent happens to search
  const exclusions = new Map<string, TRunExclusion>(started.run.exclusions.map(e => [exclusionKey(e), e]))
  inputs.candidates
    .flatMap(entry => toExclusions(entry, findViolatedFacts(entry, inputs.facts.hard), inputs.facts))
    .forEach(exclusion => exclusions.set(exclusionKey(exclusion), exclusion))
  await repos.tripRunsRepo.updateTripRunExclusions(runId, [...exclusions.values()])

  if (dates.length > 1) {
    const stays = destinationEntries.filter(entry => entry.kind === EItemKind.STAY)
    if (stays.length === 0) throw new RunStop(RUN_FAILURE.noStayInCatalogue)
    if (stays.every(stay => findViolatedFacts(stay, inputs.facts.hard).length > 0)) throw new RunStop(RUN_FAILURE.noStayFits)
  }

  const controller = new AbortController()
  const tools = buildPlanningTools({
    trip,
    runId,
    dates,
    travellers: inputs.travellers,
    facts: inputs.facts,
    candidates: inputs.candidates,
    exclusions,
    clock,
    signal: controller.signal,
    onRejectedOut: () => { controller.abort(new RunStop(RUN_FAILURE.rejectedTwice)) }
  })

  await runWithDeadline(signal => useAgentService().runAgent({
    threadId: runId,
    message: buildPlanningMessage(trip, clock),
    systemPrompt: PLANNING_SYSTEM_PROMPT,
    tools,
    signal,
    resume: started.resume
  }), remainingMs, controller)

  const settled = await repos.tripRunsRepo.findTripRunById(runId)
  if (!settled?.draftPlan) throw new RunStop(RUN_FAILURE.noPlan)

  const refs = settled.draftPlan.days.flatMap(day => day.items.map(item => item.ref))
  const [entries, days] = await Promise.all([
    repos.catalogueEntriesRepo.findCatalogueEntriesByRefs(refs),
    repos.tripDaysRepo.findTripDaysByTripId(tripId)
  ])
  const entriesByRef = new Map(entries.map(e => [e.ref, e]))
  // save_plan checked every ref, but a catalogue row can still go away before the plan is written
  if (refs.some(ref => !entriesByRef.has(ref))) throw new RunStop(RUN_FAILURE.catalogueChanged)

  await finishRun({ tripId, runId, plan: settled.draftPlan, days, entriesByRef })
}

/**
 * pg-boss handler for one run. Every exit ends the run `ready` or `failed` and the job completes — a planning
 * failure is never retried. Only a crash (the process dies) leaves the job active for boot recovery.
 */
export const runPlanTripJob = async (job: IPlanTripJob) => {
  try {
    await plan(job)
  } catch (error) {
    const reason = error instanceof RunStop ? error.reason : RUN_FAILURE.error
    if (!(error instanceof RunStop)) {
      console.error('[planning] run error', job.tripId, error instanceof Error ? `${error.name}: ${error.message.slice(0, 200)}` : 'unknown')
    }
    await failRun(job.tripId, job.runId, reason)
  }
}
