# HON order desk

Management dashboard for HON requirement, buyer pipeline, ship-date risk and daily production,
for Penver's Plan sheet (Total Orders Details workbook).

- Website: GitHub Pages serves `index.html` from this repository.
- Data, logins and API: Supabase (`supabase/schema.sql`). Nobody sees data without signing in.
- `config.js` holds the Supabase project URL and the public anon key (safe to publish; access is enforced by row-level security).

## Roles
| Role | Can |
|---|---|
| viewer | see the dashboard |
| entry | viewer + save daily production |
| admin | entry + upload the Excel plan |

Set a role in Supabase: Table Editor > `profiles` > edit `role`.

## API (for Power BI, Excel, scripts)
`GET https://<project>.supabase.co/rest/v1/v_hon_lines` with headers `apikey: <anon key>` and
`Authorization: Bearer <a signed-in user's access token>`. Returns one row per order line of the latest
plan with production since the upload, pending cases and pending HON.
Raw tables: `plan_upload`, `prod_entry`.

No order data is stored in this repository. Backups go to the separate private repository.
