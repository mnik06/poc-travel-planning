import type { NuxtConfig } from 'nuxt/schema'

export const typeScriptConfig: NuxtConfig['typescript'] = {
  strict: true,

  tsConfig: {
    include: [
      '../dts/**/*'
    ]
  },
  nodeTsConfig: {
    include: [
      '../*.config.*',
      '../.config/**/*',
      '../supabase/seed/**/*.ts'
    ]
  }
}
