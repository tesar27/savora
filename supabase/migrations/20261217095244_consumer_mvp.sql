create table public.venues (
 id uuid primary key default gen_random_uuid(), name text not null, city text not null,
 category text not null, description text not null, address text not null,
 latitude double precision not null, longitude double precision not null,
 image_url text not null, opening_hours text not null, active boolean not null default true
);
create table public.deals (
 id uuid primary key default gen_random_uuid(), venue_id uuid not null references public.venues(id),
 title text not null, terms text not null, saving_kzt integer not null check(saving_kzt > 0),
 starts_at timestamptz not null default now(), ends_at timestamptz not null,
 active boolean not null default true, check(ends_at > starts_at)
);
create table public.profiles (
 user_id uuid primary key references auth.users(id) on delete cascade,
 display_name text not null default '', city text not null default 'Almaty'
);
create table public.favorites (
 user_id uuid not null references auth.users(id) on delete cascade,
 venue_id uuid not null references public.venues(id) on delete cascade,
 primary key(user_id,venue_id)
);
create table public.bookings (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 deal_id uuid not null references public.deals(id), slot_at timestamptz not null,
 status text not null default 'booked' check(status in ('booked','cancelled','redeemed')),
 created_at timestamptz not null default now(), redeemed_at timestamptz,
 redemption_code uuid not null default gen_random_uuid()
);
create unique index one_live_booking on public.bookings(user_id,deal_id) where status = 'booked';
create index bookings_user on public.bookings(user_id);
create index deals_venue on public.deals(venue_id);
create index favorites_venue on public.favorites(venue_id);
create table public.memberships (
 user_id uuid primary key references auth.users(id) on delete cascade,
 status text not null check(status in ('active','cancelled')), expires_at timestamptz not null
);
alter table public.venues enable row level security;
alter table public.deals enable row level security;
alter table public.profiles enable row level security;
alter table public.favorites enable row level security;
alter table public.bookings enable row level security;
alter table public.memberships enable row level security;
create policy venue_read on public.venues for select to anon,authenticated using(active);
create policy deal_read on public.deals for select to anon,authenticated using(active and exists(select 1 from public.venues v where v.id=venue_id and v.active));
create policy profile_read on public.profiles for select to authenticated using((select auth.uid())=user_id);
create policy profile_insert on public.profiles for insert to authenticated with check((select auth.uid())=user_id);
create policy profile_update on public.profiles for update to authenticated using((select auth.uid())=user_id) with check((select auth.uid())=user_id);
create policy favorites_read on public.favorites for select to authenticated using((select auth.uid())=user_id);
create policy favorites_insert on public.favorites for insert to authenticated with check((select auth.uid())=user_id);
create policy favorites_delete on public.favorites for delete to authenticated using((select auth.uid())=user_id);
create policy booking_read on public.bookings for select to authenticated using((select auth.uid())=user_id);
create policy booking_insert on public.bookings for insert to authenticated with check(
 (select auth.uid())=user_id and status='booked' and redeemed_at is null
 and slot_at between now() and now()+interval '7 days'
 and exists(select 1 from public.deals d join public.venues v on v.id=d.venue_id where d.id=deal_id and d.active and v.active and slot_at between d.starts_at and d.ends_at)
);
create policy booking_update on public.bookings for update to authenticated using((select auth.uid())=user_id) with check((select auth.uid())=user_id);
create policy membership_read on public.memberships for select to authenticated using((select auth.uid())=user_id);
-- Column grants stop clients rewriting ownership, deal, slot, and codes.
grant select on public.venues,public.deals to anon,authenticated;
grant select,insert,update on public.profiles to authenticated;
grant select,insert,delete on public.favorites to authenticated;
grant select,insert on public.bookings to authenticated;
revoke update on public.bookings from authenticated;
grant update(status) on public.bookings to authenticated;
grant select on public.memberships to authenticated;
create function public.validate_booking_transition() returns trigger language plpgsql set search_path = '' as $$
begin
 if old.status <> 'booked' or new.status not in ('cancelled','redeemed') then
  raise exception 'This booking can no longer be changed';
 end if;
 if new.status='redeemed' then
  if now() < old.slot_at - interval '15 minutes' or now() > old.slot_at + interval '1 hour' then
   raise exception 'Redeem within your booked time slot';
  end if;
  if exists(select 1 from public.bookings b where b.user_id=old.user_id and b.deal_id=old.deal_id and b.status='redeemed' and b.redeemed_at > now()-interval '30 days') then
   raise exception 'This deal is available once every 30 days';
  end if;
  new.redeemed_at := now();
 end if;
 return new;
end $$;
create trigger booking_transition before update on public.bookings for each row execute function public.validate_booking_transition();
-- Pilot is free; no client can grant itself paid membership. Paid gating needs verified billing webhooks.
revoke insert on public.bookings from authenticated;
grant insert(user_id,deal_id,slot_at) on public.bookings to authenticated;
