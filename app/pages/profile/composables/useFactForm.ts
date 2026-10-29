import type { FormError } from '@nuxt/ui'

/** "Add to your profile" / "Edit": one form for both; a save waits for the server's rule check (up to ~40 s). */
export function useFactForm () {
  const profileStore = useProfileStore()
  const { draft, editingFactId, editingFact, factUpdate, hasUnsavedEdit, factSaving, confirmation } = storeToRefs(profileStore)
  const refresh = useProfileRefresh()
  const { openModal } = useModals()

  function edit (fact: TProfileFact) {
    if (factSaving.value || editingFactId.value === fact.id) return

    if (hasUnsavedEdit.value) {
      openModal('AppConfirmModal', {
        title: 'Discard changes?',
        description: `Your changes to '${editingFact.value?.value}' haven't been saved.`,
        confirmLabel: 'Discard',
        onConfirm: () => { profileStore.startEdit(fact) }
      })

      return
    }

    profileStore.startEdit(fact)
  }

  function cancel () {
    profileStore.stopEdit()
  }

  // Resolves to errors for the form fields; a failed check lands on "What is it?" with everything typed kept
  async function submit (): Promise<FormError[]> {
    if (factSaving.value) return []

    factSaving.value = true
    try {
      if (editingFactId.value) {
        if (!factUpdate.value || !hasUnsavedEdit.value) return []

        const fact = await knowledgeGraphService.updateFact(editingFactId.value, factUpdate.value)
        profileStore.stopEdit()
        confirmation.value = { verb: 'Saved', fact }
      } else {
        const fact = await knowledgeGraphService.createFact(draft.value)
        draft.value.value = ''
        confirmation.value = { verb: 'Added', fact }
      }

      await refresh()

      return []
    } catch (error) {
      const fieldErrors = getFormErrors(error)

      return fieldErrors.length
        ? fieldErrors
        : [{ name: 'value', message: getErrorMessage(error, 'This wasn\'t saved. Try again.') }]
    } finally {
      factSaving.value = false
    }
  }

  return { edit, cancel, submit }
}
