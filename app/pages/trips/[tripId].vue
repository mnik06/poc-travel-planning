<template>
  <div class="flex flex-col gap-6">
    <div class="flex flex-col gap-3">
      <TripStatusBadge :status="ETripStatus.PLANNING" class="self-start" />
      <h1 class="font-display font-bold text-6xl leading-none tracking-tight text-highlighted">
        Trip
      </h1>
    </div>

    <UNavigationMenu :items="tabs" highlight class="border-b border-default" />

    <NuxtPage />
  </div>
</template>

<script lang="ts" setup>
import type { NavigationMenuItem } from '@nuxt/ui'
import { ETripStatus } from '~~/shared/schemas/trips/TripStatus'

const { tripId } = useRoute('trips-tripId').params

// Tabs are child routes, not local state: the WhatsApp link has to land on the plan tab directly
const tabs: NavigationMenuItem[] = [
  {
    label: 'Conversation',
    icon: 'icon:messages-square',
    to: { name: 'trips-tripId-conversation', params: { tripId } }
  },
  { label: 'Plan', icon: 'icon:route', to: { name: 'trips-tripId-plan', params: { tripId } } }
]
</script>
