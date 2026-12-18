alter table public.venues add column is_demo boolean not null default false;
-- Fictional pilot data, never presented as a real participating business.
with v as (
 insert into public.venues(name,city,category,description,address,latitude,longitude,image_url,opening_hours,is_demo)
 values
 ('Demo • Green Table','Almaty','Western','Demo restaurant for testing Savora. No real-world offer or partnership.','Demo location · central Almaty',43.2389,76.8897,'https://images.pexels.com/photos/1640774/pexels-photo-1640774.jpeg?auto=compress&cs=tinysrgb&w=1000','Demo only · 10:00–22:00',true),
 ('Demo • Morning Club','Almaty','Drinks','Demo café for testing phone sign-in, bookings and loyalty. Not a real offer.','Demo location · Almaty',43.2489,76.9297,'https://images.pexels.com/photos/312418/pexels-photo-312418.jpeg?auto=compress&cs=tinysrgb&w=1000','Demo only · 08:00–20:00',true),
 ('Demo • Golden Crust','Almaty','Bakery','Fictional bakery. Use this listing to test the app only.','Demo location · Almaty',43.2289,76.9397,'https://images.pexels.com/photos/1775043/pexels-photo-1775043.jpeg?auto=compress&cs=tinysrgb&w=1000','Demo only · 09:00–21:00',true),
 ('Demo • Sweet Spot','Astana','Dessert','Fictional dessert café for previewing Savora. No real-world redemption.','Demo location · Astana',51.1282,71.4304,'https://images.pexels.com/photos/1126359/pexels-photo-1126359.jpeg?auto=compress&cs=tinysrgb&w=1000','Demo only · 10:00–22:00',true)
 returning id,category
)
insert into public.deals(venue_id,title,terms,saving_kzt,ends_at)
select id,case when category='Drinks' then '2-for-1 coffee' when category='Bakery' then '2-for-1 pastries' when category='Dessert' then '2-for-1 desserts' else '2-for-1 main courses' end,
'DEMO ONLY. Test this flow in the app. Not redeemable at a real restaurant. In a live deal, the lower-priced item is complimentary; show staff before ordering.',2000,now()+interval '180 days' from v;
