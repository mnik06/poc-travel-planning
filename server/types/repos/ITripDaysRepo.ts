import type { TTripDay } from '~~/server/types/trips/TripDay'

export type TTripDayUpdate = Partial<Pick<TTripDay, 'title' | 'note' | 'titleSetByTraveller'>>

export interface ITripDaysRepo {
  insertTripDays: (days: Pick<TTripDay, 'tripId' | 'position' | 'date'>[]) => Promise<TTripDay[]>
  findTripDaysByTripId: (tripId: string) => Promise<TTripDay[]>
  findTripDayById: (tripId: string, dayId: string) => Promise<TTripDay | undefined>
  updateTripDay: (tripId: string, dayId: string, update: TTripDayUpdate) => Promise<TTripDay | undefined>
  // Only fills an empty title: a title the traveller set (or one from an earlier plan) is kept
  fillTripDayTitle: (dayId: string, title: string) => Promise<void>
}
