import { updateFact } from '~~/server/controllers/knowledge-graph/updateFact'
import { FactParamsReqSchema } from '~~/shared/schemas/knowledge-graph/FactParamsReqSchema'
import { FactResSchema } from '~~/shared/schemas/knowledge-graph/FactResSchema'
import { UpdateFactReqSchema } from '~~/shared/schemas/knowledge-graph/UpdateFactReqSchema'

export default defineEventHandler(async (event) => {
  const [{ factId }, body] = await Promise.all([
    getValidatedRouterParams(event, p => FactParamsReqSchema.parse(p)),
    readValidatedBody(event, b => UpdateFactReqSchema.parse(b))
  ])
  const fact = await updateFact(event.context.user!.id, factId, body)

  return FactResSchema.parse(fact)
})
