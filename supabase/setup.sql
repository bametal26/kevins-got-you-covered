-- If Supabase asks, choose Run without RLS; this script turns RLS on itself.
-- Kevin's Got You Covered: Ask a Pro community board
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
  if public.is_banned(new.device_id, new.name) then
    raise exception 'Posting is turned off for this device.';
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
grant select (id, created_at, question_id, body, name, town, photo_url, is_kevin, hidden) on public.answers to anon, authenticated;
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
insert into public.answers (question_id, body, name, is_kevin) select id, 'Send it with the form below. Kevin adds good ones here so your neighbors can save too.', 'Kevin', true from public.questions where seed_key = 'deals-3' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('other', 'Electrical question?', 'Kevin', 'other-1', 22) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'You can reset a tripped breaker or press Reset on a GFCI outlet. If it trips again, smells hot or an outlet feels warm, turn it off and call a licensed electrician.', 'Kevin', true from public.questions where seed_key = 'other-1' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
insert into public.questions (topic, body, name, seed_key, seed_order) values ('other', 'Not sure where to ask?', 'Kevin', 'other-2', 23) on conflict (seed_key) do nothing;
insert into public.answers (question_id, body, name, is_kevin) select id, 'Ask here. Kevin or a neighbor will point you the right way.', 'Kevin', true from public.questions where seed_key = 'other-2' and not exists (select 1 from public.answers a where a.question_id = public.questions.id and a.is_kevin);
