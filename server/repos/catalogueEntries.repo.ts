import { and, asc, eq, inArray } from 'drizzle-orm'

import { catalogueEntriesTable } from '~~/server/services/drizzle/schema'
import { CatalogueEntrySchema } from '~~/server/types/catalogue/CatalogueEntry'
import type { ICatalogueEntriesRepo } from '~~/server/types/repos/ICatalogueEntriesRepo'
import type { TDrizzle } from '~~/server/utils/drizzle'

export const catalogueEntriesRepo = (db: TDrizzle): ICatalogueEntriesRepo => ({
  async findCatalogueEntriesByCities (cityIds, kind) {
    if (cityIds.length === 0) return []

    const rows = await db
      .select()
      .from(catalogueEntriesTable)
      .where(and(
        inArray(catalogueEntriesTable.cityId, cityIds),
        kind ? eq(catalogueEntriesTable.kind, kind) : undefined
      ))
      .orderBy(asc(catalogueEntriesTable.ref))

    return CatalogueEntrySchema.array().parse(rows)
  },

  async findCatalogueEntriesByRefs (refs) {
    if (refs.length === 0) return []

    const rows = await db
      .select()
      .from(catalogueEntriesTable)
      .where(inArray(catalogueEntriesTable.ref, refs))

    return CatalogueEntrySchema.array().parse(rows)
  }
})
