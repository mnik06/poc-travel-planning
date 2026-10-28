import type { z } from 'zod'

import { CreateFactReqSchema } from '~~/shared/schemas/knowledge-graph/CreateFactReqSchema'

export const UpdateFactReqSchema = CreateFactReqSchema.partial().refine(
  update => Object.values(update).some(value => value !== undefined),
  'Change at least one field'
)

export type TUpdateFactReq = z.infer<typeof UpdateFactReqSchema>
