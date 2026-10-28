<template>
  <div class="flex flex-col gap-6">
    <div>
      <h1 class="font-display font-bold text-3xl tracking-tight text-highlighted">
        Log in
      </h1>
      <p class="text-muted">
        Pick up your trips where the planner left them.
      </p>
    </div>

    <UEmpty
      icon="icon:mail"
      title="Login form"
      description="Email and password."
      variant="naked"
    />

    <p class="text-sm text-muted">
      New here?
      <ULink :to="{ name: 'signup' }" class="font-semibold text-primary">
        Create an account
      </ULink>
    </p>
  </div>
</template>

<script lang="ts" setup>
definePageMeta({ layout: 'auth' })

useHead({ title: 'Log in' })
</script>
