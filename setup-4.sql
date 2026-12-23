-- Baby Poppy Meal Train: part 4, "Share the news" + birth announcement texts
-- Paste into Supabase → SQL Editor → New query → Run. Only adds things. Safe to run again.
-- Abby & Connor (with their private page link) and Ashlan (with the organizer passcode) can both use these.

-- Who is asking: the organizer passcode or Abby & Connor's page code.
create or replace function private.key_role(p text) returns text
language plpgsql security definer set search_path = '' as $$
begin
  if exists (select 1 from private.organizer
             where passcode_hash = encode(sha256(convert_to(coalesce(p, ''), 'UTF8')), 'hex')) then
    return 'organizer';
  end if;
  if p is not null and exists (select 1 from private.organizer where family_code = p) then
    return 'family';
  end if;
  raise exception 'Wrong passcode' using errcode = '28P01';
end $$;
revoke all on function private.key_role(text) from public, anon, authenticated;

-- People to tell when the baby arrives. Private: only reachable through the functions below.
create table if not exists public.contacts (
  id          bigint generated always as identity primary key,
  name        text not null check (char_length(name)  between 1 and 80),
  phone       text not null check (char_length(phone) between 1 and 40),
  sent_at     timestamptz,
  sent_by     text check (char_length(sent_by) <= 40),
  created_at  timestamptz not null default now()
);
alter table public.contacts enable row level security;
revoke all on public.contacts from anon, authenticated;

create or replace function public.contacts_list(p_key text)
returns table (id bigint, name text, phone text, sent_at timestamptz, sent_by text)
language plpgsql security definer set search_path = '' as $$
begin
  perform private.key_role(p_key);
  return query select c.id, c.name, c.phone, c.sent_at, c.sent_by from public.contacts c order by c.created_at, c.id;
end $$;

create or replace function public.contact_add(p_key text, p_name text, p_phone text) returns bigint
language plpgsql security definer set search_path = '' as $$
declare new_id bigint;
begin
  perform private.key_role(p_key);
  if (select count(*) from public.contacts) >= 300 then
    raise exception 'Too many contacts';
  end if;
  insert into public.contacts (name, phone) values (trim(p_name), trim(p_phone)) returning id into new_id;
  return new_id;
end $$;

create or replace function public.contact_remove(p_key text, p_id bigint) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform private.key_role(p_key);
  delete from public.contacts where id = p_id;
end $$;

create or replace function public.contact_mark(p_key text, p_id bigint, p_sent boolean, p_by text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform private.key_role(p_key);
  update public.contacts
     set sent_at = case when p_sent then now() else null end,
         sent_by = case when p_sent then left(p_by, 40) else null end
   where id = p_id;
end $$;

-- Abby & Connor (or Ashlan) fill in the baby's info. Same announcement the organizer page edits.
create or replace function public.share_announcement(p_key text, p_name text, p_born date, p_weight text, p_note text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.key_role(p_key);
  update public.settings
     set baby_name = nullif(trim(p_name), ''), birth_date = p_born,
         birth_weight = nullif(trim(p_weight), ''), announce_note = nullif(trim(p_note), ''),
         updated_at = now()
   where id = 1;
end $$;

revoke all on function public.contacts_list(text)                                  from public;
revoke all on function public.contact_add(text, text, text)                         from public;
revoke all on function public.contact_remove(text, bigint)                          from public;
revoke all on function public.contact_mark(text, bigint, boolean, text)             from public;
revoke all on function public.share_announcement(text, text, date, text, text)      from public;
grant execute on function public.contacts_list(text)                                to anon;
grant execute on function public.contact_add(text, text, text)                       to anon;
grant execute on function public.contact_remove(text, bigint)                        to anon;
grant execute on function public.contact_mark(text, bigint, boolean, text)           to anon;
grant execute on function public.share_announcement(text, text, date, text, text)    to anon;
