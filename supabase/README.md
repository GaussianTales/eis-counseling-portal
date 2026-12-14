# Supabase

This directory holds the local configuration for your Supabase project, along with the migrations, functions, and seed data you add over time. Commit it to version control, but leave out local CLI state such as `.temp/` and any file with secrets, like `functions/.env`.

Run `supabase --help` to see what the CLI can do, or read the [local development guide](https://supabase.com/docs/guides/local-development).

[Supabase](https://supabase.com) is an open source Postgres development platform.

## Demo data (public demo site only)

`demo/demo-seed.sql` creates fictional demo accounts (`@eis-demo.example`, password shown on the
demo site) for every role, plus clubs, activities and links, and resets them nightly with pg_cron.
The demo site (`.github/workflows/deploy-demo.yml`, built with `EXPO_PUBLIC_DEMO=1`) shows
one-tap sign-in for them. **Before any real student data goes in, run `demo/demo-remove.sql`**
and stop building with `EXPO_PUBLIC_DEMO=1`.
