-- Clicksyde: make someone an admin of the website (works on the live AND the staging project).
--
-- 1. Supabase > Authentication > Users > Add user > Create new user:
--    their email, a strong password, tick "Auto Confirm User". (Or "Send invitation" to let them set it.)
-- 2. Put their email below (keep the quotes), then SQL Editor > paste > Run.
--    The result should say: added 1 row. 0 rows = no user with that email yet (do step 1), or they're already an admin.
-- 3. They sign in at /admin.html with that email and password.
--
-- To remove an admin later:  delete from public.admins where user_id = (select id from auth.users where email = 'name@clicksyde.com');

insert into public.admins (user_id)
select id from auth.users
where lower(email) = lower('name@clicksyde.com')   -- <-- their email
on conflict (user_id) do nothing;

-- Check who is an admin:
select u.email, a.created_at from public.admins a join auth.users u on u.id = a.user_id order by a.created_at;
