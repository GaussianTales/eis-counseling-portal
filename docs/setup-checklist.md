# Setup checklist: from a new Supabase project to a working sign-in

You already have: a Supabase project, its **Project URL** and its keys.
This takes about 15 minutes. Do the steps in order.

> **Never paste the `service_role` key (or any key starting with `sb_secret_`) into the app,
> a chat, an email or GitHub.** It bypasses every access rule. The app only ever needs the
> Project URL and the **publishable** key (`sb_publishable_...`, called **anon** in older projects).

## Files you need

| File | What it is | Where it goes |
| --- | --- | --- |
| `eis-portal-setup.sql` | All tables, access rules and your admin invite, in one file | Pasted into Supabase SQL Editor |
| `env.local.txt` | The app's settings | Saved as `.env.local` in the project folder |
| `school-it-microsoft-setup.md` | Guide for the school IT admin | Sent to IT |

In the code they live at `supabase/setup/eis-portal-setup.sql`, `.env.example` and
`docs/school-it-microsoft-setup.md`.

## Steps

1. **Put your email in the setup file.** Open `eis-portal-setup.sql` in any text editor, scroll to
   the very bottom (the *FIRST ADMIN* part) and replace `YOUR.EMAIL@YOUR-SCHOOL-DOMAIN` with your
   school Microsoft email. Keep the single quotes around it. Save.

2. **Create the database.** Supabase dashboard → **SQL Editor** → **New query** → paste the whole
   file → **Run**. You should see *Success. No rows returned*.
   Run it only once. A second run shows *already exists* errors, which do no harm.

3. **Check it worked.** Open **Table Editor**: you should see tables such as `profiles`,
   `students`, `clubs` and `account_invites`, with your email in `account_invites` as `admin`.

4. **Allow the sign-in return addresses.** **Authentication → URL Configuration**:
   - Site URL: `http://localhost:8081`
   - Redirect URLs, add each: `http://localhost:8081/auth/callback`, `eisportal://auth/callback`, `exp://**`

5. **Set up the email code for parents.** **Authentication → Emails → Templates → Magic Link**:
   make sure the message contains `{{ .Token }}`, for example
   `Your EIS portal sign-in code is {{ .Token }}`. Save.

6. **Send the IT guide.** Forward `school-it-microsoft-setup.md` to the school IT admin. Tell them the
   redirect URI is `https://YOUR-PROJECT-REF.supabase.co/auth/v1/callback` (the part before
   `.supabase.co` is in your Project URL).

7. **When IT replies** with three values: **Authentication → Sign In / Providers → Azure**, turn it on, paste
   the *Client ID* and *Secret*, and set *Azure Tenant URL* to
   `https://login.microsoftonline.com/<Directory (tenant) ID>`. Save.

8. **Merge PR 1** on GitHub, so the code is on `main`.

9. **Run the app on your computer** (needs [Node.js](https://nodejs.org) 20 or newer):
   ```bash
   git clone https://github.com/GaussianTales/eis-counseling-portal.git
   cd eis-counseling-portal
   npm install
   ```
   Then put `env.local.txt` in that folder, renamed to `.env.local`, with your Project URL and
   publishable key filled in, and run `npm run web`. The app opens at `http://localhost:8081`.

10. **Sign in with Microsoft** using the email from step 1. You land on the **Accounts** screen as
    the admin. Until IT finishes step 7, you can test with the email-code option instead, but that
    account will wait for approval unless its email is the one from step 1.

## Optional: re-check the access rules

In the SQL Editor, paste `optional-rls-check.sql` (in the code: `supabase/tests/rls_check.sql`) and run it. It creates fake test people,
checks 26 rules (for example, that a parent can't see another family's child), then undoes
everything. A red error that starts with *RLS CHECK FAILED* means a rule is broken. No error means
all passed.
