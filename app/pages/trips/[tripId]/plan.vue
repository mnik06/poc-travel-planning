<template>
  <div class="flex flex-col gap-6">
    <NothingBookedNotice />

    <UEmpty
      icon="icon:route"
      title="Day-by-day plan"
      description="Stays, places and transport on the trail. While planning: the status. If it failed: why."
      variant="outline"
      class="bg-default rounded-2xl"
    />
  </div>
</template>

<script lang="ts" setup>
useHead({ title: 'Plan' })
</script>
