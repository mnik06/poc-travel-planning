<template>
  <div class="flex flex-col gap-8">
    <div class="max-w-[60ch]">
      <h1 class="font-display font-bold text-[44px] leading-tight tracking-tight text-highlighted">
        Where are you going?
      </h1>
      <p class="text-muted">
        Tell the planner the basics, then close this page. You get one WhatsApp message when the plan is ready.
      </p>
    </div>

    <UEmpty
      icon="icon:map"
      title="Trip request form"
      description="Starting point (defaults to your home address), destination, dates, who's going, WhatsApp number and opt-in."
      variant="outline"
      class="bg-default rounded-2xl"
    />
  </div>
</template>

<script lang="ts" setup>
useHead({ title: 'Plan a trip' })
</script>
