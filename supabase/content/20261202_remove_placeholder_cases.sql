-- Clicksyde: remove the two placeholder case studies (PLACEHOLDER Fintech, PLACEHOLDER Fashion)
-- from the live site. Domino's and any case studies added in the admin stay. Run in Supabase > SQL Editor.
update site_content
set data = jsonb_set(data, '{cases}', (
      select coalesce(jsonb_agg(c), '[]'::jsonb)
      from jsonb_array_elements(data->'cases') c
      where c->>'id' not in ('case-two', 'case-three'))),
    updated_at = now()
where id = 'site' and jsonb_typeof(data->'cases') = 'array';
