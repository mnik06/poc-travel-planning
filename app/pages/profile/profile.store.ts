import type { TFactRes } from '~~/shared/schemas/knowledge-graph/FactResSchema'
import type { TKnowledgeGraphRes } from '~~/shared/schemas/knowledge-graph/KnowledgeGraphResSchema'
import { EPersonRole } from '~~/shared/schemas/knowledge-graph/PersonRole'
import { EPreferenceDomain } from '~~/shared/schemas/knowledge-graph/PreferenceDomain'
import { EPreferenceKind } from '~~/shared/schemas/knowledge-graph/PreferenceKind'
import type { TUpdateFactReq } from '~~/shared/schemas/knowledge-graph/UpdateFactReqSchema'

type TPersonNode = Extract<TKnowledgeGraphNode, { type: 'person' }>

interface IFactConfirmation {
  verb: 'Added' | 'Saved'
  fact: TFactRes
}

const PARTY_ID = 'party'

const words = (name: string) => name.trim().split(/\s+/).filter(Boolean)

const firstName = (name: string) => words(name)[0] ?? name

const initialsOf = (name: string) => {
  const parts = words(name)
  const letters = parts.length > 1 ? `${parts[0]![0]}${parts.at(-1)![0]}` : (parts[0]?.[0] ?? '?')

  return letters.toUpperCase()
}

const listNames = (names: string[]) => names.length < 2
  ? names.join('')
  : `${names.slice(0, -1).join(', ')} and ${names.at(-1)}`

const emptyDraft = (): TFactDraft => ({
  subjectPersonId: null,
  kind: EPreferenceKind.PREFERENCE,
  domain: EPreferenceDomain.STAY,
  value: ''
})

// Only what changed goes out, so the server re-checks the rule only when the text, area or type moved
const toFactUpdate = (fact: TProfileFact, draft: TFactDraft): TUpdateFactReq => ({
  ...(draft.subjectPersonId !== fact.subjectPersonId && { subjectPersonId: draft.subjectPersonId }),
  ...(draft.kind !== fact.kind && { kind: draft.kind }),
  ...(draft.domain !== fact.domain && { domain: draft.domain }),
  ...(draft.value.trim() !== fact.value && { value: draft.value })
})

const buildRows = (graph: TKnowledgeGraphRes): IProfileRow[] => {
  const subjectOf = new Map(graph.edges.filter(edge => edge.type === 'applies_to').map(edge => [edge.from, edge.to]))
  const facts: TProfileFact[] = graph.nodes.flatMap((node) => {
    if (node.type !== 'fact') return []
    const subject = subjectOf.get(node.id) ?? PARTY_ID

    return [{ ...node, subjectPersonId: subject === PARTY_ID ? null : subject }]
  })
  const factsOf = (subjectPersonId: string | null) => facts.filter(fact => fact.subjectPersonId === subjectPersonId)

  const people = graph.nodes.filter((node): node is TPersonNode => node.type === 'person')
  const traveller = people.find(person => person.role === EPersonRole.TRAVELLER)
  const companions = people.filter(person => person.role === EPersonRole.COMPANION)
  const party = [...(traveller ? [traveller] : []), ...companions]
  const firstNames = party.map(person => firstName(person.name))

  return [
    {
      id: PARTY_ID,
      tone: 'party',
      name: 'Everyone',
      role: companions.length ? listNames(firstNames) : 'Just you',
      initials: firstNames.slice(0, 3).map(name => name[0]!.toUpperCase()).join('+'),
      facts: factsOf(null)
    },
    ...(traveller
      ? [{
        id: traveller.id,
        tone: 'traveller' as const,
        name: traveller.name,
        role: 'You, the traveller',
        initials: initialsOf(traveller.name),
        facts: factsOf(traveller.id)
      }]
      : []),
    ...companions.map(companion => ({
      id: companion.id,
      tone: 'companion' as const,
      name: companion.name,
      role: `Travels with ${traveller ? firstName(traveller.name) : 'you'}`,
      initials: initialsOf(companion.name),
      facts: factsOf(companion.id)
    }))
  ]
}

export const useProfileStore = defineStore('profile', () => {
  const graph = ref<TKnowledgeGraphRes>()
  const draft = ref<TFactDraft>(emptyDraft())
  const editingFactId = ref<string | null>(null)
  // The "Add" form as typed before an edit started; it comes back on Save or Cancel
  const addDraft = ref<TFactDraft | null>(null)
  const factSaving = ref(false)
  const confirmation = ref<IFactConfirmation | null>(null)

  const rows = computed(() => graph.value ? buildRows(graph.value) : [])

  const editingFact = computed(() => rows.value.flatMap(row => row.facts).find(fact => fact.id === editingFactId.value))

  const factUpdate = computed(() => editingFact.value ? toFactUpdate(editingFact.value, draft.value) : null)

  const hasUnsavedEdit = computed(() => Boolean(factUpdate.value && Object.keys(factUpdate.value).length))

  async function fetchGraph () {
    graph.value = await knowledgeGraphService.getKnowledgeGraph()
  }

  function startEdit (fact: TProfileFact) {
    if (!editingFactId.value) addDraft.value = { ...draft.value }
    editingFactId.value = fact.id
    draft.value = { subjectPersonId: fact.subjectPersonId, kind: fact.kind, domain: fact.domain, value: fact.value }
    confirmation.value = null
  }

  function stopEdit () {
    if (!editingFactId.value) return

    editingFactId.value = null
    draft.value = addDraft.value ?? emptyDraft()
    addDraft.value = null
  }

  // A removed person can't stay selected in the form, and the fact being edited may have gone with them
  function forgetPerson (personId: string) {
    if (editingFact.value?.subjectPersonId === personId) stopEdit()
    for (const form of [draft.value, addDraft.value]) {
      if (form?.subjectPersonId === personId) form.subjectPersonId = null
    }
  }

  function reset () {
    graph.value = undefined
    editingFactId.value = null
    addDraft.value = null
    draft.value = emptyDraft()
    factSaving.value = false
    confirmation.value = null
  }

  return {
    graph,
    draft,
    editingFactId,
    factSaving,
    confirmation,
    rows,
    editingFact,
    factUpdate,
    hasUnsavedEdit,
    fetchGraph,
    startEdit,
    stopEdit,
    forgetPerson,
    reset
  }
})
