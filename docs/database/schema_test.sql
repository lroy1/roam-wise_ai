-- Checks the draft schema on a throwaway database. See README.md for the command.
\set ON_ERROR_STOP on
insert into auth.users(id) values ('00000000-0000-0000-0000-00000000000a'),('00000000-0000-0000-0000-00000000000b');
insert into app_users(id) select id from auth.users;
insert into provider_configs(provider,capability,licence_class) values ('fixture','flights','open_data');
insert into trips(id,user_id,title) values
 ('10000000-0000-0000-0000-00000000000a','00000000-0000-0000-0000-00000000000a','A trip'),
 ('10000000-0000-0000-0000-00000000000b','00000000-0000-0000-0000-00000000000b','B trip');

-- 1. Budget: 1.50 per run, refused beyond it.
insert into research_runs(id,trip_id,user_id,budget_usd) values
 ('20000000-0000-0000-0000-00000000000a','10000000-0000-0000-0000-00000000000a','00000000-0000-0000-0000-00000000000a',1.50);
do $$ begin
  assert reserve_run_budget('20000000-0000-0000-0000-00000000000a',1.00), 'first reserve should pass';
  assert not reserve_run_budget('20000000-0000-0000-0000-00000000000a',0.60), 'run cap should refuse';
  update app_users set max_monthly_cost_usd = 1.20 where id='00000000-0000-0000-0000-00000000000a';
  assert not reserve_run_budget('20000000-0000-0000-0000-00000000000a',0.30), 'month cap should refuse';
end $$;

-- 2. Queue: dependencies wait, dead workers are recovered, attempts are limited.
insert into research_tasks(id,run_id,user_id,kind,input,idempotency_key,max_attempts) values
 ('30000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-00000000000a','00000000-0000-0000-0000-00000000000a','flight_search','{}','k1',2);
insert into research_tasks(id,run_id,user_id,kind,input,idempotency_key,depends_on) values
 ('30000000-0000-0000-0000-000000000002','20000000-0000-0000-0000-00000000000a','00000000-0000-0000-0000-00000000000a','budget','{}','k2','{30000000-0000-0000-0000-000000000001}');
do $$ declare n int; begin
  select count(*) into n from claim_tasks(10); assert n = 1, 'only the independent task is ready';
  select count(*) into n from claim_tasks(10); assert n = 0, 'leased task must not be claimed twice';
  update research_tasks set lease_expires_at = now() - interval '1 second' where idempotency_key='k1';
  select count(*) into n from claim_tasks(10); assert n = 1, 'expired lease is recovered';
  update research_tasks set lease_expires_at = now() - interval '1 second' where idempotency_key='k1';
  select count(*) into n from claim_tasks(10); assert n = 0, 'attempts are capped';
  update research_tasks set status='completed' where idempotency_key='k1';
  select count(*) into n from claim_tasks(10); assert n = 1, 'dependent task becomes ready';
end $$;

-- 3. Watches: due once, then not again until the next interval.
insert into price_watchlists(id,user_id,trip_id,label,target_kind,query,equivalence_key,target_minor) values
 ('40000000-0000-0000-0000-00000000000a','00000000-0000-0000-0000-00000000000a','10000000-0000-0000-0000-00000000000a','NYC flight','flight','{}','e1',30000);
do $$ begin
  assert enqueue_due_watches() = 1, 'due watch is queued';
  assert enqueue_due_watches() = 0, 'watch is not queued twice';
end $$;

-- 4. Things that must be impossible.
do $$ begin
  begin insert into research_runs(trip_id,user_id,budget_usd) values
    ('10000000-0000-0000-0000-00000000000b','00000000-0000-0000-0000-00000000000a',1);
    raise exception 'TEST FAILED: cross-user child row accepted';
  exception when foreign_key_violation then null; end;
  insert into notifications(user_id,subject,body,dedupe_key) values ('00000000-0000-0000-0000-00000000000a','s','{}','d1');
  begin insert into notifications(user_id,subject,body,dedupe_key) values ('00000000-0000-0000-0000-00000000000a','s','{}','d1');
    raise exception 'TEST FAILED: duplicate notification accepted';
  exception when unique_violation then null; end;
  insert into source_references(id,user_id,provider,retrieved_at) values ('50000000-0000-0000-0000-00000000000a','00000000-0000-0000-0000-00000000000a','fixture',now());
  begin insert into promotion_observations(user_id,trip_id,source_id,brand,headline,status) values
    ('00000000-0000-0000-0000-00000000000a','10000000-0000-0000-0000-00000000000a','50000000-0000-0000-0000-00000000000a','X','10% off','validated');
    raise exception 'TEST FAILED: deal marked validated without evidence';
  exception when check_violation then null; end;
end $$;

-- 5. Row-level security, as user B in the browser.
set role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-00000000000b',false);
do $$ declare n int; begin
  select count(*) into n from trips; assert n = 1, 'B sees only B trip';
  select count(*) into n from research_runs; assert n = 0, 'B cannot see A runs';
  update trips set title='hacked' where id='10000000-0000-0000-0000-00000000000a';
  get diagnostics n = row_count; assert n = 0, 'B cannot edit A trip';
  begin update app_users set max_monthly_cost_usd = 999; raise exception 'TEST FAILED: user raised own spend cap';
  exception when insufficient_privilege then null; end;
  begin perform claim_tasks(1); raise exception 'TEST FAILED: browser can claim tasks';
  exception when insufficient_privilege then null; end;
  begin insert into notifications(user_id,subject,body,dedupe_key) values ('00000000-0000-0000-0000-00000000000b','s','{}','d2');
    raise exception 'TEST FAILED: browser can write notifications';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ declare n int; begin
  select count(*) into n from pg_tables where schemaname='public' and not rowsecurity;
  assert n = 0, 'every table has row-level security';
end $$;
select 'ALL SCHEMA CHECKS PASSED' as result;
