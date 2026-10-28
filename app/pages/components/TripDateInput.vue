<template>
  <UInputDate
    ref="input"
    v-model="date"
    :minValue="minValue"
    size="xl"
    class="w-full"
  >
    <template #trailing>
      <UPopover v-model:open="calendarOpen" :reference="input?.inputsRef[0]?.$el">
        <UButton
          color="neutral"
          variant="link"
          size="sm"
          icon="icon:calendar"
          :aria-label="calendarLabel"
          class="px-0"
        />

        <template #content>
          <UCalendar v-model="date" :minValue="minValue" class="p-2" />
        </template>
      </UPopover>
    </template>
  </UInputDate>
</template>

<script lang="ts" setup>
import { getLocalTimeZone, parseDate, today } from '@internationalized/date'
import type { CalendarDate } from '@internationalized/date'

// ISO date (YYYY-MM-DD), '' when empty — the shape the request schema takes
const model = defineModel<string>({ required: true })

const { min } = defineProps<{
  // ISO date; defaults to today
  min?: string
  calendarLabel: string
}>()

const input = useTemplateRef('input')
const calendarOpen = ref(false)

const minValue = computed(() => min ? parseDate(min) : today(getLocalTimeZone()))

const date = computed({
  get: () => model.value ? parseDate(model.value) : undefined,
  set: (value: CalendarDate | null | undefined) => {
    model.value = value?.toString() ?? ''
    calendarOpen.value = false
  }
})
</script>
