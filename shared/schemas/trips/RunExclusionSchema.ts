import { z } from 'zod'

export const RunExclusionSchema = z.object({
  ref: z.string(),
  name: z.string(),
  factId: z.uuid(),
  factValue: z.string(),
  reason: z.string()
})

export type TRunExclusion = z.infer<typeof RunExclusionSchema>
