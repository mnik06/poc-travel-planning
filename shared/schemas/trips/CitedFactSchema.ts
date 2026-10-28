import { z } from 'zod'

export const CitedFactSchema = z.object({
  id: z.uuid(),
  value: z.string()
})

export type TCitedFact = z.infer<typeof CitedFactSchema>
