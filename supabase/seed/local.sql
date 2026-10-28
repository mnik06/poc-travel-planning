-- Runs after migrations on `supabase start` / `supabase db reset`.
-- Demo account: olena@local.test / password123, with companions Taras and Mariia, six knowledge-graph facts and the fixture
-- catalogue. Second account bohdan@local.test / password123 owns one trip, for checking that trips don't leak across users.
-- Trips with plans in every state are in trips.sql.
-- Rules are pre-compiled here (no model call on reset); they must stay valid against RULE_FIELDS (shared/constants/ruleFields.ts).

create temp table seed_logins as
select v.id, v.email, v.full_name, v.home_city::jsonb as home_city
from (values
  ('6f1d2a4e-3b7c-4e8a-9a51-2c0d7e9b4f10'::uuid, 'olena@local.test', 'Olena Kovalenko',
    '{"id": 756135, "name": "Warsaw", "region": "Mazovia", "country": "Poland", "countryCode": "PL", "latitude": 52.22977, "longitude": 21.01178, "label": "Warsaw, Mazovia, Poland"}'),
  ('7a2e3b5f-4c8d-4f9b-8b62-3d1e8f0c5a21'::uuid, 'bohdan@local.test', 'Bohdan Shevchuk',
    '{"id": 756135, "name": "Warsaw", "region": "Mazovia", "country": "Poland", "countryCode": "PL", "latitude": 52.22977, "longitude": 21.01178, "label": "Warsaw, Mazovia, Poland"}')
) as v(id, email, full_name, home_city);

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

-- Knowledge graph: the travellers (names come from users.full_name), Olena's companions Taras and Mariia
insert into public.people (id, user_id, role, name)
select v.id, u.id, v.role, v.name
from public.users u
join (values
  ('olena@local.test', 'a1000000-0000-4000-8000-000000000001'::uuid, 'traveller', null),
  ('olena@local.test', 'a1000000-0000-4000-8000-000000000002'::uuid, 'companion', 'Taras'),
  ('olena@local.test', 'a1000000-0000-4000-8000-000000000003'::uuid, 'companion', 'Mariia'),
  ('bohdan@local.test', 'a2000000-0000-4000-8000-000000000001'::uuid, 'traveller', null)
) as v(email, id, role, name) on v.email = u.email;

insert into public.profile_facts (id, user_id, subject_person_id, kind, domain, value, rule_status, rule, rule_summary)
select v.id, u.id, v.subject_person_id, v.kind, v.domain, v.value, 'compiled', v.rule::jsonb, v.rule_summary
from public.users u
cross join (values
  ('b1000000-0000-4000-8000-000000000001'::uuid, null::uuid, 'hard_constraint', 'transport', 'No red-eye flights',
    '{"scope": {"kind": "transport"}, "test": {"any": [{"field": "mode", "op": "neq", "value": "flight"}, {"not": {"field": "departs", "op": "between", "value": ["22:00", "05:59"]}}]}}', 'Removes flights departing 22:00–05:59'),
  ('b1000000-0000-4000-8000-000000000002'::uuid, null::uuid, 'preference', 'transport', 'Direct flights',
    '{"scope": {"kind": "transport"}, "test": {"all": [{"field": "mode", "op": "eq", "value": "flight"}, {"field": "stops", "op": "eq", "value": 0}]}}', 'Prefers flights with no stops'),
  ('b1000000-0000-4000-8000-000000000003'::uuid, 'a1000000-0000-4000-8000-000000000001'::uuid, 'preference', 'stay', 'Quiet, walkable neighbourhood',
    '{"scope": {"kind": "stay"}, "test": {"all": [{"field": "tags", "op": "contains", "value": "quiet"}, {"field": "tags", "op": "contains", "value": "walkable"}]}}', 'Prefers stays tagged quiet and walkable'),
  ('b1000000-0000-4000-8000-000000000004'::uuid, 'a1000000-0000-4000-8000-000000000002'::uuid, 'hard_constraint', 'food', 'Vegetarian',
    '{"scope": {"kind": "place", "where": {"field": "category", "op": "eq", "value": "food"}}, "test": {"field": "dietaryTags", "op": "contains", "value": "vegetarian"}}', 'Removes food places without vegetarian options'),
  ('b1000000-0000-4000-8000-000000000005'::uuid, null::uuid, 'preference', 'food', 'Loves cafés and pastries',
    '{"scope": {"kind": "place", "where": {"field": "category", "op": "eq", "value": "food"}}, "test": {"field": "tags", "op": "contains", "value": "cafe"}}', 'Prefers food places tagged cafe')
) as v(id, subject_person_id, kind, domain, value, rule, rule_summary)
where u.email = 'olena@local.test';

-- Unenforceable: the catalogue has no field for it, so the planner gets it as text and the plan lists it under "Couldn't check"
insert into public.profile_facts (id, user_id, subject_person_id, kind, domain, value, rule_status, rule, rule_summary, rule_note)
select 'b1000000-0000-4000-8000-000000000006', u.id, 'a1000000-0000-4000-8000-000000000001', 'preference', 'stay',
  'Near a good gym', 'unenforceable', null, null, 'The catalogue has no gym information for stays.'
from public.users u
where u.email = 'olena@local.test';

-- Catalogue. City ids are GeoNames ids (= TCity.id): Warsaw 756135, Lisbon 2267057, Sintra 2262912, Porto 2735943.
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
  ('PL-SIN-02', 'place', 2262912, 'Sintra', 'Tascantiga', 'Small tapas bar in the old town.', 14, 'EUR', 'per_person', '{"category": "food", "opensAt": "12:00", "closesAt": "22:00", "durationMin": 60, "dietaryTags": ["vegetarian"], "tags": ["tapas"]}'::jsonb),
  ('PL-SIN-03', 'place', 2262912, 'Sintra', 'Quinta da Regaleira', 'Gardens, grottoes and the initiation well.', 15, 'EUR', 'per_adult', '{"category": "sight", "opensAt": "09:30", "closesAt": "18:00", "durationMin": 120, "dietaryTags": [], "tags": ["outdoor", "monument"]}'::jsonb),
  ('PL-SIN-04', 'place', 2262912, 'Sintra', 'Piriquita', 'Bakery known for travesseiros and queijadas.', 4, 'EUR', 'per_person', '{"category": "food", "opensAt": "08:30", "closesAt": "20:00", "durationMin": 30, "dietaryTags": ["vegetarian"], "tags": ["cafe"]}'::jsonb),
  ('PL-LIS-14', 'place', 2267057, 'Lisbon', 'Manteigaria Chiado', 'Custard tarts baked all day in front of you.', 1.3, 'EUR', 'per_person', '{"category": "food", "opensAt": "08:00", "closesAt": "23:00", "durationMin": 20, "dietaryTags": ["vegetarian"], "tags": ["cafe"]}'::jsonb),
  ('PL-LIS-15', 'place', 2267057, 'Lisbon', 'Gulbenkian Museum', 'Art collection from antiquity to Lalique in a modernist garden.', 14, 'EUR', 'per_adult', '{"category": "sight", "opensAt": "10:00", "closesAt": "18:00", "durationMin": 120, "dietaryTags": [], "tags": ["museum", "outdoor"]}'::jsonb),
  ('PL-LIS-16', 'place', 2267057, 'Lisbon', 'LX Factory', 'Converted textile mill with shops, bookshop and Sunday market.', 0, 'EUR', 'free', '{"category": "activity", "opensAt": "09:00", "closesAt": "23:00", "durationMin": 90, "dietaryTags": [], "tags": ["market", "outdoor"]}'::jsonb),
  ('PL-LIS-17', 'place', 2267057, 'Lisbon', 'O Trevo', 'Standing counter famous for bifanas, pork sandwiches.', 4, 'EUR', 'per_person', '{"category": "food", "opensAt": "07:00", "closesAt": "22:00", "durationMin": 20, "dietaryTags": [], "tags": ["cafe"]}'::jsonb),
  ('TR-WAW-OPO-01', 'transport', 756135, 'Warsaw', 'Ryanair FR2716 Warsaw → Porto', 'Direct morning flight from Modlin.', 89, 'EUR', 'per_person', '{"mode": "flight", "toCityId": 2735943, "toCityName": "Porto", "departs": "10:20", "arrives": "13:35", "arrivesNextDay": false, "stops": 0, "operator": "Ryanair"}'::jsonb),
  ('TR-WAW-OPO-02', 'transport', 756135, 'Warsaw', 'Wizz Air W61611 night flight', 'Direct late-night flight, lands after midnight.', 64, 'EUR', 'per_person', '{"mode": "flight", "toCityId": 2735943, "toCityName": "Porto", "departs": "22:45", "arrives": "01:55", "arrivesNextDay": true, "stops": 0, "operator": "Wizz Air"}'::jsonb),
  ('TR-WAW-OPO-03', 'transport', 756135, 'Warsaw', 'Lufthansa LH1355 via Frankfurt', 'One stop in Frankfurt.', 156, 'EUR', 'per_person', '{"mode": "flight", "toCityId": 2735943, "toCityName": "Porto", "departs": "06:30", "arrives": "12:40", "arrivesNextDay": false, "stops": 1, "operator": "Lufthansa"}'::jsonb),
  ('TR-OPO-WAW-01', 'transport', 2735943, 'Porto', 'Ryanair FR2717 Porto → Warsaw', 'Direct afternoon flight to Modlin.', 92, 'EUR', 'per_person', '{"mode": "flight", "toCityId": 756135, "toCityName": "Warsaw", "departs": "14:10", "arrives": "19:20", "arrivesNextDay": false, "stops": 0, "operator": "Ryanair"}'::jsonb),
  ('TR-OPO-WAW-02', 'transport', 2735943, 'Porto', 'Wizz Air W61612 night flight', 'Direct night flight, lands after midnight.', 58, 'EUR', 'per_person', '{"mode": "flight", "toCityId": 756135, "toCityName": "Warsaw", "departs": "23:40", "arrives": "04:45", "arrivesNextDay": true, "stops": 0, "operator": "Wizz Air"}'::jsonb),
  ('ST-OPO-01', 'stay', 2735943, 'Porto', 'Casa da Ribeira', 'Townhouse rooms on a stepped lane above the river.', 112, 'EUR', 'per_night', '{"area": "Ribeira", "tags": ["quiet", "walkable", "boutique"], "checkIn": "14:00", "checkOut": "11:00"}'::jsonb),
  ('ST-OPO-02', 'stay', 2735943, 'Porto', 'Boavista Business Hotel', 'Large hotel by the Casa da Música roundabout.', 84, 'EUR', 'per_night', '{"area": "Boavista", "tags": ["modern", "pool"], "checkIn": "15:00", "checkOut": "12:00"}'::jsonb),
  ('PL-OPO-01', 'place', 2735943, 'Porto', 'Livraria Lello', 'Neo-Gothic bookshop with the red staircase; timed tickets.', 10, 'EUR', 'per_adult', '{"category": "sight", "opensAt": "09:00", "closesAt": "19:00", "durationMin": 45, "dietaryTags": [], "tags": ["museum"]}'::jsonb),
  ('PL-OPO-02', 'place', 2735943, 'Porto', 'Clérigos Tower', 'Baroque bell tower with a 240-step climb.', 8, 'EUR', 'per_adult', '{"category": "sight", "opensAt": "09:00", "closesAt": "19:00", "durationMin": 60, "dietaryTags": [], "tags": ["viewpoint", "monument"]}'::jsonb),
  ('PL-OPO-03', 'place', 2735943, 'Porto', 'Graham''s Port Lodge', 'Port cellar tour and tasting across the river in Gaia.', 25, 'EUR', 'per_adult', '{"category": "activity", "opensAt": "10:00", "closesAt": "18:00", "durationMin": 90, "dietaryTags": [], "tags": ["viewpoint"]}'::jsonb),
  ('PL-OPO-04', 'place', 2735943, 'Porto', 'Majestic Café', 'Belle Époque café on Rua de Santa Catarina.', 9, 'EUR', 'per_person', '{"category": "food", "opensAt": "09:00", "closesAt": "23:00", "durationMin": 45, "dietaryTags": ["vegetarian"], "tags": ["cafe"]}'::jsonb),
  ('PL-OPO-05', 'place', 2735943, 'Porto', 'Da Terra', 'Vegetarian and vegan buffet.', 12, 'EUR', 'per_person', '{"category": "food", "opensAt": "12:00", "closesAt": "22:30", "durationMin": 60, "dietaryTags": ["vegetarian", "vegan"], "tags": ["restaurant"]}'::jsonb),
  ('PL-OPO-06', 'place', 2735943, 'Porto', 'Casa Guedes', 'Roast pork sandwiches with serra cheese.', 6, 'EUR', 'per_person', '{"category": "food", "opensAt": "08:00", "closesAt": "23:59", "durationMin": 30, "dietaryTags": [], "tags": ["restaurant"]}'::jsonb),
  ('PL-OPO-07', 'place', 2735943, 'Porto', 'Serralves Park', 'Contemporary art museum in a large garden.', 20, 'EUR', 'per_adult', '{"category": "sight", "opensAt": "10:00", "closesAt": "19:00", "durationMin": 150, "dietaryTags": [], "tags": ["museum", "outdoor"]}'::jsonb);
