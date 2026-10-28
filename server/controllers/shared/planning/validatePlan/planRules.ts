import type { IPlacedItem, IPlanContext } from './planContext'
import { hasGap, isInbound, isOutbound, isTransport, label } from './planContext'

import { EPlaceCategory } from '~~/shared/schemas/catalogue/PlaceCategory'
import { EItemKind } from '~~/shared/schemas/trips/ItemKind'

const MIN_PLACES_PER_DAY = 2
const MAX_PLACES_PER_DAY = 4

const checkGapDates = (ctx: IPlanContext) => ctx.input.gaps
  .filter(gap => gap.date && !ctx.dates.includes(gap.date))
  .map(gap => `Gap date ${gap.date} is not a date of this trip.`)

// One stay covers every night and sits on day 1; a same-day trip has none
const checkStay = (ctx: IPlanContext, items: IPlacedItem[]) => {
  const nights = ctx.dates.length - 1
  const stays = items.filter(item => item.entry.kind === EItemKind.STAY)
  if (nights === 0) return stays.length > 0 ? ['This trip has no nights, so it needs no stay.'] : []

  const [stay] = stays
  if (!stay) return hasGap(ctx, EItemKind.STAY, null) ? [] : [`No stay for the ${nights} night(s): add one or state a stay gap.`]

  const errors: string[] = []
  if (stays.length > 1) errors.push('Use one stay for the whole trip, placed on the first day.')
  if (stay.date !== ctx.firstDate || stay.entry.cityId !== ctx.trip.destination.id) {
    errors.push(`The stay ${label(stay.entry)} must be at the destination and placed on ${ctx.firstDate}.`)
  }

  return errors
}

// Transport is the trip's two legs, or a hop between the destination and a nearby city
const checkTransport = (ctx: IPlanContext, date: string, dayItems: IPlacedItem[]) => {
  const { origin, destination } = ctx.trip
  const errors: string[] = []

  for (const item of dayItems) {
    if (!isTransport(item.entry) || isOutbound(ctx, item) || isInbound(ctx, item)) continue
    const { cityId, attributes: { toCityId } } = item.entry
    const leavesDestination = cityId === destination.id && toCityId !== origin.id
    const returnsToDestination = toCityId === destination.id && cityId !== origin.id
    const isExcursion = leavesDestination || returnsToDestination
    if (!isExcursion) {
      errors.push(`${label(item.entry)} doesn't fit this day; trip legs go ${origin.name} → ${destination.name} on ${ctx.firstDate} and back on ${ctx.lastDate}.`)
    }
  }

  const missingGap = !hasGap(ctx, EItemKind.TRANSPORT, date)
  if (date === ctx.firstDate && missingGap && !dayItems.some(item => isOutbound(ctx, item))) {
    errors.push(`no transport from ${origin.name} to ${destination.name}: add one or state a transport gap for this date.`)
  }
  if (date === ctx.lastDate && missingGap && !dayItems.some(item => isInbound(ctx, item))) {
    errors.push(`no transport back to ${origin.name}: add one or state a transport gap for this date.`)
  }

  return errors
}

const checkPlaceCount = (ctx: IPlanContext, date: string, places: IPlacedItem[]) => {
  const errors: string[] = []
  if (places.length > MAX_PLACES_PER_DAY) errors.push(`${places.length} places; plan at most ${MAX_PLACES_PER_DAY} a day.`)

  const hasFood = places.some(({ entry }) => entry.kind === EItemKind.PLACE && entry.attributes.category === EPlaceCategory.FOOD)
  if ((places.length < MIN_PLACES_PER_DAY || !hasFood) && !hasGap(ctx, EItemKind.PLACE, date)) {
    errors.push(`plan ${MIN_PLACES_PER_DAY}–${MAX_PLACES_PER_DAY} places including at least one food place, or state a place gap for this date.`)
  }

  return errors
}

// Places fit between arrival and the way home; a place outside the destination needs a hop there that arrives first.
// The origin is never a place's city: the traveller is away from it for the whole trip
const checkPlaceReach = (ctx: IPlanContext, dayItems: IPlacedItem[], places: IPlacedItem[]) => {
  const { origin, destination } = ctx.trip
  const transports = dayItems.flatMap(item => isTransport(item.entry) ? [item.entry] : [])
  const outbound = dayItems.find(item => isOutbound(ctx, item))
  const inbound = dayItems.find(item => isInbound(ctx, item))
  const arrival = outbound && isTransport(outbound.entry) ? outbound.entry.attributes : undefined
  const errors: string[] = []

  for (const place of places) {
    const { cityId, cityName } = place.entry
    if (cityId === origin.id) {
      errors.push(`${label(place.entry)} is in ${origin.name}, where the trip starts; plan places in ${destination.name} or a city near it.`)
    } else if (cityId !== destination.id) {
      const hop = transports.find(t => t.attributes.toCityId === cityId)
      if (!hop) {
        errors.push(`${label(place.entry)} is in ${cityName}; it needs transport to ${cityName} on the same day.`)
      } else if (!hop.attributes.arrivesNextDay && place.time < hop.attributes.arrives) {
        errors.push(`${label(place.entry)} at ${place.time} is before the arrival in ${cityName} at ${hop.attributes.arrives}.`)
      }
    }
    if (arrival && !arrival.arrivesNextDay && place.time < arrival.arrives) {
      errors.push(`${label(place.entry)} at ${place.time} is before the arrival at ${arrival.arrives}.`)
    }
    if (inbound && place.time >= inbound.time) {
      errors.push(`${label(place.entry)} at ${place.time} is after the departure home at ${inbound.time}.`)
    }
  }

  return errors
}

/** Whole-plan shape: stay, both legs, 2–4 places a day with food — each missing piece placed or stated as a gap. */
export const checkPlanRules = (ctx: IPlanContext, items: IPlacedItem[]) => {
  const dayErrors = ctx.dates.flatMap((date) => {
    const dayItems = items.filter(item => item.date === date)
    const places = dayItems.filter(item => item.entry.kind === EItemKind.PLACE)

    return [
      ...checkTransport(ctx, date, dayItems),
      ...checkPlaceCount(ctx, date, places),
      ...checkPlaceReach(ctx, dayItems, places)
    ].map(error => `${date}: ${error}`)
  })

  return [...checkGapDates(ctx), ...checkStay(ctx, items), ...dayErrors]
}
