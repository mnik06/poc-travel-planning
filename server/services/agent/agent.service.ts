import { ChatAnthropic } from '@langchain/anthropic'
import type { BaseMessage } from '@langchain/core/messages'
import type { StructuredToolInterface } from '@langchain/core/tools'
import { PostgresSaver } from '@langchain/langgraph-checkpoint-postgres'
import { createDeepAgent } from 'deepagents'
import { Pool } from 'pg'

interface IRunAgentArgs {
  threadId: string
  message: string
  systemPrompt: string
  tools: StructuredToolInterface[]
}

// Checkpoint tables live in their own schema so they never collide with Drizzle-managed tables/migrations.
const CHECKPOINT_SCHEMA = 'langgraph'

let checkpointerPromise: Promise<PostgresSaver> | undefined

const getCheckpointer = () => {
  checkpointerPromise ??= (async () => {
    const pool = new Pool({ connectionString: useRuntimeConfig().databaseUrl })
    pool.on('error', (err) => {
      console.error('[agent] checkpointer idle client error', err.message)
    })

    const checkpointer = new PostgresSaver(pool, undefined, { schema: CHECKPOINT_SCHEMA })
    await checkpointer.setup()

    return checkpointer
  })().catch((error: unknown) => {
    checkpointerPromise = undefined
    throw error
  })

  return checkpointerPromise
}

const buildAgent = async ({ systemPrompt, tools }: Pick<IRunAgentArgs, 'systemPrompt' | 'tools'>) => {
  const { anthropicApiKey, agentModel } = useRuntimeConfig()

  return createDeepAgent({
    model: new ChatAnthropic({ apiKey: anthropicApiKey, model: agentModel }),
    tools,
    systemPrompt,
    checkpointer: await getCheckpointer()
  })
}

export function useAgentService () {
  async function runAgent ({ threadId, message, systemPrompt, tools }: IRunAgentArgs): Promise<BaseMessage[]> {
    const agent = await buildAgent({ systemPrompt, tools })
    const result = await agent.invoke(
      { messages: [{ role: 'user', content: message }] },
      { configurable: { thread_id: threadId } }
    )

    return result.messages
  }

  return { runAgent }
}
