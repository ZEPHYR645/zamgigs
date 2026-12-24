-- ZamGigs instant messaging. Run this once in the Supabase SQL editor
-- (after 0001_init.sql).

-- One row per chat between two members. user_a and user_b are sorted so a pair
-- can only have one conversation.
create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  user_a uuid not null references public.profiles (id) on delete cascade,
  user_b uuid not null references public.profiles (id) on delete cascade,
  last_message text not null default '',
  last_message_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  constraint conversations_pair_order check (user_a < user_b),
  constraint conversations_unique_pair unique (user_a, user_b)
);

create index if not exists conversations_user_a_idx on public.conversations (user_a);
create index if not exists conversations_user_b_idx on public.conversations (user_b);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations (id) on delete cascade,
  sender_id uuid not null references public.profiles (id) on delete cascade,
  body text not null check (char_length(body) between 1 and 4000),
  created_at timestamptz not null default now(),
  read_at timestamptz
);

create index if not exists messages_conversation_idx on public.messages (conversation_id, created_at);

-- Keep the conversation preview in sync when a message arrives.
create or replace function public.handle_new_message()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  update public.conversations
  set last_message = left(new.body, 140), last_message_at = new.created_at
  where id = new.conversation_id;
  return new;
end;
$$;

drop trigger if exists on_message_created on public.messages;
create trigger on_message_created
  after insert on public.messages
  for each row execute function public.handle_new_message();

-- Row level security: only the two people in a chat can see it.
alter table public.conversations enable row level security;
alter table public.messages enable row level security;

drop policy if exists "Participants read conversation" on public.conversations;
create policy "Participants read conversation" on public.conversations
  for select to authenticated using (auth.uid() in (user_a, user_b));

drop policy if exists "Users start own conversation" on public.conversations;
create policy "Users start own conversation" on public.conversations
  for insert to authenticated with check (auth.uid() in (user_a, user_b));

drop policy if exists "Participants read messages" on public.messages;
create policy "Participants read messages" on public.messages
  for select to authenticated using (
    exists (
      select 1 from public.conversations c
      where c.id = messages.conversation_id and auth.uid() in (c.user_a, c.user_b)
    )
  );

drop policy if exists "Users send messages in own conversations" on public.messages;
create policy "Users send messages in own conversations" on public.messages
  for insert to authenticated with check (
    sender_id = auth.uid()
    and exists (
      select 1 from public.conversations c
      where c.id = messages.conversation_id and auth.uid() in (c.user_a, c.user_b)
    )
  );

drop policy if exists "Participants mark messages read" on public.messages;
create policy "Participants mark messages read" on public.messages
  for update to authenticated
  using (
    exists (
      select 1 from public.conversations c
      where c.id = messages.conversation_id and auth.uid() in (c.user_a, c.user_b)
    )
  )
  with check (
    exists (
      select 1 from public.conversations c
      where c.id = messages.conversation_id and auth.uid() in (c.user_a, c.user_b)
    )
  );

-- Table grants.
grant select, insert on public.conversations to authenticated;
grant select, insert, update on public.messages to authenticated;

-- Live updates for chat and unread counts.
alter table public.messages replica identity full;

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'conversations'
  ) then
    alter publication supabase_realtime add table public.conversations;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'messages'
  ) then
    alter publication supabase_realtime add table public.messages;
  end if;
end $$;
