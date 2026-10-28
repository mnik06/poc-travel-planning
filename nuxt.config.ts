import {
  ModalsGenerator,
  autoImportConfig,
  pagesConfig,
  typeScriptConfig
} from './.config'

export default defineNuxtConfig({
  modules: [
    '@nuxt/eslint',
    '@nuxt/ui',
    '@pinia/nuxt',
    '@vueuse/nuxt'
  ],

  ssr: false,

  pages: pagesConfig,
  components: autoImportConfig.components,
  imports: autoImportConfig.scripts,
  devtools: { enabled: true },

  app: {
    head: {
      title: 'Trip Planner',
      meta: [
        { name: 'viewport', content: 'width=device-width, initial-scale=1' }
      ]
    }
  },

  css: [
    '@/assets/styles/main.css'
  ],

  colorMode: {
    preference: 'light'
  },

  runtimeConfig: {
    databaseUrl: '',
    public: {
      appUrl: 'http://localhost:3000'
    }
  },

  experimental: {
    typedPages: true
  },
  compatibilityDate: '2025-07-15',

  vite: {
    plugins: [
      ModalsGenerator()
    ],
    resolve: {
      dedupe: ['vue-router']
    },
    optimizeDeps: {
      include: [
        'dayjs' // CJS
      ]
    }
  },

  typescript: typeScriptConfig
})
