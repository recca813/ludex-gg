create or replace function public.unsubscribe(p_id uuid)
returns boolean
language sql
security definer
set search_path = public
as $$
  with d as (delete from public.subscribers where id = p_id returning 1)
  select exists (select 1 from d);
$$;
revoke all on function public.unsubscribe(uuid) from public;
grant execute on function public.unsubscribe(uuid) to anon;
