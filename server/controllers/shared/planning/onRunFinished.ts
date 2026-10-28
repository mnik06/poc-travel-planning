import type { ETripStatus } from '~~/shared/schemas/trips/TripStatus'

// Runs after the terminal status is committed. The WhatsApp plan fills this in; it must never throw into the run
export const onRunFinished = (tripId: string, status: ETripStatus.READY | ETripStatus.FAILED): Promise<void> => {
  console.info('[planning] run finished', tripId, status)

  return Promise.resolve()
}
