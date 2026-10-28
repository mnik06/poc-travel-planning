import { z } from 'zod'

import { EPreferenceKind } from '~~/shared/schemas/knowledge-graph/PreferenceKind'

export const UnverifiedFactSchema = z.object({
  id: z.uuid(),
  kind: z.enum(EPreferenceKind),
  value: z.string()
})

export type TUnverifiedFact = z.infer<typeof UnverifiedFactSchema>
