-- Removes every demo account, demo club and the nightly reset.
-- Run this in the Supabase SQL Editor before any real student data goes in.
-- (demo.reset() first clears the rows that would block deleting the demo users.)
do $$
declare demo_users uuid[];
begin
  select coalesce(array_agg(id), '{}') into demo_users from auth.users where email like '%@eis-demo.example';
  delete from public.access_log where actor_id = any(demo_users) or student_id = any(demo_users);
  delete from public.parent_invite_codes where created_by = any(demo_users) or student_id = any(demo_users);
  update public.parent_invite_codes set redeemed_by = null where redeemed_by = any(demo_users);
  delete from public.activity_logs where student_id = any(demo_users) or verified_by = any(demo_users);
  update public.club_memberships set verified_by = null where verified_by = any(demo_users);
  delete from public.consents where signer_id = any(demo_users);
  delete from public.account_invites where created_by = any(demo_users) or email like '%@eis-demo.example';
  delete from public.clubs where id::text like 'de300000-%';
  delete from auth.users where id = any(demo_users);
end $$;
select cron.unschedule(jobid) from cron.job where jobname = 'demo-reset';
drop trigger if exists demo_lock_accounts on auth.users;
drop schema if exists demo cascade;
