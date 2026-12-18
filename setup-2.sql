-- Baby Poppy Meal Train: part 2 (announcement, coffee drops, notes, Abby & Connor's page)
-- Paste this whole file into Supabase → SQL Editor → New query → Run.
-- It only ADDS things. Existing sign-ups and your passcode are not touched. Safe to run again.

-- ---------- Baby announcement (shown at the top of the page once you fill it in) ----------
alter table public.settings add column if not exists baby_name     text check (char_length(baby_name) <= 60);
alter table public.settings add column if not exists birth_date    date;
alter table public.settings add column if not exists birth_weight  text check (char_length(birth_weight) <= 30);
alter table public.settings add column if not exists announce_note text check (char_length(announce_note) <= 280);
grant select on public.settings to anon;

-- ---------- Coffee drops: one per day, numbered like the dinner nights ----------
create table if not exists public.coffee (
  id          bigint generated always as identity primary key,
  night       int  not null unique check (night between 1 and 60),
  name        text not null check (char_length(name)  between 1 and 80),
  drink       text          check (char_length(drink) <= 120),
  phone       text          check (char_length(phone) <= 40),
  created_at  timestamptz not null default now()
);
alter table public.coffee enable row level security;
drop policy if exists "anyone can read coffee"    on public.coffee;
drop policy if exists "anyone can sign up coffee" on public.coffee;
create policy "anyone can read coffee"    on public.coffee for select to anon using (true);
create policy "anyone can sign up coffee" on public.coffee for insert to anon with check (true);
revoke all on public.coffee from anon, authenticated;
grant select (night, name)                on public.coffee to anon;
grant insert (night, name, drink, phone)  on public.coffee to anon;

-- ---------- Notes for Abby & Connor (anyone can write; only their page can read) ----------
create table if not exists public.notes (
  id          bigint generated always as identity primary key,
  name        text not null check (char_length(name)    between 1 and 80),
  kind        text not null default 'love' check (kind in ('encouragement', 'advice', 'love')),
  message     text not null check (char_length(message) between 1 and 1000),
  created_at  timestamptz not null default now()
);
alter table public.notes enable row level security;
drop policy if exists "anyone can write a note" on public.notes;
create policy "anyone can write a note" on public.notes for insert to anon with check (true);
revoke all on public.notes from anon, authenticated;
grant insert (name, kind, message) on public.notes to anon;

-- ---------- Secret code for Abby & Connor's private page ----------
alter table private.organizer add column if not exists family_code text;
update private.organizer
   set family_code = coalesce(family_code, substr(md5(random()::text || clock_timestamp()::text), 1, 10))
 where id = 1;

-- ---------- Organizer tools (all need your passcode) ----------
create or replace function public.set_announcement(p_passcode text, p_name text, p_born date, p_weight text, p_note text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.check_passcode(p_passcode);
  update public.settings
     set baby_name = nullif(trim(p_name), ''), birth_date = p_born,
         birth_weight = nullif(trim(p_weight), ''), announce_note = nullif(trim(p_note), ''),
         updated_at = now()
   where id = 1;
end $$;

create or replace function public.organizer_family_code(p_passcode text) returns text
language plpgsql security definer set search_path = '' as $$
begin
  perform private.check_passcode(p_passcode);
  return (select family_code from private.organizer where id = 1);
end $$;

create or replace function public.organizer_coffee(p_passcode text)
returns table (night int, name text, drink text, phone text, created_at timestamptz)
language plpgsql security definer set search_path = '' as $$
begin
  perform private.check_passcode(p_passcode);
  return query select c.night, c.name, c.drink, c.phone, c.created_at from public.coffee c order by c.night;
end $$;

create or replace function public.organizer_coffee_remove(p_passcode text, p_night int) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform private.check_passcode(p_passcode);
  delete from public.coffee where night = p_night;
end $$;

create or replace function public.organizer_notes(p_passcode text)
returns table (id bigint, name text, kind text, message text, created_at timestamptz)
language plpgsql security definer set search_path = '' as $$
begin
  perform private.check_passcode(p_passcode);
  return query select n.id, n.name, n.kind, n.message, n.created_at from public.notes n order by n.created_at;
end $$;

create or replace function public.organizer_note_remove(p_passcode text, p_id bigint) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform private.check_passcode(p_passcode);
  delete from public.notes where id = p_id;
end $$;

-- ---------- Abby & Connor's page: everything, unlocked by their secret code ----------
create or replace function public.family_view(p_code text) returns json
language plpgsql security definer set search_path = '' as $$
begin
  if p_code is null or not exists (select 1 from private.organizer where family_code = p_code) then
    raise exception 'Wrong code' using errcode = '28P01';
  end if;
  return json_build_object(
    'settings', (select row_to_json(s) from public.settings s where s.id = 1),
    'signups',  (select coalesce(json_agg(json_build_object('night', x.night, 'name', x.name, 'meal', x.meal) order by x.night), '[]'::json) from public.signups x),
    'coffee',   (select coalesce(json_agg(json_build_object('night', c.night, 'name', c.name, 'drink', c.drink) order by c.night), '[]'::json) from public.coffee c),
    'notes',    (select coalesce(json_agg(json_build_object('name', n.name, 'kind', n.kind, 'message', n.message, 'created_at', n.created_at) order by n.created_at), '[]'::json) from public.notes n)
  );
end $$;

revoke all on function public.set_announcement(text, text, date, text, text) from public;
revoke all on function public.organizer_family_code(text)                    from public;
revoke all on function public.organizer_coffee(text)                         from public;
revoke all on function public.organizer_coffee_remove(text, int)             from public;
revoke all on function public.organizer_notes(text)                          from public;
revoke all on function public.organizer_note_remove(text, bigint)            from public;
revoke all on function public.family_view(text)                              from public;
grant execute on function public.set_announcement(text, text, date, text, text) to anon;
grant execute on function public.organizer_family_code(text)                    to anon;
grant execute on function public.organizer_coffee(text)                         to anon;
grant execute on function public.organizer_coffee_remove(text, int)             to anon;
grant execute on function public.organizer_notes(text)                          to anon;
grant execute on function public.organizer_note_remove(text, bigint)            to anon;
grant execute on function public.family_view(text)                              to anon;
