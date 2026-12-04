-- Clicksyde STAGING database: one-time setup for a new, empty Supabase project.
-- Supabase > SQL Editor > paste this whole file > Run. Safe to run twice.
-- It is the four files in supabase/migrations/ in order (leads + admins, admin content, media uploads, admin team),
-- so staging has the same tables, permissions and media bucket as the live site.
-- Never run this on the live project unless you mean to: it changes nothing there, but it's not needed.


-- ====================================================================
-- supabase/migrations/20261125000000_clicksyde_leads.sql
-- ====================================================================
-- Clicksyde website: leads from the "Let's talk" form and newsletter sign-ups.
-- Run once on the Clicksyde Supabase project (not on Bvndle Go).
--
-- Visitors (the anon / publishable key) can only ADD rows. Nobody can read them
-- except users listed in public.admins.

-- ---------------------------------------------------------------------------
-- Admins
-- ---------------------------------------------------------------------------
create table if not exists public.admins (
  user_id    uuid primary key references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (select 1 from public.admins where user_id = auth.uid());
$$;

-- ---------------------------------------------------------------------------
-- Leads: one row per completed "Let's talk" conversation
-- ---------------------------------------------------------------------------
create table if not exists public.leads (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now(),
  name        text not null check (char_length(name) between 1 and 120),
  business    text not null check (char_length(business) between 1 and 160),
  needs       text[] not null default '{}' check (cardinality(needs) between 1 and 10),
  service     text check (service is null or char_length(service) <= 120),   -- note they came from on The Wall
  budget      text not null check (char_length(budget) <= 80),
  timeline    text not null check (char_length(timeline) <= 80),
  contact     text not null check (char_length(contact) between 5 and 254),   -- email or phone
  about       text check (about is null or char_length(about) <= 1000),
  page        text check (page is null or char_length(page) <= 200),
  status      text not null default 'new' check (status in ('new', 'contacted', 'call booked', 'proposal sent', 'won', 'lost')),
  notes       text
);
create index if not exists leads_created_at_idx on public.leads (created_at desc);

-- ---------------------------------------------------------------------------
-- Newsletter (The Syde Note)
-- ---------------------------------------------------------------------------
create table if not exists public.subscribers (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now(),
  email       text not null unique
              check (email = lower(email) and email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$' and char_length(email) <= 254),
  source      text check (source is null or char_length(source) <= 200),
  unsubscribed_at timestamptz
);

-- ---------------------------------------------------------------------------
-- Row level security
-- ---------------------------------------------------------------------------
alter table public.admins      enable row level security;
alter table public.leads       enable row level security;
alter table public.subscribers enable row level security;

-- Visitors: insert only, and only into the visitor-facing columns
revoke all on public.leads, public.subscribers, public.admins from anon;
grant insert (name, business, needs, service, budget, timeline, contact, about, page) on public.leads to anon;
grant insert (email, source) on public.subscribers to anon;

drop policy if exists "visitors add leads" on public.leads;
create policy "visitors add leads" on public.leads
  for insert to anon with check (status = 'new' and notes is null);

drop policy if exists "visitors subscribe" on public.subscribers;
create policy "visitors subscribe" on public.subscribers
  for insert to anon with check (unsubscribed_at is null);

-- Admins: read and update everything
grant select, update on public.leads, public.subscribers to authenticated;
grant select on public.admins to authenticated;

drop policy if exists "admins read admins" on public.admins;
create policy "admins read admins" on public.admins
  for select to authenticated using (public.is_admin());

drop policy if exists "admins read leads" on public.leads;
create policy "admins read leads" on public.leads
  for select to authenticated using (public.is_admin());

drop policy if exists "admins update leads" on public.leads;
create policy "admins update leads" on public.leads
  for update to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "admins read subscribers" on public.subscribers;
create policy "admins read subscribers" on public.subscribers
  for select to authenticated using (public.is_admin());

drop policy if exists "admins update subscribers" on public.subscribers;
create policy "admins update subscribers" on public.subscribers
  for update to authenticated using (public.is_admin()) with check (public.is_admin());

-- ====================================================================
-- supabase/migrations/20261126000000_clicksyde_admin.sql
-- ====================================================================
-- Clicksyde website: content managed from the admin panel (admin.html).
-- Run once on the Clicksyde Supabase project, AFTER 20261125000000_clicksyde_leads.sql
-- (it uses public.admins and public.is_admin() from that file).
--
--   site_content  one row ('site') holding contact + social links, client logos, home layout, brand colour
--   posts         Insights articles; visitors only see published ones
--   storage       public "media" bucket for blog covers and client logos; only admins can upload

-- ---------------------------------------------------------------------------
-- Site content
-- ---------------------------------------------------------------------------
create table if not exists public.site_content (
  id          text primary key check (id = 'site'),
  data        jsonb not null default '{}'::jsonb check (jsonb_typeof(data) = 'object'),
  updated_at  timestamptz not null default now(),
  updated_by  uuid references auth.users (id) on delete set null
);

-- ---------------------------------------------------------------------------
-- Blog posts (Insights)
-- ---------------------------------------------------------------------------
create table if not exists public.posts (
  id            text primary key check (id ~ '^[a-z0-9]+(-[a-z0-9]+)*$' and char_length(id) <= 80),  -- the slug: insights.html#<id>
  title         text not null check (char_length(title) between 1 and 200),
  cat           text not null default 'Strategy' check (char_length(cat) between 1 and 40),
  ex            text not null default '' check (char_length(ex) <= 400),                            -- excerpt
  body          jsonb not null default '[]'::jsonb check (jsonb_typeof(body) = 'array'),            -- [["p"|"h"|"q", text], ...]
  color         text not null default '#FF4306' check (color ~* '^#[0-9a-f]{6}$'),
  art           text not null default '' check (char_length(art) <= 24),                            -- big text on the cover
  image_url     text check (image_url is null or (image_url ~ '^https://' and char_length(image_url) <= 1000)),
  mins          int  not null default 3 check (mins between 1 and 120),
  featured      boolean not null default false,
  published     boolean not null default false,
  published_at  timestamptz,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);
create index if not exists posts_published_idx on public.posts (published, published_at desc);

create or replace function public.posts_touch()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at := now();
  if new.published and new.published_at is null then new.published_at := now(); end if;
  return new;
end;
$$;
drop trigger if exists posts_touch on public.posts;
create trigger posts_touch before insert or update on public.posts
  for each row execute function public.posts_touch();

-- ---------------------------------------------------------------------------
-- Row level security
-- ---------------------------------------------------------------------------
alter table public.site_content enable row level security;
alter table public.posts        enable row level security;

grant select on public.site_content, public.posts to anon, authenticated;
grant insert, update, delete on public.site_content, public.posts to authenticated;

drop policy if exists "anyone reads site content" on public.site_content;
create policy "anyone reads site content" on public.site_content
  for select to anon, authenticated using (true);

drop policy if exists "admins add site content" on public.site_content;
create policy "admins add site content" on public.site_content
  for insert to authenticated with check (public.is_admin());

drop policy if exists "admins change site content" on public.site_content;
create policy "admins change site content" on public.site_content
  for update to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "visitors read published posts" on public.posts;
create policy "visitors read published posts" on public.posts
  for select to anon, authenticated using (published or public.is_admin());

drop policy if exists "admins add posts" on public.posts;
create policy "admins add posts" on public.posts
  for insert to authenticated with check (public.is_admin());

drop policy if exists "admins change posts" on public.posts;
create policy "admins change posts" on public.posts
  for update to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "admins delete posts" on public.posts;
create policy "admins delete posts" on public.posts
  for delete to authenticated using (public.is_admin());

-- ---------------------------------------------------------------------------
-- Image uploads: public "media" bucket, 5 MB per file, images only
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('media', 'media', true, 5242880, array['image/png', 'image/jpeg', 'image/webp', 'image/gif', 'image/svg+xml'])
on conflict (id) do nothing;

drop policy if exists "admins upload media" on storage.objects;
create policy "admins upload media" on storage.objects
  for insert to authenticated with check (bucket_id = 'media' and public.is_admin());

drop policy if exists "admins change media" on storage.objects;
create policy "admins change media" on storage.objects
  for update to authenticated using (bucket_id = 'media' and public.is_admin()) with check (bucket_id = 'media' and public.is_admin());

drop policy if exists "admins delete media" on storage.objects;
create policy "admins delete media" on storage.objects
  for delete to authenticated using (bucket_id = 'media' and public.is_admin());

-- ====================================================================
-- supabase/migrations/20261127000000_clicksyde_media.sql
-- ====================================================================
-- Clicksyde website: let the admin upload videos (hero reel, spotlight) to the "media" bucket.
-- Run once on the Clicksyde Supabase project, after 20261126000000_clicksyde_admin.sql.
-- Raises the per-file limit to 50 MB (the Supabase free plan's upload limit) and adds MP4 / WebM.
update storage.buckets
set file_size_limit = 52428800,
    allowed_mime_types = array['image/png', 'image/jpeg', 'image/webp', 'image/gif', 'image/svg+xml', 'video/mp4', 'video/webm']
where id = 'media';

-- ====================================================================
-- supabase/migrations/20261204000000_clicksyde_admin_team.sql
-- ====================================================================
-- Clicksyde website: admins can add and remove other admins from the admin panel (Admins screen).
-- Run once on the Clicksyde Supabase project (and on staging), AFTER the three earlier files.
-- Safe to run twice. Supabase > SQL Editor > paste > Run.
--
-- How it works (no secret keys in the browser):
--   * An admin adds an email under Admins.
--   * If that person already has a login, they become an admin straight away.
--   * If not, the email is kept as an invite. They open /admin.html, type their email and use
--     "No password? Email me a sign-in link". Supabase creates their login, and the trigger at the
--     bottom of this file makes them an admin. They can then set a password under Admins.

-- ---------------------------------------------------------------------------
-- Pending invites
-- ---------------------------------------------------------------------------
create table if not exists public.admin_invites (
  email       text primary key check (email = lower(email) and email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' and char_length(email) <= 254),
  invited_by  uuid references auth.users (id) on delete set null,
  created_at  timestamptz not null default now()
);
alter table public.admin_invites enable row level security;
revoke all on public.admin_invites from anon, authenticated;   -- only the functions below touch it

-- ---------------------------------------------------------------------------
-- The admin team: current admins + pending invites (admins only)
-- ---------------------------------------------------------------------------
drop function if exists public.admin_team();   -- its columns changed in 20261205 (re-run that file after this one)
create function public.admin_team()
returns table (kind text, user_id uuid, email text, created_at timestamptz, is_me boolean)
language plpgsql stable security definer set search_path = public
as $$
begin
  if not public.is_admin() then raise exception 'not allowed' using errcode = '42501'; end if;
  return query
    select 'admin'::text, a.user_id, u.email::text, a.created_at, a.user_id = auth.uid()
    from public.admins a join auth.users u on u.id = a.user_id
    union all
    select 'invite'::text, null::uuid, i.email, i.created_at, false
    from public.admin_invites i
    order by 1, 4;
end $$;

-- ---------------------------------------------------------------------------
-- Add an admin by email: 'added' (they already have a login) or 'invited'
-- ---------------------------------------------------------------------------
create or replace function public.add_admin(p_email text)
returns text
language plpgsql security definer set search_path = public
as $$
declare
  e text := lower(trim(coalesce(p_email, '')));
  uid uuid;
begin
  if not public.is_admin() then raise exception 'not allowed' using errcode = '42501'; end if;
  if e !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' or char_length(e) > 254 then
    raise exception 'That doesn''t look like an email address.' using errcode = '22023';
  end if;
  select id into uid from auth.users where lower(email) = e limit 1;
  if uid is not null then
    insert into public.admins (user_id) values (uid) on conflict (user_id) do nothing;
    delete from public.admin_invites where email = e;
    return 'added';
  end if;
  insert into public.admin_invites (email, invited_by) values (e, auth.uid())
    on conflict (email) do update set invited_by = excluded.invited_by, created_at = now();
  return 'invited';
end $$;

-- ---------------------------------------------------------------------------
-- Remove an admin (never yourself, never the last one)
-- ---------------------------------------------------------------------------
create or replace function public.remove_admin(p_user_id uuid)
returns void
language plpgsql security definer set search_path = public
as $$
begin
  if not public.is_admin() then raise exception 'not allowed' using errcode = '42501'; end if;
  if p_user_id = auth.uid() then
    raise exception 'You can''t remove yourself. Ask another admin to do it.' using errcode = '22023';
  end if;
  if (select count(*) from public.admins) <= 1 then
    raise exception 'There has to be at least one admin.' using errcode = '22023';
  end if;
  delete from public.admins where user_id = p_user_id;
end $$;

create or replace function public.cancel_admin_invite(p_email text)
returns void
language plpgsql security definer set search_path = public
as $$
begin
  if not public.is_admin() then raise exception 'not allowed' using errcode = '42501'; end if;
  delete from public.admin_invites where email = lower(trim(coalesce(p_email, '')));
end $$;

-- ---------------------------------------------------------------------------
-- Login page: may a sign-in link create a login for this email? (only if invited)
-- ---------------------------------------------------------------------------
create or replace function public.is_admin_invite(p_email text)
returns boolean
language sql stable security definer set search_path = public
as $$
  select exists (select 1 from public.admin_invites where email = lower(trim(coalesce(p_email, ''))));
$$;

-- ---------------------------------------------------------------------------
-- When an invited person's login is created, make them an admin
-- ---------------------------------------------------------------------------
create or replace function public.accept_admin_invite()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if new.email is not null and exists (select 1 from public.admin_invites where email = lower(new.email)) then
    insert into public.admins (user_id) values (new.id) on conflict (user_id) do nothing;
    delete from public.admin_invites where email = lower(new.email);
  end if;
  return new;
end $$;

drop trigger if exists clicksyde_accept_admin_invite on auth.users;
create trigger clicksyde_accept_admin_invite
  after insert on auth.users
  for each row execute function public.accept_admin_invite();

-- ---------------------------------------------------------------------------
-- Who may call what
-- ---------------------------------------------------------------------------
revoke all on function public.admin_team()                 from public, anon;
revoke all on function public.add_admin(text)              from public, anon;
revoke all on function public.remove_admin(uuid)           from public, anon;
revoke all on function public.cancel_admin_invite(text)    from public, anon;
revoke all on function public.accept_admin_invite()        from public, anon, authenticated;
grant execute on function public.admin_team()              to authenticated;
grant execute on function public.add_admin(text)           to authenticated;
grant execute on function public.remove_admin(uuid)        to authenticated;
grant execute on function public.cancel_admin_invite(text) to authenticated;
grant execute on function public.is_admin_invite(text)     to anon, authenticated;

-- Clicksyde website: show which admins haven't signed in yet (so the Admins screen can offer "Resend invite").
-- Run once on the Clicksyde Supabase project (and on staging), AFTER 20261204000000_clicksyde_admin_team.sql.
-- Safe to run twice. Supabase > SQL Editor > paste > Run.

drop function if exists public.admin_team();

create function public.admin_team()
returns table (kind text, user_id uuid, email text, created_at timestamptz, is_me boolean, pending boolean)
language plpgsql stable security definer set search_path = public
as $$
begin
  if not public.is_admin() then raise exception 'not allowed' using errcode = '42501'; end if;
  return query
    select 'admin'::text, a.user_id, u.email::text, a.created_at, a.user_id = auth.uid(), u.last_sign_in_at is null
    from public.admins a join auth.users u on u.id = a.user_id
    union all
    select 'invite'::text, null::uuid, i.email, i.created_at, false, true
    from public.admin_invites i
    order by 1, 4;
end $$;

revoke all on function public.admin_team() from public, anon;
grant execute on function public.admin_team() to authenticated;
