<template>
  <div class="flex items-center gap-3">
    <div
      aria-hidden="true"
      class="size-13 shrink-0 rounded-full flex items-center justify-center font-display font-bold text-lg"
      :class="tones[tone]"
    >
      {{ initials }}
    </div>
    <div>
      <div class="font-semibold text-[17px] text-highlighted">
        {{ name }}
      </div>
      <div class="text-[13px] text-muted">
        {{ role }}
      </div>
    </div>
  </div>
</template>

<script lang="ts" setup>
type TPersonTone = 'party' | 'traveller' | 'companion'

withDefaults(defineProps<{
  name: string
  role: string
  initials: string
  tone?: TPersonTone
}>(), {
  tone: 'companion'
})

const tones: Record<TPersonTone, string> = {
  party: 'bg-inverted text-inverted',
  traveller: 'bg-primary text-inverted',
  companion: 'bg-primary-100 text-primary-900'
}
</script>
