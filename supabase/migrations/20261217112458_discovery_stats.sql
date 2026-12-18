alter table public.venues add column cuisine text, add column visits int not null default 0, add column stars int not null default 0, add column votes int not null default 0, add column added_at timestamptz default now() not null;
alter table public.bookings add column rating integer check(rating between 1 and 5);
grant update(rating) on public.bookings to authenticated;
update public.venues set cuisine=case category when 'Western' then 'Bistro, Salads, Lunch' when 'Drinks' then 'Coffee, Breakfast' when 'Bakery' then 'Bakery, Croissants' else 'Desserts, Ice Cream' end where is_demo;
with added as (
insert into public.venues(name,city,category,description,address,latitude,longitude,image_url,opening_hours,is_demo,cuisine)
select title,town,kind,'Fictional venue for the Savora preview.','Demo location · '||town,lat,lng,'https://images.pexels.com/photos/'||photo||'/pexels-photo-'||photo||'.jpeg?auto=compress&cs=tinysrgb&w=900','10:00–22:00',true,food
from (values
('Forno','Almaty','Western',43.245,76.917,2619967,'Pizza, Italian'),
('Tama Bistro','Almaty','Western',43.241,76.898,1633578,'Burgers, Grill'),
('Dolce','Almaty','Dessert',43.235,76.913,1126359,'Cakes, Dessert'),
('Miso','Almaty','Asian',43.257,76.91,1410235,'Ramen, Japanese'),
('Alba','Almaty','Drinks',43.234,76.924,302899,'Espresso, Coffee'),
('Verona','Almaty','Western',43.251,76.94,1437267,'Pasta, Italian'),
('Oven Club','Almaty','Bakery',43.26,76.932,205961,'Bread, Brunch'),
('North Slice','Astana','Western',51.125,71.418,315755,'Pizza, Italian'),
('Bloom','Astana','Drinks',51.134,71.425,302899,'Coffee, Brunch')) t(title,town,kind,lat,lng,photo,food)
returning *)
insert into public.deals(venue_id,title,terms,saving_kzt,ends_at)
select id,'2-for-1 '||lower(split_part(cuisine,',',1)),'Order two items. The cheaper one is free. Dine in only.',2200,now()+interval '180 days' from added;
insert into public.deals(venue_id,title,terms,saving_kzt,ends_at)
select id,'1,500 ₸ off','Spend at least 8,000 ₸. Cannot be combined with other deals.',1500,now()+interval '180 days' from public.venues where is_demo and category='Western';
-- Keep individual ratings private. Only the trigger can change public aggregates.
drop trigger booking_transition on public.bookings;
create trigger booking_transition before update of status on public.bookings for each row execute function public.validate_booking_transition();
create function private.record_visit() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is distinct from old.user_id then raise exception 'Wrong account'; end if;
 if new.rating is distinct from old.rating then
  if old.status <> 'redeemed' or old.rating is not null then raise exception 'Rate a redeemed booking once'; end if;
  update public.venues set stars=stars+new.rating,votes=votes+1 where id=(select venue_id from public.deals where id=old.deal_id);
 elsif old.status='booked' and new.status='redeemed' then
  update public.venues set visits=visits+1 where id=(select venue_id from public.deals where id=old.deal_id);
 end if;
 return new;
end $$;
revoke all on function private.record_visit() from public,anon,authenticated;
create trigger record_visit after update on public.bookings for each row execute function private.record_visit();
