<template>
  <KitSection title="Plan">
    <template #description>
      <code>PlanDay</code> draws the trail, <code>PlanTrailItem</code> places the marker,
      <code>PlanItemCard</code> shows one grounded item. Every price, time and place comes with its catalogue
      source; a gap is shown with <code>MissingFact</code>, never filled in.
    </template>

    <div class="flex flex-wrap gap-4 text-sm">
      <span v-for="marker in markers" :key="marker.kind" class="inline-flex items-center gap-2">
        <PlanItemMarker :kind="marker.kind" />
        {{ marker.label }}
      </span>
    </div>

    <NothingBookedNotice />

    <PlanDay label="Day 3" date="Sat 14 Nov" title="Sintra">
      <template #actions>
        <UButton variant="outline" color="neutral" icon="icon:pencil">
          Edit day
        </UButton>
      </template>

      <PlanTrailItem v-for="item in items" :key="item.id" :kind="item.kind">
        <PlanItemCard :item="item" />
      </PlanTrailItem>

      <template #after>
        <PlanDayNote class="ml-10">
          Wear good shoes, Sintra is steep.
        </PlanDayNote>
      </template>
    </PlanDay>

    <div class="pl-10">
      <PlanItemCard :item="items[1]!">
        <template #actions>
          <UButton variant="outline" color="error" icon="icon:trash-2">
            Remove from plan
          </UButton>
        </template>
      </PlanItemCard>
    </div>
  </KitSection>
</template>

<script lang="ts" setup>
import { EItemKind } from '~~/shared/schemas/trips/ItemKind'

const markers = [
  { kind: EItemKind.STAY, label: 'Stay' },
  { kind: EItemKind.PLACE, label: 'Place' },
  { kind: EItemKind.TRANSPORT, label: 'Transport' }
]

const items: IPlanItem[] = [
  {
    id: 't2',
    kind: EItemKind.TRANSPORT,
    name: 'Train',
    time: '09:11',
    timeNote: 'Departs',
    transport: { from: 'Rossio', to: 'Sintra', arrives: '09:51' },
    why: 'Arrives in time for the 10:30 palace entry.',
    price: '€2.40 per person',
    source: 'transport/tr-0031'
  },
  {
    id: 'g',
    kind: EItemKind.PLACE,
    name: 'Palácio da Pena',
    time: '10:30',
    timeNote: 'Timed entry',
    why: 'Earliest timed entry listed in the catalogue.',
    price: '€20 per adult',
    source: 'places/lis-410'
  },
  {
    id: 'i',
    kind: EItemKind.PLACE,
    name: 'Raiz Vegetarian Kitchen, Sintra',
    time: null,
    why: 'Vegetarian restaurant near Sintra station.',
    price: null,
    source: 'places/lis-433'
  },
  {
    id: 'a',
    kind: EItemKind.STAY,
    name: 'Casa do Largo, Graça',
    time: '21:00',
    timeNote: 'Back at stay',
    why: 'Same stay as Day 1.',
    price: '€142 per night',
    source: 'stays/lis-014'
  }
]
</script>
