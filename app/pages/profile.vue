<template>
  <div class="flex flex-col gap-8">
    <div class="max-w-[60ch]">
      <h1 class="font-display font-bold text-[44px] leading-tight tracking-tight text-highlighted">
        Your travel profile
      </h1>
      <p class="text-muted">
        The planner reads only what's stored here. It never adds a rule or preference on its own.
      </p>
    </div>

    <UEmpty
      icon="icon:waypoints"
      title="Knowledge graph"
      description="Home address, the people you travel with, and their hard rules and preferences for stays, food and transport."
      variant="outline"
      class="bg-default rounded-2xl"
    />
  </div>
</template>

<script lang="ts" setup>
useHead({ title: 'Profile' })
</script>
