# Setup: HON order desk on Supabase + GitHub Pages

About 20 minutes. Steps marked **(you)** need your accounts; send Claude the items marked **send**.

## A. Supabase (database, logins, API)
1. **(you)** Go to https://supabase.com, sign up (free) and click **New project**.
   - Name: `hon-order-desk`; Region: **Mumbai (ap-south-1)**; set a database password and save it in a safe place.
2. **(you)** When the project is ready: **Project Settings > API**. **Send** Claude:
   - **Project URL** (`https://xxxx.supabase.co`)
   - **anon public** key (the long key labelled *anon* / *public*). Do **not** send the *service_role* key.
3. **(you)** **SQL Editor > New query**, paste the whole of `supabase/schema.sql`, click **Run**. It should say *Success*.
4. **(you)** **Authentication > Sign In / Providers**: turn **off** "Allow new users to sign up" (only invited people get in). Keep **Email** enabled.

## B. GitHub (website + private backup)
1. **(you)** On https://github.com: **+ > New repository**
   - `hon-order-desk`, **Public**, no README. This holds only the website code, no order data.
2. **(you)** **+ > New repository** again
   - `hon-data-backup`, **Private**, no README. This holds the nightly data backup.
3. **Send** Claude both repository URLs.

## C. Claude then does
- puts your Supabase URL and anon key in `config.js`
- pushes both repositories (a GitHub sign-in window opens on this PC the first time: sign in yourself)
- tells you how to switch on GitHub Pages and the final web address

## D. After the website is live
1. **(you)** Supabase: **Authentication > URL Configuration**: set **Site URL** to the website address
   (e.g. `https://<your-account>.github.io/hon-order-desk/`) and add the same address under **Redirect URLs**.
2. **(you)** **Authentication > Users > Invite user** for each person (their email).
3. **(you)** Sign in yourself once, then in **SQL Editor** run:
   `update public.profiles set role = 'admin' where email = '<your email>';`
4. **(you)** Give others a role in **Table Editor > profiles** (`viewer`, `entry` or `admin`).
5. Upload the latest Excel in the website's **Update plan (Excel)** tab.
