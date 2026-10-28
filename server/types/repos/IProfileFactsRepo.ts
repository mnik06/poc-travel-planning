import type { TInsertProfileFact } from '~~/server/types/knowledge-graph/InsertProfileFact'
import type { TProfileFact } from '~~/server/types/knowledge-graph/ProfileFact'

export type TUpdateProfileFact = Partial<Omit<TInsertProfileFact, 'userId'>>

export interface IProfileFactsRepo {
  findProfileFactsByUserId: (userId: string) => Promise<TProfileFact[]>
  findProfileFactById: (userId: string, factId: string) => Promise<TProfileFact | undefined>
  // Party facts plus facts whose subject is one of `personIds`
  findProfileFactsForTravellers: (userId: string, personIds: string[]) => Promise<TProfileFact[]>
  insertProfileFact: (input: TInsertProfileFact) => Promise<TProfileFact>
  updateProfileFact: (userId: string, factId: string, update: TUpdateProfileFact) => Promise<TProfileFact | undefined>
  deleteProfileFact: (userId: string, factId: string) => Promise<number>
}
