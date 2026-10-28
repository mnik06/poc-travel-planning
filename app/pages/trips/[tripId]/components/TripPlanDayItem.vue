<template>
  <PlanTrailItem :kind="item.kind">
    <PlanItemCard :item="item" :timeLabel="timeLabel">
      <PlanDayNote v-if="!editing && item.note">
        {{ item.note }}
      </PlanDayNote>

      <template v-if="editing" #actions>
        <div class="flex flex-col gap-1">
          <UFormField label="Note on this item" :name="`itemNotes.${item.id}`">
            <UTextarea v-model="dayDraft!.itemNotes[item.id]" :rows="2" autoresize class="w-full" />
          </UFormField>
          <UButton
            variant="outline"
            color="error"
            icon="icon:trash-2"
            class="self-start"
            @click="editor.removeItem(item.id)"
          >
            Remove from plan
          </UButton>
        </div>
      </template>
    </PlanItemCard>
  </PlanTrailItem>
</template>

<script lang="ts" setup>
defineProps<{
  item: TTripItemRes
  timeLabel?: string
  editing: boolean
}>()

const { dayDraft } = storeToRefs(useTripStore())
const editor = useDayEditor()
</script>
