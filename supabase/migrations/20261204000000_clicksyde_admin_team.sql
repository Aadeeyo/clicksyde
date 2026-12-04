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
