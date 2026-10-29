<template>
  <aside aria-label="How this plan was made" class="flex flex-col gap-5 min-w-0">
    <section class="flex flex-col gap-3 p-5 rounded-2xl bg-default border border-default">
      <h2 class="font-display font-bold text-xl text-highlighted">
        Rules applied
      </h2>
      <p class="text-sm text-muted">
        Options that break a rule are removed before ranking.
      </p>

      <div v-for="rule in rules" :key="rule.id" class="flex flex-col gap-0.5 p-3 rounded-xl bg-ember-100 border border-ember-200">
        <div class="font-semibold text-highlighted break-words">
          {{ rule.value }}
        </div>
        <div class="text-[13px] text-ember-800">
          {{ rule.subjectName }}, {{ DOMAIN_LABELS[rule.domain] }}
        </div>
        <div class="text-sm break-words">
          Removed {{ rule.names.length }} {{ rule.names.length === 1 ? 'option' : 'options' }}: {{ formatNames(rule.names) }}.
        </div>
      </div>
      <p v-if="!rules.length" class="text-sm">
        No rule removed an option for this plan.
      </p>

      <template v-if="trip.unverifiedFacts.length">
        <h3 class="font-semibold text-highlighted">
          Judged by the planner
        </h3>
        <p class="text-sm text-muted">
          Code can't check these against the catalogue, so the planner judged them from each option's description.
        </p>
        <ul class="flex flex-col gap-1 text-sm list-disc pl-5">
          <li v-for="fact in trip.unverifiedFacts" :key="fact.id" class="break-words">
            {{ fact.value }}
          </li>
        </ul>
      </template>
    </section>

    <section class="flex flex-col gap-3 p-5 rounded-2xl bg-default border border-default">
      <h2 class="font-display font-bold text-xl text-highlighted">
        Preferences used
      </h2>
      <p class="text-sm text-muted">
        Preferences change the order, never what's allowed.
      </p>

      <div
        v-for="preference in preferences"
        :key="preference.id"
        class="flex flex-col gap-0.5 p-3 rounded-xl bg-primary-50 border border-dashed border-primary-300"
      >
        <div class="font-semibold text-highlighted break-words">
          {{ preference.value }}
        </div>
        <div class="text-[13px] text-primary-800">
          {{ preference.subjectName }}, {{ DOMAIN_LABELS[preference.domain] }}
        </div>
        <div class="text-sm break-words">
          Cited by {{ formatNames(preference.names) }}.
        </div>
        <div v-if="!preference.checkedByCode" class="text-[13px] text-muted">
          The planner's judgement, not checked by code.
        </div>
      </div>
      <p v-if="!preferences.length" class="text-sm">
        No item in this plan cites a stored preference.
      </p>

      <ULink :to="{ name: 'profile' }" class="text-sm font-semibold text-primary self-start">
        See your profile
      </ULink>
    </section>

    <section class="flex flex-col gap-3 p-5 rounded-2xl bg-default border border-default">
      <h2 class="font-display font-bold text-xl text-highlighted">
        Where the facts come from
      </h2>
      <p class="text-sm text-muted">
        Each place, time and price comes from the catalogue entry shown under it. When the catalogue doesn't have a
        fact, the plan says so instead of guessing.
      </p>
      <div class="flex flex-wrap gap-4 text-sm">
        <span v-for="kind in Object.values(EItemKind)" :key="kind" class="inline-flex items-center gap-2">
          <PlanItemMarker :kind="kind" />
          {{ ITEM_KIND_LABELS[kind] }}
        </span>
      </div>
    </section>
  </aside>
</template>

<script lang="ts" setup>
import type { TTripRes } from '~~/shared/schemas/trips/TripResSchema'
import { EPreferenceKind } from '~~/shared/schemas/knowledge-graph/PreferenceKind'
import { EItemKind } from '~~/shared/schemas/trips/ItemKind'

const { trip } = defineProps<{
  trip: TTripRes
}>()

// Grouping and counting only: the aside never claims a ranking the plan data doesn't hold
const rules = computed(() => [...Map.groupBy(trip.planRun?.exclusions ?? [], exclusion => exclusion.factId).values()]
  .map(([first, ...rest]) => ({
    id: first!.factId,
    value: first!.factValue,
    domain: first!.factDomain,
    subjectName: first!.subjectName,
    names: [...new Set([first!, ...rest].map(exclusion => exclusion.name))]
  })))

const preferences = computed(() => {
  const cited = trip.days.flatMap(day => day.items.flatMap(item => item.citedFacts
    .filter(fact => fact.kind === EPreferenceKind.PREFERENCE)
    .map(fact => ({ fact, name: item.name }))))

  return [...Map.groupBy(cited, ({ fact }) => fact.id).values()].map(group => ({
    ...group[0]!.fact,
    names: [...new Set(group.map(({ name }) => name))]
  }))
})
</script>
