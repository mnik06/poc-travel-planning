import type { TCatalogueEntry } from '~~/server/types/catalogue/CatalogueEntry'
import type { TProfileFact } from '~~/server/types/knowledge-graph/ProfileFact'
import type { TRunExclusion } from '~~/shared/schemas/trips/RunExclusionSchema'
import { evaluateRule, isRuleInScope } from '~~/server/utils/rules/evaluateRule'
import { EPreferenceKind } from '~~/shared/schemas/knowledge-graph/PreferenceKind'
import type { TRule } from '~~/shared/schemas/knowledge-graph/RuleSchema'
import { ERuleStatus } from '~~/shared/schemas/knowledge-graph/RuleStatus'

export type TCompiledFact = TProfileFact & { rule: TRule }

export interface IRunFacts {
  hard: TCompiledFact[]
  preferences: TCompiledFact[]
  unenforceable: TProfileFact[]
}

const isCompiled = (fact: TProfileFact): fact is TCompiledFact => fact.ruleStatus === ERuleStatus.COMPILED && fact.rule !== null

export const splitRunFacts = (facts: TProfileFact[]): IRunFacts => ({
  hard: facts.filter(isCompiled).filter(fact => fact.kind === EPreferenceKind.HARD_CONSTRAINT),
  preferences: facts.filter(isCompiled).filter(fact => fact.kind === EPreferenceKind.PREFERENCE),
  unenforceable: facts.filter(fact => !isCompiled(fact))
})

/** Hard constraints in scope for the entry that it fails — non-empty means the entry is removed. */
export const findViolatedFacts = (entry: TCatalogueEntry, hard: TCompiledFact[]) => {
  return hard.filter(fact => isRuleInScope(fact.rule, entry) && !evaluateRule(fact.rule, entry))
}

export const findMatchedPreferences = (entry: TCatalogueEntry, preferences: TCompiledFact[]) => {
  return preferences.filter(fact => isRuleInScope(fact.rule, entry) && evaluateRule(fact.rule, entry))
}

export const toExclusions = (entry: TCatalogueEntry, violated: TCompiledFact[]): TRunExclusion[] => violated.map(fact => ({
  ref: entry.ref,
  name: entry.name,
  factId: fact.id,
  factValue: fact.value,
  reason: fact.ruleSummary ?? fact.value
}))

export const exclusionKey = (exclusion: Pick<TRunExclusion, 'ref' | 'factId'>) => `${exclusion.ref}:${exclusion.factId}`
