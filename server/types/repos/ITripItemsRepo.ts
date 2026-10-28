import type { TInsertTripItem } from '~~/server/types/trips/InsertTripItem'
import type { TTripItem } from '~~/server/types/trips/TripItem'

export interface ITripItemsRepo {
  insertTripItems: (items: TInsertTripItem[]) => Promise<TTripItem[]>
  // Includes removed items
  findTripItemsByTripId: (tripId: string) => Promise<TTripItem[]>
  deleteLiveTripItemsByTripId: (tripId: string) => Promise<number>
}
