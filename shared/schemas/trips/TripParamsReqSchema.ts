import { z } from 'zod'

export const TripParamsReqSchema = z.object({
  tripId: z.uuid()
})
