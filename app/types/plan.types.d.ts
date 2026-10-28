// View shape for a plan item until the trip Res schema lands in shared/schemas/trips/
interface IPlanItem {
  id: string
  kind: import('~~/shared/schemas/trips/ItemKind').EItemKind
  name: string
  time: string | null
  timeNote?: string
  why: string
  price: string | null
  source: string
  transport?: {
    from: string
    to: string
    arrives: string
  }
}
