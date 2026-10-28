import dayjs from 'dayjs'

// Any fixed day works: only the clock part of these values matters
const CLOCK_DAY = '2000-01-01'

// Capped at 23:59 — an item's end time never spills into the next day
export const addMinutes = (hhmm: string, minutes: number) => {
  const start = dayjs(`${CLOCK_DAY}T${hhmm}`)
  const end = start.add(minutes, 'minute')

  return end.isSame(start, 'day') ? end.format('HH:mm') : '23:59'
}

// Closing after midnight (e.g. 18:00–01:00) wraps
export const isWithinHours = (time: string, opensAt: string, closesAt: string) => opensAt <= closesAt
  ? time >= opensAt && time < closesAt
  : time >= opensAt || time < closesAt

export const listTripDates = (startDate: string, endDate: string) => {
  const end = dayjs(endDate)
  const dates: string[] = []
  for (let day = dayjs(startDate); !day.isAfter(end, 'day'); day = day.add(1, 'day')) {
    dates.push(day.format('YYYY-MM-DD'))
  }

  return dates
}
