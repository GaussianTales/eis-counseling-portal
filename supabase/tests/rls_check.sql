-- =============================================================================
-- Row-level security check.
-- Creates fake people, then signs in as each one and checks what they can see.
-- Everything runs inside a transaction that is rolled back, so nothing is kept,
-- and it is safe to run on a database that already has real accounts.
-- Run:  psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f supabase/tests/rls_check.sql
-- A failed check stops the script with "RLS CHECK FAILED: ...".
-- =============================================================================
begin;

create function pg_temp.expect(label text, actual bigint, expected bigint) returns void
language plpgsql as $$ begin
  if actual is distinct from expected then
    raise exception 'RLS CHECK FAILED: % (got %, expected %)', label, actual, expected;
  end if;
  raise notice 'ok  %', label;
end $$;

create function pg_temp.login(p_id uuid) returns void language plpgsql as $$ begin
  perform set_config('request.jwt.claims', json_build_object('sub', p_id, 'role', 'authenticated')::text, true);
  set local role authenticated;
end $$;

create function pg_temp.logout() returns void language plpgsql as $$ begin
  reset role;
  perform set_config('request.jwt.claims', '', true);
end $$;

-- Pre-approved accounts (what IT would import)
insert into public.account_invites (email, role, full_name, class_of) values
  ('ana@rls-test.invalid',    'student',   'Ana',     2028),
  ('bat@rls-test.invalid',    'student',   'Bat',     2028),
  ('cara@rls-test.invalid',   'counselor', 'Cara',    null),
  ('dorj@rls-test.invalid',   'club_head', 'Dorj',    null),
  ('pri@rls-test.invalid',    'principal', 'Pri',     null),
  ('it@rls-test.invalid',     'admin',     'IT',      null);

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-00000000000a', 'ana@rls-test.invalid'),
  ('00000000-0000-0000-0000-00000000000b', 'bat@rls-test.invalid'),
  ('00000000-0000-0000-0000-00000000000c', 'cara@rls-test.invalid'),
  ('00000000-0000-0000-0000-00000000000d', 'dorj@rls-test.invalid'),
  ('00000000-0000-0000-0000-00000000000e', 'pri@rls-test.invalid'),
  ('00000000-0000-0000-0000-00000000000f', 'it@rls-test.invalid'),
  ('00000000-0000-0000-0000-000000000001', 'parent.of.ana@rls-test.invalid'),
  ('00000000-0000-0000-0000-000000000002', 'stranger@rls-test.invalid');

select pg_temp.expect('sign-up trigger made 8 profiles', (select count(*) from public.profiles where email like '%@rls-test.invalid'), 8);
select pg_temp.expect('sign-up trigger made 2 students',
  (select count(*) from public.students s join public.profiles p on p.id = s.id where p.email like '%@rls-test.invalid'), 2);
-- Works on a database that already has real people: remember the real totals.
create temp table baseline as select (select count(*) from public.students) as students,
                                     (select count(*) from public.profiles) as profiles;
grant select on baseline to authenticated;
select pg_temp.expect('unknown email has no role yet',
  (select count(*) from public.profiles where email = 'stranger@rls-test.invalid' and role is null), 1);

-- Responsibility: Cara counsels Ana only; Dorj advises Robotics, which Bat joined.
insert into public.counselor_assignments values
  ('00000000-0000-0000-0000-00000000000c', '00000000-0000-0000-0000-00000000000a');
insert into public.clubs (id, name) values
  ('10000000-0000-0000-0000-000000000001', 'Robotics'),
  ('10000000-0000-0000-0000-000000000002', 'Debate');
insert into public.club_advisers values
  ('10000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-00000000000d');
insert into public.club_memberships (club_id, student_id) values
  ('10000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-00000000000b');
insert into public.activity_logs (student_id, club_id, title) values
  ('00000000-0000-0000-0000-00000000000a', '10000000-0000-0000-0000-000000000002', 'Ana debate'),
  ('00000000-0000-0000-0000-00000000000b', '10000000-0000-0000-0000-000000000001', 'Bat robotics'),
  ('00000000-0000-0000-0000-00000000000b', '10000000-0000-0000-0000-000000000002', 'Bat debate');

-- ---- Student Ana ----
select pg_temp.login('00000000-0000-0000-0000-00000000000a');
select pg_temp.expect('student sees only own student row', (select count(*) from public.students), 1);
select pg_temp.expect('student sees only own activities', (select count(*) from public.activity_logs), 1);
insert into public.activity_logs (student_id, title) values ('00000000-0000-0000-0000-00000000000a', 'Volunteering');
select pg_temp.expect('student can log own activity', (select count(*) from public.activity_logs), 2);
do $$ begin
  insert into public.activity_logs (student_id, title) values ('00000000-0000-0000-0000-00000000000b', 'Forged');
  raise exception 'RLS CHECK FAILED: student logged activity for someone else';
exception when insufficient_privilege then raise notice 'ok  student cannot log for another student';
end $$;
do $$ begin
  update public.profiles set role = 'admin' where id = auth.uid();
  raise exception 'RLS CHECK FAILED: student changed own role';
exception when insufficient_privilege then raise notice 'ok  student cannot change own role';
end $$;
select pg_temp.logout();

-- ---- Counselor Cara: creates a parent code for Ana ----
select pg_temp.login('00000000-0000-0000-0000-00000000000c');
select pg_temp.expect('counselor sees assigned student only', (select count(*) from public.students), 1);
select pg_temp.expect('counselor sees assigned student activities', (select count(*) from public.activity_logs), 2);
create temp table code_holder as select public.create_parent_code('00000000-0000-0000-0000-00000000000a') as code;
do $$ begin
  perform public.create_parent_code('00000000-0000-0000-0000-00000000000b');
  raise exception 'RLS CHECK FAILED: counselor made code for unassigned student';
exception when raise_exception then
  if sqlerrm like 'RLS CHECK FAILED%' then raise; end if;
  raise notice 'ok  counselor cannot make code for unassigned student';
end $$;
select public.log_student_view('00000000-0000-0000-0000-00000000000a');
select pg_temp.logout();

-- ---- Parent redeems code ----
select pg_temp.login('00000000-0000-0000-0000-000000000001');
select pg_temp.expect('parent sees no student before linking', (select count(*) from public.students), 0);
select public.redeem_parent_code((select code from code_holder), 'mother');
select pg_temp.expect('parent sees own child after linking', (select count(*) from public.students), 1);
select pg_temp.expect('parent sees only own child activities', (select count(*) from public.activity_logs), 2);
select pg_temp.expect('parent role was set',
  (select count(*) from public.profiles where id = auth.uid() and role = 'parent'), 1);
select pg_temp.logout();

-- ---- Stranger cannot reuse the code ----
select pg_temp.login('00000000-0000-0000-0000-000000000002');
do $$ begin
  perform public.redeem_parent_code((select code from code_holder));
  raise exception 'RLS CHECK FAILED: code redeemed twice';
exception when raise_exception then
  if sqlerrm like 'RLS CHECK FAILED%' then raise; end if;
  raise notice 'ok  used code cannot be redeemed again';
end $$;
select pg_temp.expect('stranger sees no students', (select count(*) from public.students), 0);
select pg_temp.logout();

-- ---- Club head Dorj ----
select pg_temp.login('00000000-0000-0000-0000-00000000000d');
select pg_temp.expect('club head sees own club members only', (select count(*) from public.students), 1);
select pg_temp.expect('club head sees only own club activities', (select count(*) from public.activity_logs), 1);
update public.club_memberships set status = 'verified', verified_by = auth.uid(), verified_at = now()
 where club_id = '10000000-0000-0000-0000-000000000001';
select pg_temp.expect('club head verified membership',
  (select count(*) from public.club_memberships where status = 'verified'), 1);
select pg_temp.logout();

-- ---- Principal: totals only ----
select pg_temp.login('00000000-0000-0000-0000-00000000000e');
select pg_temp.expect('principal sees no individual students', (select count(*) from public.students), 0);
select pg_temp.expect('principal sees no activities', (select count(*) from public.activity_logs), 0);
select pg_temp.expect('principal sees cohort totals', (select sum(students)::bigint from public.school_overview()), (select students from baseline));
select pg_temp.expect('principal reads the new audit entry',
  (select count(*) from public.access_log where student_id = '00000000-0000-0000-0000-00000000000a'), 1);
select pg_temp.logout();

-- ---- IT admin: accounts, not student work ----
select pg_temp.login('00000000-0000-0000-0000-00000000000f');
select pg_temp.expect('admin sees all accounts', (select count(*) from public.profiles), (select profiles from baseline));
select pg_temp.expect('admin does not read activity logs', (select count(*) from public.activity_logs), 0);
select public.admin_set_role('00000000-0000-0000-0000-000000000002', 'club_head');
select pg_temp.logout();

rollback;
