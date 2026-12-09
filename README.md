# Live Steadfast · ARISE Client Portal

The 12-week ARISE coaching portal: client view (program, Daily Bread, calendar, journal, resources, about) and admin view (clients, program editor, Daily Bread editor, identity quiz).

- **Code** lives on GitHub (this repo).
- **Hosting** is Vercel. Every push to `main` redeploys the site.
- **Data and sign-in** are Supabase.

It's a plain static site: `index.html`, `db.js` and `config.js`. There's no build step.

## Files

| File | What it is |
|---|---|
| `index.html` | The whole portal: layout, styles and app code |
| `db.js` | Small layer that stores the portal's documents in Supabase |
| `config.js` | Your Supabase project URL and public anon key |
| `supabase/schema.sql` | Run once in Supabase to create the tables and security rules |

## One-time setup

### 1. Supabase (database + sign-in)
1. Create a project at supabase.com (the free tier is fine).
2. Go to **SQL Editor → New query**. Paste in all of `supabase/schema.sql`, change the email on the last line to the one you'll sign in with, and click **Run**.
3. Go to **Project Settings → API** and copy the **Project URL** and the **Publishable key** into `config.js`.
4. After Vercel gives you a URL (step 3 below), go to **Authentication → URL Configuration**:
   - Set **Site URL** to your Vercel URL, e.g. `https://arise-portal.vercel.app`.
   - Add the same URL under **Redirect URLs**.

### 2. GitHub (code)
Push this folder to a repository, e.g. `arise-portal`.

### 3. Vercel (hosting)
1. At vercel.com, go to **Add New → Project** and import the GitHub repo.
2. Set Framework Preset to **Other**. Leave the build command empty and the output directory as the root.
3. Click **Deploy**. From then on, every push to `main` updates the live site.

## Security today

- Sign-in is by emailed link (Supabase email OTP).
- Only emails listed in the `admins` table can read or change data. Everyone else sees "Your program isn't open yet".
- Client logins (each man seeing only his own program) are the next step. See the roadmap.

## Daily Bread

Daily non-negotiables for each client, with a habit tracker.

- **Every client:** a devotional (Mon–Sat) or church questions (Sunday), plus gratitude.
- **Admin → Daily Bread:** items for everyone (Water and Movement to start), the Sunday questions, and a devotional for each program day (week 1–12, Mon–Sat). Days without one fall back to that week's scripture and a reflection question.
- **Admin → a client:** switch the shared items on or off for him, add items just for him, see his consistency and recent entries.
- Stored in the same `docs` table under the collections `bread` (his daily entries), `devos`, `breadItems` and `breadCfg`. No database change needed.

## Roadmap

1. **Login for clients:** Google or Facebook sign-in through Supabase Auth, with each client linked to his own record and his own read and write rules.
2. **Mobile:** a full, simple phone layout.

Other follow-ups:
- The Biblical Declarations worksheet and the intake form still link to claude.ai pages. Move them into the portal or another public link.
- Make the stage descriptions and "shift" lines editable on the Program page.
