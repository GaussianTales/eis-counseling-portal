-- =============================================================================
-- EIS College Counseling Portal: foundation schema
--
-- What this file sets up:
--   * the six roles from the blueprint (student, parent, club_head, counselor,
--     principal, admin)
--   * profiles for every signed-in account, created automatically on sign-up
--   * who is responsible for whom: counselor assignments, parent links,
--     club advisers and memberships
--   * a first real table to protect: extracurricular activity logs
--   * consent records and an access log
--   * row-level security (RLS) so the DATABASE decides who sees what,
--     not just the screens
--
-- Plain-language rule of thumb for every policy below:
--   students see themselves, parents see their own children, counselors see
--   their assigned students, club heads see their own club's students,
--   the principal sees totals only, and IT admins manage accounts without
--   reading student work.
-- =============================================================================

create extension if not exists citext;

-- -----------------------------------------------------------------------------
-- Roles
-- -----------------------------------------------------------------------------
create type public.app_role as enum (
  'student',
  'parent',
  'club_head',   -- club advisers and subject teachers
  'counselor',
  'principal',   -- principal / director: aggregate dashboards only
  'admin'        -- school IT: accounts, imports, audit log
);

-- -----------------------------------------------------------------------------
-- Profiles: one row per signed-in account
-- -----------------------------------------------------------------------------
create table public.profiles (
  id          uuid primary key references auth.users (id) on delete cascade,
  email       citext not null unique,
  full_name   text,
  role        public.app_role,          -- null = signed in but not yet approved
  created_at  timestamptz not null default now()
);

-- Students get a few extra fields.
create table public.students (
  id          uuid primary key references public.profiles (id) on delete cascade,
  class_of    int  not null check (class_of between 2020 and 2100),
  student_number text unique,          -- school's own ID, used for AI pseudonymization later
  created_at  timestamptz not null default now()
);

-- Accounts that IT pre-approves (e.g. imported from the school roster).
-- When someone signs in with a matching email, they get this role automatically.
create table public.account_invites (
  email       citext primary key,
  role        public.app_role not null check (role <> 'parent'),
  full_name   text,
  class_of    int,                      -- required when role = 'student'
  created_by  uuid references public.profiles (id),
  created_at  timestamptz not null default now(),
  check (role <> 'student' or class_of is not null)
);

-- -----------------------------------------------------------------------------
-- Responsibility: who is in charge of whom
-- -----------------------------------------------------------------------------
create table public.counselor_assignments (
  counselor_id uuid not null references public.profiles (id) on delete cascade,
  student_id   uuid not null references public.students (id) on delete cascade,
  created_at   timestamptz not null default now(),
  primary key (counselor_id, student_id)
);

create table public.guardian_links (
  guardian_id  uuid not null references public.profiles (id) on delete cascade,
  student_id   uuid not null references public.students (id) on delete cascade,
  relationship text,
  created_at   timestamptz not null default now(),
  primary key (guardian_id, student_id)
);

-- One-time codes a counselor gives a family so a parent can link to a child.
create table public.parent_invite_codes (
  code         text primary key default upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8)),
  student_id   uuid not null references public.students (id) on delete cascade,
  created_by   uuid not null references public.profiles (id),
  expires_at   timestamptz not null default now() + interval '14 days',
  redeemed_by  uuid references public.profiles (id),
  redeemed_at  timestamptz,
  created_at   timestamptz not null default now()
);

create table public.clubs (
  id          uuid primary key default gen_random_uuid(),
  name        text not null unique,
  description text,
  created_at  timestamptz not null default now()
);

create table public.club_advisers (
  club_id     uuid not null references public.clubs (id) on delete cascade,
  adviser_id  uuid not null references public.profiles (id) on delete cascade,
  primary key (club_id, adviser_id)
);

create type public.membership_status as enum ('requested', 'verified', 'declined');

create table public.club_memberships (
  club_id     uuid not null references public.clubs (id) on delete cascade,
  student_id  uuid not null references public.students (id) on delete cascade,
  position    text,                     -- e.g. "President", "Member"
  status      public.membership_status not null default 'requested',
  verified_by uuid references public.profiles (id),
  verified_at timestamptz,
  created_at  timestamptz not null default now(),
  primary key (club_id, student_id)
);

-- -----------------------------------------------------------------------------
-- Extracurricular activity log (phase 1 module)
-- -----------------------------------------------------------------------------
create table public.activity_logs (
  id          uuid primary key default gen_random_uuid(),
  student_id  uuid not null references public.students (id) on delete cascade,
  club_id     uuid references public.clubs (id) on delete set null,
  title       text not null,
  description text check (char_length(description) <= 1000),
  hours       numeric(6,1) check (hours >= 0),
  occurred_on date not null default current_date,
  verified_by uuid references public.profiles (id),
  verified_at timestamptz,
  created_at  timestamptz not null default now()
);
create index on public.activity_logs (student_id);
create index on public.activity_logs (club_id);

-- -----------------------------------------------------------------------------
-- Consent and audit (Mongolian PDPL: consent per purpose, every view logged)
-- -----------------------------------------------------------------------------
create table public.consents (
  id           uuid primary key default gen_random_uuid(),
  student_id   uuid not null references public.students (id) on delete cascade,
  signer_id    uuid not null references public.profiles (id),
  purpose      text not null,           -- e.g. 'core_record', 'ai_processing_abroad'
  version      text not null,
  signed_at    timestamptz not null default now(),
  withdrawn_at timestamptz
);

create table public.access_log (
  id          bigint generated always as identity primary key,
  actor_id    uuid not null references public.profiles (id),
  student_id  uuid references public.students (id) on delete set null,
  action      text not null,
  at          timestamptz not null default now()
);
create index on public.access_log (student_id, at desc);

-- =============================================================================
-- Helper functions used by the policies.
-- SECURITY DEFINER lets them read the relationship tables without tripping the
-- policies on those same tables (which would otherwise loop).
-- =============================================================================
create or replace function public.my_role()
returns public.app_role language sql stable security definer set search_path = public as $$
  select role from public.profiles where id = auth.uid()
$$;

create or replace function public.is_counselor_of(p_student uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.counselor_assignments
                 where counselor_id = auth.uid() and student_id = p_student)
     and public.my_role() = 'counselor'
$$;

create or replace function public.is_guardian_of(p_student uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.guardian_links
                 where guardian_id = auth.uid() and student_id = p_student)
     and public.my_role() = 'parent'
$$;

create or replace function public.advises_club(p_club uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.club_advisers
                 where adviser_id = auth.uid() and club_id = p_club)
     and public.my_role() = 'club_head'
$$;

-- A club head may see a student only if that student is in (or asked to join) one of their clubs.
create or replace function public.advises_student(p_student uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.club_memberships m
                 join public.club_advisers a on a.club_id = m.club_id
                 where a.adviser_id = auth.uid() and m.student_id = p_student)
     and public.my_role() = 'club_head'
$$;

-- "Can I see this student's record at all?"
create or replace function public.can_see_student(p_student uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select p_student = auth.uid()
      or public.is_counselor_of(p_student)
      or public.is_guardian_of(p_student)
      or public.advises_student(p_student)
$$;

-- =============================================================================
-- Automatic profile on first sign-in
-- =============================================================================
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  inv public.account_invites;
begin
  select * into inv from public.account_invites where email = new.email;

  insert into public.profiles (id, email, full_name, role)
  values (
    new.id,
    new.email,
    coalesce(inv.full_name,
             new.raw_user_meta_data ->> 'full_name',
             new.raw_user_meta_data ->> 'name'),
    inv.role                           -- null if not pre-approved
  );

  if inv.role = 'student' then
    insert into public.students (id, class_of) values (new.id, inv.class_of);
  end if;

  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- =============================================================================
-- Actions exposed to the app (called with supabase.rpc(...))
-- =============================================================================

-- Parent types the code a counselor gave them.
create or replace function public.redeem_parent_code(p_code text, p_relationship text default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare
  c public.parent_invite_codes;
  r public.app_role;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;

  select role into r from public.profiles where id = auth.uid();
  if r is not null and r <> 'parent' then
    raise exception 'only parent accounts can link to a student';
  end if;

  select * into c from public.parent_invite_codes
   where code = upper(trim(p_code)) for update;
  if not found or c.redeemed_at is not null or c.expires_at < now() then
    raise exception 'invalid or expired code';
  end if;

  update public.profiles set role = 'parent' where id = auth.uid() and role is null;
  insert into public.guardian_links (guardian_id, student_id, relationship)
  values (auth.uid(), c.student_id, p_relationship)
  on conflict do nothing;
  update public.parent_invite_codes
     set redeemed_by = auth.uid(), redeemed_at = now()
   where code = c.code;

  return c.student_id;
end;
$$;

-- Counselor creates a code for one of their students' families.
create or replace function public.create_parent_code(p_student uuid)
returns text language plpgsql security definer set search_path = public as $$
declare
  new_code text;
begin
  if not public.is_counselor_of(p_student) then
    raise exception 'not your student';
  end if;
  insert into public.parent_invite_codes (student_id, created_by)
  values (p_student, auth.uid())
  returning code into new_code;
  return new_code;
end;
$$;

-- Screens call this when staff open a student record, so every view is logged.
create or replace function public.log_student_view(p_student uuid, p_action text default 'view')
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.can_see_student(p_student) then
    raise exception 'not allowed';
  end if;
  insert into public.access_log (actor_id, student_id, action)
  values (auth.uid(), p_student, p_action);
end;
$$;

-- Principal / director dashboard: totals only, never individual students.
create or replace function public.school_overview()
returns table (class_of int, students bigint, activities bigint, verified_activities bigint)
language plpgsql stable security definer set search_path = public as $$
begin
  if public.my_role() not in ('principal', 'admin', 'counselor') then
    raise exception 'not allowed';
  end if;
  return query
    select s.class_of,
           count(distinct s.id),
           count(a.id),
           count(a.id) filter (where a.verified_at is not null)
      from public.students s
      left join public.activity_logs a on a.student_id = s.id
     group by s.class_of
     order by s.class_of;
end;
$$;

-- =============================================================================
-- Row-level security
-- =============================================================================
alter table public.profiles              enable row level security;
alter table public.students              enable row level security;
alter table public.account_invites       enable row level security;
alter table public.counselor_assignments enable row level security;
alter table public.guardian_links        enable row level security;
alter table public.parent_invite_codes   enable row level security;
alter table public.clubs                 enable row level security;
alter table public.club_advisers         enable row level security;
alter table public.club_memberships      enable row level security;
alter table public.activity_logs         enable row level security;
alter table public.consents              enable row level security;
alter table public.access_log            enable row level security;

-- ---------- profiles ----------
create policy "see own profile, staff profiles, and students I may see"
  on public.profiles for select to authenticated using (
    id = auth.uid()
    or role in ('counselor', 'club_head', 'principal')   -- staff names are not secret
    or public.can_see_student(id)
    or public.my_role() = 'admin'
  );

create policy "update own name"
  on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

create policy "admin manages accounts"
  on public.profiles for update to authenticated
  using (public.my_role() = 'admin') with check (public.my_role() = 'admin');

-- Only the name column is user-editable; role changes need the admin policy AND column grant.
revoke update on public.profiles from authenticated;
grant update (full_name) on public.profiles to authenticated;
-- Admin role changes go through the admin_set_role() function below.

create or replace function public.admin_set_role(p_user uuid, p_role public.app_role)
returns void language plpgsql security definer set search_path = public as $$
begin
  if public.my_role() <> 'admin' then raise exception 'admins only'; end if;
  update public.profiles set role = p_role where id = p_user;
end;
$$;

-- ---------- students ----------
create policy "see students I am responsible for"
  on public.students for select to authenticated using (
    public.can_see_student(id) or public.my_role() = 'admin'
  );

create policy "admin manages students"
  on public.students for all to authenticated
  using (public.my_role() = 'admin') with check (public.my_role() = 'admin');

-- ---------- account_invites (IT only) ----------
create policy "admin manages invites"
  on public.account_invites for all to authenticated
  using (public.my_role() = 'admin') with check (public.my_role() = 'admin');

-- ---------- counselor_assignments ----------
create policy "see assignments that involve me"
  on public.counselor_assignments for select to authenticated using (
    counselor_id = auth.uid() or student_id = auth.uid()
    or public.is_guardian_of(student_id) or public.my_role() = 'admin'
  );
create policy "admin manages assignments"
  on public.counselor_assignments for all to authenticated
  using (public.my_role() = 'admin') with check (public.my_role() = 'admin');

-- ---------- guardian_links ----------
create policy "see links that involve me"
  on public.guardian_links for select to authenticated using (
    guardian_id = auth.uid() or student_id = auth.uid()
    or public.is_counselor_of(student_id) or public.my_role() = 'admin'
  );
create policy "admin manages guardian links"
  on public.guardian_links for all to authenticated
  using (public.my_role() = 'admin') with check (public.my_role() = 'admin');

-- ---------- parent_invite_codes ----------
create policy "counselor sees codes for own students"
  on public.parent_invite_codes for select to authenticated using (
    public.is_counselor_of(student_id) or public.my_role() = 'admin'
  );

-- ---------- clubs ----------
create policy "everyone signed in can browse clubs"
  on public.clubs for select to authenticated using (true);
create policy "admin manages clubs"
  on public.clubs for all to authenticated
  using (public.my_role() = 'admin') with check (public.my_role() = 'admin');

create policy "everyone signed in can see who advises a club"
  on public.club_advisers for select to authenticated using (true);
create policy "admin manages advisers"
  on public.club_advisers for all to authenticated
  using (public.my_role() = 'admin') with check (public.my_role() = 'admin');

-- ---------- club_memberships ----------
create policy "see memberships I am responsible for"
  on public.club_memberships for select to authenticated using (
    public.can_see_student(student_id) or public.advises_club(club_id)
  );
create policy "student asks to join a club"
  on public.club_memberships for insert to authenticated with check (
    student_id = auth.uid() and status = 'requested'
    and verified_by is null and verified_at is null
  );
create policy "student withdraws own request"
  on public.club_memberships for delete to authenticated using (
    student_id = auth.uid() and status = 'requested'
  );
create policy "club head verifies own club"
  on public.club_memberships for update to authenticated
  using (public.advises_club(club_id)) with check (public.advises_club(club_id));

-- ---------- activity_logs ----------
create policy "see activities I am responsible for"
  on public.activity_logs for select to authenticated using (
    public.can_see_student(student_id)
    and (
      -- club heads only see activities tied to their own clubs
      public.my_role() <> 'club_head' or public.advises_club(club_id)
    )
  );
create policy "student logs own activity"
  on public.activity_logs for insert to authenticated with check (
    student_id = auth.uid() and verified_by is null and verified_at is null
  );
create policy "student edits own unverified activity"
  on public.activity_logs for update to authenticated
  using (student_id = auth.uid() and verified_at is null)
  with check (student_id = auth.uid() and verified_by is null and verified_at is null);
create policy "student deletes own unverified activity"
  on public.activity_logs for delete to authenticated
  using (student_id = auth.uid() and verified_at is null);
create policy "club head verifies activities in own club"
  on public.activity_logs for update to authenticated
  using (public.advises_club(club_id))
  with check (public.advises_club(club_id) and verified_by = auth.uid());

-- ---------- consents ----------
create policy "see consents for students I may see"
  on public.consents for select to authenticated using (
    public.can_see_student(student_id) or public.my_role() = 'admin'
  );
create policy "student or guardian signs consent"
  on public.consents for insert to authenticated with check (
    signer_id = auth.uid()
    and (student_id = auth.uid() or public.is_guardian_of(student_id))
  );
create policy "signer withdraws consent"
  on public.consents for update to authenticated
  using (signer_id = auth.uid()) with check (signer_id = auth.uid());

-- ---------- access_log ----------
-- Written only through log_student_view(); readable by leadership and IT.
create policy "leadership and IT read the audit log"
  on public.access_log for select to authenticated using (
    public.my_role() in ('principal', 'admin')
  );

-- Anonymous (signed-out) visitors get nothing.
revoke all on all tables in schema public from anon;
