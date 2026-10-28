<template>
  <div class="min-h-full flex flex-col bg-default">
    <header class="border-b border-default">
      <div class="max-w-5xl mx-auto px-5 h-14 flex items-center justify-between">
        <NuxtLink :to="{ name: 'index' }" class="font-semibold">
          Trip Planner
        </NuxtLink>
      </div>
    </header>

    <main class="max-w-5xl w-full mx-auto px-5 py-8 grow">
      <slot />
    </main>

    <Modals />
  </div>
</template>

<script lang="ts" setup>
useHead({
  titleTemplate: title => title ? `${title} | Trip Planner` : 'Trip Planner'
})
</script>
