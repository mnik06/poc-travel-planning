<template>
  <div class="flex flex-col gap-4">
    <h1 class="text-2xl font-semibold">
      Plan a trip
    </h1>

    <UAlert
      :color="health?.dbConnected ? 'success' : 'error'"
      variant="subtle"
      :title="health?.dbConnected ? 'API and database are up' : 'Database is not reachable'"
    />
  </div>
</template>

<script lang="ts" setup>
const { data: health } = await useFetch('/api/health')
</script>
