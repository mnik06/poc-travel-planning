import { usersRepo } from './users.repo'

import type { TDrizzle } from '~~/server/utils/drizzle'

export const buildRepos = (db: TDrizzle) => ({
  usersRepo: usersRepo(db)
})

export type TRepos = ReturnType<typeof buildRepos>

let cached: TRepos | undefined

export const repos: TRepos = new Proxy({} as TRepos, {
  get (_target, prop: string) {
    cached ??= buildRepos(useDrizzle())

    return cached[prop as keyof TRepos]
  }
})
