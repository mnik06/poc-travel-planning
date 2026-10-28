import { createFact } from '~~/server/controllers/knowledge-graph/createFact'
import { CreateFactReqSchema } from '~~/shared/schemas/knowledge-graph/CreateFactReqSchema'
import { FactResSchema } from '~~/shared/schemas/knowledge-graph/FactResSchema'

export default defineEventHandler(async (event) => {
  const body = await readValidatedBody(event, b => CreateFactReqSchema.parse(b))
  const fact = await createFact(event.context.user!.id, body)

  setResponseStatus(event, 201)

  return FactResSchema.parse(fact)
})
