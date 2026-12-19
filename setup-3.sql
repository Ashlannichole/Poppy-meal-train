-- Baby Poppy Meal Train: part 3, sign-up notes on Abby & Connor's page
-- Paste into Supabase → SQL Editor → New query → Run. Changes nothing else. Safe to run again.
-- Before running: on the organizer page, read the sign-up notes people have already left.
-- The form used to say those were private; after this, Abby & Connor can see them.

create or replace function public.family_view(p_code text) returns json
language plpgsql security definer set search_path = '' as $$
begin
  if p_code is null or not exists (select 1 from private.organizer where family_code = p_code) then
    raise exception 'Wrong code' using errcode = '28P01';
  end if;
  return json_build_object(
    'settings', (select row_to_json(s) from public.settings s where s.id = 1),
    'signups',  (select coalesce(json_agg(json_build_object('night', x.night, 'name', x.name, 'meal', x.meal, 'note', nullif(trim(x.notes), '')) order by x.night), '[]'::json) from public.signups x),
    'coffee',   (select coalesce(json_agg(json_build_object('night', c.night, 'name', c.name, 'drink', c.drink) order by c.night), '[]'::json) from public.coffee c),
    'notes',    (select coalesce(json_agg(json_build_object('name', n.name, 'kind', n.kind, 'message', n.message, 'created_at', n.created_at) order by n.created_at), '[]'::json) from public.notes n)
  );
end $$;

revoke all on function public.family_view(text) from public;
grant execute on function public.family_view(text) to anon;
