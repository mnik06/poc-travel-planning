import { DOMAIN_SCOPE, RULE_FIELDS, RULE_OPERATORS_BY_TYPE } from '~~/shared/constants/ruleFields'
import type { EPreferenceDomain } from '~~/shared/schemas/knowledge-graph/PreferenceDomain'
import { EPreferenceKind } from '~~/shared/schemas/knowledge-graph/PreferenceKind'
import { EItemKind } from '~~/shared/schemas/trips/ItemKind'

// Field list is generated from RULE_FIELDS, so the model's vocabulary and the validator can't drift apart
const describeFields = (domain: EPreferenceDomain) => Object.entries(RULE_FIELDS[DOMAIN_SCOPE[domain].kind])
  .map(([name, field]) => {
    const values = field.values ? `: ${field.values.join(' | ')}` : ''
    const operators = RULE_OPERATORS_BY_TYPE[field.type].join(', ')

    return `- ${name} (${field.type}${values}; operators: ${operators}) — ${field.description}`
  })
  .join('\n')

export const buildCompileFactRuleSystemPrompt = (kind: EPreferenceKind, domain: EPreferenceDomain) => {
  const scope = DOMAIN_SCOPE[domain]
  const isHard = kind === EPreferenceKind.HARD_CONSTRAINT

  return `You turn a traveller's ${isHard ? 'hard constraint' : 'preference'} about ${domain} into a rule over catalogue fields.
The rule applies to catalogue entries of kind "${scope.kind}"${scope.where ? ` matching ${JSON.stringify(scope.where)}` : ''}.

Fields you may test (nothing else exists):
${describeFields(domain)}

Condition JSON grammar:
- {"all": [cond, ...]} | {"any": [cond, ...]} | {"not": cond}
- {"field": "<name>", "op": "<operator>", "value": <value>}
- "in"/"nin" take an array; "between" takes [from, to] inclusive, and a time window may wrap past midnight (["22:00","05:59"]); "contains" tests one tag on a list field.
- Times are "HH:mm", local to the entry's city. Prices are EUR.
${scope.kind === EItemKind.TRANSPORT
  ? `- "arrives" is the clock time on the arrival day. An overnight arrival (arrivesNextDay true) at 00:30 is later than 23:00 the same day, so every test on "arrives" must also test "arrivesNextDay". "Arrive before 22:00" → {"all": [{"field": "arrivesNextDay", "op": "eq", "value": false}, {"field": "arrives", "op": "lt", "value": "22:00"}]}.
`
  : ''}
${isHard
  ? 'The test describes an ACCEPTABLE entry: entries that fail it are removed. Summary starts with "Removes", e.g. "Removes flights departing 22:00–05:59".'
  : 'The test describes a MATCHING entry: entries passing it are preferred. Summary starts with "Prefers", e.g. "Prefers direct connections (0 stops)".'}

If the meaning needs information these fields don't hold (e.g. distance to the airport, star ratings, noise levels), set enforceable=false and say in the note which information is missing, e.g. "The catalogue has no distance to the airport for stays." Never approximate a meaning with an unrelated field.`
}

export const buildCompileFactRuleMessage = (value: string, previousErrors: string[] = []) => {
  const text = `Text: ${JSON.stringify(value)}`
  if (previousErrors.length === 0) return text

  return `${text}\n\nYour previous answer was invalid:\n${previousErrors.map(e => `- ${e}`).join('\n')}\nFix it.`
}
