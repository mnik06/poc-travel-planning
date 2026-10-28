<template>
  <div class="flex items-center">
    <span
      v-if="connected"
      aria-hidden="true"
      class="w-8 shrink-0 border-t-3"
      :class="isRule ? 'border-ember-500' : 'border-dashed border-primary-500'"
    />
    <div
      class="flex-1 min-w-0 flex items-center justify-between gap-3 py-3 pl-4 pr-2 rounded-2xl border"
      :class="isRule ? 'bg-ember-100 border-ember-200' : 'bg-primary-50 border-primary-200'"
    >
      <div class="min-w-0">
        <div class="font-semibold text-highlighted">
          {{ value }}
        </div>
        <div class="text-[13px]" :class="isRule ? 'text-ember-800' : 'text-primary-800'">
          {{ isRule ? 'Hard rule' : 'Preference' }} for {{ domain }}<template v-if="subject">, {{ subject }}</template>
        </div>
      </div>
      <UButton
        v-if="removable"
        icon="icon:x"
        color="neutral"
        variant="ghost"
        size="lg"
        :aria-label="`Remove ${value}`"
        @click="emit('remove')"
      />
    </div>
  </div>
</template>

<script lang="ts" setup>
import { EPreferenceKind } from '~~/shared/schemas/knowledge-graph/PreferenceKind'
import type { EPreferenceDomain } from '~~/shared/schemas/knowledge-graph/PreferenceDomain'

const { kind } = defineProps<{
  kind: EPreferenceKind
  domain: EPreferenceDomain
  value: string
  subject?: string
  connected?: boolean
  removable?: boolean
}>()

const emit = defineEmits<{
  remove: []
}>()

const isRule = computed(() => kind === EPreferenceKind.HARD_CONSTRAINT)
</script>
