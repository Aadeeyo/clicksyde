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
