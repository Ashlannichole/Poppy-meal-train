-- Baby Poppy Meal Train: database setup
-- 1) Change the organizer passcode on the line marked  >>> CHANGE THIS <<<
-- 2) Paste this whole file into Supabase → SQL Editor → New query → Run.
-- Safe to run again (e.g. to change your passcode); it won't delete sign-ups.

-- ---------- Sign-ups: one person per night ----------
create table if not exists public.signups (
  id          bigint generated always as identity primary key,
  night       int  not null unique check (night between 1 and 60),   -- Night 1 = first night home
  name        text not null check (char_length(name)  between 1 and 80),
  meal        text not null check (char_length(meal)  between 1 and 200),
  phone       text          check (char_length(phone) <= 40),
  notes       text          check (char_length(notes) <= 500),
  created_at  timestamptz not null default now()
);
alter table public.signups enable row level security;
drop policy if exists "anyone can read"    on public.signups;
drop policy if exists "anyone can sign up" on public.signups;
create policy "anyone can read"    on public.signups for select to anon using (true);
create policy "anyone can sign up" on public.signups for insert to anon with check (true);
-- The public can see night/name/meal only. Phone numbers and notes stay private.
revoke all on public.signups from anon, authenticated;
grant select (night, name, meal)               on public.signups to anon;
grant insert (night, name, meal, phone, notes) on public.signups to anon;

-- ---------- Settings: the homecoming date (empty until Poppy is home) ----------
create table if not exists public.settings (
  id          int primary key default 1 check (id = 1),
  homecoming  date,
  updated_at  timestamptz not null default now()
);
insert into public.settings (id) values (1) on conflict (id) do nothing;
alter table public.settings enable row level security;
drop policy if exists "anyone can read settings" on public.settings;
create policy "anyone can read settings" on public.settings for select to anon using (true);
revoke all on public.settings from anon, authenticated;
grant select on public.settings to anon;

-- ---------- Organizer passcode (stored hashed, never readable from the page) ----------
create schema if not exists private;
revoke all on schema private from anon, authenticated;
create table if not exists private.organizer (
  id            int primary key default 1 check (id = 1),
  passcode_hash text not null
);
insert into private.organizer (id, passcode_hash)
values (1, encode(sha256(convert_to('poppy-2026', 'UTF8')), 'hex'))   -- >>> CHANGE THIS <<< ('poppy-2026')
on conflict (id) do update set passcode_hash = excluded.passcode_hash;

create or replace function private.check_passcode(p text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (
    select 1 from private.organizer
    where passcode_hash = encode(sha256(convert_to(coalesce(p, ''), 'UTF8')), 'hex')
  ) then
    raise exception 'Wrong passcode' using errcode = '28P01';
  end if;
end $$;

-- Set (or clear, with null) the homecoming date. Every night's date moves with it.
create or replace function public.set_homecoming(p_passcode text, p_date date) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform private.check_passcode(p_passcode);
  update public.settings set homecoming = p_date, updated_at = now() where id = 1;
end $$;

-- Full list for the organizer, including phone numbers and notes.
create or replace function public.organizer_list(p_passcode text)
returns table (night int, name text, meal text, phone text, notes text, created_at timestamptz)
language plpgsql security definer set search_path = '' as $$
begin
  perform private.check_passcode(p_passcode);
  return query select s.night, s.name, s.meal, s.phone, s.notes, s.created_at
               from public.signups s order by s.night;
end $$;

create or replace function public.organizer_remove(p_passcode text, p_night int) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform private.check_passcode(p_passcode);
  delete from public.signups where night = p_night;
end $$;

create or replace function public.organizer_move(p_passcode text, p_from int, p_to int) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform private.check_passcode(p_passcode);
  update public.signups set night = p_to where night = p_from;   -- fails if p_to is already taken
end $$;

revoke all on function private.check_passcode(text) from public, anon, authenticated;
revoke all on function public.set_homecoming(text, date)        from public;
revoke all on function public.organizer_list(text)              from public;
revoke all on function public.organizer_remove(text, int)       from public;
revoke all on function public.organizer_move(text, int, int)    from public;
grant execute on function public.set_homecoming(text, date)     to anon;
grant execute on function public.organizer_list(text)           to anon;
grant execute on function public.organizer_remove(text, int)    to anon;
grant execute on function public.organizer_move(text, int, int) to anon;
