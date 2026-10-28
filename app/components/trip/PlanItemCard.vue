<template>
  <article class="grid grid-cols-[76px_minmax(0,1fr)] gap-x-4 gap-y-1 px-4.5 py-4 rounded-2xl bg-default border border-muted">
    <div class="row-span-3">
      <template v-if="item.time">
        <div class="font-display font-bold text-[22px] leading-tight tabular-nums text-highlighted">
          {{ item.time }}
        </div>
        <div class="text-[13px] text-muted">
          {{ item.timeNote }}
        </div>
      </template>
      <MissingFact v-else class="text-[13px] leading-snug">
        Time not in catalogue
      </MissingFact>
    </div>

    <div class="flex flex-wrap items-center justify-between gap-2">
      <h3 class="font-display font-semibold text-xl leading-snug text-highlighted">
        {{ item.name }}
      </h3>
      <div class="flex items-center gap-1.5">
        <span class="text-[13px] text-muted">{{ kindLabels[item.kind] }}</span>
        <UBadge color="primary" variant="soft">
          Planned
        </UBadge>
      </div>
    </div>

    <div v-if="item.transport" class="flex flex-wrap items-center gap-2 font-semibold text-[15px]">
      <span>{{ item.transport.from }}</span>
      <Icon name="move-right" class="size-5 text-muted" />
      <span>{{ item.transport.to }}</span>
      <span class="font-normal text-muted">arrives {{ item.transport.arrives }}</span>
    </div>

    <p class="text-[15px] text-toned" :class="{ 'col-start-2': item.transport }">
      {{ item.why }}
    </p>

    <div class="col-start-2 flex flex-wrap items-center justify-between gap-2 mt-1 text-[13px] text-muted">
      <strong v-if="item.price" class="font-semibold text-highlighted">{{ item.price }}</strong>
      <MissingFact v-else>
        Price not in catalogue
      </MissingFact>
      <span>Source: catalogue entry {{ item.source }}</span>
    </div>

    <div v-if="$slots.actions" class="col-start-2 mt-2">
      <slot name="actions" />
    </div>
  </article>
</template>

<script lang="ts" setup>
import { EItemKind } from '~~/shared/schemas/trips/ItemKind'

defineProps<{
  item: IPlanItem
}>()

const kindLabels: Record<EItemKind, string> = {
  [EItemKind.STAY]: 'Stay',
  [EItemKind.PLACE]: 'Place',
  [EItemKind.TRANSPORT]: 'Transport'
}
</script>
