-- Runs after local.sql. Trips in every state the trip screens show, written as a finished run would write them,
-- so the UI can be checked without an agent run:
--   Lisbon    ready: transport, stay, places, a removed item, item + day notes, a traveller-set title, a day gap
--   Porto     failed re-plan over an earlier plan ("Showing your previous plan"), a "nothing fits your rule" gap
--   Reykjavik failed first run, no plan
--   Bohdan's  failed trip, to check another user's trip and days 404
-- No trip is seeded `planning`: at boot the worker re-sends a job for every open run, which would start a paid agent
-- run. Submit a request in the app to see the planning state.
-- Item name, price, times and transport come from the catalogue row, as finishRun copies them.

create temp table seed_cities (key text primary key, city jsonb not null);
insert into seed_cities values
  ('warsaw', '{"id": 756135, "name": "Warsaw", "region": "Mazovia", "country": "Poland", "countryCode": "PL", "latitude": 52.22977, "longitude": 21.01178, "label": "Warsaw, Mazovia, Poland"}'),
  ('lisbon', '{"id": 2267057, "name": "Lisbon", "region": "Lisbon", "country": "Portugal", "countryCode": "PT", "latitude": 38.71667, "longitude": -9.13333, "label": "Lisbon, Lisbon, Portugal"}'),
  ('porto', '{"id": 2735943, "name": "Porto", "region": "Porto", "country": "Portugal", "countryCode": "PT", "latitude": 41.14961, "longitude": -8.61099, "label": "Porto, Porto, Portugal"}'),
  ('reykjavik', '{"id": 3413829, "name": "Reykjavik", "region": "Capital Region", "country": "Iceland", "countryCode": "IS", "latitude": 64.13548, "longitude": -21.89541, "label": "Reykjavik, Capital Region, Iceland"}');

-- Facts as runs record them (kind, domain and subject copied in)
create temp table seed_facts (key text primary key, fact jsonb not null);
insert into seed_facts values
  ('red_eye', '{"id": "b1000000-0000-4000-8000-000000000001", "value": "No red-eye flights", "kind": "hard_constraint", "domain": "transport", "subjectName": "Everyone", "reason": "Removes flights departing 22:00–05:59"}'),
  ('direct', '{"id": "b1000000-0000-4000-8000-000000000002", "value": "Direct flights", "kind": "preference", "domain": "transport", "subjectName": "Everyone"}'),
  ('quiet', '{"id": "b1000000-0000-4000-8000-000000000003", "value": "Quiet, walkable neighbourhood", "kind": "preference", "domain": "stay", "subjectName": "Olena Kovalenko"}'),
  ('vegetarian', '{"id": "b1000000-0000-4000-8000-000000000004", "value": "Vegetarian", "kind": "hard_constraint", "domain": "food", "subjectName": "Taras", "reason": "Removes food places without vegetarian options"}'),
  ('cafes', '{"id": "b1000000-0000-4000-8000-000000000005", "value": "Loves cafés and pastries", "kind": "preference", "domain": "food", "subjectName": "Everyone"}');

create function pg_temp.cited(variadic keys text[]) returns jsonb language sql as $$
  select coalesce(jsonb_agg(f.fact - 'reason' order by array_position(keys, f.key)), '[]'::jsonb)
  from seed_facts f where f.key = any(keys)
$$;

create function pg_temp.exclusions(pairs text[][]) returns jsonb language sql as $$
  select jsonb_agg(jsonb_build_object(
    'ref', c.ref, 'name', c.name,
    'factId', f.fact->>'id', 'factValue', f.fact->>'value', 'factKind', f.fact->>'kind', 'factDomain', f.fact->>'domain',
    'subjectName', f.fact->>'subjectName', 'reason', f.fact->>'reason'
  ) order by p.n)
  from generate_subscripts(pairs, 1) as p(n)
  join seed_facts f on f.key = pairs[p.n][1]
  join public.catalogue_entries c on c.ref = pairs[p.n][2]
$$;

-- Trips
insert into public.trips (
  id, user_id, origin, destination, start_date, end_date, notes, time_zone, status, failure_reason,
  whatsapp_number, whatsapp_opt_in, created_at, updated_at
)
select v.id, u.id, o.city, d.city, v.start_date, v.end_date, v.notes, 'Europe/Warsaw', v.status, v.failure_reason,
  v.whatsapp_number, v.whatsapp_number is not null, now() - v.age, now() - v.age + interval '20 minutes'
from (values
  ('c1000000-0000-4000-8000-000000000001'::uuid, 'olena@local.test', 'warsaw', 'lisbon', date '2026-11-12', date '2026-11-15',
    'First time in Portugal for both of us.', 'ready', null, '+48600100200', interval '1 day'),
  ('c1000000-0000-4000-8000-000000000002'::uuid, 'olena@local.test', 'warsaw', 'reykjavik', date '2026-12-03', date '2026-12-06',
    null, 'failed', 'The destination has no options in the catalogue yet.', null, interval '2 hours'),
  ('c1000000-0000-4000-8000-000000000003'::uuid, 'olena@local.test', 'warsaw', 'porto', date '2026-11-20', date '2026-11-22',
    null, 'failed', 'Planning took too long.', '+48600100200', interval '3 days'),
  ('c2000000-0000-4000-8000-000000000001'::uuid, 'bohdan@local.test', 'warsaw', 'reykjavik', date '2026-12-01', date '2026-12-02',
    null, 'failed', 'The destination has no options in the catalogue yet.', null, interval '5 hours')
) as v(id, email, origin, destination, start_date, end_date, notes, status, failure_reason, whatsapp_number, age)
join public.users u on u.email = v.email
join seed_cities o on o.key = v.origin
join seed_cities d on d.key = v.destination;

insert into public.trip_travellers (trip_id, person_id) values
  ('c1000000-0000-4000-8000-000000000001', 'a1000000-0000-4000-8000-000000000001'),
  ('c1000000-0000-4000-8000-000000000001', 'a1000000-0000-4000-8000-000000000002'),
  ('c1000000-0000-4000-8000-000000000002', 'a1000000-0000-4000-8000-000000000001'),
  ('c1000000-0000-4000-8000-000000000003', 'a1000000-0000-4000-8000-000000000001'),
  ('c1000000-0000-4000-8000-000000000003', 'a1000000-0000-4000-8000-000000000002'),
  ('c1000000-0000-4000-8000-000000000003', 'a1000000-0000-4000-8000-000000000003'),
  ('c2000000-0000-4000-8000-000000000001', 'a2000000-0000-4000-8000-000000000001');

-- One day per date; titles and notes set below
insert into public.trip_days (trip_id, position, date)
select t.id, d::date - t.start_date, d::date
from public.trips t
cross join generate_series(t.start_date, t.end_date, interval '1 day') as d;

update public.trip_days d
set title = v.title, note = v.note, title_set_by_traveller = v.by_traveller
from (values
  ('c1000000-0000-4000-8000-000000000001'::uuid, 0, 'Arrival and Príncipe Real', null, false),
  ('c1000000-0000-4000-8000-000000000001'::uuid, 1, 'Belém with Taras', 'Keep the evening light — Sintra starts early tomorrow.', true),
  ('c1000000-0000-4000-8000-000000000001'::uuid, 2, 'Sintra', null, false),
  ('c1000000-0000-4000-8000-000000000003'::uuid, 0, 'Ribeira', null, false),
  ('c1000000-0000-4000-8000-000000000003'::uuid, 1, 'Books and port', 'Mariia arrives tired; nothing before 09:30.', true)
) as v(trip_id, position, title, note, by_traveller)
where d.trip_id = v.trip_id and d.position = v.position;

-- Items: (trip, day position, position, catalogue ref, visit time for places, why, cited facts, note, removed)
create temp table seed_items (
  trip_id uuid, day_position int, position int, ref text, at time, why text, cited jsonb, note text, removed boolean
);
insert into seed_items values
  -- Lisbon, 12 Nov
  ('c1000000-0000-4000-8000-000000000001', 0, 0, 'TR-WAW-LIS-01', null,
    'Direct flights: the only direct morning flight, so the first afternoon is free.', pg_temp.cited('direct'), null, false),
  ('c1000000-0000-4000-8000-000000000001', 0, 1, 'ST-LIS-01', null,
    'Quiet, walkable neighbourhood: the only stay tagged both quiet and walkable.', pg_temp.cited('quiet'), null, false),
  ('c1000000-0000-4000-8000-000000000001', 0, 2, 'PL-LIS-03', '17:30',
    'No stored preference applied. A free viewpoint a short walk from the stay, open at sunset.', '[]', null, false),
  ('c1000000-0000-4000-8000-000000000001', 0, 3, 'PL-LIS-13', '19:30',
    'No stored preference applied. Vegetarian dishes, within walking distance of the stay.', '[]', null, false),
  -- Lisbon, 13 Nov: the aquarium was removed by the traveller
  ('c1000000-0000-4000-8000-000000000001', 1, 0, 'PL-LIS-02', '10:00',
    'No stored preference applied. The first sight to open in Belém.', '[]', null, false),
  ('c1000000-0000-4000-8000-000000000001', 1, 1, 'PL-LIS-11', '11:45',
    'Loves cafés and pastries: the original custard-tart bakery, next to the monastery.', pg_temp.cited('cafes'), null, false),
  ('c1000000-0000-4000-8000-000000000001', 1, 2, 'PL-LIS-01', '13:00',
    'No stored preference applied. A short walk along the river from the bakery.', '[]',
    'Taras wants photos from the river side.', false),
  ('c1000000-0000-4000-8000-000000000001', 1, 3, 'PL-LIS-07', '15:30',
    'No stored preference applied. Fills the afternoon across town.', '[]', null, true),
  ('c1000000-0000-4000-8000-000000000001', 1, 4, 'PL-LIS-08', '19:00',
    'No stored preference applied. Many stalls with vegetarian dishes.', '[]', null, false),
  -- Lisbon, 14 Nov: Sintra
  ('c1000000-0000-4000-8000-000000000001', 2, 0, 'TR-LIS-SIN-01', null,
    'No stored preference applied. Reaches Sintra before Pena Palace opens.', '[]', null, false),
  ('c1000000-0000-4000-8000-000000000001', 2, 1, 'PL-SIN-01', '10:30',
    'No stored preference applied. The day''s main sight; two hours fit before lunch.', '[]', null, false),
  ('c1000000-0000-4000-8000-000000000001', 2, 2, 'PL-SIN-04', '12:45',
    'Loves cafés and pastries: Sintra''s best-known bakery, in the old town.', pg_temp.cited('cafes'), null, false),
  ('c1000000-0000-4000-8000-000000000001', 2, 3, 'PL-SIN-03', '13:30',
    'No stored preference applied. Ten minutes'' walk from the old town; ends before the train back.', '[]', null, false),
  ('c1000000-0000-4000-8000-000000000001', 2, 4, 'TR-SIN-LIS-01', null,
    'No stored preference applied. Back in Lisbon for dinner.', '[]', null, false),
  ('c1000000-0000-4000-8000-000000000001', 2, 5, 'PL-LIS-09', '19:30',
    'No stored preference applied. Fully vegetarian, so it fits Taras''s rule.', '[]', null, false),
  -- Lisbon, 15 Nov
  ('c1000000-0000-4000-8000-000000000001', 3, 0, 'PL-LIS-14', '08:30',
    'Loves cafés and pastries: custard tarts baked in front of you, open early.', pg_temp.cited('cafes'), null, false),
  ('c1000000-0000-4000-8000-000000000001', 3, 1, 'TR-LIS-WAW-01', null,
    'Direct flights: the direct midday flight home.', pg_temp.cited('direct'), null, false),
  -- Porto, 20 Nov (the previous plan, still on screen after the failed re-plan)
  ('c1000000-0000-4000-8000-000000000003', 0, 0, 'TR-WAW-OPO-01', null,
    'Direct flights: the only direct daytime flight to Porto.', pg_temp.cited('direct'), null, false),
  ('c1000000-0000-4000-8000-000000000003', 0, 1, 'ST-OPO-01', null,
    'Quiet, walkable neighbourhood: tagged quiet and walkable, by the river.', pg_temp.cited('quiet'), null, false),
  ('c1000000-0000-4000-8000-000000000003', 0, 2, 'PL-OPO-02', '16:00',
    'No stored preference applied. Close to the stay, with the view over the old town.', '[]', null, false),
  ('c1000000-0000-4000-8000-000000000003', 0, 3, 'PL-OPO-05', '19:30',
    'No stored preference applied. Fully vegetarian buffet, so it fits Taras''s rule.', '[]',
    'Mariia: ask which dishes are gluten-free.', false),
  -- Porto, 21 Nov
  ('c1000000-0000-4000-8000-000000000003', 1, 0, 'PL-OPO-01', '09:30',
    'No stored preference applied. Early timed entry, before the queue builds.', '[]', null, false),
  ('c1000000-0000-4000-8000-000000000003', 1, 1, 'PL-OPO-04', '11:00',
    'Loves cafés and pastries: the city''s Belle Époque café.', pg_temp.cited('cafes'), null, false),
  ('c1000000-0000-4000-8000-000000000003', 1, 2, 'PL-OPO-03', '15:00',
    'No stored preference applied. Across the bridge from the stay.', '[]', null, false),
  -- Porto, 22 Nov
  ('c1000000-0000-4000-8000-000000000003', 2, 0, 'PL-OPO-07', '10:00',
    'No stored preference applied. Fits between check-out and the flight.', '[]', null, false),
  ('c1000000-0000-4000-8000-000000000003', 2, 1, 'TR-OPO-WAW-01', null,
    'Direct flights: the direct afternoon flight home.', pg_temp.cited('direct'), null, false);

insert into public.trip_items (
  trip_id, day_id, position, kind, catalogue_entry_id, source, name, time, end_time,
  price_amount, price_currency, price_unit, transport, why, cited_facts, status, note, removed_at
)
select i.trip_id, d.id, i.position, c.kind, c.id, c.ref, c.name,
  case c.kind
    when 'transport' then (c.attributes->>'departs')::time
    when 'stay' then (c.attributes->>'checkIn')::time
    else i.at
  end,
  case c.kind
    when 'transport' then (c.attributes->>'arrives')::time
    when 'place' then i.at + make_interval(mins => (c.attributes->>'durationMin')::int)
  end,
  c.price_amount, c.price_currency, c.price_unit,
  case when c.kind = 'transport' then jsonb_build_object(
    'from', c.city_name, 'to', c.attributes->>'toCityName', 'departs', c.attributes->>'departs',
    'arrives', c.attributes->>'arrives', 'arrivesNextDay', c.attributes->'arrivesNextDay'
  ) end,
  i.why, i.cited, 'planned', i.note, case when i.removed then now() - interval '12 hours' end
from seed_items i
join public.trip_days d on d.trip_id = i.trip_id and d.position = i.day_position
join public.catalogue_entries c on c.ref = i.ref;

insert into public.trip_gaps (trip_id, date, kind, reason, facts) values
  ('c1000000-0000-4000-8000-000000000001', '2026-11-15', 'place', 'none_in_catalogue', '[]'),
  ('c1000000-0000-4000-8000-000000000003', '2026-11-22', 'place', 'all_excluded', pg_temp.cited('vegetarian'));

-- Runs: Lisbon succeeded; Porto succeeded, then its re-plan failed; the Reykjavik trips failed before planning
insert into public.trip_runs (id, trip_id, status, failure_reason, exclusions, unverified_facts, started_at, finished_at, created_at)
select v.id, v.trip_id, v.status, v.failure_reason, coalesce(v.exclusions, '[]'),
  '[{"id": "b1000000-0000-4000-8000-000000000006", "kind": "preference", "value": "Near a good gym"}]'::jsonb,
  t.created_at + v.offset_min * interval '1 minute' + interval '5 seconds',
  t.created_at + v.offset_min * interval '1 minute' + v.took,
  t.created_at + v.offset_min * interval '1 minute'
from (values
  ('d1000000-0000-4000-8000-000000000001'::uuid, 'c1000000-0000-4000-8000-000000000001'::uuid, 'succeeded', null,
    pg_temp.exclusions(array[
      ['red_eye', 'TR-WAW-LIS-04'], ['red_eye', 'TR-WAW-LIS-05'], ['red_eye', 'TR-LIS-WAW-04'],
      ['vegetarian', 'PL-LIS-10'], ['vegetarian', 'PL-LIS-12'], ['vegetarian', 'PL-LIS-17']
    ]), 0, interval '3 minutes'),
  ('d1000000-0000-4000-8000-000000000002'::uuid, 'c1000000-0000-4000-8000-000000000002'::uuid, 'failed',
    'The destination has no options in the catalogue yet.', null, 0, interval '10 seconds'),
  ('d1000000-0000-4000-8000-000000000003'::uuid, 'c1000000-0000-4000-8000-000000000003'::uuid, 'succeeded', null,
    pg_temp.exclusions(array[
      ['red_eye', 'TR-WAW-OPO-02'], ['red_eye', 'TR-OPO-WAW-02'], ['vegetarian', 'PL-OPO-06']
    ]), 0, interval '4 minutes'),
  ('d1000000-0000-4000-8000-000000000004'::uuid, 'c1000000-0000-4000-8000-000000000003'::uuid, 'failed',
    'Planning took too long.', null, 1440, interval '8 minutes'),
  ('d2000000-0000-4000-8000-000000000001'::uuid, 'c2000000-0000-4000-8000-000000000001'::uuid, 'failed',
    'The destination has no options in the catalogue yet.', null, 0, interval '10 seconds')
) as v(id, trip_id, status, failure_reason, exclusions, offset_min, took)
join public.trips t on t.id = v.trip_id;

-- Conversations, worded as createTrip and runMessages.ts write them
insert into public.trip_messages (trip_id, author, kind, body, created_at)
select v.trip_id, v.author, v.kind, v.body, t.created_at + v.offset_s * interval '1 second'
from (values
  ('c1000000-0000-4000-8000-000000000001'::uuid, 0, 'traveller', 'request',
    E'Plan a trip from Warsaw to Lisbon, 12 Nov 2026 – 15 Nov 2026, with Taras.\nNotes: First time in Portugal for both of us.\nMessage me on WhatsApp when it''s ready.'),
  ('c1000000-0000-4000-8000-000000000001'::uuid, 1, 'agent', 'ack',
    'I''ll plan this trip and come back to you. I won''t book or charge anything while you''re away.'),
  ('c1000000-0000-4000-8000-000000000001'::uuid, 180, 'agent', 'ready',
    'Your plan is ready: 4 days with 17 planned items. 1 part couldn''t be filled from the catalogue — they''re listed in the plan. Nothing has been booked or paid.'),
  ('c1000000-0000-4000-8000-000000000002'::uuid, 0, 'traveller', 'request',
    'Plan a trip from Warsaw to Reykjavik, 3 Dec 2026 – 6 Dec 2026, just me.'),
  ('c1000000-0000-4000-8000-000000000002'::uuid, 1, 'agent', 'ack',
    'I''ll plan this trip and come back to you. I won''t book or charge anything while you''re away.'),
  ('c1000000-0000-4000-8000-000000000002'::uuid, 10, 'agent', 'failed',
    'I couldn''t finish this plan. The destination has no options in the catalogue yet. Nothing has been booked or paid.'),
  ('c1000000-0000-4000-8000-000000000003'::uuid, 0, 'traveller', 'request',
    E'Plan a trip from Warsaw to Porto, 20 Nov 2026 – 22 Nov 2026, with Taras, Mariia.\nMessage me on WhatsApp when it''s ready.'),
  ('c1000000-0000-4000-8000-000000000003'::uuid, 1, 'agent', 'ack',
    'I''ll plan this trip and come back to you. I won''t book or charge anything while you''re away.'),
  ('c1000000-0000-4000-8000-000000000003'::uuid, 240, 'agent', 'ready',
    'Your plan is ready: 3 days with 9 planned items. 1 part couldn''t be filled from the catalogue — they''re listed in the plan. Nothing has been booked or paid.'),
  ('c1000000-0000-4000-8000-000000000003'::uuid, 86400, 'agent', 'ack',
    'I''ll re-plan this trip from your changes and come back to you. Your current plan stays until the new one is ready. I won''t book or charge anything.'),
  ('c1000000-0000-4000-8000-000000000003'::uuid, 86880, 'agent', 'failed',
    'I couldn''t re-plan this trip. Planning took too long. Your previous plan is still there. Nothing has been booked or paid.'),
  ('c2000000-0000-4000-8000-000000000001'::uuid, 0, 'traveller', 'request',
    'Plan a trip from Warsaw to Reykjavik, 1 Dec 2026 – 2 Dec 2026, just me.'),
  ('c2000000-0000-4000-8000-000000000001'::uuid, 1, 'agent', 'ack',
    'I''ll plan this trip and come back to you. I won''t book or charge anything while you''re away.'),
  ('c2000000-0000-4000-8000-000000000001'::uuid, 10, 'agent', 'failed',
    'I couldn''t finish this plan. The destination has no options in the catalogue yet. Nothing has been booked or paid.')
) as v(trip_id, offset_s, author, kind, body)
join public.trips t on t.id = v.trip_id;
