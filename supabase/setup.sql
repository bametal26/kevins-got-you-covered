-- If Supabase asks, choose Run without RLS; this script turns RLS on itself.
-- Kevin's Got You Covered: Ask a Pro board, Local Pros, Local Jobs and Neighbor Deal Lookout
-- Paste this whole script into Supabase > SQL Editor > New query, then press Run.
-- Safe to run again: it only adds what's missing and refreshes the rules.

-- 1. Who is the admin (Kevin's Gmail, signed in with a magic link)
create or replace function public.is_admin() returns boolean
language sql stable as $$
  select coalesce(auth.jwt() ->> 'email', '') = 'kevinsgotyoucoveredmi@gmail.com'
$$;

-- 2. Tables
create table if not exists public.questions (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  topic text not null default 'other',
  body text not null check (char_length(body) between 3 and 1500),
  name text check (name is null or char_length(name) <= 40),
  town text check (town is null or char_length(town) <= 40),
  photo_url text check (photo_url is null or photo_url like 'https://oyyptqgyuassmnimyzaw.supabase.co/storage/v1/object/public/photos/%'),
  device_id text,
  hidden boolean not null default false,
  seed_key text unique,
  seed_order int
);

create table if not exists public.answers (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  question_id uuid not null references public.questions(id) on delete cascade,
  body text not null check (char_length(body) between 2 and 1500),
  name text check (name is null or char_length(name) <= 40),
  town text check (town is null or char_length(town) <= 40),
  photo_url text check (photo_url is null or photo_url like 'https://oyyptqgyuassmnimyzaw.supabase.co/storage/v1/object/public/photos/%'),
  device_id text,
  is_kevin boolean not null default false,
  hidden boolean not null default false
);
create index if not exists answers_question_idx on public.answers(question_id);

create table if not exists public.bans (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  device_id text,
  name text,
  reason text
);

-- Local Pros: skilled people who answer on Ask a Pro. Kevin approves each one.
create table if not exists public.pros (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  name text not null check (char_length(name) between 2 and 40),
  trade text not null check (char_length(trade) between 2 and 60),
  business text check (char_length(business) <= 80),
  town text check (char_length(town) <= 40),
  phone text check (char_length(phone) <= 30),
  website text check (char_length(website) <= 120),
  license text check (char_length(license) <= 60),
  device_id text,
  approved boolean not null default false,
  hidden boolean not null default false,
  code text unique
);
alter table public.answers add column if not exists pro_id uuid references public.pros(id) on delete set null;
alter table public.answers add column if not exists pro_code text;

-- Local Jobs: hiring and looking-for-work posts. Kevin approves each one; they come down after 30 days.
create table if not exists public.jobs (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '30 days'),
  kind text not null check (kind in ('hiring', 'looking')),
  title text not null check (char_length(title) between 3 and 100),
  details text not null check (char_length(details) between 3 and 1500),
  pay text check (char_length(pay) <= 60),
  town text check (char_length(town) <= 40),
  contact text not null check (char_length(contact) between 5 and 100),
  photo_url text check (photo_url is null or photo_url like 'https://oyyptqgyuassmnimyzaw.supabase.co/storage/v1/object/public/photos/%'),
  device_id text,
  approved boolean not null default false,
  hidden boolean not null default false,
  check (kind <> 'hiring' or (pay is not null and char_length(trim(pay)) > 0))
);
create index if not exists jobs_live_idx on public.jobs (approved, hidden, expires_at);

-- Neighbor Deal Lookout: deals neighbors share. They go live right away and come down after 7 days or their end date.
create table if not exists public.deals (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  item text not null check (char_length(item) between 3 and 120),
  store text not null check (char_length(store) between 2 and 60),
  town text check (char_length(town) <= 40),
  price numeric(10,2) not null check (price >= 0 and price <= 100000),
  was_price numeric(10,2) check (was_price is null or (was_price > 0 and was_price <= 100000)),
  ends_on date,
  photo_url text check (photo_url is null or photo_url like 'https://oyyptqgyuassmnimyzaw.supabase.co/storage/v1/object/public/photos/%'),
  device_id text,
  likes int not null default 0,
  hidden boolean not null default false
);
create index if not exists deals_live_idx on public.deals (hidden, created_at);
create table if not exists public.deal_likes (
  deal_id uuid not null references public.deals(id) on delete cascade,
  device_id text not null,
  created_at timestamptz not null default now(),
  primary key (deal_id, device_id)
);

-- 3. Ban check (reads the bans list without letting the public see it)
create or replace function public.is_banned(dev text, who text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.bans b
    where (b.device_id is not null and b.device_id = dev)
       or (b.name is not null and who is not null and lower(trim(b.name)) = lower(trim(who)))
  )
$$;

-- 4. Keep-it-kind check: swearing, insults and links are refused by the database
create or replace function public.is_kind(t text) returns boolean
language plpgsql immutable as $$
declare
  s text := lower(coalesce(t, ''));
  squeezed text;
begin
  -- undo common tricks like f*ck and sh!t
  s := translate(s, '@$!0134', 'asioiea');
  squeezed := regexp_replace(s, '[^a-z ]', '', 'g');
  if squeezed ~ '(f+u*c+k+|sh+i+t+|b+i+t+c+h+|a+s+s+h+o+l+e+|c+u+n+t+|p+u+s+s+y+|d+i+c+k+h+e+a+d+|wh+o+r+e+|s+l+u+t+|n+i+g+g+|f+a+g+g+|bastard|motherf|jackass|dumbass|dipshit|bullshit|goddamn|damn+)'
     or squeezed ~ '\m(idiot|moron|stupid|loser|scammer|ripoff|sucks|hate you|shut up|go to hell|piss|crap|dick|douche|jerk|retard|retarded|retards)\M'
     or s ~ '(https?://|www\.|\.com\M|\.net\M|\.ru\M)' then
    return false;
  end if;
  return true;
end
$$;

-- 4b. Phone numbers, emails and street addresses stay out of posts (Local Pros show theirs from their profile)
create or replace function public.has_contact(t text) returns boolean
language plpgsql immutable as $$
declare
  s text := lower(coalesce(t, ''));
begin
  s := regexp_replace(s, '\m\d{1,2}(\s*1/2)?\s*mile\M', 'mile', 'g');
  return s ~ '\(?\d{3}\)?[\s.\-]?\d{3}[\s.\-]?\d{4}'
      or s ~ '[a-z0-9._%+\-]+@[a-z0-9.\-]+\.[a-z]{2,}'
      or s ~ '\m\d{1,6}\s+([a-z0-9.]+\s+){1,2}(st|street|ave|avenue|rd|road|dr|ct|blvd|boulevard|ln|lane|pkwy|parkway|cir|circle)\M';
end
$$;

-- 4c. Swear and insult check without the link rule (for contact boxes and websites)
create or replace function public.no_swears(t text) returns boolean
language sql immutable as $$
  select public.is_kind(regexp_replace(coalesce(t, ''), '(https?://|www\.|\.com|\.net|\.org|\.us|\.biz|\.ru|@)', ' ', 'gi'))
$$;

-- 5a. Post counts per device (for the speed limit), readable only through this function
create or replace function public.post_counts(dev text, since interval) returns int
language sql stable security definer set search_path = public as $$
  select ((select count(*) from public.questions q where q.device_id = dev and q.created_at > now() - since)
        + (select count(*) from public.answers a where a.device_id = dev and a.created_at > now() - since))::int
$$;

-- 5. Checks before every new post: kind words, not banned, not too fast
create or replace function public.check_post() returns trigger
language plpgsql set search_path = public as $$
declare
  recent int;
  today int;
begin
  if public.is_admin() or current_user not in ('anon', 'authenticated') then
    return new;
  end if;
  if new.device_id is null or char_length(new.device_id) not between 8 and 64 then
    raise exception 'Please refresh the page and try again.';
  end if;
  if not public.is_kind(new.body) or not public.is_kind(coalesce(new.name, '')) or not public.is_kind(coalesce(new.town, '')) then
    raise exception 'Please keep it kind: no swearing, insults or links.';
  end if;
  if public.has_contact(new.body) or public.has_contact(coalesce(new.name, '')) or public.has_contact(coalesce(new.town, '')) then
    raise exception 'Please leave out phone numbers, emails and street addresses.';
  end if;
  if public.is_banned(new.device_id, new.name) then
    raise exception 'Posting is turned off for this device.';
  end if;
  if tg_table_name = 'answers' then
    new.pro_id := null;
    if new.pro_code is not null and char_length(trim(new.pro_code)) > 0 then
      new.pro_id := public.pro_by_code(new.pro_code);
      if new.pro_id is null then
        raise exception 'That Local Pro code didn''t work. Check it, or leave it blank.';
      end if;
    end if;
    new.pro_code := null;
  end if;
  recent := public.post_counts(new.device_id, interval '1 minute');
  today := public.post_counts(new.device_id, interval '1 day');
  if recent >= 3 then
    raise exception 'Slow down a little. Try again in a minute.';
  end if;
  if today >= 30 then
    raise exception 'That''s the limit for today. Try again tomorrow.';
  end if;
  new.hidden := false;
  new.created_at := now();
  return new;
end
$$;

drop trigger if exists questions_check on public.questions;
create trigger questions_check before insert on public.questions
  for each row execute function public.check_post();
drop trigger if exists answers_check on public.answers;
create trigger answers_check before insert on public.answers
  for each row execute function public.check_post();

-- 6. Row level security: everyone can read visible posts and add new ones;
--    only Kevin's Gmail can hide, delete, answer as Kevin or ban.
alter table public.questions enable row level security;
alter table public.answers enable row level security;
alter table public.bans enable row level security;

grant usage on schema public to anon, authenticated;
revoke select on public.questions, public.answers from anon, authenticated;
grant select (id, created_at, topic, body, name, town, photo_url, hidden, seed_key, seed_order) on public.questions to anon, authenticated;
grant select (id, created_at, question_id, body, name, town, photo_url, is_kevin, hidden, pro_id) on public.answers to anon, authenticated;
grant insert on public.questions, public.answers to anon, authenticated;
grant update, delete on public.questions, public.answers to authenticated;
grant select, insert, delete on public.bans to authenticated;

drop policy if exists "read visible questions" on public.questions;
create policy "read visible questions" on public.questions for select
  using (hidden = false or public.is_admin());
drop policy if exists "post questions" on public.questions;
create policy "post questions" on public.questions for insert
  with check (hidden = false and seed_key is null and seed_order is null);
drop policy if exists "admin edits questions" on public.questions;
create policy "admin edits questions" on public.questions for update
  using (public.is_admin()) with check (public.is_admin());
drop policy if exists "admin deletes questions" on public.questions;
create policy "admin deletes questions" on public.questions for delete
  using (public.is_admin());

drop policy if exists "read visible answers" on public.answers;
create policy "read visible answers" on public.answers for select
  using (hidden = false or public.is_admin());
drop policy if exists "post answers" on public.answers;
create policy "post answers" on public.answers for insert
  with check (hidden = false and (is_kevin = false or public.is_admin()));
drop policy if exists "admin edits answers" on public.answers;
create policy "admin edits answers" on public.answers for update
  using (public.is_admin()) with check (public.is_admin());
drop policy if exists "admin deletes answers" on public.answers;
create policy "admin deletes answers" on public.answers for delete
  using (public.is_admin());

drop policy if exists "admin manages bans" on public.bans;
create policy "admin manages bans" on public.bans for all
  using (public.is_admin()) with check (public.is_admin());

-- Ban the device (and name) behind a post. Only Kevin's Gmail can run it.
create or replace function public.ban_post(post_table text, post_id uuid, why text default null) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then
    raise exception 'Only Kevin can ban.';
  end if;
  if post_table = 'questions' then
    insert into public.bans (device_id, name, reason) select device_id, name, why from public.questions where id = post_id;
    update public.questions set hidden = true where id = post_id;
  elsif post_table = 'answers' then
    insert into public.bans (device_id, name, reason) select device_id, name, why from public.answers where id = post_id;
    update public.answers set hidden = true where id = post_id;
  else
    raise exception 'Unknown post type.';
  end if;
end
$$;
revoke execute on function public.ban_post(text, uuid, text) from public, anon;
grant execute on function public.ban_post(text, uuid, text) to authenticated;
grant execute on function public.post_counts(text, interval) to anon, authenticated;

-- Helpers the checks use (they read lists the public can't see)
create or replace function public.recent_count(item_table text, dev text) returns int
language plpgsql stable security definer set search_path = public as $$
declare n int;
begin
  if item_table = 'jobs' then
    select count(*) into n from public.jobs where device_id = dev and created_at > now() - interval '1 day';
  elsif item_table = 'pros' then
    select count(*) into n from public.pros where device_id = dev and created_at > now() - interval '1 day';
  elsif item_table = 'deals' then
    select count(*) into n from public.deals where device_id = dev and created_at > now() - interval '1 day';
  else
    n := 0;
  end if;
  return n;
end
$$;
create or replace function public.pro_by_code(c text) returns uuid
language sql stable security definer set search_path = public as $$
  select p.id from public.pros p where p.approved and not p.hidden and p.code = upper(trim(c)) limit 1
$$;
grant execute on function public.recent_count(text, text) to anon, authenticated;
grant execute on function public.pro_by_code(text) to anon, authenticated;

-- 6b. Local Pros: anyone can ask to join; Kevin approves; the public sees approved pros only (never the code)
create or replace function public.check_pro() returns trigger
language plpgsql set search_path = public as $$
begin
  if public.is_admin() or current_user not in ('anon', 'authenticated') then
    if new.approved and new.code is null then
      new.code := upper(substr(md5(random()::text || clock_timestamp()::text), 1, 8));
    end if;
    return new;
  end if;
  if tg_op <> 'INSERT' then
    raise exception 'Not allowed.';
  end if;
  if new.device_id is null or char_length(new.device_id) not between 8 and 64 then
    raise exception 'Please refresh the page and try again.';
  end if;
  if not public.is_kind(new.name) or not public.is_kind(new.trade) or not public.is_kind(coalesce(new.business, ''))
     or not public.is_kind(coalesce(new.town, '')) or not public.no_swears(coalesce(new.website, ''))
     or not public.no_swears(coalesce(new.license, '')) then
    raise exception 'Please keep it kind: no swearing, insults or links outside the website box.';
  end if;
  if coalesce(new.phone, '') = '' and coalesce(new.website, '') = '' then
    raise exception 'Please add a phone number or a website so people can reach you.';
  end if;
  if new.phone is not null and new.phone <> '' and new.phone !~ '^[0-9()+.\- ]{10,20}$' then
    raise exception 'Please check the phone number.';
  end if;
  if public.is_banned(new.device_id, new.name) then
    raise exception 'Posting is turned off for this device.';
  end if;
  if public.recent_count('pros', new.device_id) >= 3 then
    raise exception 'That''s the limit for today. Try again tomorrow.';
  end if;
  new.approved := false;
  new.hidden := false;
  new.code := null;
  new.created_at := now();
  return new;
end
$$;
drop trigger if exists pros_check on public.pros;
create trigger pros_check before insert or update on public.pros
  for each row execute function public.check_pro();

-- 6c. Local Jobs checks: kind words, contact only in the contact box, not banned, not too many
create or replace function public.check_job() returns trigger
language plpgsql set search_path = public as $$
begin
  if public.is_admin() or current_user not in ('anon', 'authenticated') then
    return new;
  end if;
  if new.device_id is null or char_length(new.device_id) not between 8 and 64 then
    raise exception 'Please refresh the page and try again.';
  end if;
  if not public.is_kind(new.title) or not public.is_kind(new.details) or not public.is_kind(coalesce(new.pay, ''))
     or not public.is_kind(coalesce(new.town, '')) or not public.no_swears(new.contact) then
    raise exception 'Please keep it kind: no swearing, insults or links.';
  end if;
  if public.has_contact(new.title) or public.has_contact(new.details) or public.has_contact(coalesce(new.pay, '')) or public.has_contact(coalesce(new.town, '')) then
    raise exception 'Please put your phone or email only in the Contact box.';
  end if;
  if new.contact !~ '[0-9].*[0-9].*[0-9].*[0-9].*[0-9].*[0-9].*[0-9].*[0-9].*[0-9].*[0-9]' and new.contact !~* '^[a-z0-9._%+\-]+@[a-z0-9.\-]+\.[a-z]{2,}$' then
    raise exception 'Please add a phone number or an email in the Contact box.';
  end if;
  if public.is_banned(new.device_id, null) then
    raise exception 'Posting is turned off for this device.';
  end if;
  if public.recent_count('jobs', new.device_id) >= 3 then
    raise exception 'That''s the limit for today. Try again tomorrow.';
  end if;
  new.approved := false;
  new.hidden := false;
  new.created_at := now();
  new.expires_at := now() + interval '30 days';
  return new;
end
$$;
drop trigger if exists jobs_check on public.jobs;
create trigger jobs_check before insert on public.jobs
  for each row execute function public.check_job();

alter table public.pros enable row level security;
alter table public.jobs enable row level security;
revoke all on public.pros, public.jobs from anon, authenticated;
grant select (id, created_at, name, trade, business, town, phone, website, license, approved, hidden) on public.pros to anon, authenticated;
grant insert (name, trade, business, town, phone, website, license, device_id) on public.pros to anon, authenticated;
grant update (approved, hidden), delete on public.pros to authenticated;
grant select (id, created_at, expires_at, kind, title, details, pay, town, contact, photo_url, approved, hidden) on public.jobs to anon, authenticated;
grant insert (kind, title, details, pay, town, contact, photo_url, device_id) on public.jobs to anon, authenticated;
grant update (approved, hidden, expires_at), delete on public.jobs to authenticated;

drop policy if exists "read approved pros" on public.pros;
create policy "read approved pros" on public.pros for select
  using ((approved and not hidden) or public.is_admin());
drop policy if exists "join as pro" on public.pros;
create policy "join as pro" on public.pros for insert with check (true);
drop policy if exists "admin edits pros" on public.pros;
create policy "admin edits pros" on public.pros for update using (public.is_admin()) with check (public.is_admin());
drop policy if exists "admin deletes pros" on public.pros;
create policy "admin deletes pros" on public.pros for delete using (public.is_admin());

drop policy if exists "read live jobs" on public.jobs;
create policy "read live jobs" on public.jobs for select
  using ((approved and not hidden and expires_at > now()) or public.is_admin());
drop policy if exists "post jobs" on public.jobs;
create policy "post jobs" on public.jobs for insert with check (true);
drop policy if exists "admin edits jobs" on public.jobs;
create policy "admin edits jobs" on public.jobs for update using (public.is_admin()) with check (public.is_admin());
drop policy if exists "admin deletes jobs" on public.jobs;
create policy "admin deletes jobs" on public.jobs for delete using (public.is_admin());

-- Kevin's admin page: see pro codes, and block the device behind a job or pro request
create or replace function public.pro_codes() returns table (id uuid, code text)
language sql stable security definer set search_path = public as $$
  select p.id, p.code from public.pros p where public.is_admin()
$$;
create or replace function public.ban_item(item_table text, item_id uuid, why text default null) returns void
language plpgsql security definer set search_path = public as $$
declare dev text; who text;
begin
  if not public.is_admin() then raise exception 'Not allowed.'; end if;
  if item_table = 'jobs' then
    select device_id into dev from public.jobs where id = item_id;
    update public.jobs set hidden = true where id = item_id;
  elsif item_table = 'pros' then
    select device_id, name into dev, who from public.pros where id = item_id;
    update public.pros set hidden = true, approved = false where id = item_id;
  elsif item_table = 'deals' then
    select device_id into dev from public.deals where id = item_id;
    update public.deals set hidden = true where id = item_id;
  else
    raise exception 'Unknown list.';
  end if;
  insert into public.bans (device_id, name, reason) values (dev, who, why);
end
$$;
revoke execute on function public.pro_codes() from public, anon;
grant execute on function public.pro_codes() to authenticated;
revoke execute on function public.ban_item(text, uuid, text) from public, anon;
grant execute on function public.ban_item(text, uuid, text) to authenticated;

-- 6d. Neighbor Deal Lookout checks: kind words, no phone numbers or addresses, not banned, 5 a day
create or replace function public.check_deal() returns trigger
language plpgsql set search_path = public as $$
declare today date := (now() at time zone 'America/Detroit')::date;
begin
  if public.is_admin() or current_user not in ('anon', 'authenticated') then
    return new;
  end if;
  if new.device_id is null or char_length(new.device_id) not between 8 and 64 then
    raise exception 'Please refresh the page and try again.';
  end if;
  if not public.is_kind(new.item) or not public.is_kind(new.store) or not public.is_kind(coalesce(new.town, '')) then
    raise exception 'Please keep it kind: no swearing, insults or links.';
  end if;
  if public.has_contact(new.item) or public.has_contact(new.store) or public.has_contact(coalesce(new.town, '')) then
    raise exception 'Please leave out phone numbers, emails and street addresses. The store and town are enough.';
  end if;
  if new.ends_on is not null and new.ends_on < today then
    raise exception 'That end date already passed.';
  end if;
  if new.ends_on is not null and new.ends_on > today + 90 then
    new.ends_on := null;
  end if;
  if new.was_price is not null and new.was_price <= new.price then
    new.was_price := null;
  end if;
  if public.is_banned(new.device_id, null) then
    raise exception 'Posting is turned off for this device.';
  end if;
  if public.recent_count('deals', new.device_id) >= 5 then
    raise exception 'That''s the limit for today. Try again tomorrow.';
  end if;
  new.hidden := false;
  new.likes := 0;
  new.created_at := now();
  return new;
end
$$;
drop trigger if exists deals_check on public.deals;
create trigger deals_check before insert on public.deals
  for each row execute function public.check_deal();

alter table public.deals enable row level security;
alter table public.deal_likes enable row level security;
revoke all on public.deals, public.deal_likes from anon, authenticated;
grant select (id, created_at, item, store, town, price, was_price, ends_on, photo_url, likes, hidden) on public.deals to anon, authenticated;
grant insert (item, store, town, price, was_price, ends_on, photo_url, device_id) on public.deals to anon, authenticated;
grant update (hidden), delete on public.deals to authenticated;

drop policy if exists "read live deals" on public.deals;
create policy "read live deals" on public.deals for select
  using ((not hidden and created_at > now() - interval '7 days'
          and (ends_on is null or ends_on >= (now() at time zone 'America/Detroit')::date)) or public.is_admin());
drop policy if exists "post deals" on public.deals;
create policy "post deals" on public.deals for insert with check (true);
drop policy if exists "admin edits deals" on public.deals;
create policy "admin edits deals" on public.deals for update using (public.is_admin()) with check (public.is_admin());
drop policy if exists "admin deletes deals" on public.deals;
create policy "admin deletes deals" on public.deals for delete using (public.is_admin());

-- "Still good?" thumbs up: one per device per deal; returns the new count
create or replace function public.like_deal(d uuid, dev text) returns int
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if dev is null or char_length(dev) not between 8 and 64 then raise exception 'Please refresh the page and try again.'; end if;
  if not exists (select 1 from public.deals where id = d and not hidden) then raise exception 'That deal is gone.'; end if;
  if public.is_banned(dev, null) then raise exception 'Posting is turned off for this device.'; end if;
  insert into public.deal_likes (deal_id, device_id) values (d, dev) on conflict do nothing;
  if found then update public.deals set likes = likes + 1 where id = d; end if;
  select likes into n from public.deals where id = d;
  return n;
end
$$;
revoke execute on function public.like_deal(uuid, text) from public;
grant execute on function public.like_deal(uuid, text) to anon, authenticated;

-- 7. Photo uploads: public to view, 5 MB max, pictures only, new files only
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('photos', 'photos', true, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set public = true, file_size_limit = 5242880,
  allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp'];

drop policy if exists "anyone uploads photos" on storage.objects;
create policy "anyone uploads photos" on storage.objects for insert to anon, authenticated
  with check (bucket_id = 'photos' and (storage.foldername(name))[1] = 'uploads');
drop policy if exists "admin deletes photos" on storage.objects;
create policy "admin deletes photos" on storage.objects for delete to authenticated
  using (bucket_id = 'photos' and public.is_admin());

-- 8. Kevin's starter questions and answers (labeled as Kevin's on the site)
insert into public.questions (topic, body, name, seed_key, seed_order) values ('windows', 'My door sticks at the top. What do I do?', 'Kevin', 'windows-1', 1) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Tighten the screws on the top hinge first. If a screw just spins, swap it for a 3 in. screw so it grabs the wall framing. That usually pulls the door back square.', 'Kevin', true from public.questions where seed_key = 'windows-1' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('windows', 'Cold air coming in around a window?', 'Kevin', 'windows-2', 2) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Hold your hand near it on a windy day to find the draft. Gaps between the window frame and the trim get caulk. Gaps where the window moves get weatherstripping. Rope caulk is a cheap fix to get through winter.', 'Kevin', true from public.questions where seed_key = 'windows-2' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('floors', 'How do I stop a squeaky floor?', 'Kevin', 'floors-1', 3) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Most squeaks are loose subfloor. If you can get under it from the basement, tap a thin shim with a little glue into the gap between the joist and the floor. From above, a squeak-repair kit drives a screw that snaps off below the surface.', 'Kevin', true from public.questions where seed_key = 'floors-1' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('floors', 'Vinyl plank or laminate for a basement?', 'Kevin', 'floors-2', 4) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Vinyl plank. It handles moisture much better than laminate. Check the floor is flat first, and follow the flatness spec printed on the box.', 'Kevin', true from public.questions where seed_key = 'floors-2' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('paint-drywall', 'How do I fix a nail pop?', 'Kevin', 'paint-drywall-1', 5) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Drive a drywall screw into the stud about 1 to 2 in. from the nail, then set the nail just below the surface. Cover both with joint compound, let it dry, sand, prime and paint.', 'Kevin', true from public.questions where seed_key = 'paint-drywall-1' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('paint-drywall', 'Small hole from a doorknob?', 'Kevin', 'paint-drywall-2', 6) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Stick on a self-adhesive mesh patch. Spread 2 or 3 thin coats of joint compound, each one a little wider, letting each dry. Sand smooth, then prime and paint.', 'Kevin', true from public.questions where seed_key = 'paint-drywall-2' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('paint-drywall', 'Do I need primer?', 'Kevin', 'paint-drywall-3', 7) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Yes over patches, bare drywall, stains or a big color change. Over clean painted walls in a similar color, a paint-and-primer is usually fine.', 'Kevin', true from public.questions where seed_key = 'paint-drywall-3' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('kitchen-bath', 'The caulk around my tub is moldy.', 'Kevin', 'kitchen-bath-1', 8) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Cut out all the old caulk, clean the joint and let it dry completely. Then run a new bead of 100% silicone kitchen and bath caulk. Never caulk over old caulk.', 'Kevin', true from public.questions where seed_key = 'kitchen-bath-1' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('kitchen-bath', 'A cabinet door sags or won''t close right.', 'Kevin', 'kitchen-bath-2', 9) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Most cabinet hinges have adjusting screws: one moves the door side to side, one moves it in and out. Turn them a quarter turn at a time.', 'Kevin', true from public.questions where seed_key = 'kitchen-bath-2' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('kitchen-bath', 'Water leaking under the sink?', 'Kevin', 'kitchen-bath-3', 10) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Turn off the shutoff valves under the sink and put a bucket down. Leaks and pipe work are for a licensed plumber.', 'Kevin', true from public.questions where seed_key = 'kitchen-bath-3' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('outdoor', 'Water pools by my foundation.', 'Kevin', 'outdoor-1', 11) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Make sure downspouts let out a few feet away from the house. Extensions are cheap. The dirt next to the house should slope away from the walls.', 'Kevin', true from public.questions where seed_key = 'outdoor-1' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('outdoor', 'When should I clean gutters?', 'Kevin', 'outdoor-2', 12) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Late fall after the leaves drop, and again in spring. Use a sturdy ladder and have someone hold it.', 'Kevin', true from public.questions where seed_key = 'outdoor-2' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('fences-decks', 'How often should I stain my deck?', 'Kevin', 'fences-decks-1', 13) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'When water stops beading up and soaks right in, it''s time. Clean it, let it dry, and stain on a dry day. Follow the temperature and dry time on the can.', 'Kevin', true from public.questions where seed_key = 'fences-decks-1' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('fences-decks', 'My fence post wobbles.', 'Kevin', 'fences-decks-2', 14) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Usually the post is rotted at the ground or the concrete broke loose. Text Kevin a photo and he''ll tell you if it can be braced or needs a new post.', 'Kevin', true from public.questions where seed_key = 'fences-decks-2' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('tools', 'What tools should every house have?', 'Kevin', 'tools-1', 15) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Tape measure, drill and driver, level, utility knife, hammer, screwdriver set, adjustable wrench, stud finder and a putty knife. That covers most small jobs.', 'Kevin', true from public.questions where seed_key = 'tools-1' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('tools', 'How do I find a stud?', 'Kevin', 'tools-2', 16) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Use a stud finder, or measure from a corner. Studs are usually 16 in. apart. Check with a small nail in a spot that will be covered.', 'Kevin', true from public.questions where seed_key = 'tools-2' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('contractors', 'How does this room work?', 'Kevin', 'contractors-1', 17) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Local contractors and handymen can post when they need a hand on a job or have open time. Keep it to jobs and help, no paid ads.', 'Kevin', true from public.questions where seed_key = 'contractors-1' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('contractors', 'Can someone without a license do a big job?', 'Kevin', 'contractors-2', 18) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'In Michigan, a residential job of $600 or more (labor and materials) needs a licensed residential builder. Ask to see the license.', 'Kevin', true from public.questions where seed_key = 'contractors-2' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('deals', 'Cheapest way to save on gas?', 'Kevin', 'deals-1', 19) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Meijer mPerks is free, and its points can take up to $1 off a gallon of gas at Meijer.', 'Kevin', true from public.questions where seed_key = 'deals-1' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('deals', 'How do I save on materials?', 'Kevin', 'deals-2', 20) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Buy them yourself and skip the contractor markup. Check the store''s clearance section, and ask Kevin what to get before you buy.', 'Kevin', true from public.questions where seed_key = 'deals-2' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('deals', 'Got a good local deal?', 'Kevin', 'deals-3', 21) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Share it on the Neighbor Deal Lookout: tap Share a deal above, add a photo of the shelf tag, and it goes live for your neighbors right away.', 'Kevin', true from public.questions where seed_key = 'deals-3' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('other', 'Electrical question?', 'Kevin', 'other-1', 22) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'You can reset a tripped breaker or press Reset on a GFCI outlet. If it trips again, smells hot or an outlet feels warm, turn it off and call a licensed electrician.', 'Kevin', true from public.questions where seed_key = 'other-1' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('other', 'Not sure where to ask?', 'Kevin', 'other-2', 23) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Ask here. Kevin or a neighbor will point you the right way.', 'Kevin', true from public.questions where seed_key = 'other-2' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);

-- Starter answer about sharing deals now points to the Neighbor Deal Lookout
update public.answers set body = 'Share it on the Neighbor Deal Lookout: tap Share a deal above, add a photo of the shelf tag, and it goes live for your neighbors right away.'
where is_kevin and body = 'Send it with the form below. Kevin adds good ones here so your neighbors can save too.';
