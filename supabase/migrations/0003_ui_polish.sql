-- ZamGigs UI polish. Run this once after 0002_messaging.sql.
-- Adds photo placeholders (BlurHash) and safe retries for messages.

-- BlurHash string for the post photo. Existing posts keep an empty value.
alter table public.posts
  add column if not exists image_blurhash text not null default '';

-- Idempotency key made by the sender for each message. If a send is retried,
-- the same key cannot create a second copy of the same message.
alter table public.messages
  add column if not exists client_key text;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'messages_sender_client_key_key'
      and conrelid = 'public.messages'::regclass
  ) then
    alter table public.messages
      add constraint messages_sender_client_key_key unique (sender_id, client_key);
  end if;
end $$;
