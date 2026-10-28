-- Runs after migrations on `supabase start` / `supabase db reset`.
-- Demo account: olena@local.test / password123, with companion Taras, three knowledge-graph facts and the fixture catalogue.
-- Rules are pre-compiled here (no model call on reset); they must stay valid against RULE_FIELDS (shared/constants/ruleFields.ts).

create temp table seed_logins as
select
  '6f1d2a4e-3b7c-4e8a-9a51-2c0d7e9b4f10'::uuid as id,
  'olena@local.test' as email,
  'Olena Kovalenko' as full_name,
  '{"id": 756135, "name": "Warsaw", "region": "Mazovia", "country": "Poland", "countryCode": "PL", "latitude": 52.22977, "longitude": 21.01178, "label": "Warsaw, Mazovia, Poland"}'::jsonb as home_city;

-- GoTrue rejects NULLs in the token columns, hence the empty strings.
insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change, email_change_token_new
)
select
  '00000000-0000-0000-0000-000000000000', id, 'authenticated', 'authenticated', email,
  extensions.crypt('password123', extensions.gen_salt('bf')), now(),
  '{"provider": "email", "providers": ["email"]}', '{}', now(), now(),
  '', '', '', ''
from seed_logins;

insert into auth.identities (id, user_id, provider_id, provider, identity_data, last_sign_in_at, created_at, updated_at)
select
  gen_random_uuid(), id, id::text, 'email',
  jsonb_build_object('sub', id::text, 'email', email, 'email_verified', true),
  now(), now(), now()
from seed_logins;

insert into public.users (sub_id, email, full_name, home_city)
select id, email, full_name, home_city
from seed_logins;

-- Knowledge graph: the traveller (name comes from users.full_name), companion Taras, and three facts
insert into public.people (id, user_id, role, name)
select v.id, u.id, v.role, v.name
from public.users u
cross join (values
  ('a1000000-0000-4000-8000-000000000001'::uuid, 'traveller', null),
  ('a1000000-0000-4000-8000-000000000002'::uuid, 'companion', 'Taras')
) as v(id, role, name)
where u.email = 'olena@local.test';

insert into public.profile_facts (id, user_id, subject_person_id, kind, domain, value, rule_status, rule, rule_summary)
select v.id, u.id, v.subject_person_id, v.kind, v.domain, v.value, 'compiled', v.rule::jsonb, v.rule_summary
from public.users u
cross join (values
  ('b1000000-0000-4000-8000-000000000001'::uuid, null::uuid, 'hard_constraint', 'transport', 'No red-eye flights',
    '{"scope": {"kind": "transport"}, "test": {"any": [{"field": "mode", "op": "neq", "value": "flight"}, {"not": {"field": "departs", "op": "between", "value": ["22:00", "05:59"]}}]}}', 'Removes flights departing 22:00–05:59'),
  ('b1000000-0000-4000-8000-000000000002'::uuid, null::uuid, 'preference', 'transport', 'Direct flights',
    '{"scope": {"kind": "transport"}, "test": {"all": [{"field": "mode", "op": "eq", "value": "flight"}, {"field": "stops", "op": "eq", "value": 0}]}}', 'Prefers flights with no stops'),
  ('b1000000-0000-4000-8000-000000000003'::uuid, 'a1000000-0000-4000-8000-000000000001'::uuid, 'preference', 'stay', 'Quiet, walkable neighbourhood',
    '{"scope": {"kind": "stay"}, "test": {"all": [{"field": "tags", "op": "contains", "value": "quiet"}, {"field": "tags", "op": "contains", "value": "walkable"}]}}', 'Prefers stays tagged quiet and walkable')
) as v(id, subject_person_id, kind, domain, value, rule, rule_summary)
where u.email = 'olena@local.test';

-- Catalogue. City ids are GeoNames ids (= TCity.id): Warsaw 756135, Lisbon 2267057, Sintra 2262912.
-- Reykjavik (3413829) and Kraków (3094802) deliberately have no rows: a failed run (no destination options) and missing transport legs.
insert into public.catalogue_entries (ref, kind, city_id, city_name, name, description, price_amount, price_currency, price_unit, attributes) values
  ('TR-WAW-LIS-01', 'transport', 756135, 'Warsaw', 'LOT LO403 Warsaw → Lisbon', 'Direct morning flight from Warsaw Chopin.', 189, 'EUR', 'per_person', '{"mode": "flight", "toCityId": 2267057, "toCityName": "Lisbon", "departs": "07:10", "arrives": "10:15", "arrivesNextDay": false, "stops": 0, "operator": "LOT Polish Airlines"}'::jsonb),
  ('TR-WAW-LIS-02', 'transport', 756135, 'Warsaw', 'TAP TP1245 Warsaw → Lisbon', 'Direct afternoon flight.', 215, 'EUR', 'per_person', '{"mode": "flight", "toCityId": 2267057, "toCityName": "Lisbon", "departs": "13:40", "arrives": "16:45", "arrivesNextDay": false, "stops": 0, "operator": "TAP Air Portugal"}'::jsonb),
  ('TR-WAW-LIS-03', 'transport', 756135, 'Warsaw', 'Lufthansa LH1347 via Frankfurt', 'One stop in Frankfurt.', 142, 'EUR', 'per_person', '{"mode": "flight", "toCityId": 2267057, "toCityName": "Lisbon", "departs": "09:00", "arrives": "15:20", "arrivesNextDay": false, "stops": 1, "operator": "Lufthansa"}'::jsonb),
  ('TR-WAW-LIS-04', 'transport', 756135, 'Warsaw', 'Wizz Air W61531 night flight', 'Direct late-night flight, lands after midnight.', 98, 'EUR', 'per_person', '{"mode": "flight", "toCityId": 2267057, "toCityName": "Lisbon", "departs": "23:30", "arrives": "02:35", "arrivesNextDay": true, "stops": 0, "operator": "Wizz Air"}'::jsonb),
  ('TR-WAW-LIS-05', 'transport', 756135, 'Warsaw', 'Ryanair FR3022 via Madrid, early', 'Pre-dawn departure, one stop in Madrid.', 110, 'EUR', 'per_person', '{"mode": "flight", "toCityId": 2267057, "toCityName": "Lisbon", "departs": "05:00", "arrives": "11:30", "arrivesNextDay": false, "stops": 1, "operator": "Ryanair"}'::jsonb),
  ('TR-LIS-WAW-01', 'transport', 2267057, 'Lisbon', 'LOT LO404 Lisbon → Warsaw', 'Direct midday flight.', 176, 'EUR', 'per_person', '{"mode": "flight", "toCityId": 756135, "toCityName": "Warsaw", "departs": "11:05", "arrives": "16:00", "arrivesNextDay": false, "stops": 0, "operator": "LOT Polish Airlines"}'::jsonb),
  ('TR-LIS-WAW-02', 'transport', 2267057, 'Lisbon', 'TAP TP1246 Lisbon → Warsaw', 'Direct evening flight.', 198, 'EUR', 'per_person', '{"mode": "flight", "toCityId": 756135, "toCityName": "Warsaw", "departs": "17:30", "arrives": "22:25", "arrivesNextDay": false, "stops": 0, "operator": "TAP Air Portugal"}'::jsonb),
  ('TR-LIS-WAW-03', 'transport', 2267057, 'Lisbon', 'Lufthansa LH1173 via Frankfurt', 'One stop in Frankfurt.', 129, 'EUR', 'per_person', '{"mode": "flight", "toCityId": 756135, "toCityName": "Warsaw", "departs": "08:15", "arrives": "15:40", "arrivesNextDay": false, "stops": 1, "operator": "Lufthansa"}'::jsonb),
  ('TR-LIS-WAW-04', 'transport', 2267057, 'Lisbon', 'Wizz Air W61532 night flight', 'Direct night flight, lands after midnight.', 91, 'EUR', 'per_person', '{"mode": "flight", "toCityId": 756135, "toCityName": "Warsaw", "departs": "23:55", "arrives": "04:50", "arrivesNextDay": true, "stops": 0, "operator": "Wizz Air"}'::jsonb),
  ('TR-LIS-SIN-01', 'transport', 2267057, 'Lisbon', 'CP train Rossio → Sintra (09:10)', 'Suburban train from Rossio station.', 2.4, 'EUR', 'per_person', '{"mode": "train", "toCityId": 2262912, "toCityName": "Sintra", "departs": "09:10", "arrives": "09:50", "arrivesNextDay": false, "stops": 0, "operator": "CP Comboios de Portugal"}'::jsonb),
  ('TR-LIS-SIN-02', 'transport', 2267057, 'Lisbon', 'CP train Rossio → Sintra (10:40)', 'Suburban train from Rossio station.', 2.4, 'EUR', 'per_person', '{"mode": "train", "toCityId": 2262912, "toCityName": "Sintra", "departs": "10:40", "arrives": "11:20", "arrivesNextDay": false, "stops": 0, "operator": "CP Comboios de Portugal"}'::jsonb),
  ('TR-SIN-LIS-01', 'transport', 2262912, 'Sintra', 'CP train Sintra → Rossio (16:20)', 'Suburban train back to Rossio.', 2.4, 'EUR', 'per_person', '{"mode": "train", "toCityId": 2267057, "toCityName": "Lisbon", "departs": "16:20", "arrives": "17:00", "arrivesNextDay": false, "stops": 0, "operator": "CP Comboios de Portugal"}'::jsonb),
  ('TR-SIN-LIS-02', 'transport', 2262912, 'Sintra', 'CP train Sintra → Rossio (18:10)', 'Suburban train back to Rossio.', 2.4, 'EUR', 'per_person', '{"mode": "train", "toCityId": 2267057, "toCityName": "Lisbon", "departs": "18:10", "arrives": "18:50", "arrivesNextDay": false, "stops": 0, "operator": "CP Comboios de Portugal"}'::jsonb),
  ('ST-LIS-01', 'stay', 2267057, 'Lisbon', 'Casa do Príncipe Real', 'Guesthouse on a leafy square above Bairro Alto.', 145, 'EUR', 'per_night', '{"area": "Príncipe Real", "tags": ["quiet", "walkable", "boutique"], "checkIn": "15:00", "checkOut": "11:00"}'::jsonb),
  ('ST-LIS-02', 'stay', 2267057, 'Lisbon', 'Baixa Central Hotel', 'Hotel in the downtown grid, next to the shopping streets.', 118, 'EUR', 'per_night', '{"area": "Baixa", "tags": ["central", "walkable", "nightlife"], "checkIn": "15:00", "checkOut": "11:00"}'::jsonb),
  ('ST-LIS-03', 'stay', 2267057, 'Lisbon', 'Parque das Nações Residence', 'Apartments by the river in the modern Expo district.', 96, 'EUR', 'per_night', '{"area": "Parque das Nações", "tags": ["quiet", "modern", "family"], "checkIn": "15:00", "checkOut": "11:00"}'::jsonb),
  ('PL-LIS-01', 'place', 2267057, 'Lisbon', 'Belém Tower', '16th-century fortress on the Tagus.', 8, 'EUR', 'per_adult', '{"category": "sight", "opensAt": "10:00", "closesAt": "18:30", "durationMin": 60, "dietaryTags": [], "tags": ["monument", "viewpoint"]}'::jsonb),
  ('PL-LIS-02', 'place', 2267057, 'Lisbon', 'Jerónimos Monastery', 'Manueline monastery in Belém.', 12, 'EUR', 'per_adult', '{"category": "sight", "opensAt": "09:30", "closesAt": "18:00", "durationMin": 90, "dietaryTags": [], "tags": ["museum", "monument"]}'::jsonb),
  ('PL-LIS-03', 'place', 2267057, 'Lisbon', 'Miradouro da Senhora do Monte', 'The highest viewpoint over the city.', 0, 'EUR', 'free', '{"category": "sight", "opensAt": null, "closesAt": null, "durationMin": 30, "dietaryTags": [], "tags": ["viewpoint", "outdoor"]}'::jsonb),
  ('PL-LIS-04', 'place', 2267057, 'Lisbon', 'National Tile Museum', 'Five centuries of azulejo tiles in a former convent.', 8, 'EUR', 'per_adult', '{"category": "sight", "opensAt": "10:00", "closesAt": "18:00", "durationMin": 90, "dietaryTags": [], "tags": ["museum"]}'::jsonb),
  ('PL-LIS-05', 'place', 2267057, 'Lisbon', 'Tram 28 ride', 'The old yellow tram through Graça and Alfama.', 3, 'EUR', 'per_person', '{"category": "activity", "opensAt": "07:00", "closesAt": "22:00", "durationMin": 60, "dietaryTags": [], "tags": ["outdoor"]}'::jsonb),
  ('PL-LIS-06', 'place', 2267057, 'Lisbon', 'Alfama walking tour', 'Guided walk through the oldest quarter; pay what you like.', null, null, null, '{"category": "activity", "opensAt": "10:00", "closesAt": "17:00", "durationMin": 150, "dietaryTags": [], "tags": ["outdoor", "walking"]}'::jsonb),
  ('PL-LIS-07', 'place', 2267057, 'Lisbon', 'Oceanário de Lisboa', 'Large aquarium in Parque das Nações.', 25, 'EUR', 'per_adult', '{"category": "activity", "opensAt": "10:00", "closesAt": "19:00", "durationMin": 120, "dietaryTags": [], "tags": ["kid_friendly"]}'::jsonb),
  ('PL-LIS-08', 'place', 2267057, 'Lisbon', 'Time Out Market', 'Food hall with stalls from local chefs.', 15, 'EUR', 'per_person', '{"category": "food", "opensAt": "10:00", "closesAt": "00:00", "durationMin": 60, "dietaryTags": ["vegetarian"], "tags": ["market"]}'::jsonb),
  ('PL-LIS-09', 'place', 2267057, 'Lisbon', 'Ao 26 Vegan Food Project', 'Plant-based Portuguese cooking.', 18, 'EUR', 'per_person', '{"category": "food", "opensAt": "12:00", "closesAt": "23:00", "durationMin": 75, "dietaryTags": ["vegetarian", "vegan"], "tags": ["restaurant"]}'::jsonb),
  ('PL-LIS-10', 'place', 2267057, 'Lisbon', 'Cervejaria Ramiro', 'Classic seafood beer hall.', 35, 'EUR', 'per_person', '{"category": "food", "opensAt": "12:00", "closesAt": "00:30", "durationMin": 90, "dietaryTags": [], "tags": ["seafood", "restaurant"]}'::jsonb),
  ('PL-LIS-11', 'place', 2267057, 'Lisbon', 'Pastéis de Belém', 'The original custard tart bakery.', 5, 'EUR', 'per_person', '{"category": "food", "opensAt": "08:00", "closesAt": "21:00", "durationMin": 30, "dietaryTags": ["vegetarian"], "tags": ["cafe"]}'::jsonb),
  ('PL-LIS-12', 'place', 2267057, 'Lisbon', 'A Cevicheria', 'Ceviche bar in Príncipe Real.', 28, 'EUR', 'per_person', '{"category": "food", "opensAt": "12:00", "closesAt": "23:00", "durationMin": 75, "dietaryTags": [], "tags": ["seafood", "restaurant"]}'::jsonb),
  ('PL-LIS-13', 'place', 2267057, 'Lisbon', 'Zero Zero Pizzeria', 'Wood-fired pizza with a terrace.', 16, 'EUR', 'per_person', '{"category": "food", "opensAt": "12:00", "closesAt": "23:30", "durationMin": 60, "dietaryTags": ["vegetarian"], "tags": ["restaurant"]}'::jsonb),
  ('PL-SIN-01', 'place', 2262912, 'Sintra', 'Pena Palace', 'Romanticist palace on the hills above Sintra.', 20, 'EUR', 'per_adult', '{"category": "sight", "opensAt": "09:30", "closesAt": "18:30", "durationMin": 120, "dietaryTags": [], "tags": ["monument", "viewpoint"]}'::jsonb),
  ('PL-SIN-02', 'place', 2262912, 'Sintra', 'Tascantiga', 'Small tapas bar in the old town.', 14, 'EUR', 'per_person', '{"category": "food", "opensAt": "12:00", "closesAt": "22:00", "durationMin": 60, "dietaryTags": ["vegetarian"], "tags": ["tapas"]}'::jsonb);
