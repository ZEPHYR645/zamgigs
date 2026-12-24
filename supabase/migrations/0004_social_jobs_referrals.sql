-- ZamGigs social features, client job posts and referrals.
-- Run this once after 0003_ui_polish.sql.

-- Likes on work posts. One like per member per post.
create table if not exists public.post_likes (
  post_id uuid not null references public.posts (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

create index if not exists post_likes_user_idx on public.post_likes (user_id);

-- Comments on work posts.
create table if not exists public.post_comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.posts (id) on delete cascade,
  author_id uuid not null references public.profiles (id) on delete cascade,
  body text not null check (char_length(body) between 1 and 1000),
  created_at timestamptz not null default now()
);

create index if not exists post_comments_post_idx on public.post_comments (post_id, created_at);

-- Posts a member saves to read later.
create table if not exists public.saved_posts (
  user_id uuid not null references public.profiles (id) on delete cascade,
  post_id uuid not null references public.posts (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, post_id)
);

-- Client referrals: a client sends another client to a freelancer.
create table if not exists public.referrals (
  id uuid primary key default gen_random_uuid(),
  freelancer_id uuid not null constraint referrals_freelancer_fk references public.profiles (id) on delete cascade,
  referrer_id uuid not null constraint referrals_referrer_fk references public.profiles (id) on delete cascade,
  referred_id uuid not null constraint referrals_referred_fk references public.profiles (id) on delete cascade,
  note text not null default '' check (char_length(note) <= 300),
  created_at timestamptz not null default now(),
  constraint referrals_no_self check (referrer_id <> referred_id)
);

create index if not exists referrals_freelancer_idx on public.referrals (freelancer_id, created_at desc);

-- Job posts: clients say what work they need and pick its category.
-- Freelancers see these posts when the category matches their own category.
create table if not exists public.job_posts (
  id uuid primary key default gen_random_uuid(),
  client_id uuid not null constraint job_posts_client_fk references public.profiles (id) on delete cascade,
  title text not null check (char_length(title) between 1 and 120),
  description text not null default '' check (char_length(description) <= 2000),
  category text not null check (char_length(category) between 1 and 60),
  created_at timestamptz not null default now()
);

create index if not exists job_posts_category_idx on public.job_posts (category, created_at desc);
create index if not exists job_posts_client_idx on public.job_posts (client_id);

alter table public.post_likes enable row level security;
alter table public.post_comments enable row level security;
alter table public.saved_posts enable row level security;
alter table public.referrals enable row level security;
alter table public.job_posts enable row level security;

-- Likes: anyone can see counts, signed-in members like as themselves.
drop policy if exists "Likes are public" on public.post_likes;
create policy "Likes are public" on public.post_likes
  for select using (true);

drop policy if exists "Members like as themselves" on public.post_likes;
create policy "Members like as themselves" on public.post_likes
  for insert to authenticated with check (user_id = auth.uid());

drop policy if exists "Members remove own likes" on public.post_likes;
create policy "Members remove own likes" on public.post_likes
  for delete to authenticated using (user_id = auth.uid());

-- Comments: public to read, members write and delete their own.
drop policy if exists "Comments are public" on public.post_comments;
create policy "Comments are public" on public.post_comments
  for select using (true);

drop policy if exists "Members comment as themselves" on public.post_comments;
create policy "Members comment as themselves" on public.post_comments
  for insert to authenticated with check (author_id = auth.uid());

drop policy if exists "Authors delete own comments" on public.post_comments;
create policy "Authors delete own comments" on public.post_comments
  for delete to authenticated using (author_id = auth.uid());

-- Saved posts: private to each member.
drop policy if exists "Members read own saves" on public.saved_posts;
create policy "Members read own saves" on public.saved_posts
  for select to authenticated using (user_id = auth.uid());

drop policy if exists "Members save as themselves" on public.saved_posts;
create policy "Members save as themselves" on public.saved_posts
  for insert to authenticated with check (user_id = auth.uid());

drop policy if exists "Members remove own saves" on public.saved_posts;
create policy "Members remove own saves" on public.saved_posts
  for delete to authenticated using (user_id = auth.uid());

-- Referrals: signed-in members can read them. A client refers another client
-- to a freelancer.
drop policy if exists "Members read referrals" on public.referrals;
create policy "Members read referrals" on public.referrals
  for select to authenticated using (true);

drop policy if exists "Clients create referrals" on public.referrals;
create policy "Clients create referrals" on public.referrals
  for insert to authenticated with check (
    referrer_id = auth.uid()
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role = 'client'
    )
    and exists (
      select 1 from public.profiles p
      where p.id = referred_id and p.role = 'client'
    )
    and exists (
      select 1 from public.profiles p
      where p.id = freelancer_id and p.role = 'freelancer'
    )
  );

drop policy if exists "Referrers delete own referrals" on public.referrals;
create policy "Referrers delete own referrals" on public.referrals
  for delete to authenticated using (referrer_id = auth.uid());

-- Job posts: public to read. Clients create, edit and delete their own.
drop policy if exists "Job posts are public" on public.job_posts;
create policy "Job posts are public" on public.job_posts
  for select using (true);

drop policy if exists "Clients post jobs for themselves" on public.job_posts;
create policy "Clients post jobs for themselves" on public.job_posts
  for insert to authenticated with check (
    client_id = auth.uid()
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role = 'client'
    )
  );

drop policy if exists "Clients update own job posts" on public.job_posts;
create policy "Clients update own job posts" on public.job_posts
  for update to authenticated using (client_id = auth.uid()) with check (client_id = auth.uid());

drop policy if exists "Clients delete own job posts" on public.job_posts;
create policy "Clients delete own job posts" on public.job_posts
  for delete to authenticated using (client_id = auth.uid());

-- Table grants.
grant select on public.post_likes, public.post_comments, public.saved_posts, public.job_posts to anon, authenticated;
grant select on public.referrals to authenticated;
grant insert, delete on public.post_likes, public.saved_posts to authenticated;
grant insert, delete on public.post_comments to authenticated;
grant insert, delete on public.referrals to authenticated;
grant insert, update, delete on public.job_posts to authenticated;
