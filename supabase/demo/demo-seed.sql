-- =============================================================================
-- DEMO ONLY: fictional people and data so every role can be tried without
-- Microsoft sign-in. Never run this on a database that holds real students.
--
--   * every demo account uses an @eis-demo.example email (a reserved,
--     never-real domain) and every name ends in "(demo)"
--   * demo accounts sign in with a shared password shown on the demo site, so
--     they must only ever see fictional data
--   * demo.reset() wipes and recreates all demo data; it runs every night
--     (pg_cron) so visitors' edits do not pile up
--   * remove everything with supabase/demo/demo-remove.sql before real use
-- =============================================================================

create extension if not exists pg_cron;

create schema if not exists demo;
revoke all on schema demo from public, anon, authenticated;

-- Fixed ids so links between the fictional rows are easy to read.
create or replace function demo.uid(n int) returns uuid language sql immutable as $$
  select ('de300000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid
$$;

-- Visitors share these logins, so nobody may change their password or email.
create or replace function demo.lock_demo_accounts()
returns trigger language plpgsql as $$
begin
  if old.email like '%@eis-demo.example' then
    new.encrypted_password := old.encrypted_password;
    new.email := old.email;
    new.email_change := '';
    new.email_change_token_new := '';
    new.email_change_token_current := '';
  end if;
  return new;
end;
$$;

drop trigger if exists demo_lock_accounts on auth.users;
create trigger demo_lock_accounts
  before update on auth.users
  for each row execute function demo.lock_demo_accounts();

create or replace function demo.add_user(n int, p_email text, p_name text, p_role public.app_role)
returns uuid language plpgsql as $$
declare
  v_id uuid := demo.uid(n);
begin
  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
    confirmation_token, recovery_token, email_change, email_change_token_new,
    email_change_token_current, phone_change, phone_change_token, reauthentication_token
  ) values (
    '00000000-0000-0000-0000-000000000000', v_id, 'authenticated', 'authenticated',
    p_email, extensions.crypt('EIS-demo-2026', extensions.gen_salt('bf')), now(),
    '{"provider":"email","providers":["email"]}', jsonb_build_object('full_name', p_name),
    now(), now(), '', '', '', '', '', '', '', ''
  );
  insert into auth.identities (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
  values (v_id::text, v_id,
          jsonb_build_object('sub', v_id::text, 'email', p_email, 'email_verified', true),
          'email', now(), now(), now());
  -- handle_new_user() made the profile; give it its role.
  update public.profiles set role = p_role, full_name = p_name where id = v_id;
  return v_id;
end;
$$;

create or replace function demo.reset() returns void language plpgsql security definer
set search_path = public, extensions as $$
declare
  demo_users uuid[];
begin
  select coalesce(array_agg(id), '{}') into demo_users
    from auth.users where email like '%@eis-demo.example';

  -- Rows that point at demo people without cascading.
  delete from public.access_log where actor_id = any(demo_users) or student_id = any(demo_users);
  delete from public.parent_invite_codes where created_by = any(demo_users) or student_id = any(demo_users);
  update public.parent_invite_codes set redeemed_by = null where redeemed_by = any(demo_users);
  delete from public.activity_logs where student_id = any(demo_users) or verified_by = any(demo_users);
  update public.club_memberships set verified_by = null where verified_by = any(demo_users);
  delete from public.consents where signer_id = any(demo_users);
  delete from public.account_invites where created_by = any(demo_users) or email like '%@eis-demo.example';
  delete from public.clubs where id::text like 'de300000-%';
  delete from auth.users where id = any(demo_users);   -- cascades to profiles, students, links

  -- ---------- people ----------
  perform demo.add_user(1,  'admin@eis-demo.example',      'Bold T. (demo IT admin)',        'admin');
  perform demo.add_user(2,  'principal@eis-demo.example',  'Dr. Sarangerel M. (demo)',       'principal');
  perform demo.add_user(3,  'counselor@eis-demo.example',  'Ms. Oyunchimeg D. (demo)',       'counselor');
  perform demo.add_user(4,  'counselor2@eis-demo.example', 'Mr. James Carter (demo)',        'counselor');
  perform demo.add_user(5,  'club@eis-demo.example',       'Mr. Ganbold E. (demo)',          'club_head');
  perform demo.add_user(6,  'club2@eis-demo.example',      'Ms. Priya Nair (demo)',          'club_head');
  perform demo.add_user(7,  'parent@eis-demo.example',     'Mrs. Enkhjargal B. (demo)',      'parent');

  perform demo.add_user(11, 'student@eis-demo.example',    'Anu B. (demo)',      'student');
  perform demo.add_user(12, 'student2@eis-demo.example',   'Temuulen G. (demo)', 'student');
  perform demo.add_user(13, 'student3@eis-demo.example',   'Khulan S. (demo)',   'student');
  perform demo.add_user(14, 'student4@eis-demo.example',   'Bilguun O. (demo)',  'student');
  perform demo.add_user(15, 'student5@eis-demo.example',   'Nomin B. (demo)',    'student');
  perform demo.add_user(16, 'student6@eis-demo.example',   'Erdene Ts. (demo)',  'student');
  perform demo.add_user(17, 'student7@eis-demo.example',   'Saruul N. (demo)',   'student');
  perform demo.add_user(18, 'student8@eis-demo.example',   'Munkh-Od A. (demo)', 'student');

  insert into public.students (id, class_of, student_number) values
    (demo.uid(11), 2027, 'DEMO-0011'), (demo.uid(12), 2027, 'DEMO-0012'),
    (demo.uid(13), 2028, 'DEMO-0013'), (demo.uid(14), 2028, 'DEMO-0014'),
    (demo.uid(15), 2029, 'DEMO-0015'), (demo.uid(16), 2027, 'DEMO-0016'),
    (demo.uid(17), 2029, 'DEMO-0017'), (demo.uid(18), 2028, 'DEMO-0018');

  -- ---------- responsibility ----------
  insert into public.counselor_assignments (counselor_id, student_id) values
    (demo.uid(3), demo.uid(11)), (demo.uid(3), demo.uid(12)), (demo.uid(3), demo.uid(13)),
    (demo.uid(3), demo.uid(15)), (demo.uid(3), demo.uid(16)),
    (demo.uid(4), demo.uid(14)), (demo.uid(4), demo.uid(17)), (demo.uid(4), demo.uid(18));

  -- One parent with two children (Anu, class of 2027, and Nomin, class of 2029).
  insert into public.guardian_links (guardian_id, student_id, relationship) values
    (demo.uid(7), demo.uid(11), 'mother'), (demo.uid(7), demo.uid(15), 'mother');

  insert into public.clubs (id, name, description) values
    (demo.uid(101), 'Robotics Club (demo)',          'Builds robots for regional competitions.'),
    (demo.uid(102), 'Debate Society (demo)',         'British Parliamentary debate, weekly practice.'),
    (demo.uid(103), 'Model United Nations (demo)',   'Prepares delegates for MUN conferences.'),
    (demo.uid(104), 'Community Service (demo)',      'Volunteering with local organisations.'),
    (demo.uid(105), 'Art & Design Studio (demo)',    'Portfolio work, exhibitions and murals.');

  insert into public.club_advisers (club_id, adviser_id) values
    (demo.uid(101), demo.uid(5)), (demo.uid(102), demo.uid(5)),
    (demo.uid(103), demo.uid(6)), (demo.uid(104), demo.uid(6)), (demo.uid(105), demo.uid(6));

  insert into public.club_memberships (club_id, student_id, position, status, verified_by, verified_at) values
    (demo.uid(101), demo.uid(11), 'Team captain', 'verified',  demo.uid(5), now() - interval '90 days'),
    (demo.uid(104), demo.uid(11), 'Member',       'verified',  demo.uid(6), now() - interval '60 days'),
    (demo.uid(102), demo.uid(11), 'Member',       'requested', null, null),
    (demo.uid(102), demo.uid(12), 'President',    'verified',  demo.uid(5), now() - interval '200 days'),
    (demo.uid(103), demo.uid(12), 'Delegate',     'verified',  demo.uid(6), now() - interval '120 days'),
    (demo.uid(101), demo.uid(13), 'Member',       'requested', null, null),
    (demo.uid(105), demo.uid(13), 'Member',       'verified',  demo.uid(6), now() - interval '30 days'),
    (demo.uid(103), demo.uid(14), 'Secretary-General', 'verified', demo.uid(6), now() - interval '150 days'),
    (demo.uid(104), demo.uid(15), 'Member',       'verified',  demo.uid(6), now() - interval '20 days'),
    (demo.uid(101), demo.uid(15), 'Member',       'requested', null, null),
    (demo.uid(102), demo.uid(16), 'Member',       'requested', null, null),
    (demo.uid(105), demo.uid(17), 'Member',       'verified',  demo.uid(6), now() - interval '45 days'),
    (demo.uid(101), demo.uid(18), 'Programmer',   'verified',  demo.uid(5), now() - interval '75 days');

  -- ---------- activity log ----------
  insert into public.activity_logs (student_id, club_id, title, description, hours, occurred_on, verified_by, verified_at) values
    (demo.uid(11), demo.uid(101), 'Built drivetrain for regional robotics competition', 'Designed and tested a four-wheel drivetrain with the team.', 12, current_date - 80, demo.uid(5), now() - interval '78 days'),
    (demo.uid(11), demo.uid(101), 'Regional robotics competition, 2nd place', null, 8, current_date - 50, demo.uid(5), now() - interval '48 days'),
    (demo.uid(11), demo.uid(101), 'Taught Grade 7 students basic Arduino', 'Ran three after-school sessions.', 6, current_date - 20, null, null),
    (demo.uid(11), demo.uid(104), 'Winter clothing drive', 'Collected and sorted donations for a local shelter.', 10, current_date - 40, demo.uid(6), now() - interval '35 days'),
    (demo.uid(11), null,          'Summer research reading on renewable energy', 'Independent reading and a 4-page summary.', 15, current_date - 150, null, null),
    (demo.uid(12), demo.uid(102), 'Led weekly debate practice', null, 20, current_date - 30, demo.uid(5), now() - interval '28 days'),
    (demo.uid(12), demo.uid(103), 'MUN conference, Best Delegate', null, 16, current_date - 90, demo.uid(6), now() - interval '85 days'),
    (demo.uid(12), null,          'Part-time tutoring in mathematics', null, 30, current_date - 60, null, null),
    (demo.uid(13), demo.uid(105), 'School mural design', null, 14, current_date - 25, demo.uid(6), now() - interval '20 days'),
    (demo.uid(13), null,          'Online course: Introduction to Psychology', null, 25, current_date - 100, null, null),
    (demo.uid(14), demo.uid(103), 'Organised in-school MUN conference', 'Coordinated 60 delegates from 4 schools.', 40, current_date - 70, demo.uid(6), now() - interval '65 days'),
    (demo.uid(14), null,          'Chess tournament, city level', null, 6, current_date - 35, null, null),
    (demo.uid(15), demo.uid(104), 'Reading to younger students', null, 8, current_date - 15, demo.uid(6), now() - interval '10 days'),
    (demo.uid(15), null,          'Piano grade 6 exam', null, 4, current_date - 45, null, null),
    (demo.uid(16), null,          'Family business: helped with bookkeeping', null, 24, current_date - 55, null, null),
    (demo.uid(16), null,          'Basketball school team', null, 30, current_date - 20, null, null),
    (demo.uid(17), demo.uid(105), 'Art exhibition at school open day', null, 10, current_date - 40, demo.uid(6), now() - interval '38 days'),
    (demo.uid(18), demo.uid(101), 'Wrote autonomous routine code', null, 18, current_date - 30, demo.uid(5), now() - interval '25 days'),
    (demo.uid(18), null,          'Personal project: weather-station app', null, 35, current_date - 120, null, null);

  insert into public.consents (student_id, signer_id, purpose, version) values
    (demo.uid(11), demo.uid(7),  'core_record', 'demo-v1'),
    (demo.uid(15), demo.uid(7),  'core_record', 'demo-v1'),
    (demo.uid(11), demo.uid(11), 'core_record', 'demo-v1');

  insert into public.access_log (actor_id, student_id, action, at) values
    (demo.uid(3), demo.uid(11), 'view', now() - interval '2 days'),
    (demo.uid(3), demo.uid(12), 'view', now() - interval '1 day'),
    (demo.uid(5), demo.uid(11), 'verify_activity', now() - interval '48 days');
end;
$$;

revoke all on all functions in schema demo from public, anon, authenticated;

select demo.reset();

-- Nightly clean slate at 03:00 Ulaanbaatar time (19:00 UTC).
select cron.unschedule(jobid) from cron.job where jobname = 'demo-reset';
select cron.schedule('demo-reset', '0 19 * * *', 'select demo.reset()');
