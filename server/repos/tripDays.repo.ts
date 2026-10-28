import { and, asc, eq, isNull } from 'drizzle-orm'

import { tripDaysTable } from '~~/server/services/drizzle/schema'
import type { ITripDaysRepo } from '~~/server/types/repos/ITripDaysRepo'
import { TripDaySchema } from '~~/server/types/trips/TripDay'
import type { TDrizzle } from '~~/server/utils/drizzle'

export const tripDaysRepo = (db: TDrizzle): ITripDaysRepo => ({
  async insertTripDays (days) {
    if (days.length === 0) return []

    const rows = await db.insert(tripDaysTable).values(days).returning()

    return TripDaySchema.array().parse(rows)
  },

  async findTripDaysByTripId (tripId) {
    const rows = await db
      .select()
      .from(tripDaysTable)
      .where(eq(tripDaysTable.tripId, tripId))
      .orderBy(asc(tripDaysTable.position))

    return TripDaySchema.array().parse(rows)
  },

  async fillTripDayTitle (dayId, title) {
    await db
      .update(tripDaysTable)
      .set({ title })
      .where(and(eq(tripDaysTable.id, dayId), isNull(tripDaysTable.title), eq(tripDaysTable.titleSetByTraveller, false)))
  }
})
