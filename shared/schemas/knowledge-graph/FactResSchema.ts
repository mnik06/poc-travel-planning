import { z } from 'zod'

import { EPreferenceDomain } from '~~/shared/schemas/knowledge-graph/PreferenceDomain'
import { EPreferenceKind } from '~~/shared/schemas/knowledge-graph/PreferenceKind'
import { ERuleStatus } from '~~/shared/schemas/knowledge-graph/RuleStatus'

export const FactResSchema = z.object({
  id: z.uuid(),
  subjectPersonId: z.uuid().nullable(),
  kind: z.enum(EPreferenceKind),
  domain: z.enum(EPreferenceDomain),
  value: z.string(),
  ruleStatus: z.enum(ERuleStatus),
  ruleSummary: z.string().nullable(),
  ruleNote: z.string().nullable(),
  updatedAt: z.date().transform(d => d.toISOString())
})

export type TFactRes = z.infer<typeof FactResSchema>
