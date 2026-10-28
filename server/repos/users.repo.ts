import { eq } from 'drizzle-orm'

import { usersTable } from '~~/server/services/drizzle/schema'
import type { IUsersRepo } from '~~/server/types/repos/IUsersRepo'
import { UserSchema } from '~~/server/types/user/User'
import type { TDrizzle } from '~~/server/utils/drizzle'

export const usersRepo = (db: TDrizzle): IUsersRepo => ({
  async findUserBySub (subId) {
    const [row] = await db
      .select()
      .from(usersTable)
      .where(eq(usersTable.subId, subId))
      .limit(1)

    return row ? UserSchema.parse(row) : undefined
  },

  async insertUser (input) {
    const [row] = await db.insert(usersTable).values(input).returning()
    if (!row) throw new Error('insertUser returned no row')

    return UserSchema.parse(row)
  }
})
