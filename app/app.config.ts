export default defineAppConfig({
  ui: {
    colors: {
      primary: 'forest',
      neutral: 'moss',
      rule: 'ember',
      success: 'forest',
      error: 'red'
    },

    button: {
      slots: {
        base: 'rounded-xl font-semibold'
      }
    },

    badge: {
      slots: {
        base: 'rounded-full font-semibold'
      }
    },

    card: {
      slots: {
        root: 'rounded-2xl'
      }
    },

    alert: {
      slots: {
        root: 'rounded-xl'
      }
    },

    input: {
      slots: {
        base: 'rounded-xl'
      }
    },

    textarea: {
      slots: {
        base: 'rounded-xl'
      }
    },

    select: {
      slots: {
        base: 'rounded-xl'
      }
    }
  }
})
