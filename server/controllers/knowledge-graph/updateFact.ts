import { compileFactRule } from './compileFactRule/compileFactRule'

import { repos } from '~~/server/repos'
import { createUserError } from '~~/server/utils/errorUtils'
import type { TUpdateFactReq } from '~~/shared/schemas/knowledge-graph/UpdateFactReqSchema'

const notFound = () => createUserError({ statusCode: 404, message: 'This preference wasn\'t found.' })

export const updateFact = async (userId: string, factId: string, update: TUpdateFactReq) => {
  const fact = await repos.profileFactsRepo.findProfileFactById(userId, factId)
  if (!fact) throw notFound()

  if (update.subjectPersonId) {
    const person = await repos.peopleRepo.findPersonById(userId, update.subjectPersonId)
    if (!person) throw createUserError({ statusCode: 404, message: 'This person wasn\'t found.' })
  }

  const next = {
    kind: update.kind ?? fact.kind,
    domain: update.domain ?? fact.domain,
    value: update.value ?? fact.value
  }
  // kind and domain change what the rule means (remove vs rank, which entries), so they recompile too
  const needsCompile = next.kind !== fact.kind || next.domain !== fact.domain || next.value !== fact.value
  const compiled = needsCompile ? await compileFactRule(next) : {}

  const updated = await repos.profileFactsRepo.updateProfileFact(userId, factId, { ...update, ...compiled })
  if (!updated) throw notFound()

  return updated
}
