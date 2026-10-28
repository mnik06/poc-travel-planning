<template>
  <div class="flex flex-col gap-6">
    <div>
      <h1 class="font-display font-bold text-3xl tracking-tight text-highlighted">
        Create an account
      </h1>
      <p class="text-muted">
        Your profile holds your home address, who you travel with and the rules the planner must follow.
      </p>
    </div>

    <UEmpty
      icon="icon:user-plus"
      title="Sign-up form"
      description="Name, email and password."
      variant="naked"
    />

    <p class="text-sm text-muted">
      Already have an account?
      <ULink :to="{ name: 'login' }" class="font-semibold text-primary">
        Log in
      </ULink>
    </p>
  </div>
</template>

<script lang="ts" setup>
definePageMeta({ layout: 'auth' })

useHead({ title: 'Sign up' })
</script>
