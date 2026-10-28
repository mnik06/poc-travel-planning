import type { TSavedPlan } from '~~/server/types/trips/SavedPlan'

// Templated so the agent's own text never reaches the conversation: no place names, prices or times (AC-21)
export const RUN_FAILURE = {
  noDestinationOptions: 'The destination has no options in the catalogue yet.',
  noStayInCatalogue: 'The catalogue has no stays at the destination.',
  noStayFits: 'No stay at the destination fits your hard constraints.',
  timeout: 'Planning took too long.',
  rejectedTwice: 'The plan didn\'t pass our checks twice.',
  noPlan: 'The planner finished without saving a plan.',
  error: 'Something went wrong while planning.',
  notStarted: 'Planning couldn\'t start. Try again.',
  stopped: 'Planning stopped unexpectedly.',
  catalogueChanged: 'The catalogue changed while planning. Try again.'
} as const

const plural = (count: number, word: string) => `${count} ${word}${count === 1 ? '' : 's'}`

export const buildReadyMessage = (plan: TSavedPlan) => {
  const itemCount = plan.days.reduce((sum, day) => sum + day.items.length, 0)
  const gaps = plan.gaps.length > 0
    ? ` ${plural(plan.gaps.length, 'part')} couldn't be filled from the catalogue — they're listed in the plan.`
    : ''

  return `Your plan is ready: ${plural(plan.days.length, 'day')} with ${plural(itemCount, 'planned item')}.${gaps} Nothing has been booked or paid.`
}

export const buildFailedMessage = (reason: string) => `I couldn't finish this plan. ${reason} Nothing has been booked or paid.`
