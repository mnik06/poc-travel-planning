import { z } from 'zod'

import { EPreferenceDomain } from '~~/shared/schemas/knowledge-graph/PreferenceDomain'
import { EPreferenceKind } from '~~/shared/schemas/knowledge-graph/PreferenceKind'

export const CreateFactReqSchema = z.object({
  // null = the party (everyone on the trip)
  subjectPersonId: z.uuid().nullable(),
  kind: z.enum(EPreferenceKind),
  domain: z.enum(EPreferenceDomain),
  value: z.string().trim().min(1, 'Describe the preference').max(300)
})

export type TCreateFactReq = z.infer<typeof CreateFactReqSchema>
