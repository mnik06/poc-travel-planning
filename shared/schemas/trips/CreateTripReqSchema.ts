import dayjs from 'dayjs'
import { z } from 'zod'

import { CitySchema } from '~~/shared/schemas/cities/CitySchema'
import { MAX_TRIP_DAYS } from '~~/shared/constants/trips'

export const CreateTripReqSchema = z.object({
  origin: z.object(CitySchema.shape, { error: 'Choose where the trip starts' }),
  destination: z.object(CitySchema.shape, { error: 'Choose a destination' }),
  startDate: z.iso.date('Choose a start date'),
  endDate: z.iso.date('Choose an end date'),
  companionIds: z.array(z.uuid()).default([]),
  notes: z.string().trim().max(1000).nullable()
    .default(null),
  whatsappOptIn: z.boolean(),
  whatsappNumber: z.string().trim().regex(/^\+[1-9]\d{6,14}$/, 'Enter the number in international format, e.g. +48123456789').nullable()
    .default(null)
}).superRefine((req, ctx) => {
  if (req.origin.id === req.destination.id) {
    ctx.addIssue({ code: 'custom', path: ['destination'], message: 'Choose a destination other than the starting point' })
  }
  // A day of slack: the browser's "today" can be a day behind the server's across time zones
  if (dayjs(req.startDate).isBefore(dayjs().subtract(1, 'day'), 'day')) {
    ctx.addIssue({ code: 'custom', path: ['startDate'], message: 'Start date can\'t be in the past' })
  }
  const spanDays = dayjs(req.endDate).diff(req.startDate, 'day') + 1
  if (spanDays < 1) {
    ctx.addIssue({ code: 'custom', path: ['endDate'], message: 'End date can\'t be before the start date' })
  } else if (spanDays > MAX_TRIP_DAYS) {
    ctx.addIssue({ code: 'custom', path: ['endDate'], message: `End date: a trip can be at most ${MAX_TRIP_DAYS} days` })
  }
  if (req.whatsappOptIn && !req.whatsappNumber) {
    ctx.addIssue({ code: 'custom', path: ['whatsappNumber'], message: 'WhatsApp number is required to get the message' })
  }
})

export type TCreateTripReq = z.infer<typeof CreateTripReqSchema>
