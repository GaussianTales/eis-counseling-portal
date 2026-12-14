-- =============================================================================
-- FIRST ADMIN
-- Replace the email below with YOUR school Microsoft email (the one you use
-- for Teams). Keep the single quotes. The first time you sign in with it,
-- you become the portal's IT administrator and can approve everyone else.
-- =============================================================================
insert into public.account_invites (email, role, full_name)
values ('YOUR.EMAIL@YOUR-SCHOOL-DOMAIN', 'admin', null)
on conflict (email) do update set role = excluded.role;

-- If you already signed in to the app before running this file, this makes
-- sure you still get a profile and the admin role.
insert into public.profiles (id, email, full_name)
select u.id, u.email, coalesce(u.raw_user_meta_data ->> 'full_name', u.raw_user_meta_data ->> 'name')
  from auth.users u
 where u.email is not null
on conflict (id) do nothing;

update public.profiles p
   set role = i.role
  from public.account_invites i
 where p.email = i.email and p.role is null;
