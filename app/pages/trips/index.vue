<template>
  <div class="flex flex-col gap-8">
    <div class="flex flex-wrap items-end justify-between gap-4">
      <h1 class="font-display font-bold text-[44px] leading-tight tracking-tight text-highlighted">
        Your trips
      </h1>
      <UButton :to="{ name: 'index' }" icon="icon:plus">
        Plan a trip
      </UButton>
    </div>

    <UEmpty
      icon="icon:map"
      title="All trips"
      description="Destination, dates and status for every trip. Open one to see its conversation and plan."
      variant="outline"
      class="bg-default rounded-2xl"
    />
  </div>
</template>

<script lang="ts" setup>
useHead({ title: 'Trips' })
</script>
