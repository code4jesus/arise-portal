# Live Steadfast · ARISE Client Portal

The 12-week ARISE coaching portal: client view (program, Daily Bread, calendar, journal, resources, about) and admin view (clients, program editor, Daily Bread editor, identity quiz).

- **Code** lives on GitHub (this repo).
- **Hosting** is Vercel. Every push to `main` redeploys the site.
- **Data and sign-in** are Supabase.

It's a plain static site: `index.html`, `db.js` and `config.js`. The only build step is `build-quiz.sh`, which copies `index.html` to `quiz.html` with the free quiz's own link-preview title and description. Edit those in that script.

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
2. Set Framework Preset to **Other**. Leave the build command and output directory alone; `vercel.json` sets both.
3. Click **Deploy**. From then on, every push to `main` updates the live site.

## Who can do what

- **Sign-in:** an emailed sign-in code (8 digits, set under Authentication → Sign In / Providers → Email) (the email also has a link as a backup). Google is optional: set it up below, then set `GOOGLE_SIGNIN: true` in `config.js`.
- **Admins** (emails in the `admins` table) see and change everything.
- **Clients** sign in with the email on their client record. Each sees the program and only his own check-offs, journal, notes, Daily Bread and the tasks he adds. He can't see your coach notes or anyone else's data.
- **Anyone** can take the quiz at `/quiz` (or `/#start`). It saves a lead that only admins can read.
- Rules live in `supabase/schema.sql` and `supabase/002_client_access.sql`. Run both, in order, on a new project.

## Client lifecycle

1. Someone takes the quiz at `/quiz` and becomes a **Lead** in Admin → Clients.
2. Admin clicks **Make client** and picks a start date. That opens his 12 weeks.
3. He signs in with that email using the emailed code and lands on his program.
4. You can also add a client directly with **Add client**.

## Sign-in emails

The email must show the code. In Supabase go to **Authentication → Emails**, and in both the **Magic Link** and **Confirm signup** templates include `{{ .Token }}` (the code) and optionally `{{ .ConfirmationURL }}` (the link).

Supabase's built-in sender is for testing only: it sends just a few emails an hour. For real clients, connect Resend (free) under **Authentication → Emails → SMTP Settings**:
- Host `smtp.resend.com`, port `465`, username `resend`, password = a Resend API key
- Sender email on your verified domain, e.g. `hello@livesteadfast.co`, and sender name `Live Steadfast`

## Welcome emails

Adding a client (or making a lead a client) emails him his portal link automatically, from `hello@livesteadfast.co` with replies going to `clay@livesteadfast.co`. This runs in the Supabase Edge Function `supabase/functions/send-welcome`, which only admins can call. It needs one secret in Supabase under **Edge Functions → Secrets**: `RESEND_API_KEY` (a Resend API key with sending access). Each client's page also has a **Send / Resend welcome email** button.

## Google sign-in setup (optional)

1. In Google Cloud Console, create a project, then go to **APIs & Services → OAuth consent screen**, choose External, and fill in the app name and your email.
2. Go to **Credentials → Create credentials → OAuth client ID** and pick Web application.
   - Authorized JavaScript origins: `https://livesteadfast.vercel.app`
   - Authorized redirect URIs: `https://dhnxmldmohlhldylptzd.supabase.co/auth/v1/callback`
3. Copy the Client ID and Client secret into Supabase under **Authentication → Sign In / Providers → Google**, then turn Google on.

## Daily Bread

Daily non-negotiables for each client, with a habit tracker.

- **Every client:** a devotional (Mon–Sat) or church questions (Sunday), plus gratitude.
- **Admin → Daily Bread:** items for everyone (Water and Movement to start), the Sunday questions, and a devotional for each program day (week 1–12, Mon–Sat). Days without one fall back to that week's scripture and a reflection question.
- **Admin → a client:** switch the shared items on or off for him, add items just for him, see his consistency and recent entries.
- Stored in the same `docs` table under the collections `bread` (his daily entries), `devos`, `breadItems` and `breadCfg`. No database change needed.

## Coach playbook

Admin → Resources opens with your own pages, such as the content map. Each one is a row in `docs` under the collection `adminDocs` (`title`, `desc`, `html`, `order`, `updatedAt`). Only admins can read them, so keep their text in Supabase and out of this public repo. Change `updatedAt` when you edit one.

## Roadmap

### Open setup
- [x] Add `RESEND_API_KEY` under Supabase Edge Functions → Secrets, then send a test welcome email
- [ ] Optional: Google sign-in (steps above), then `GOOGLE_SIGNIN: true`
- [ ] Optional: custom domain such as `app.livesteadfast.co` (Vercel → Settings → Domains)
- [ ] Booking calendar link → `BOOKING_URL` in `config.js`

### Phase 2: the daily experience
- [x] Today view as the home screen: Daily Bread, today's program tasks, "Coach's plan for you" (only when Clay assigned something), this week
- [x] Reflection rhythm: one nightly question under Gratitude (editable in Admin → Daily Bread); weekly reflection and worksheets once a week
- [x] Week 1 draft (program tasks trimmed to: weekly call, weekly reflection, Before/After, Declarations)
- [ ] Weeks 2–12 reflection questions review
- [x] Answer boxes under each weekly reflection question, saved per client, visible to Clay

### Phase 3: Daily Bread content
- [ ] Draft the 84 devotionals (12 weeks × 7), matched to each stage, in batches for review
- [ ] Clay to send his existing devotional as the voice reference

### Phase 4: mobile and polish
- [ ] Mobile-first layout with a bottom tab bar, large tap targets, simplest screens
- [ ] Automatic phone and desktop screenshot checks before every push
- [ ] Biblical Declarations worksheet and intake form inside the portal (they link to claude.ai pages now)
- [ ] Weekly data backup/export
- [ ] Editable stage descriptions and "shift" lines on the Program page
- [ ] Editable quiz result messages on Admin → Resources

### Later
- Alumni / membership tier: template and Daily Bread for a monthly fee, 1:1 plan as the upsell
- Stripe payments and a landing page
- Group Bible study calls
- Facebook or Apple sign-in
