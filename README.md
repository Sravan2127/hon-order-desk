# HON order desk

Management dashboard for HON requirement, buyer pipeline, ship-date risk and daily production.

- **App (live):** https://claude.ai/artifact/DJRLwsxvF5bxzYf8D4p3tv (private; share from its Share menu)
- **Source:** `index.html` (published to the link above)
- **Data backup:** `data/` is written every night from the app's online store:
  - `data/plan/current.json`: the plan as last uploaded from Excel (Plan sheet)
  - `data/plan/YYYY-MM-DD.json`: plan snapshot of each upload day
  - `data/prod/YYYY-MM-DD.json`: production entries for that day (`e.<line key>.d` = cases packed, `.p` = cases planned)

## Daily routine
1. Production staff: app, **Daily production entry** tab, enter cases packed today and tomorrow's plan, **Save**.
2. When orders / Packed MC / ship dates change in Excel: **Update plan (Excel)** tab, upload the workbook.
3. Management: **Dashboard** tab.
