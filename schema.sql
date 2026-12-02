-- ============================================================
--  Opslagstavle – databaseopsætning til Supabase
--  Kør hele filen én gang i Supabase: SQL Editor → New query → Run
--  Filen kan køres igen uden at slette data.
-- ============================================================

-- ---------- Tabeller ----------

create table if not exists public.households (
  id          uuid primary key default gen_random_uuid(),
  name        text not null default 'Vores husstand',
  settings    jsonb not null default '{}'::jsonb,       -- tema, overskrift m.m.
  created_by  uuid references auth.users(id) on delete set null,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create table if not exists public.members (
  household_id uuid not null references public.households(id) on delete cascade,
  user_id      uuid not null references auth.users(id) on delete cascade,
  display_name text not null,
  role         text not null default 'member' check (role in ('owner','member')),
  joined_at    timestamptz not null default now(),
  primary key (household_id, user_id)
);

create table if not exists public.invites (
  code         text primary key,
  kind         text not null check (kind in ('join','new')),   -- join: bliv medlem af husstanden · new: opret egen husstand
  household_id uuid references public.households(id) on delete cascade,
  created_by   uuid references auth.users(id) on delete set null,
  created_at   timestamptz not null default now(),
  expires_at   timestamptz not null default now() + interval '30 days',
  used_by      uuid references auth.users(id) on delete set null,
  used_at      timestamptz
);

create table if not exists public.posts (
  id           text primary key,
  household_id uuid not null references public.households(id) on delete cascade,
  pos          integer not null default 0,
  data         jsonb not null default '{}'::jsonb,       -- titel, farve, placering, noter, billeder
  updated_at   timestamptz not null default now(),
  updated_by   uuid default auth.uid()
);

create table if not exists public.lists (
  id           text primary key,
  household_id uuid not null references public.households(id) on delete cascade,
  post_id      text not null references public.posts(id) on delete cascade,
  pos          integer not null default 0,
  data         jsonb not null default '{}'::jsonb,       -- navn, felter, afkrydsningsfelter
  updated_at   timestamptz not null default now(),
  updated_by   uuid default auth.uid()
);

create table if not exists public.items (
  id           text primary key,
  household_id uuid not null references public.households(id) on delete cascade,
  list_id      text not null references public.lists(id) on delete cascade,
  pos          integer not null default 0,
  data         jsonb not null default '{}'::jsonb,       -- titel, ansvarlig, deadline, status, flueben …
  updated_at   timestamptz not null default now(),
  updated_by   uuid default auth.uid()
);

create index if not exists members_user_idx  on public.members(user_id);
create index if not exists posts_hh_idx      on public.posts(household_id);
create index if not exists lists_hh_idx      on public.lists(household_id);
create index if not exists lists_post_idx    on public.lists(post_id);
create index if not exists items_hh_idx      on public.items(household_id);
create index if not exists items_list_idx    on public.items(list_id);

-- ---------- Hjælpefunktioner ----------

create or replace function public.is_member(hid uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.members m where m.household_id = hid and m.user_id = auth.uid());
$$;

create or replace function public.is_member_text(hid text)
returns boolean language sql stable security definer set search_path = public as $$
  select case when hid ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
              then public.is_member(hid::uuid) else false end;
$$;

-- Sætter updated_at og updated_by ved hver ændring
create or replace function public.touch_row()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  if tg_table_name <> 'households' then new.updated_by := auth.uid(); end if;
  return new;
end $$;

-- Sikrer at en liste/opgave hører til samme husstand som sit opslag/sin liste
create or replace function public.check_parent()
returns trigger language plpgsql security definer set search_path = public as $$
declare parent_hh uuid;
begin
  if tg_table_name = 'lists' then
    select household_id into parent_hh from public.posts where id = new.post_id;
  else
    select household_id into parent_hh from public.lists where id = new.list_id;
  end if;
  if parent_hh is distinct from new.household_id then
    raise exception 'Forkert husstand';
  end if;
  return new;
end $$;

drop trigger if exists households_touch on public.households;
create trigger households_touch before update on public.households for each row execute function public.touch_row();
drop trigger if exists posts_touch on public.posts;
create trigger posts_touch before update on public.posts for each row execute function public.touch_row();
drop trigger if exists lists_touch on public.lists;
create trigger lists_touch before update on public.lists for each row execute function public.touch_row();
drop trigger if exists items_touch on public.items;
create trigger items_touch before update on public.items for each row execute function public.touch_row();
drop trigger if exists lists_parent on public.lists;
create trigger lists_parent before insert or update on public.lists for each row execute function public.check_parent();
drop trigger if exists items_parent on public.items;
create trigger items_parent before insert or update on public.items for each row execute function public.check_parent();

-- ---------- Adgangsregler (Row Level Security) ----------

alter table public.households enable row level security;
alter table public.members    enable row level security;
alter table public.invites    enable row level security;
alter table public.posts      enable row level security;
alter table public.lists      enable row level security;
alter table public.items      enable row level security;

drop policy if exists "hh_select" on public.households;
create policy "hh_select" on public.households for select to authenticated using (public.is_member(id));
drop policy if exists "hh_update" on public.households;
create policy "hh_update" on public.households for update to authenticated using (public.is_member(id)) with check (public.is_member(id));

drop policy if exists "members_select" on public.members;
create policy "members_select" on public.members for select to authenticated using (public.is_member(household_id));
drop policy if exists "members_update_self" on public.members;
create policy "members_update_self" on public.members for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "members_leave" on public.members;
create policy "members_leave" on public.members for delete to authenticated using (user_id = auth.uid());

drop policy if exists "invites_select" on public.invites;
create policy "invites_select" on public.invites for select to authenticated
  using (created_by = auth.uid() or public.is_member(household_id));
drop policy if exists "invites_delete" on public.invites;
create policy "invites_delete" on public.invites for delete to authenticated using (created_by = auth.uid());

drop policy if exists "posts_all" on public.posts;
create policy "posts_all" on public.posts for all to authenticated
  using (public.is_member(household_id)) with check (public.is_member(household_id));
drop policy if exists "lists_all" on public.lists;
create policy "lists_all" on public.lists for all to authenticated
  using (public.is_member(household_id)) with check (public.is_member(household_id));
drop policy if exists "items_all" on public.items;
create policy "items_all" on public.items for all to authenticated
  using (public.is_member(household_id)) with check (public.is_member(household_id));

-- Kun det, appen har brug for: ingen kan oprette eller slette husstande eller medlemmer direkte
revoke insert, delete on public.households from anon, authenticated;
revoke insert on public.members from anon, authenticated;
revoke insert, update on public.invites from anon, authenticated;

-- ---------- Funktioner, appen kalder ----------

-- Findes der endnu ingen husstand? (Kun den allerførste bruger må oprette en uden invitation)
create or replace function public.can_bootstrap()
returns boolean language sql stable security definer set search_path = public as $$
  select not exists (select 1 from public.households);
$$;

create or replace function public.bootstrap_household(p_name text, p_display_name text)
returns uuid language plpgsql security definer set search_path = public as $$
declare hid uuid;
begin
  if auth.uid() is null then raise exception 'Du skal være logget ind'; end if;
  perform pg_advisory_xact_lock(4711);
  if exists (select 1 from public.households) then
    raise exception 'Der findes allerede en husstand. Brug en invitationskode.';
  end if;
  insert into public.households(name, created_by)
    values (coalesce(nullif(trim(p_name), ''), 'Vores husstand'), auth.uid()) returning id into hid;
  insert into public.members(household_id, user_id, display_name, role)
    values (hid, auth.uid(), coalesce(nullif(trim(p_display_name), ''), 'Mig'), 'owner');
  return hid;
end $$;

create or replace function public.create_invite(p_kind text, p_household uuid)
returns text language plpgsql security definer set search_path = public as $$
declare
  alphabet text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  c text; i int;
begin
  if p_kind not in ('join','new') then raise exception 'Ukendt invitationstype'; end if;
  if not public.is_member(p_household) then raise exception 'Du er ikke medlem af husstanden'; end if;
  loop
    c := '';
    for i in 1..8 loop
      c := c || substr(alphabet, 1 + floor(random() * length(alphabet))::int, 1);
      if i = 4 then c := c || '-'; end if;
    end loop;
    exit when not exists (select 1 from public.invites where code = c);
  end loop;
  insert into public.invites(code, kind, household_id, created_by) values (c, p_kind, p_household, auth.uid());
  return c;
end $$;

create or replace function public.redeem_invite(p_code text, p_display_name text, p_household_name text)
returns uuid language plpgsql security definer set search_path = public as $$
declare inv public.invites; hid uuid; nm text;
begin
  if auth.uid() is null then raise exception 'Du skal være logget ind'; end if;
  nm := coalesce(nullif(trim(p_display_name), ''), 'Mig');
  select * into inv from public.invites
    where code = upper(regexp_replace(coalesce(p_code, ''), '[^A-Za-z0-9]', '', 'g'))
       or replace(code, '-', '') = upper(regexp_replace(coalesce(p_code, ''), '[^A-Za-z0-9]', '', 'g'))
    for update;
  if not found then raise exception 'Invitationskoden findes ikke'; end if;
  if inv.used_at is not null then raise exception 'Invitationskoden er allerede brugt'; end if;
  if inv.expires_at < now() then raise exception 'Invitationskoden er udløbet'; end if;

  if inv.kind = 'join' then
    hid := inv.household_id;
    insert into public.members(household_id, user_id, display_name, role)
      values (hid, auth.uid(), nm, 'member')
      on conflict (household_id, user_id) do nothing;
  else
    insert into public.households(name, created_by)
      values (coalesce(nullif(trim(p_household_name), ''), nm || 's husstand'), auth.uid()) returning id into hid;
    insert into public.members(household_id, user_id, display_name, role) values (hid, auth.uid(), nm, 'owner');
  end if;

  update public.invites set used_by = auth.uid(), used_at = now() where code = inv.code;
  return hid;
end $$;

revoke execute on function public.can_bootstrap() from public, anon;
revoke execute on function public.bootstrap_household(text, text) from public, anon;
revoke execute on function public.create_invite(text, uuid) from public, anon;
revoke execute on function public.redeem_invite(text, text, text) from public, anon;
grant execute on function public.can_bootstrap() to authenticated;
grant execute on function public.bootstrap_household(text, text) to authenticated;
grant execute on function public.create_invite(text, uuid) to authenticated;
grant execute on function public.redeem_invite(text, text, text) to authenticated;

-- ---------- Live-opdateringer ----------

do $$
declare t text;
begin
  foreach t in array array['households','members','posts','lists','items'] loop
    if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end $$;

-- ---------- Billeder ----------

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('billeder', 'billeder', false, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;

drop policy if exists "billeder_select" on storage.objects;
create policy "billeder_select" on storage.objects for select to authenticated
  using (bucket_id = 'billeder' and public.is_member_text((storage.foldername(name))[1]));
drop policy if exists "billeder_insert" on storage.objects;
create policy "billeder_insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'billeder' and public.is_member_text((storage.foldername(name))[1]));
drop policy if exists "billeder_delete" on storage.objects;
create policy "billeder_delete" on storage.objects for delete to authenticated
  using (bucket_id = 'billeder' and public.is_member_text((storage.foldername(name))[1]));

-- Færdig. Du kan lukke SQL Editor.
