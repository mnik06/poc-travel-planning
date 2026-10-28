import type { TInsertUser } from '~~/server/types/user/InsertUser'
import type { TUser } from '~~/server/types/user/User'

export interface IUsersRepo {
  findUserBySub: (subId: string) => Promise<TUser | undefined>
  insertUser: (input: TInsertUser) => Promise<TUser>
}
