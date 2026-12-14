# Microsoft sign-in for the EIS Counseling Portal: steps for school IT

**What we're asking for:** let students and staff sign in to the new college counseling portal with
their existing school Microsoft 365 (Teams) account. This takes about 10 minutes and needs someone
who can create **App registrations** in Microsoft Entra ID (e.g. Global Administrator, Application
Administrator or Cloud Application Administrator).

**What the portal receives:** only the person's name and school email address, and only when they
sign in. It gets no access to mail, files, Teams chats or anything else.

**What you send back (securely, not in plain email):**

1. Application (client) ID
2. Directory (tenant) ID
3. Client secret **value**

The developer will give you this value before you start:

- **Redirect URI**: `https://<PROJECT-REF>.supabase.co/auth/v1/callback`

---

## Steps

### 1. Register the app

1. Go to the [Microsoft Entra admin center](https://entra.microsoft.com).
2. **Identity → Applications → App registrations → New registration**.
3. **Name:** `EIS College Counseling Portal`.
4. **Supported account types:** *Accounts in this organizational directory only (single tenant)*.
   This means only school accounts can sign in.
5. **Redirect URI:** platform **Web**, value = the redirect URI above.
6. Click **Register**.
7. On the app's **Overview** page, copy the **Application (client) ID** and the
   **Directory (tenant) ID**.

### 2. Create a client secret

1. In the app: **Certificates & secrets → Client secrets → New client secret**.
2. Description: `Supabase sign-in`. Expiry: 24 months (the maximum).
3. Click **Add** and copy the **Value** right away (it is hidden once you leave the page).
   Copy the *Value*, not the *Secret ID*.
4. Put a calendar reminder about a month before it expires: sign-in stops working on that date
   until a new secret is created and sent to the developer.

### 3. Include the email address in the sign-in token

1. In the app: **Token configuration → Add optional claim**.
2. Token type **ID**, tick **email** and **xms_edov**, then **Add**.
   (`xms_edov` tells the portal the email domain is verified by the school.)
3. If asked to turn on the Microsoft Graph email permission, tick the box and confirm.

### 4. Approve the permissions for everyone

1. In the app: **API permissions**. It should list Microsoft Graph delegated permissions
   `User.Read`, `email`, `openid` and `profile`. Add any that are missing with
   **Add a permission → Microsoft Graph → Delegated permissions**.
2. Click **Grant admin consent for <school name>** and confirm. Students then won't see a consent
   pop-up the first time they sign in.

### 5. (Recommended) Limit who can sign in

1. **Identity → Applications → Enterprise applications** → open *EIS College Counseling Portal*.
2. **Properties → Assignment required?** → **Yes**, then **Save**.
3. **Users and groups → Add user/group**: add the groups for staff and the high-school students
   (for the pilot, perhaps only Grade 11 and counselors).

Anyone not assigned will be refused by Microsoft before they reach the portal. The portal also has
its own approval list, so this is a second lock, not the only one.

### 6. Send the three values

Send the Application (client) ID, Directory (tenant) ID and client secret value to the developer
through a secure channel (password manager share, or split across two messages).

---

## When students leave

No action is needed in the portal: once a student's Microsoft account is disabled, they can no
longer sign in. Their record stays with the school under the retention policy.
