import type { IRunFacts } from '../factRules'
import type { TPlanningClock } from '../planTime'

import { buildSavedPlan } from './buildSavedPlan'
import { placeItems } from './placeItems'
import { checkPlanRules } from './planRules'

import type { TSavePlanInput } from '~~/server/types/agent/SavePlanInput'
import type { TCatalogueEntry } from '~~/server/types/catalogue/CatalogueEntry'
import type { TRunExclusion } from '~~/shared/schemas/trips/RunExclusionSchema'
import type { TSavedPlan } from '~~/server/types/trips/SavedPlan'
import type { TTrip } from '~~/server/types/trips/Trip'

interface IValidatePlanArgs {
  input: TSavePlanInput
  trip: TTrip
  dates: string[]
  entriesByRef: Map<string, TCatalogueEntry>
  facts: IRunFacts
  removedRefs: Set<string>
  clock: TPlanningClock
  exclusions: TRunExclusion[]
}

/**
 * Code-side gate for `save_plan`: every rule the plan must hold that code can check. Returns the errors to send
 * back to the agent, or the plan with facts resolved (cited facts copied with their kind, domain and subject; catalogue times applied).
 */
export const validatePlan = ({ exclusions, ...args }: IValidatePlanArgs): { errors: string[]; plan?: TSavedPlan } => {
  const ctx = { ...args, firstDate: args.dates[0]!, lastDate: args.dates[args.dates.length - 1]! }

  const placed = placeItems(ctx)
  const errors = [...placed.errors, ...checkPlanRules(ctx, placed.items)]
  if (errors.length > 0) return { errors }

  return { errors: [], plan: buildSavedPlan(ctx, placed.items, placed.titles, exclusions) }
}
