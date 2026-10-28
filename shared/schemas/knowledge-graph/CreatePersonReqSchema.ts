import { z } from 'zod'

export const CreatePersonReqSchema = z.object({
  name: z.string().trim().min(1, 'Enter a name').max(100)
})

export type TCreatePersonReq = z.infer<typeof CreatePersonReqSchema>
