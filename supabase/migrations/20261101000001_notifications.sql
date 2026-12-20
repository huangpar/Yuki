-- Notifications: things people should hear about without having to go looking
--
-- A row is one message for one person. The API writes them (with the service
-- role) when something happens: a customer asks a provider for a job, a
-- provider accepts, a provider moves their arrival time. The app reads its
-- own rows through the API and marks them read.
--
-- Nothing here depends on email or push: it's the in-app inbox. Delivering the
-- same events by email or push later means reading this table, not changing
-- the places that create them.

create table if not exists public.notifications (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references public.profiles(id) on delete cascade,
    -- booking_requested | booking_accepted | arrival_updated
    type text not null,
    title text not null,
    body text,
    booking_id uuid references public.booking_requests(id) on delete cascade,
    -- Anything the app needs to render the message, e.g. the new arrival time.
    data jsonb not null default '{}'::jsonb,
    read_at timestamp with time zone,
    created_at timestamp with time zone not null default now()
);

create index if not exists notifications_user_index
    on public.notifications(user_id, created_at desc);
create index if not exists notifications_unread_index
    on public.notifications(user_id) where read_at is null;

-- Only the owner can see their notifications, even if someone queries the
-- table directly with a user token. The API uses the service role.
alter table public.notifications enable row level security;

drop policy if exists "Users read their own notifications" on public.notifications;
create policy "Users read their own notifications"
    on public.notifications for select
    using (auth.uid() = user_id);
