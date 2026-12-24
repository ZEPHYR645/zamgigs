-- ZamGigs database setup. Run this once in the Supabase SQL editor.

create extension if not exists "pgcrypto";

-- Profiles: one row per account (freelancer or client).
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  role text not null default 'client' check (role in ('freelancer', 'client')),
  full_name text not null default '',
  bio text not null default '',
  category text not null default '',
  portfolio_url text not null default '',
  avatar_url text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Categories: seeded list plus any category a freelancer defines.
create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default now()
);

insert into public.categories (name) values
  ('IT Expert'), ('Carpentry'), ('Art Expert'), ('Graphic Design'),
  ('Electrical'), ('Plumbing'), ('Tailoring'), ('Tutoring'),
  ('Photography'), ('Music'), ('Writing'), ('Social Media'),
  ('Agriculture'), ('Beauty and Hair'), ('Mechanic'), ('Construction'),
  ('Catering'), ('Delivery'), ('Cleaning'), ('Translation')
on conflict (name) do nothing;

-- Work posted by freelancers. Shown on the home feed.
create table if not exists public.posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles (id) on delete cascade,
  title text not null,
  description text not null default '',
  image_url text not null default '',
  category text not null default '',
  created_at timestamptz not null default now()
);

create index if not exists posts_created_at_idx on public.posts (created_at desc);
create index if not exists posts_author_idx on public.posts (author_id);

-- Keep updated_at fresh on profiles.
create or replace function public.touch_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists profiles_touch_updated_at on public.profiles;
create trigger profiles_touch_updated_at
  before update on public.profiles
  for each row execute function public.touch_updated_at();

-- Create a profile row when a user signs up.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, role, full_name)
  values (
    new.id,
    case when new.raw_user_meta_data ->> 'role' = 'freelancer' then 'freelancer' else 'client' end,
    coalesce(new.raw_user_meta_data ->> 'full_name', '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Row level security.
alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.posts enable row level security;

drop policy if exists "Profiles are public" on public.profiles;
create policy "Profiles are public" on public.profiles
  for select using (true);

drop policy if exists "Users insert own profile" on public.profiles;
create policy "Users insert own profile" on public.profiles
  for insert to authenticated with check (auth.uid() = id);

drop policy if exists "Users update own profile" on public.profiles;
create policy "Users update own profile" on public.profiles
  for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "Categories are public" on public.categories;
create policy "Categories are public" on public.categories
  for select using (true);

drop policy if exists "Signed in users add categories" on public.categories;
create policy "Signed in users add categories" on public.categories
  for insert to authenticated with check (created_by is null or created_by = auth.uid());

drop policy if exists "Posts are public" on public.posts;
create policy "Posts are public" on public.posts
  for select using (true);

drop policy if exists "Freelancers post their own work" on public.posts;
create policy "Freelancers post their own work" on public.posts
  for insert to authenticated with check (
    auth.uid() = author_id
    and exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'freelancer')
  );

drop policy if exists "Authors update own posts" on public.posts;
create policy "Authors update own posts" on public.posts
  for update to authenticated using (auth.uid() = author_id) with check (auth.uid() = author_id);

drop policy if exists "Authors delete own posts" on public.posts;
create policy "Authors delete own posts" on public.posts
  for delete to authenticated using (auth.uid() = author_id);

-- Table grants.
grant usage on schema public to anon, authenticated;
grant select on public.profiles, public.categories, public.posts to anon, authenticated;
grant insert, update on public.profiles to authenticated;
grant insert on public.categories to authenticated;
grant insert, update, delete on public.posts to authenticated;

-- Storage buckets for profile pictures and work photos.
insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true), ('works', 'works', true)
on conflict (id) do nothing;

drop policy if exists "Public read media" on storage.objects;
create policy "Public read media" on storage.objects
  for select using (bucket_id in ('avatars', 'works'));

drop policy if exists "Users upload own media" on storage.objects;
create policy "Users upload own media" on storage.objects
  for insert to authenticated with check (
    bucket_id in ('avatars', 'works')
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Users update own media" on storage.objects;
create policy "Users update own media" on storage.objects
  for update to authenticated using (
    bucket_id in ('avatars', 'works')
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Users delete own media" on storage.objects;
create policy "Users delete own media" on storage.objects
  for delete to authenticated using (
    bucket_id in ('avatars', 'works')
    and (storage.foldername(name))[1] = auth.uid()::text
  );
