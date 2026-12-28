-- Roamwise AI: database design, draft 1.
-- STATUS: design only. Not deployed. Milestone 1 turns this into Supabase migrations.
-- Runs on Supabase Postgres (uses auth.users, auth.uid() and the anon/authenticated/service_role roles).
--
-- Conventions
--  * Money is integer minor units (cents) plus an ISO 4217 currency. Never floating point.
--  * Every user-owned row carries user_id, and child rows reference (trip_id, user_id) together,
--    so a row cannot be attached to another user's trip even by buggy server code.
--  * Row-level security is on for every table. The browser may only write what a person edits;
--    offers, runs, observations and sources are written by the backend (service_role).

create type research_status as enum ('queued','running','completed','partial','blocked','failed','cancelled');
create type price_status    as enum ('live_quote','recently_observed','estimate','unverified','unavailable');
create type price_scope     as enum ('all_in','before_taxes_fees','unknown');
create type deal_status     as enum ('advertised','eligibility_restricted','unverified','expired','validated');
create type watch_status    as enum ('active','paused','snoozed','deleted');

-- ---------- People ----------
create table app_users (
  id            uuid primary key references auth.users(id) on delete cascade,
  display_name  text,
  home_currency char(3) not null default 'USD',
  timezone      text not null default 'America/Chicago',
  -- Configurable limits, enforced by reserve_run_budget() below.
  max_run_cost_usd     numeric(8,4) not null default 1.50,
  max_monthly_cost_usd numeric(8,2) not null default 15.00,
  created_at    timestamptz not null default now()
);

create table traveler_profiles (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references app_users(id) on delete cascade,
  name       text not null,
  is_self    boolean not null default false,
  is_pet     boolean not null default false,
  notes      text,
  created_at timestamptz not null default now(),
  unique (id, user_id)
);

create table user_preferences (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references app_users(id) on delete cascade,
  traveler_id uuid,
  category   text not null,                 -- flights, lodging, dining, pace, airports, loyalty ...
  key        text not null,
  value      jsonb not null,
  origin     text not null default 'explicit' check (origin in ('explicit','inferred')),
  confidence numeric(3,2) check (confidence between 0 and 1),
  evidence   text,                          -- why it was inferred, shown to the user
  updated_at timestamptz not null default now(),
  foreign key (traveler_id, user_id) references traveler_profiles(id, user_id) on delete cascade,
  unique nulls not distinct (user_id, traveler_id, category, key)
);

-- ---------- Trips ----------
create table trips (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references app_users(id) on delete cascade,
  title         text not null,
  trip_type     text,
  status        text not null default 'planning'
                check (status in ('planning','booked','completed','archived')),
  request_text  text,                       -- the original natural-language request
  destinations  text[] not null default '{}', -- empty means "discover a destination"
  origins       text[] not null default '{}', -- IATA codes
  start_date    date,
  end_date      date,
  dates_flexible boolean not null default false,
  nights_min    smallint,
  nights_max    smallint,
  party_size    smallint not null default 1 check (party_size between 1 and 20),
  budget_minor  bigint check (budget_minor >= 0),
  budget_basis  text not null default 'total' check (budget_basis in ('total','per_person')),
  currency      char(3) not null default 'USD',
  contingency_pct numeric(4,1) not null default 10,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  check (end_date is null or start_date is null or end_date >= start_date),
  unique (id, user_id)
);
create index on trips (user_id, status);

create table trip_travelers (
  trip_id     uuid not null,
  user_id     uuid not null,
  traveler_id uuid not null,
  primary key (trip_id, traveler_id),
  foreign key (trip_id, user_id) references trips(id, user_id) on delete cascade,
  foreign key (traveler_id, user_id) references traveler_profiles(id, user_id) on delete cascade
);

create table trip_constraints (
  id       uuid primary key default gen_random_uuid(),
  trip_id  uuid not null,
  user_id  uuid not null,
  category text not null,
  rule     jsonb not null,                  -- e.g. {"field":"private_bathroom","op":"eq","value":true}
  is_hard  boolean not null default false,  -- hard constraints are never traded away silently
  weight   smallint not null default 3 check (weight between 1 and 5),
  source   text not null default 'user' check (source in ('user','profile','inferred')),
  foreign key (trip_id, user_id) references trips(id, user_id) on delete cascade
);
create index on trip_constraints (trip_id);

-- ---------- Research execution (also the job queue) ----------
create table research_runs (
  id           uuid primary key default gen_random_uuid(),
  trip_id      uuid not null,
  user_id      uuid not null,
  status       research_status not null default 'queued',
  mode         text not null default 'live' check (mode in ('live','demo')),
  plan         jsonb,
  budget_usd   numeric(8,4) not null,
  reserved_usd numeric(8,4) not null default 0,  -- estimated cost of calls made or in flight
  error        text,
  created_at   timestamptz not null default now(),
  finished_at  timestamptz,
  foreign key (trip_id, user_id) references trips(id, user_id) on delete cascade,
  unique (id, user_id),
  check (reserved_usd <= budget_usd)
);
create index on research_runs (trip_id, created_at desc);
create index on research_runs (user_id, created_at);

create table research_tasks (
  id              uuid primary key default gen_random_uuid(),
  run_id          uuid,                     -- null for scheduled watch refreshes
  user_id         uuid not null references app_users(id) on delete cascade,
  kind            text not null,            -- flight_search, hotel_search, watch_refresh ...
  input           jsonb not null,
  output_summary  jsonb,
  depends_on      uuid[] not null default '{}',
  status          research_status not null default 'queued',
  attempts        smallint not null default 0,
  max_attempts    smallint not null default 4,
  run_after       timestamptz not null default now(),
  lease_expires_at timestamptz,
  idempotency_key text not null unique,
  error           text,
  created_at      timestamptz not null default now(),
  finished_at     timestamptz,
  foreign key (run_id, user_id) references research_runs(id, user_id) on delete cascade
);
create index research_tasks_ready on research_tasks (run_after) where status in ('queued','running');
create index on research_tasks (run_id);

create table api_usage_events (             -- cost and quota ledger
  id         bigint generated always as identity primary key,
  user_id    uuid not null references app_users(id) on delete cascade,
  run_id     uuid references research_runs(id) on delete set null,
  provider   text not null,
  operation  text not null,
  units      integer not null default 1,
  input_tokens  integer,
  output_tokens integer,
  est_cost_usd  numeric(10,6) not null default 0,
  ok         boolean not null,
  latency_ms integer,
  created_at timestamptz not null default now()
);
create index on api_usage_events (provider, created_at);
create index on api_usage_events (user_id, created_at);

create table provider_configs (             -- metadata only. API keys live in environment secrets.
  provider        text primary key,
  capability      text not null,
  enabled         boolean not null default false,
  licence_class   text not null check (licence_class in ('contracted','official_api','undisclosed','public_web','open_data')),
  allowed_modes   text[] not null default '{personal}', -- personal, commercial
  monthly_quota   integer,
  rate_per_minute integer,
  retention_days  integer,                  -- null: provider payloads are not stored
  terms_url       text,
  terms_checked_on date,
  last_ok_at      timestamptz,
  last_error      text
);

-- ---------- Evidence ----------
create table source_references (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references app_users(id) on delete cascade,
  run_id        uuid references research_runs(id) on delete set null,
  provider      text not null references provider_configs(provider),
  mode          text not null default 'live' check (mode in ('live','demo')),
  url           text,
  title         text,
  search_params jsonb,
  excerpt       text check (length(excerpt) <= 600),
  retrieved_at  timestamptz not null,
  expires_at    timestamptz,                -- when we must delete or re-fetch
  unique (id, user_id)
);
create index on source_references (expires_at) where expires_at is not null;

-- ---------- Offers ----------
create table flight_offers (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null,
  trip_id       uuid not null,
  run_id        uuid references research_runs(id) on delete set null,
  source_id     uuid not null,              -- no source, no offer
  origin        char(3) not null,
  destination   char(3) not null,
  trip_shape    text not null check (trip_shape in ('one_way','round_trip','multi_city')),
  segments      jsonb not null,
  stops_max     smallint not null,
  total_minutes integer,
  cabin         text not null default 'economy',
  passengers    smallint not null,
  carry_on_included boolean,                -- null = unknown, shown as unknown
  checked_bag_minor bigint,
  separate_tickets boolean not null default false,
  price_minor   bigint check (price_minor > 0),
  currency      char(3) not null,
  price_covers  text not null check (price_covers in ('whole_party','per_person','unknown')),
  scope         price_scope not null,
  status        price_status not null,
  booking_url   text,
  equivalence_key text not null,
  retrieved_at  timestamptz not null,
  decision      text not null default 'none' check (decision in ('none','shortlisted','dismissed','locked')),
  foreign key (trip_id, user_id) references trips(id, user_id) on delete cascade,
  foreign key (source_id, user_id) references source_references(id, user_id),
  check (status = 'unavailable' or price_minor is not null)
);
create index on flight_offers (trip_id, retrieved_at desc);
create index on flight_offers (equivalence_key);

create table accommodations (               -- one row per real property, per user
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references app_users(id) on delete cascade,
  name         text not null,
  kind         text not null default 'hotel',
  city         text,
  country      char(2),
  provider_ids jsonb not null default '{}',  -- {"nuitee":"lp...","google_place_id":"..."}
  website      text,
  created_at   timestamptz not null default now(),
  unique (id, user_id)
);
create index on accommodations using gin (provider_ids);

create table accommodation_offers (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null,
  trip_id          uuid not null,
  run_id           uuid references research_runs(id) on delete set null,
  accommodation_id uuid not null,
  source_id        uuid not null,
  seller           text not null,           -- who would take the booking
  bookable_by_user boolean not null,        -- false when we have no page to send the user to
  room_name        text,
  room_class       text,                    -- normalised, used for equivalence
  beds             jsonb,
  max_occupancy    smallint,
  private_bathroom boolean,
  board            text,
  check_in         date not null,
  check_out        date not null check (check_out > check_in),
  guests           smallint not null,
  total_minor      bigint check (total_minor > 0),
  due_at_property_minor bigint,             -- resort fees, local tourist tax
  currency         char(3) not null,
  scope            price_scope not null,
  refundable       boolean,
  free_cancel_until timestamptz,
  status           price_status not null,
  booking_url      text,
  equivalence_key  text not null,
  retrieved_at     timestamptz not null,
  decision         text not null default 'none' check (decision in ('none','shortlisted','dismissed','locked')),
  foreign key (trip_id, user_id) references trips(id, user_id) on delete cascade,
  foreign key (accommodation_id, user_id) references accommodations(id, user_id) on delete cascade,
  foreign key (source_id, user_id) references source_references(id, user_id),
  check (status = 'unavailable' or total_minor is not null)
);
create index on accommodation_offers (trip_id, retrieved_at desc);
create index on accommodation_offers (equivalence_key);

create table places (
  -- Google Maps terms forbid saving names, addresses and reviews from Places.
  -- Only google_place_id is kept from Google; label and notes come from the user or public web sources.
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null,
  trip_id         uuid not null,
  google_place_id text,
  label           text not null,
  category        text not null,
  why             text,
  booking_url     text,
  reserve_from    date,
  est_cost_minor  bigint,
  currency        char(3),
  source_id       uuid,
  decision        text not null default 'none' check (decision in ('none','shortlisted','dismissed','locked')),
  unique (id, user_id),
  foreign key (trip_id, user_id) references trips(id, user_id) on delete cascade,
  foreign key (source_id, user_id) references source_references(id, user_id)
);
create index on places (trip_id);

create table promotion_observations (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null,
  trip_id        uuid not null,
  source_id      uuid not null,
  brand          text not null,
  headline       text not null,
  code           text,
  eligibility    text,
  valid_from     date,
  valid_to       date,
  travel_from    date,
  travel_to      date,
  status         deal_status not null default 'unverified',
  validated_by   text check (validated_by in ('user_checkout','provider_quote')),
  validated_at   timestamptz,
  observed_at    timestamptz not null default now(),
  foreign key (trip_id, user_id) references trips(id, user_id) on delete cascade,
  foreign key (source_id, user_id) references source_references(id, user_id),
  -- A deal can only be called validated when something actually validated it.
  check ((status = 'validated') = (validated_by is not null and validated_at is not null))
);
create index on promotion_observations (trip_id);

-- ---------- Plan ----------
create table itineraries (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null,
  trip_id    uuid not null,
  version    integer not null default 1,
  is_current boolean not null default true,
  created_at timestamptz not null default now(),
  foreign key (trip_id, user_id) references trips(id, user_id) on delete cascade,
  unique (id, user_id),
  unique (trip_id, version)
);
create unique index one_current_itinerary on itineraries (trip_id) where is_current;

create table itinerary_items (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null,
  itinerary_id uuid not null,
  day          date not null,
  slot         text not null check (slot in ('morning','afternoon','evening')),
  position     smallint not null default 0,
  title        text not null,
  starts_at    timestamptz,
  ends_at      timestamptz,
  place_id     uuid,
  travel_minutes smallint,
  est_cost_minor bigint,
  currency     char(3),
  is_backup    boolean not null default false,
  locked       boolean not null default false,   -- regeneration never touches locked items
  notes        text,
  foreign key (itinerary_id, user_id) references itineraries(id, user_id) on delete cascade,
  foreign key (place_id, user_id) references places(id, user_id),
  check (ends_at is null or starts_at is null or ends_at > starts_at)
);
create index on itinerary_items (itinerary_id, day);

create table budget_allocations (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null,
  trip_id     uuid not null,
  option_label text not null,               -- lowest_cost, best_experience, max_quality
  category    text not null,
  amount_minor bigint not null check (amount_minor >= 0),
  currency    char(3) not null,
  status      price_status not null,        -- estimates stay visibly estimates
  basis       text not null,                -- one line on how it was computed
  foreign key (trip_id, user_id) references trips(id, user_id) on delete cascade,
  unique (trip_id, option_label, category)
);

create table reservations (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null,
  trip_id         uuid not null,
  kind            text not null,
  vendor          text not null,
  confirmation    text,
  paid_minor      bigint,
  currency        char(3),
  refundable      boolean,
  free_cancel_until timestamptz,
  equivalence_key text,                     -- lets the monitor look for a cheaper equivalent
  created_at      timestamptz not null default now(),
  foreign key (trip_id, user_id) references trips(id, user_id) on delete cascade,
  unique (id, user_id)
);
create index on reservations (trip_id);

-- ---------- Monitoring ----------
create table price_watchlists (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null,
  trip_id         uuid not null,
  reservation_id  uuid,
  label           text not null,
  target_kind     text not null check (target_kind in ('flight','lodging','room','trip_total')),
  query           jsonb not null,
  equivalence_key text not null,
  target_minor    bigint check (target_minor > 0),
  max_minor       bigint check (max_minor > 0),
  currency        char(3) not null default 'USD',
  every_hours     smallint not null default 24 check (every_hours between 6 and 336),
  status          watch_status not null default 'active',
  snoozed_until   timestamptz,
  armed           boolean not null default true,  -- false after an alert until the price recovers
  next_check_at   timestamptz not null default now(),
  created_at      timestamptz not null default now(),
  foreign key (trip_id, user_id) references trips(id, user_id) on delete cascade,
  foreign key (reservation_id, user_id) references reservations(id, user_id),
  unique (id, user_id),
  check (target_minor is not null or max_minor is not null)
);
create index watchlists_due on price_watchlists (next_check_at) where status in ('active','snoozed');

create table price_observations (
  id              bigint generated always as identity primary key,
  watchlist_id    uuid not null,
  user_id         uuid not null,
  source_id       uuid,
  equivalence_key text not null,
  amount_minor    bigint,                   -- null when nothing equivalent was available
  currency        char(3) not null,
  scope           price_scope not null,
  status          price_status not null,
  observed_at     timestamptz not null default now(),
  foreign key (watchlist_id, user_id) references price_watchlists(id, user_id) on delete cascade,
  foreign key (source_id, user_id) references source_references(id, user_id) on delete set null (source_id)
);
create index on price_observations (watchlist_id, observed_at desc);

create table notifications (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references app_users(id) on delete cascade,
  watchlist_id uuid references price_watchlists(id) on delete cascade,
  observation_id bigint references price_observations(id) on delete set null,
  channel      text not null default 'email',
  subject      text not null,
  body         jsonb not null,
  dedupe_key   text not null unique,        -- the database, not the code, prevents duplicates
  status       text not null default 'pending' check (status in ('pending','sent','failed')),
  provider_message_id text,
  created_at   timestamptz not null default now(),
  sent_at      timestamptz
);

-- ---------- Queue and safety functions ----------
-- Claim ready work. SKIP LOCKED lets several workers run without taking the same task.
-- A task whose worker died is picked up again when its lease runs out.
create function claim_tasks(p_limit int, p_lease_seconds int default 180)
returns setof research_tasks language sql as $$
  update research_tasks t
     set status = 'running', attempts = attempts + 1,
         lease_expires_at = now() + make_interval(secs => p_lease_seconds)
   where t.id in (
     select r.id from research_tasks r
      where ((r.status = 'queued' and r.run_after <= now())
          or (r.status = 'running' and r.lease_expires_at < now()))
        and r.attempts < r.max_attempts
        and not exists (select 1 from research_tasks d
                         where d.id = any(r.depends_on)
                           and d.status not in ('completed','partial'))
      order by r.run_after
      limit p_limit
      for update of r skip locked)
  returning t.*;
$$;

-- Reserve money before each paid call. Returns false when the run or the month is out of budget.
create function reserve_run_budget(p_run uuid, p_cost numeric)
returns boolean language plpgsql as $$
declare v_user uuid; v_month numeric; v_cap numeric;
begin
  if p_cost < 0 then raise exception 'cost cannot be negative'; end if;
  select user_id into v_user from research_runs where id = p_run;
  if v_user is null then return false; end if;
  -- Lock the user row so parallel calls cannot both pass the monthly check.
  select max_monthly_cost_usd into v_cap from app_users where id = v_user for update;
  select coalesce(sum(reserved_usd), 0) into v_month from research_runs
   where user_id = v_user and created_at >= date_trunc('month', now());
  if v_month + p_cost > v_cap then return false; end if;
  update research_runs set reserved_usd = reserved_usd + p_cost
   where id = p_run and reserved_usd + p_cost <= budget_usd;
  return found;
end $$;

-- Turn due watches into tasks. The idempotency key makes a double run harmless.
create function enqueue_due_watches() returns integer language plpgsql as $$
declare n integer;
begin
  with due as (
    select id, user_id, query, next_check_at, every_hours from price_watchlists
     where next_check_at <= now()
       and (status = 'active' or (status = 'snoozed' and snoozed_until <= now()))
     for update skip locked
  ), ins as (
    insert into research_tasks (user_id, kind, input, idempotency_key)
    select user_id, 'watch_refresh', jsonb_build_object('watchlist_id', id, 'query', query),
           'watch:' || id || ':' || extract(epoch from next_check_at)::bigint
      from due
    on conflict (idempotency_key) do nothing
    returning 1
  ), upd as (
    update price_watchlists w
       set next_check_at = now() + make_interval(hours => w.every_hours), status = 'active', snoozed_until = null
      from due where w.id = due.id
  )
  select count(*) into n from ins;
  return n;
end $$;

-- ---------- Row-level security ----------
do $$
declare t text;
begin
  for t in select tablename from pg_tables where schemaname = 'public' loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
  end loop;

  -- People edit these directly.
  foreach t in array array['traveler_profiles','user_preferences','trips','trip_travelers',
      'trip_constraints','itinerary_items','reservations','price_watchlists'] loop
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
    execute format('create policy own_rows on public.%I for all to authenticated
      using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()))', t);
  end loop;

  -- People can only read these; the backend writes them.
  foreach t in array array['research_runs','research_tasks','api_usage_events','source_references',
      'flight_offers','accommodations','accommodation_offers','places','promotion_observations',
      'itineraries','budget_allocations','price_observations','notifications'] loop
    execute format('grant select on public.%I to authenticated', t);
    execute format('create policy own_rows_read on public.%I for select to authenticated
      using (user_id = (select auth.uid()))', t);
  end loop;
end $$;

grant select on app_users to authenticated;
grant update (display_name, home_currency, timezone) on app_users to authenticated; -- not the spend limits
create policy own_user_read   on app_users for select to authenticated using (id = (select auth.uid()));
create policy own_user_update on app_users for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

grant select on provider_configs to authenticated;
create policy provider_health on provider_configs for select to authenticated using (true);

revoke execute on function claim_tasks(int,int), reserve_run_budget(uuid,numeric), enqueue_due_watches()
  from public, anon, authenticated;
grant execute on function claim_tasks(int,int), reserve_run_budget(uuid,numeric), enqueue_due_watches()
  to service_role;
