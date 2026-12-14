# EIS College Counseling Portal

College counseling and extracurricular portal for **Elite International School of Ulaanbaatar**.
One codebase runs in the browser and as an iPhone and Android app.

This first version is the foundation: sign-in, the six roles, the database rules that decide
who can see what, and one starter screen per role. The modules from the blueprint
(self-inquiry, academics, essays, school list, timeline, AI layer) are built on top of it.

| Piece | What it is | Why |
| --- | --- | --- |
| [Expo](https://expo.dev) (React Native + TypeScript) | The app: web, iOS, Android from one codebase | Real app-store apps later without rewriting |
| [Supabase](https://supabase.com) | Database (Postgres), sign-in, file storage | Access rules live **in the database**, not just in the screens |
| Microsoft Entra ID | "Sign in with Microsoft" for students and staff | Same account as Teams; access ends when the school closes the account |
| Google / email code | Sign-in for parents | Parents don't have school accounts |

---

## Who sees what

| Role | Signs in with | Can see |
| --- | --- | --- |
| Student | School Microsoft account | Only their own record |
| Parent / guardian | Google or email code, then a link code from the counselor | Only their own child(ren) |
| Club head / teacher | School Microsoft account | Only students in clubs they advise, and only those clubs' activities |
| Counselor | School Microsoft account | Only students assigned to them |
| Principal / director | School Microsoft account | Totals only, never an individual student; the audit log |
| IT administrator | School Microsoft account | Accounts and roles; **not** student work |

These rules are enforced by Postgres row-level security in
[`supabase/migrations/20261214000000_foundation.sql`](supabase/migrations/20261214000000_foundation.sql)
and checked by [`supabase/tests/rls_check.sql`](supabase/tests/rls_check.sql) (26 checks).

**How people get their role**

1. IT pre-approves school emails on the **Accounts** screen (or imports them). The first time that
   person signs in with Microsoft, they get the role automatically.
2. Parents sign in with Google or an email code, then type the one-time **link code** their child's
   counselor creates. That makes them a parent of that child.
3. Anyone else who signs in lands on a "waiting for approval" screen and sees nothing.

---

## Getting started (step by step)

**Shortcut:** if your Supabase project already exists, follow [`docs/setup-checklist.md`](docs/setup-checklist.md).
It uses one paste-in file, [`supabase/setup/eis-portal-setup.sql`](supabase/setup/eis-portal-setup.sql), for the whole database.

You need: a computer with [Node.js 20+](https://nodejs.org), a free [Supabase](https://supabase.com)
account, and, to try it on a phone, the **Expo Go** app.

### 1. Create the Supabase project

1. Go to [supabase.com/dashboard](https://supabase.com/dashboard) → **New project**.
2. Name: `eis-counseling-portal`. Pick a strong database password and save it in a password manager.
3. Region: the closest to Mongolia, e.g. **Northeast Asia (Seoul)** or **(Tokyo)**.
   Hosting outside Mongolia needs explicit consent under Mongolia's data-protection law; see the blueprint.
4. Wait about two minutes for it to start.

### 2. Create the database tables and rules

Easiest way (no command line): put your email at the bottom of
`supabase/setup/eis-portal-setup.sql`, then in the Supabase dashboard open **SQL Editor → New query**,
paste the whole file, and click **Run**. It contains every migration plus your first-admin invite,
so you can skip step 7 below.

Command-line way (better once you have more migrations):

```bash
npm install
npx supabase login
npx supabase link --project-ref YOUR-PROJECT-REF   # the ref is in the dashboard URL
npx supabase db push
```

### 3. Connect the app to Supabase

```bash
cp .env.example .env.local
```

Open `.env.local` and fill in both values from **Project Settings → API** (Project URL, and the
*publishable* / *anon* key). Never put the `service_role` / secret key in the app.

### 4. Allow the sign-in return addresses

Supabase dashboard → **Authentication → URL Configuration**:

- **Site URL**: `http://localhost:8081` for now (your real web address later).
- **Redirect URLs**, add all of:
  - `http://localhost:8081/auth/callback`
  - `eisportal://auth/callback`
  - `exp://**` (only needed while testing in Expo Go)
  - later: `https://YOUR-REAL-DOMAIN/auth/callback`

### 5. Turn on the sign-in methods

- **Microsoft (students and staff):** send [`docs/school-it-microsoft-setup.md`](docs/school-it-microsoft-setup.md)
  to the school IT admin. When they send back three values, enter them under
  **Authentication → Sign In / Providers → Azure (Microsoft)**: Client ID, Secret, and
  **Azure Tenant URL** = `https://login.microsoftonline.com/<Directory (tenant) ID>`.
- **Email code (parents):** on by default. Under **Authentication → Emails → Templates → Magic Link**,
  make sure the email contains `{{ .Token }}` (the 6-digit code), e.g.
  `Your EIS portal sign-in code is {{ .Token }}`.
  Supabase's built-in email sender only allows a few emails per hour; before the pilot, set up your
  own sender under **Authentication → Emails → SMTP Settings**.
- **Google (parents, optional):** in [Google Cloud Console](https://console.cloud.google.com/apis/credentials)
  create an **OAuth client ID** of type *Web application* with the authorized redirect URI
  `https://YOUR-PROJECT-REF.supabase.co/auth/v1/callback`, then paste its ID and secret into the
  Google provider in Supabase.

### 6. Run it

```bash
npm install
npm run web      # opens in your browser at http://localhost:8081
npm start        # shows a QR code: scan it with Expo Go on your phone
```

### 7. Make yourself the first admin

Sign in once (Microsoft or email code). You'll see "waiting for approval". Then in the Supabase
**SQL Editor** run:

```sql
update public.profiles set role = 'admin' where email = 'your.email@school.domain';
```

Refresh the app. You now see the **Accounts** screen and can pre-approve counselors, teachers and students.

To assign a counselor's students or a club's advisers before those screens exist, use the
**Table Editor** (`counselor_assignments`, `clubs`, `club_advisers`) or SQL.

---

## Project layout

```
src/app/                 every file here is a screen (Expo Router)
  sign-in.tsx            Microsoft / Google / email-code sign-in
  pending.tsx            "waiting for approval" + parent link-code entry
  student.tsx  parent.tsx  club.tsx  counselor.tsx  leadership.tsx  admin.tsx
  auth/callback.tsx      where the browser returns after sign-in
src/lib/                 Supabase client, sign-in helpers, roles
src/providers/           who is signed in, and their role
src/components/ui.tsx    shared buttons, cards, fields
supabase/migrations/     database tables and access rules (SQL)
supabase/tests/          automatic check of the access rules
docs/                    guides for school IT
```

## Checks

```bash
npm run typecheck                         # TypeScript
npm run build:web                         # makes sure the web app builds
DATABASE_URL=postgres://... npm run test:db -- --stub   # access-rule checks on an empty throwaway Postgres
```

`test:db` without `--stub` runs against a local Supabase (`npx supabase start`, needs Docker).

## What's deliberately not here yet

- **The AI layer.** Comes after real records exist, through a single server-side gateway that
  removes names before any text leaves for the AI provider (blueprint, "The AI layer").
- **Bulk roster import, caseload and club management screens.** Use the Supabase Table Editor for now.
- **Mongolian translations.** Screens are written so text can be moved into translation files next.
- **App-store builds.** `npx eas-cli build` when the pilot is ready; see [Expo EAS](https://docs.expo.dev/eas/).

## Note for the blueprint

The blueprint suggests a Next.js web app wrapped with Capacitor for the app stores. This project
uses Expo instead, which produces the web app and real native iOS/Android apps from one codebase,
so the Apple "website wrapper" rejection risk (guideline 4.2) doesn't apply. Everything else
(Supabase, row-level security, school accounts, email codes for parents) follows the blueprint.
