-- Runs after migrations on `supabase start` / `supabase db reset`.
-- Demo account: olena@local.test / password123. Knowledge graph, companions and catalogue fixtures land with their schema.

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
