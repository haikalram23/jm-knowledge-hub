-- Site-wide announcements managed by owner/admin.
--
-- Approved members can read active, unexpired announcements; only owner/admin
-- (public.is_hub_admin()) can view inactive/expired drafts or insert, update,
-- and delete announcements. Added to supabase_realtime so connected clients
-- can receive updates.
--
-- Run after migration 26.

create table if not exists public.announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(btrim(title)) between 1 and 200),
  body text not null check (char_length(btrim(body)) between 1 and 4000),
  level text not null default 'info' check (level in ('info', 'important', 'urgent')),
  pinned boolean not null default false,
  active boolean not null default true,
  expires_at timestamptz,
  author_name text not null default '',
  created_by uuid references auth.users(id) on delete set null,
  updated_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists announcements_active_idx
  on public.announcements (active, pinned desc, created_at desc);

alter table public.announcements enable row level security;
revoke all on public.announcements from public, anon, authenticated;

drop policy if exists "announcements_read" on public.announcements;
create policy "announcements_read"
  on public.announcements for select
  to authenticated
  using (
    public.can_access_hub()
    and (
      public.is_hub_admin()
      or (active and (expires_at is null or expires_at > now()))
    )
  );

drop policy if exists "announcements_insert" on public.announcements;
create policy "announcements_insert"
  on public.announcements for insert
  to authenticated
  with check (public.is_hub_admin());

drop policy if exists "announcements_update" on public.announcements;
create policy "announcements_update"
  on public.announcements for update
  to authenticated
  using (public.is_hub_admin())
  with check (public.is_hub_admin());

drop policy if exists "announcements_delete" on public.announcements;
create policy "announcements_delete"
  on public.announcements for delete
  to authenticated
  using (public.is_hub_admin());

grant select, insert, update, delete on public.announcements to authenticated;

create or replace function public.touch_announcement()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_name text;
begin
  if tg_op = 'INSERT' then
    new.created_by = auth.uid();
    new.updated_by = auth.uid();
  else
    new.created_by = old.created_by;
    new.updated_by = auth.uid();
  end if;

  if coalesce(btrim(new.author_name), '') = '' then
    select coalesce(nullif(btrim(display_name), ''), nullif(btrim(nickname), ''), email, 'Admin')
    into v_name
    from public.profiles
    where id = auth.uid();
    new.author_name = coalesce(v_name, 'Admin');
  end if;

  new.title = btrim(new.title);
  new.body = btrim(new.body);
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_touch_announcement on public.announcements;
create trigger trg_touch_announcement
  before insert or update on public.announcements
  for each row execute function public.touch_announcement();

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (
       select 1 from pg_publication_tables
       where pubname = 'supabase_realtime'
         and schemaname = 'public'
         and tablename = 'announcements'
     ) then
    execute 'alter publication supabase_realtime add table public.announcements';
  end if;
end;
$$;

