<template>
  <KitSection title="Profile and knowledge graph">
    <template #description>
      A person node connects to their facts. A solid ember line is a hard rule, a dashed green line is a preference.
    </template>

    <div class="flex flex-col gap-6 p-6 rounded-2xl bg-default border border-default">
      <div class="flex flex-wrap gap-8">
        <PersonNode name="Everyone" role="Olena and Taras" initials="O+T" tone="party" />
        <PersonNode name="Olena" role="You, the traveller" initials="O" tone="traveller" />
        <PersonNode name="Taras" role="Travels with Olena" initials="T" />
      </div>

      <div class="flex flex-wrap items-stretch">
        <PersonNode name="Everyone" role="Olena and Taras" initials="O+T" tone="party" class="basis-48 py-3" />
        <div class="flex-1 basis-72 min-w-0 flex flex-col gap-2.5 pl-6 border-l-2 border-default">
          <ProfileFactCard
            v-for="fact in facts"
            :key="fact.value"
            :kind="fact.kind"
            :domain="fact.domain"
            :value="fact.value"
            connected
            removable
          />
        </div>
      </div>

      <ProfileFactCard
        :kind="EPreferenceKind.PREFERENCE"
        :domain="EPreferenceDomain.STAY"
        value="Quiet, walkable neighbourhood"
        subject="Olena"
      />
    </div>
  </KitSection>
</template>

<script lang="ts" setup>
import { EPreferenceDomain } from '~~/shared/schemas/knowledge-graph/PreferenceDomain'
import { EPreferenceKind } from '~~/shared/schemas/knowledge-graph/PreferenceKind'

const facts = [
  { kind: EPreferenceKind.HARD_CONSTRAINT, domain: EPreferenceDomain.FOOD, value: 'Vegetarian, no meat or fish' },
  { kind: EPreferenceKind.HARD_CONSTRAINT, domain: EPreferenceDomain.TRANSPORT, value: 'No red-eye flights' },
  { kind: EPreferenceKind.PREFERENCE, domain: EPreferenceDomain.TRANSPORT, value: 'Direct flights' }
]
</script>
