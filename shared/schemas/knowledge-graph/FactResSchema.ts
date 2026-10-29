import { z } from 'zod'

import { EPreferenceDomain } from '~~/shared/schemas/knowledge-graph/PreferenceDomain'
import { EPreferenceKind } from '~~/shared/schemas/knowledge-graph/PreferenceKind'
import { RuleExampleSchema } from '~~/shared/schemas/knowledge-graph/RuleExampleSchema'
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
  ruleExamples: z.array(RuleExampleSchema).nullable(),
  updatedAt: z.date().transform(d => d.toISOString())
})

export type TFactRes = z.infer<typeof FactResSchema>
