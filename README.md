# SOMNEX STUDIOS

A static, responsive studio website hosted on GitHub Pages, with a Supabase-backed administration workspace.

## Repository layout

- `index.html`, `styles.css`, `app.js` — public website and dynamic published content.
- `admin.html`, `admin-pro.css`, `admin-pro.js` — authenticated studio control panel.
- `admin.js` — retained legacy editor; the public admin entry point uses `admin-pro.js`.
- `content.json` — safe fallback content when Supabase is unavailable.
- `supabase-config.js` — public project URL, publishable key and configured administrator Auth UID.
- `supabase-setup.sql` — idempotent database, RLS, Storage and analytics migration.
- `somnex-mark.svg`, `favicon.svg`, `CNAME` — brand assets and custom domain.
- `scripts/validate.mjs` — static project checks.
- `.github/workflows/validate.yml` — JavaScript, content and project validation on pushes and pull requests.

## Supabase setup — required once

Supabase project: `ravuuzlpwschacmnumiz` (London).

1. Open Supabase **Authentication → Users** and verify that the administrator account exists.
2. Confirm its Auth UID is exactly the value in `supabase-config.js` (`ADMIN_USER_ID`) and in `supabase-setup.sql`. If it differs, update both before running the migration.
3. Open **SQL Editor**, create a new query, paste the complete `supabase-setup.sql` file and run it.
4. Confirm the application tables exist: `site_content`, `studio_games`, `studio_news`, `studio_game_updates`, `studio_tasks`, `media_assets`, `studio_activity`, `studio_revisions`, `studio_drafts`, and `analytics_events`.
5. In **Authentication → URL Configuration**, set Site URL to `https://somnex.studio` and add `https://somnex.studio/admin.html` to Redirect URLs.
6. Disable public sign-ups. Enable Email + Password for the pre-created administrator. Enable MFA for the admin and the associated email account when available. Turn on leaked-password protection in Supabase Auth security settings when available.
7. Do not put a service-role key, secret key, database password or access token in this repository. The browser publishable key is public by design; RLS is the security boundary.

The SQL script preserves the existing `site_content` row and migrates its featured project into `studio_games` if that table does not already contain the `featured-project` slug. It creates a public `somnex-media` Storage bucket with a 10 MB image limit and admin-only write policies. The game-update policies include restrictive guards so legacy permissive policies cannot widen access; re-run the latest SQL file after merging to apply those guards to an existing table.

**The SQL file in GitHub is not automatically executed against Supabase.** It must be reviewed and run in the Supabase SQL Editor (or through a connected Supabase integration).

## Admin workspace

Open `https://somnex.studio/admin.html` and sign in with the pre-created administrator email and password.

Modules:
- **Dashboard:** live counts from Supabase, current featured project and recent activity.
- **Game Manager:** multi-game create, edit, publish/unpublish and delete; cover image and trailer URLs; release date; status and progress.
- **Content Manager:** homepage text and featured project copy, local/server draft autosave, preview, undo/redo and publish.
- **News & Updates:** draft and publish studio announcements.\n- **Game Update History:** publish game-specific development logs and patch notes.
- **Media Manager:** upload supported images to Supabase Storage, browse/copy public URLs and delete assets.
- **Analytics:** anonymous first-party page views, date range, daily chart, active anonymous sessions and popular paths.
- **Project Tasks:** task creation, priority, due date and status.
- **System & Security:** Supabase connection check, Storage check, admin identity, revision snapshots, activity history and JSON export.
- **Command palette:** `Ctrl+K`; navigation shortcuts `G` then `D/G/C/N/T`.

### Data and privacy notes

- Public pages read only published games and news. Draft records remain restricted by RLS.
- Analytics records page path, referring hostname and a random browser-session identifier. It does not intentionally collect names, email addresses or IP addresses. The database/network provider may still process standard request metadata.
- Analytics only begins recording after the migration is applied and the public site has been visited.
- Browser drafts are cached locally and synced to the admin-only `studio_drafts` table when available.
- Revision history and activity are database-backed, but they are application audit records, not an immutable compliance-grade audit system.
- JSON export is an application-level export of rows visible to the admin. It is not a full PostgreSQL backup. Use Supabase's backup/export facilities for full database recovery.
- A client-side administrator UID check is a convenience only. The RLS policies and Storage object policies enforce access on the server.

## GitHub Pages and custom domain

The repository includes `CNAME` for `somnex.studio`. Keep that file in the repository. GitHub Pages must be configured to publish the intended branch/root folder. Verify DNS, HTTPS enforcement and deployment status in **Repository → Settings → Pages** after merging.

The clean canonical URL is `https://somnex.studio/`. The `/index.html` path is also a valid static-file URL; it is not a security issue. The canonical link tells search engines to prefer the clean root URL.

## Local validation

Requires Node.js 22+ and Python 3.

```bash
node --check app.js
node --check admin.js
node --check admin-pro.js
node scripts/validate.mjs
python -m json.tool content.json
```

GitHub Actions runs these checks automatically on pull requests and pushes to the configured branches.

## Deployment checklist

- [ ] Verify Auth UID against the actual Supabase Auth user.
- [ ] Review and execute `supabase-setup.sql` in Supabase.
- [ ] Confirm all nine application tables and the `somnex-media` bucket exist.
- [ ] Confirm email/password sign-in and admin RLS policies.
- [ ] Upload a test image and verify public read / admin-only write.
- [ ] Publish a test game and news post; confirm the public site renders them.
- [ ] Visit the public site and confirm page-view events arrive.
- [ ] Run GitHub Actions validation.
- [ ] Confirm GitHub Pages deployment and custom-domain HTTPS.
- [ ] Remove test content and take a Supabase backup.

