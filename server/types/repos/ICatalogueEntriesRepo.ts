import type { TCatalogueEntry } from '~~/server/types/catalogue/CatalogueEntry'
import type { EItemKind } from '~~/shared/schemas/trips/ItemKind'

export interface ICatalogueEntriesRepo {
  findCatalogueEntriesByCities: (cityIds: number[], kind?: EItemKind) => Promise<TCatalogueEntry[]>
  findCatalogueEntriesByRefs: (refs: string[]) => Promise<TCatalogueEntry[]>
}
