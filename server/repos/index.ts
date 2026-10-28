import type { TDrizzle } from '~~/server/utils/drizzle'

// eslint-disable-next-line @typescript-eslint/no-unused-vars -- placeholder until the first repo lands
export const buildRepos = (db: TDrizzle) => ({})

// eslint-disable-next-line @typescript-eslint/no-generated-empty-object-type -- empty until the first repo lands
export type TRepos = ReturnType<typeof buildRepos>

let cached: TRepos | undefined

export const repos: TRepos = new Proxy({}, {
  get (_target, prop: string) {
    cached ??= buildRepos(useDrizzle())

    return cached[prop as keyof TRepos]
  }
})
