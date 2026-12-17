# SOMNEX STUDIOS — V4

A cinematic, responsive studio website for GitHub Pages with an authenticated admin dashboard backed by Supabase Row Level Security.

## What's included

- `index.html`, `styles.css`, `app.js` — public studio website and motion design.
- `assets/somnex-mark.svg`, `assets/favicon.svg` — original vector studio emblem and favicon.
- `content.json` — safe public fallback content.
- `admin.html`, `admin.js` — email magic-link admin dashboard; no client-side password or GitHub token.
- `supabase-config.js` — public Supabase URL, anon/publishable key and admin Auth UID placeholders.
- `supabase-setup.sql` — database table, grants and RLS policies.

## IMPORTANT: finish secure admin setup before using it

The public website works without Supabase and will use `content.json`. The admin intentionally remains disabled until Supabase is configured. Do not skip the database policy setup.

### 1. Create a Supabase project

1. Create a project at https://supabase.com/.
2. In **Authentication → Users**, create/invite your own administrator user using an email address you control. Do not enable public sign-ups.
3. Open that user and copy the **User UID** (UUID). This is the one account allowed to publish site changes.
4. In **Project Settings → API**, copy the Project URL and the anon/publishable key. Never copy the `service_role` or secret key into this website.

### 2. Create the secure database

1. Open **SQL Editor → New query** in Supabase.
2. Open `supabase-setup.sql` from this package.
3. Replace BOTH occurrences of `YOUR_ADMIN_USER_UUID` with the exact Auth User UID copied above.
4. Run the SQL.

The script enables Row Level Security. Visitors can read the public content row; only the one matching Auth UID can insert/update it. There is deliberately no delete policy or delete grant. A front-end check is only for usability; the database policy is the actual security boundary.

### 3. Configure the website

Edit `supabase-config.js` and replace:

- `PASTE_YOUR_SUPABASE_PROJECT_URL_HERE` with your Supabase Project URL.
- `PASTE_YOUR_SUPABASE_ANON_OR_PUBLISHABLE_KEY_HERE` with the anon/publishable key.
- `PASTE_YOUR_SUPABASE_AUTH_USER_UUID_HERE` with the same Auth User UID used in SQL.

The anon/publishable key is intended for browser use. It is safe only because RLS is enabled and correctly configured. Never put a Supabase `service_role` key, database password, GitHub Personal Access Token, or other secret in this repository.

### 4. Configure Supabase Auth URLs

In **Authentication → URL Configuration**:

- Set Site URL to `https://somnex.studio`.
- Add `https://somnex.studio/admin.html` to the Redirect URLs allowlist.
- If you also test the GitHub Pages URL, add `https://simasmeseckutis-web.github.io/somnex-studios-website/admin.html` as a separate redirect URL.
- Keep public sign-ups disabled. Use only the administrator user you created.
- Enable MFA for the administrator account if available, and secure the email account with MFA too.

Email magic-link delivery depends on Supabase Auth email configuration and its current project limits. Configure a custom SMTP provider before relying on it for production use.

### 5. Deploy to GitHub Pages

1. Extract this ZIP.
2. Upload/replace the V4 files in the root of your existing `somnex-studios-website` repository.
3. Keep the existing `CNAME` file if present; it should contain `somnex.studio`.
4. Commit to `main` and wait for GitHub Pages deployment.
5. Open `https://somnex.studio/` and `https://somnex.studio/admin.html`.

### 6. Use the admin dashboard

1. Open `https://somnex.studio/admin.html`.
2. Sign in with the pre-created administrator email and password (email/password provider must be enabled in Supabase Auth).
3. Change the featured game status, progress, description, hero copy or journal entry.
4. Draft changes are autosaved in this browser; use Preview before publishing.
5. Press **PUBLISH CHANGES**. The public website reads the latest published content from Supabase.
6. Use **EXPORT BACKUP JSON** occasionally to keep a local content backup.

## Security model and limitations

- The admin URL is not secret and does not need to be hidden. Authentication and database RLS protect publishing.
- The Supabase anon/publishable key is public by design. RLS policies are what prevent unauthorized writes.
- Only the Auth UID hard-coded into the SQL policies can change the content row. A different signed-in user cannot publish, even if they modify the browser JavaScript.
- This dashboard edits public website content only. It does not grant GitHub repository access and cannot modify source code or deploy new files.
- GitHub repository access should use a unique password/passkey, MFA, and carefully reviewed collaborators/tokens. Never share your GitHub session or tokens.
- GitHub Pages is static hosting; it does not execute server-side code. Do not assume it supports custom response headers such as `_headers`.
- No system can promise that a website is impossible to attack. Keep Supabase and email accounts protected, review Auth users, and rotate credentials if compromised.

## Images

The gallery deliberately uses designed placeholders, not invented gameplay screenshots. Replace them with real Unity screenshots when ready. Use compressed WebP/JPG and descriptive alt text.


## SOMNEX PRO admin workspace (upgrade branch)

The `upgrade/ultimate-pro-audit` branch adds a redesigned responsive studio control workspace in `admin.html`, `admin-pro.css` and `admin-pro.js`. It keeps the existing public site and the current `site_content` data model.

Included in this iteration:
- Supabase email/password sign-in with an explicit configured-admin UID check.
- Dashboard values sourced from the existing content record; no fabricated visitor analytics.
- Featured-game and homepage content editing.
- Local draft autosave, undo/redo history for the active browser session, draft preview, JSON content export and theme toggle.
- Supabase connectivity and administrator identity diagnostics.
- Media and analytics areas explicitly marked as not connected until the relevant services are configured.

Important limitations:
- The current schema still contains one `site_content` row, not a multi-game manager.
- Media uploads, galleries, Storage policies, visitor analytics, notifications, multi-user roles and server-side audit trails are not enabled by this front-end iteration.
- Browser draft history is local to the current browser and is not a secure server audit log.
- The SQL script now uses the configured administrator Auth UID. Review the migration and verify it against the actual Supabase Auth user before running it.
- Supabase database changes are not applied by a GitHub commit. Run the SQL manually in the Supabase SQL Editor after reviewing it.
- GitHub Pages deployment and custom-domain DNS/TLS must be checked after merging/deploying the branch.
