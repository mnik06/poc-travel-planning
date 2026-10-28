import type { IRunFacts } from '../factRules'
import type { TPlanningClock } from '../planTime'

import type { TSavePlanInput } from '~~/server/types/agent/SavePlanInput'
import type { TCatalogueEntry } from '~~/server/types/catalogue/CatalogueEntry'
import type { TCitedFact } from '~~/shared/schemas/trips/CitedFactSchema'
import type { TTrip } from '~~/server/types/trips/Trip'
import { EItemKind } from '~~/shared/schemas/trips/ItemKind'

export type TTransportEntry = Extract<TCatalogueEntry, { kind: EItemKind.TRANSPORT }>

export interface IPlanContext {
  input: TSavePlanInput
  trip: TTrip
  dates: string[]
  firstDate: string
  lastDate: string
  entriesByRef: Map<string, TCatalogueEntry>
  facts: IRunFacts
  // Catalogue refs of items the traveller removed
  removedRefs: Set<string>
  clock: TPlanningClock
}

// One accepted plan item: catalogue entry resolved, times applied, citations checked
export interface IPlacedItem {
  date: string
  entry: TCatalogueEntry
  time: string
  why: string
  citedFacts: TCitedFact[]
}

export const label = (entry: TCatalogueEntry) => `"${entry.name}" (${entry.ref})`

export const isTransport = (entry: TCatalogueEntry): entry is TTransportEntry => entry.kind === EItemKind.TRANSPORT

const isLeg = (entry: TCatalogueEntry, fromCityId: number, toCityId: number) => {
  return isTransport(entry) && entry.cityId === fromCityId && entry.attributes.toCityId === toCityId
}

export const isOutbound = (ctx: IPlanContext, item: IPlacedItem) => {
  return item.date === ctx.firstDate && isLeg(item.entry, ctx.trip.origin.id, ctx.trip.destination.id)
}

export const isInbound = (ctx: IPlanContext, item: IPlacedItem) => {
  return item.date === ctx.lastDate && isLeg(item.entry, ctx.trip.destination.id, ctx.trip.origin.id)
}

// A gap without a date covers the whole trip
export const hasGap = (ctx: IPlanContext, kind: EItemKind, date: string | null) => {
  return ctx.input.gaps.some(gap => gap.kind === kind && (date === null || !gap.date || gap.date === date))
}
