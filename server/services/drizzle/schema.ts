import { jsonb, pgTable, timestamp, uuid, varchar } from 'drizzle-orm/pg-core'
import { authUsers } from 'drizzle-orm/supabase'

import type { TCity } from '~~/shared/schemas/cities/CitySchema'

// RLS on with no policies: the Supabase Data API can't read these tables; the server connects as the owner
export const usersTable = pgTable('users', {
  id: uuid().primaryKey().defaultRandom(),
  subId: uuid().notNull().unique().references(() => authUsers.id, { onDelete: 'cascade' }),
  email: varchar({ length: 320 }).notNull().unique(),
  fullName: varchar({ length: 200 }).notNull(),
  homeCity: jsonb().notNull().$type<TCity>(),
  createdAt: timestamp({ withTimezone: true }).notNull().defaultNow()
}).enableRLS()
