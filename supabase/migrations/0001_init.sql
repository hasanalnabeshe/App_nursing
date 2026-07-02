-- =============================================================================
-- NursingHub — initial schema, RLS policies, triggers and storage buckets
-- Run with the Supabase CLI: `supabase db push` (or paste into the SQL editor)
-- =============================================================================

create extension if not exists "pgcrypto";

-- =============================================================================
-- 1. TABLES
-- =============================================================================

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null,
  username text unique,
  avatar_url text,
  bio text,
  university text,
  study_year smallint,
  country text,
  locale text not null default 'de' check (locale in ('de', 'en', 'ar')),
  role text not null default 'student' check (role in ('student', 'moderator', 'admin')),
  points integer not null default 0,
  level integer not null default 1,
  is_banned boolean not null default false,
  ban_reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  icon_key text not null default 'general',
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);

create table public.tags (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  created_at timestamptz not null default now()
);

create table public.questions (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles (id) on delete cascade,
  category_id uuid references public.categories (id) on delete set null,
  title text not null check (char_length(title) between 5 and 200),
  body text not null check (char_length(body) between 1 and 8000),
  language text not null default 'de' check (language in ('de', 'en', 'ar')),
  views_count integer not null default 0,
  answers_count integer not null default 0,
  votes_count integer not null default 0,
  best_answer_id uuid,
  is_locked boolean not null default false,
  is_deleted boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.answers (
  id uuid primary key default gen_random_uuid(),
  question_id uuid not null references public.questions (id) on delete cascade,
  author_id uuid not null references public.profiles (id) on delete cascade,
  body text not null check (char_length(body) between 1 and 8000),
  votes_count integer not null default 0,
  is_best boolean not null default false,
  is_deleted boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.questions
  add constraint questions_best_answer_fk
  foreign key (best_answer_id) references public.answers (id) on delete set null;

create table public.question_tags (
  question_id uuid not null references public.questions (id) on delete cascade,
  tag_id uuid not null references public.tags (id) on delete cascade,
  primary key (question_id, tag_id)
);

-- Attachments use a direct foreign key (rather than a polymorphic
-- target_type/target_id pair) so PostgREST can embed them in a single
-- `questions.select('*, question_attachments(*)')` query.
create table public.question_attachments (
  id uuid primary key default gen_random_uuid(),
  question_id uuid not null references public.questions (id) on delete cascade,
  owner_id uuid not null references public.profiles (id) on delete cascade,
  file_url text not null,
  file_name text not null,
  file_type text not null check (file_type in ('image', 'pdf')),
  created_at timestamptz not null default now()
);

create table public.comments (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles (id) on delete cascade,
  target_type text not null check (target_type in ('question', 'answer')),
  target_id uuid not null,
  body text not null check (char_length(body) between 1 and 2000),
  is_deleted boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.votes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  target_type text not null check (target_type in ('question', 'answer')),
  target_id uuid not null,
  value smallint not null check (value in (-1, 1)),
  created_at timestamptz not null default now(),
  unique (user_id, target_type, target_id)
);

create table public.follows (
  follower_id uuid not null references public.profiles (id) on delete cascade,
  following_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (follower_id, following_id),
  check (follower_id <> following_id)
);

create table public.saved_posts (
  user_id uuid not null references public.profiles (id) on delete cascade,
  question_id uuid not null references public.questions (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, question_id)
);

create table public.conversations (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  last_message_at timestamptz not null default now()
);

create table public.conversation_participants (
  conversation_id uuid not null references public.conversations (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  last_read_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  primary key (conversation_id, user_id)
);

create table public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations (id) on delete cascade,
  sender_id uuid not null references public.profiles (id) on delete cascade,
  body text,
  attachment_url text,
  attachment_type text check (attachment_type in ('image', 'file')),
  is_deleted boolean not null default false,
  created_at timestamptz not null default now(),
  check (body is not null or attachment_url is not null)
);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  actor_id uuid references public.profiles (id) on delete set null,
  type text not null check (type in (
    'new_answer', 'new_message', 'post_liked', 'comment_reply',
    'best_answer_selected', 'new_follower', 'broadcast'
  )),
  target_type text,
  target_id uuid,
  title text,
  body text,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.badges (
  id uuid primary key default gen_random_uuid(),
  key text not null unique,
  icon_key text not null default 'badge',
  points_threshold integer,
  created_at timestamptz not null default now()
);

create table public.user_badges (
  user_id uuid not null references public.profiles (id) on delete cascade,
  badge_id uuid not null references public.badges (id) on delete cascade,
  awarded_at timestamptz not null default now(),
  primary key (user_id, badge_id)
);

create table public.points_transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  delta integer not null,
  reason text not null,
  ref_type text,
  ref_id uuid,
  created_at timestamptz not null default now()
);

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles (id) on delete cascade,
  target_type text not null check (target_type in ('question', 'answer', 'comment', 'user')),
  target_id uuid not null,
  reason text not null check (char_length(reason) between 1 and 1000),
  status text not null default 'pending' check (status in ('pending', 'reviewed', 'dismissed', 'action_taken')),
  reviewed_by uuid references public.profiles (id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);

-- =============================================================================
-- 2. INDEXES
-- =============================================================================

create index questions_category_idx on public.questions (category_id);
create index questions_author_idx on public.questions (author_id);
create index questions_created_idx on public.questions (created_at desc);
create index questions_views_idx on public.questions (views_count desc);
create index questions_votes_idx on public.questions (votes_count desc);
create index questions_language_idx on public.questions (language);
create index questions_title_trgm_idx on public.questions using gin (to_tsvector('simple', title || ' ' || body));

create index answers_question_idx on public.answers (question_id);
create index answers_author_idx on public.answers (author_id);

create index comments_target_idx on public.comments (target_type, target_id);
create index votes_target_idx on public.votes (target_type, target_id);
create index question_attachments_question_idx on public.question_attachments (question_id);

create index messages_conversation_idx on public.messages (conversation_id, created_at desc);
create index notifications_user_idx on public.notifications (user_id, created_at desc);
create index notifications_unread_idx on public.notifications (user_id) where is_read = false;

create index follows_following_idx on public.follows (following_id);
create index question_tags_tag_idx on public.question_tags (tag_id);

-- =============================================================================
-- 3. HELPER FUNCTIONS
-- =============================================================================

create or replace function public.is_staff(p_uid uuid default auth.uid())
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = p_uid and role in ('admin', 'moderator')
  );
$$;

create or replace function public.is_admin(p_uid uuid default auth.uid())
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles where id = p_uid and role = 'admin'
  );
$$;

create or replace function public.is_conversation_participant(p_conversation_id uuid, p_uid uuid default auth.uid())
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.conversation_participants
    where conversation_id = p_conversation_id and user_id = p_uid
  );
$$;

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create or replace function public.add_points(
  p_user_id uuid, p_delta int, p_reason text,
  p_ref_type text default null, p_ref_id uuid default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if p_delta = 0 then
    return;
  end if;

  insert into public.points_transactions (user_id, delta, reason, ref_type, ref_id)
  values (p_user_id, p_delta, p_reason, p_ref_type, p_ref_id);

  update public.profiles
  set points = greatest(0, points + p_delta),
      level = greatest(1, floor(greatest(0, points + p_delta) / 100.0)::int + 1)
  where id = p_user_id;

  perform public.check_and_award_badges(p_user_id);
end;
$$;

create or replace function public.check_and_award_badges(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_points int;
begin
  select points into v_points from public.profiles where id = p_user_id;

  insert into public.user_badges (user_id, badge_id)
  select p_user_id, b.id
  from public.badges b
  where b.points_threshold is not null
    and v_points >= b.points_threshold
    and not exists (
      select 1 from public.user_badges ub
      where ub.user_id = p_user_id and ub.badge_id = b.id
    )
  on conflict do nothing;
end;
$$;

create or replace function public.award_badge(p_user_id uuid, p_badge_key text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_badge_id uuid;
begin
  select id into v_badge_id from public.badges where key = p_badge_key;
  if v_badge_id is not null then
    insert into public.user_badges (user_id, badge_id)
    values (p_user_id, v_badge_id)
    on conflict do nothing;
  end if;
end;
$$;

-- =============================================================================
-- 4. AUTH -> PROFILE SYNC
-- =============================================================================

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, display_name, avatar_url, locale)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'display_name', split_part(new.email, '@', 1)),
    new.raw_user_meta_data ->> 'avatar_url',
    coalesce(new.raw_user_meta_data ->> 'locale', 'de')
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Prevent non-staff users from escalating their own privileges via a
-- profile update (role, points, level, ban status are otherwise only
-- mutated by SECURITY DEFINER functions/triggers).
create or replace function public.enforce_profile_update_restrictions()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_admin(auth.uid()) then
    new.role := old.role;
    new.points := old.points;
    new.level := old.level;
    new.is_banned := old.is_banned;
    new.ban_reason := old.ban_reason;
  end if;
  new.updated_at := now();
  return new;
end;
$$;

create trigger profiles_before_update
  before update on public.profiles
  for each row execute function public.enforce_profile_update_restrictions();

-- =============================================================================
-- 5. QUESTIONS / ANSWERS / COMMENTS SIDE EFFECTS
-- =============================================================================

create trigger questions_set_updated_at
  before update on public.questions
  for each row execute function public.set_updated_at();

create trigger answers_set_updated_at
  before update on public.answers
  for each row execute function public.set_updated_at();

create trigger comments_set_updated_at
  before update on public.comments
  for each row execute function public.set_updated_at();

create or replace function public.handle_new_question()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  perform public.add_points(new.author_id, 2, 'question_created', 'question', new.id);
  return new;
end;
$$;

create trigger questions_after_insert
  after insert on public.questions
  for each row execute function public.handle_new_question();

create or replace function public.handle_new_answer()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_question_author uuid;
begin
  update public.questions
  set answers_count = answers_count + 1
  where id = new.question_id
  returning author_id into v_question_author;

  perform public.add_points(new.author_id, 5, 'answer_created', 'answer', new.id);

  if v_question_author is not null and v_question_author <> new.author_id then
    insert into public.notifications (user_id, actor_id, type, target_type, target_id)
    values (v_question_author, new.author_id, 'new_answer', 'question', new.question_id);
  end if;

  return new;
end;
$$;

create trigger answers_after_insert
  after insert on public.answers
  for each row execute function public.handle_new_answer();

create or replace function public.handle_answer_deleted()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if old.is_deleted = false then
    update public.questions
    set answers_count = greatest(0, answers_count - 1)
    where id = old.question_id;
  end if;
  return old;
end;
$$;

create trigger answers_after_delete
  after delete on public.answers
  for each row execute function public.handle_answer_deleted();

create or replace function public.handle_new_comment()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_owner uuid;
begin
  if new.target_type = 'question' then
    select author_id into v_owner from public.questions where id = new.target_id;
  else
    select author_id into v_owner from public.answers where id = new.target_id;
  end if;

  if v_owner is not null and v_owner <> new.author_id then
    insert into public.notifications (user_id, actor_id, type, target_type, target_id)
    values (v_owner, new.author_id, 'comment_reply', new.target_type, new.target_id);
  end if;

  return new;
end;
$$;

create trigger comments_after_insert
  after insert on public.comments
  for each row execute function public.handle_new_comment();

-- Best-answer selection is done through this RPC so we can enforce that
-- only the question's author (or staff) can award it, and keep the
-- points/notification side effects in one transactional place.
create or replace function public.select_best_answer(p_question_id uuid, p_answer_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_question_author uuid;
  v_answer_question uuid;
  v_answer_author uuid;
begin
  select author_id into v_question_author from public.questions where id = p_question_id;
  select question_id, author_id into v_answer_question, v_answer_author
    from public.answers where id = p_answer_id;

  if v_question_author is null or v_answer_question is null then
    raise exception 'Question or answer not found';
  end if;
  if v_answer_question <> p_question_id then
    raise exception 'Answer does not belong to this question';
  end if;
  if auth.uid() <> v_question_author and not public.is_staff(auth.uid()) then
    raise exception 'Only the question author can select the best answer';
  end if;

  update public.answers set is_best = false
  where question_id = p_question_id and is_best = true;

  update public.answers set is_best = true where id = p_answer_id;
  update public.questions set best_answer_id = p_answer_id where id = p_question_id;

  perform public.add_points(v_answer_author, 15, 'best_answer_selected', 'answer', p_answer_id);

  insert into public.notifications (user_id, actor_id, type, target_type, target_id)
  values (v_answer_author, v_question_author, 'best_answer_selected', 'answer', p_answer_id);
end;
$$;

create or replace function public.increment_question_views(p_question_id uuid)
returns void
language sql
security definer
set search_path = public
as $$
  update public.questions set views_count = views_count + 1 where id = p_question_id;
$$;

-- =============================================================================
-- 6. VOTES
-- =============================================================================

create or replace function public.points_for_vote(p_value smallint)
returns int
language sql
immutable
as $$
  select case when p_value > 0 then 2 when p_value < 0 then -1 else 0 end;
$$;

create or replace function public.target_author(p_target_type text, p_target_id uuid)
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select case
    when p_target_type = 'question' then (select author_id from public.questions where id = p_target_id)
    else (select author_id from public.answers where id = p_target_id)
  end;
$$;

create or replace function public.handle_vote_change()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_author uuid;
  v_delta int;
begin
  if tg_op = 'INSERT' then
    v_author := public.target_author(new.target_type, new.target_id);
    if v_author = new.user_id then
      raise exception 'You cannot vote on your own post';
    end if;
    if new.target_type = 'question' then
      update public.questions set votes_count = votes_count + new.value where id = new.target_id;
    else
      update public.answers set votes_count = votes_count + new.value where id = new.target_id;
    end if;
    if v_author is not null then
      perform public.add_points(v_author, public.points_for_vote(new.value), 'vote_received', new.target_type, new.target_id);
      if new.value > 0 then
        insert into public.notifications (user_id, actor_id, type, target_type, target_id)
        values (v_author, new.user_id, 'post_liked', new.target_type, new.target_id);
      end if;
    end if;
    return new;
  elsif tg_op = 'UPDATE' then
    v_delta := new.value - old.value;
    if v_delta <> 0 then
      if new.target_type = 'question' then
        update public.questions set votes_count = votes_count + v_delta where id = new.target_id;
      else
        update public.answers set votes_count = votes_count + v_delta where id = new.target_id;
      end if;
      v_author := public.target_author(new.target_type, new.target_id);
      if v_author is not null then
        perform public.add_points(
          v_author,
          public.points_for_vote(new.value) - public.points_for_vote(old.value),
          'vote_updated', new.target_type, new.target_id
        );
      end if;
    end if;
    return new;
  elsif tg_op = 'DELETE' then
    if old.target_type = 'question' then
      update public.questions set votes_count = votes_count - old.value where id = old.target_id;
    else
      update public.answers set votes_count = votes_count - old.value where id = old.target_id;
    end if;
    v_author := public.target_author(old.target_type, old.target_id);
    if v_author is not null then
      perform public.add_points(v_author, -public.points_for_vote(old.value), 'vote_removed', old.target_type, old.target_id);
    end if;
    return old;
  end if;
  return null;
end;
$$;

create trigger votes_after_change
  after insert or update or delete on public.votes
  for each row execute function public.handle_vote_change();

-- =============================================================================
-- 7. FOLLOWS
-- =============================================================================

create or replace function public.handle_new_follow()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.notifications (user_id, actor_id, type)
  values (new.following_id, new.follower_id, 'new_follower');
  return new;
end;
$$;

create trigger follows_after_insert
  after insert on public.follows
  for each row execute function public.handle_new_follow();

-- =============================================================================
-- 8. MESSAGING
-- =============================================================================

create or replace function public.handle_new_message()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.conversations set last_message_at = new.created_at where id = new.conversation_id;

  insert into public.notifications (user_id, actor_id, type, target_type, target_id)
  select cp.user_id, new.sender_id, 'new_message', 'conversation', new.conversation_id
  from public.conversation_participants cp
  where cp.conversation_id = new.conversation_id and cp.user_id <> new.sender_id;

  return new;
end;
$$;

create trigger messages_after_insert
  after insert on public.messages
  for each row execute function public.handle_new_message();

-- Finds (or creates) the 1:1 conversation between two users.
create or replace function public.get_or_create_direct_conversation(p_other_user uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_conversation_id uuid;
begin
  select cp1.conversation_id into v_conversation_id
  from public.conversation_participants cp1
  join public.conversation_participants cp2
    on cp1.conversation_id = cp2.conversation_id
  where cp1.user_id = auth.uid() and cp2.user_id = p_other_user
  group by cp1.conversation_id
  having count(*) filter (where true) = 2
  limit 1;

  if v_conversation_id is not null then
    return v_conversation_id;
  end if;

  insert into public.conversations default values returning id into v_conversation_id;
  insert into public.conversation_participants (conversation_id, user_id)
  values (v_conversation_id, auth.uid()), (v_conversation_id, p_other_user);

  return v_conversation_id;
end;
$$;

-- =============================================================================
-- 9. ROW LEVEL SECURITY
-- =============================================================================

alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.tags enable row level security;
alter table public.questions enable row level security;
alter table public.answers enable row level security;
alter table public.question_tags enable row level security;
alter table public.question_attachments enable row level security;
alter table public.comments enable row level security;
alter table public.votes enable row level security;
alter table public.follows enable row level security;
alter table public.saved_posts enable row level security;
alter table public.conversations enable row level security;
alter table public.conversation_participants enable row level security;
alter table public.messages enable row level security;
alter table public.notifications enable row level security;
alter table public.badges enable row level security;
alter table public.user_badges enable row level security;
alter table public.points_transactions enable row level security;
alter table public.reports enable row level security;

-- profiles
create policy "profiles_select_all" on public.profiles for select using (true);
create policy "profiles_update_own" on public.profiles for update using (auth.uid() = id or public.is_admin());
create policy "profiles_insert_service" on public.profiles for insert with check (auth.uid() = id);

-- categories / tags / badges (public read, staff-managed)
create policy "categories_select_all" on public.categories for select using (true);
create policy "categories_write_staff" on public.categories for all using (public.is_staff()) with check (public.is_staff());

create policy "tags_select_all" on public.tags for select using (true);
create policy "tags_insert_authenticated" on public.tags for insert with check (auth.uid() is not null);

create policy "badges_select_all" on public.badges for select using (true);
create policy "badges_write_staff" on public.badges for all using (public.is_staff()) with check (public.is_staff());

-- questions
create policy "questions_select" on public.questions
  for select using (not is_deleted or public.is_staff() or auth.uid() = author_id);
create policy "questions_insert_own" on public.questions
  for insert with check (
    auth.uid() = author_id
    and not exists (select 1 from public.profiles where id = auth.uid() and is_banned)
  );
create policy "questions_update_own_or_staff" on public.questions
  for update using (auth.uid() = author_id or public.is_staff());
create policy "questions_delete_own_or_staff" on public.questions
  for delete using (auth.uid() = author_id or public.is_staff());

-- answers
create policy "answers_select" on public.answers
  for select using (not is_deleted or public.is_staff() or auth.uid() = author_id);
create policy "answers_insert_own" on public.answers
  for insert with check (
    auth.uid() = author_id
    and not exists (select 1 from public.profiles where id = auth.uid() and is_banned)
    and not exists (select 1 from public.questions where id = question_id and is_locked)
  );
create policy "answers_update_own_or_staff" on public.answers
  for update using (auth.uid() = author_id or public.is_staff());
create policy "answers_delete_own_or_staff" on public.answers
  for delete using (auth.uid() = author_id or public.is_staff());

-- question_tags
create policy "question_tags_select_all" on public.question_tags for select using (true);
create policy "question_tags_write_owner" on public.question_tags
  for all using (
    exists (select 1 from public.questions q where q.id = question_id and (q.author_id = auth.uid() or public.is_staff()))
  )
  with check (
    exists (select 1 from public.questions q where q.id = question_id and (q.author_id = auth.uid() or public.is_staff()))
  );

-- question_attachments
create policy "question_attachments_select_all" on public.question_attachments for select using (true);
create policy "question_attachments_insert_own" on public.question_attachments
  for insert with check (
    auth.uid() = owner_id
    and exists (select 1 from public.questions q where q.id = question_id and q.author_id = auth.uid())
  );
create policy "question_attachments_delete_own_or_staff" on public.question_attachments
  for delete using (auth.uid() = owner_id or public.is_staff());

-- comments
create policy "comments_select" on public.comments
  for select using (not is_deleted or public.is_staff() or auth.uid() = author_id);
create policy "comments_insert_own" on public.comments
  for insert with check (
    auth.uid() = author_id
    and not exists (select 1 from public.profiles where id = auth.uid() and is_banned)
  );
create policy "comments_update_own_or_staff" on public.comments
  for update using (auth.uid() = author_id or public.is_staff());
create policy "comments_delete_own_or_staff" on public.comments
  for delete using (auth.uid() = author_id or public.is_staff());

-- votes
create policy "votes_select_own_or_staff" on public.votes
  for select using (auth.uid() = user_id or public.is_staff());
create policy "votes_insert_own" on public.votes for insert with check (auth.uid() = user_id);
create policy "votes_update_own" on public.votes for update using (auth.uid() = user_id);
create policy "votes_delete_own" on public.votes for delete using (auth.uid() = user_id);

-- follows
create policy "follows_select_all" on public.follows for select using (true);
create policy "follows_insert_own" on public.follows for insert with check (auth.uid() = follower_id);
create policy "follows_delete_own" on public.follows for delete using (auth.uid() = follower_id);

-- saved_posts
create policy "saved_posts_select_own" on public.saved_posts for select using (auth.uid() = user_id);
create policy "saved_posts_insert_own" on public.saved_posts for insert with check (auth.uid() = user_id);
create policy "saved_posts_delete_own" on public.saved_posts for delete using (auth.uid() = user_id);

-- conversations / participants / messages
create policy "conversations_select_participant" on public.conversations
  for select using (public.is_conversation_participant(id));
create policy "conversations_insert_authenticated" on public.conversations
  for insert with check (auth.uid() is not null);

create policy "participants_select_own_conversations" on public.conversation_participants
  for select using (public.is_conversation_participant(conversation_id));
create policy "participants_insert_self" on public.conversation_participants
  for insert with check (auth.uid() = user_id or public.is_conversation_participant(conversation_id));
create policy "participants_update_own" on public.conversation_participants
  for update using (auth.uid() = user_id);

create policy "messages_select_participant" on public.messages
  for select using (public.is_conversation_participant(conversation_id));
create policy "messages_insert_participant" on public.messages
  for insert with check (
    auth.uid() = sender_id
    and public.is_conversation_participant(conversation_id)
    and not exists (select 1 from public.profiles where id = auth.uid() and is_banned)
  );
create policy "messages_update_own" on public.messages
  for update using (auth.uid() = sender_id);

-- notifications
create policy "notifications_select_own" on public.notifications for select using (auth.uid() = user_id);
create policy "notifications_update_own" on public.notifications for update using (auth.uid() = user_id);
create policy "notifications_insert_staff" on public.notifications for insert with check (public.is_staff());

-- user_badges
create policy "user_badges_select_all" on public.user_badges for select using (true);

-- points_transactions
create policy "points_select_own_or_staff" on public.points_transactions
  for select using (auth.uid() = user_id or public.is_staff());

-- reports
create policy "reports_select_own_or_staff" on public.reports
  for select using (auth.uid() = reporter_id or public.is_staff());
create policy "reports_insert_own" on public.reports for insert with check (auth.uid() = reporter_id);
create policy "reports_update_staff" on public.reports for update using (public.is_staff());

-- =============================================================================
-- 10. STORAGE BUCKETS
-- =============================================================================

insert into storage.buckets (id, name, public)
values
  ('avatars', 'avatars', true),
  ('attachments', 'attachments', true),
  ('chat-media', 'chat-media', false)
on conflict (id) do nothing;

create policy "avatar_public_read" on storage.objects
  for select using (bucket_id = 'avatars');
create policy "avatar_owner_write" on storage.objects
  for insert with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "avatar_owner_update" on storage.objects
  for update using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "avatar_owner_delete" on storage.objects
  for delete using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "attachment_public_read" on storage.objects
  for select using (bucket_id = 'attachments');
create policy "attachment_owner_write" on storage.objects
  for insert with check (bucket_id = 'attachments' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "attachment_owner_delete" on storage.objects
  for delete using (bucket_id = 'attachments' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "chat_media_participant_read" on storage.objects
  for select using (
    bucket_id = 'chat-media'
    and public.is_conversation_participant(((storage.foldername(name))[1])::uuid)
  );
create policy "chat_media_participant_write" on storage.objects
  for insert with check (
    bucket_id = 'chat-media'
    and public.is_conversation_participant(((storage.foldername(name))[1])::uuid)
  );

-- =============================================================================
-- 11. REALTIME
-- =============================================================================

alter publication supabase_realtime add table public.messages;
alter publication supabase_realtime add table public.notifications;
alter publication supabase_realtime add table public.conversation_participants;
alter publication supabase_realtime add table public.answers;
alter publication supabase_realtime add table public.comments;
