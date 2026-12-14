-- HON order desk: database, roles and API rules.
-- Run once in Supabase: Dashboard > SQL Editor > New query > paste all > Run.

-- 1. Who may do what --------------------------------------------------------
-- viewer: sees the dashboard
-- entry : viewer + saves daily production
-- admin : entry + uploads the Excel plan
create table if not exists public.profiles (
  id    uuid primary key references auth.users(id) on delete cascade,
  email text,
  role  text not null default 'viewer' check (role in ('viewer','entry','admin'))
);

-- every invited user gets a profile row automatically (role viewer)
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, email) values (new.id, new.email)
  on conflict (id) do nothing;
  return new;
end $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

create or replace function public.my_role() returns text
language sql stable security definer set search_path = public as $$
  select role from public.profiles where id = auth.uid()
$$;

-- 2. Plan uploads (one row per Excel upload; latest = current plan) ---------
create table if not exists public.plan_upload (
  id          bigint generated always as identity primary key,
  asof        date        not null,              -- upload day
  at          timestamptz not null default now(),
  file        text,
  rows        jsonb       not null,              -- order lines read from the Plan sheet
  uploaded_by uuid default auth.uid() references auth.users(id)
);
create index if not exists plan_upload_at on public.plan_upload (at desc);

-- 3. Daily production entries ------------------------------------------------
create table if not exists public.prod_entry (
  day        date    not null,
  line_key   text    not null,                   -- stable key of a plan line (PO+grade+packing+variety+HON CT)
  packed     numeric,                            -- cases packed on that day
  planned    numeric,                            -- cases planned for that day
  updated_at timestamptz not null default now(),
  updated_by uuid default auth.uid() references auth.users(id),
  primary key (day, line_key)
);

create or replace function public.touch() returns trigger language plpgsql as $$
begin new.updated_at := now(); new.updated_by := auth.uid(); return new; end $$;
drop trigger if exists prod_entry_touch on public.prod_entry;
create trigger prod_entry_touch before update on public.prod_entry
  for each row execute function public.touch();

-- 4. Row level security: nobody without a login sees anything ---------------
alter table public.profiles    enable row level security;
alter table public.plan_upload enable row level security;
alter table public.prod_entry  enable row level security;

drop policy if exists "own profile" on public.profiles;
create policy "own profile" on public.profiles for select to authenticated using (id = auth.uid());

drop policy if exists "read plan" on public.plan_upload;
create policy "read plan" on public.plan_upload for select to authenticated using (true);
drop policy if exists "admin uploads plan" on public.plan_upload;
create policy "admin uploads plan" on public.plan_upload for insert to authenticated with check (public.my_role() = 'admin');

drop policy if exists "read production" on public.prod_entry;
create policy "read production" on public.prod_entry for select to authenticated using (true);
drop policy if exists "enter production" on public.prod_entry;
create policy "enter production" on public.prod_entry for insert to authenticated with check (public.my_role() in ('entry','admin'));
drop policy if exists "edit production" on public.prod_entry;
create policy "edit production" on public.prod_entry for update to authenticated using (public.my_role() in ('entry','admin')) with check (public.my_role() in ('entry','admin'));

-- 5. Live updates on other screens ------------------------------------------
do $$ begin
  alter publication supabase_realtime add table public.prod_entry, public.plan_upload;
exception when duplicate_object then null; end $$;

-- 6. API view for other programs (Power BI, Excel, scripts) -----------------
-- One row per plan line of the latest upload, with production since the upload.
create or replace view public.v_hon_lines with (security_invoker = true) as
with cur as (select * from public.plan_upload order by at desc limit 1),
l as (select cur.asof, r.* from cur, jsonb_to_recordset(cur.rows)
      as r(k text, b text, po text, g text, v text, p text, ct text, q numeric, m text, sd text, np numeric, oc numeric))
select l.k as line_key, l.b as buyer, l.po, l.g as grade, l.v as variety, l.p as packing,
       l.ct as hon_ct, l.m as planned_month, nullif(l.sd,'')::date as ship_date,
       l.oc as ordered_cs, l.np as need_to_pack_cs, l.q as req_hon_qty,
       coalesce(sum(e.packed),0) as packed_since_upload_cs,
       greatest(0, l.np - coalesce(sum(e.packed),0)) as pending_cs,
       case when l.np > 0 then l.q * greatest(0, l.np - coalesce(sum(e.packed),0)) / l.np
            else greatest(l.q,0) end as pending_hon
from l left join public.prod_entry e on e.line_key = l.k and e.day >= l.asof
group by l.k,l.b,l.po,l.g,l.v,l.p,l.ct,l.m,l.sd,l.oc,l.np,l.q;

-- 7. API access (the project does not grant table access to the API automatically).
--    Row level security above still decides which rows and actions are allowed.
grant usage on schema public to authenticated;
grant select on public.profiles, public.plan_upload, public.prod_entry, public.v_hon_lines to authenticated;
grant insert on public.plan_upload to authenticated;
grant insert, update on public.prod_entry to authenticated;
grant execute on function public.my_role() to authenticated;
revoke all on public.profiles, public.plan_upload, public.prod_entry, public.v_hon_lines from anon;

-- 8. After you sign in once, make yourself admin (change the email):
-- update public.profiles set role = 'admin' where email = 'you@penverproducts.com';
