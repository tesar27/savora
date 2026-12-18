begin;
insert into auth.users(id,aud,role) values
 ('00000000-0000-4000-8000-000000000001','authenticated','authenticated'),
 ('00000000-0000-4000-8000-000000000002','authenticated','authenticated');
insert into public.venues(id,name,city,category,description,address,latitude,longitude,image_url,opening_hours)
values('00000000-0000-4000-8000-000000000003','Test','Almaty','Drinks','Test','Test',43,76,'https://example.com/test.jpg','Test');
insert into public.deals(id,venue_id,title,terms,saving_kzt,ends_at)
values('00000000-0000-4000-8000-000000000004','00000000-0000-4000-8000-000000000003','Test','Test',100,now()+interval '10 days');
insert into private.loyalty_codes(code,venue_id) values('00000000-0000-4000-8000-000000000005','00000000-0000-4000-8000-000000000003');
set local role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-4000-8000-000000000001',true);
do $$
begin
 insert into public.favorites values('00000000-0000-4000-8000-000000000001','00000000-0000-4000-8000-000000000003');
 begin
  insert into public.favorites values('00000000-0000-4000-8000-000000000002','00000000-0000-4000-8000-000000000003');
  raise exception 'FAIL: foreign favorite allowed';
 exception when insufficient_privilege then null; end;
 begin
  insert into public.memberships values('00000000-0000-4000-8000-000000000001','active',now()+interval '1 year');
  raise exception 'FAIL: self-issued membership allowed';
 exception when insufficient_privilege then null; end;
 begin
  insert into public.bookings(user_id,deal_id,slot_at,status) values('00000000-0000-4000-8000-000000000001','00000000-0000-4000-8000-000000000004',now(),'redeemed');
  raise exception 'FAIL: forged redemption allowed';
 exception when insufficient_privilege then null; end;
 insert into public.bookings(user_id,deal_id,slot_at) values('00000000-0000-4000-8000-000000000001','00000000-0000-4000-8000-000000000004',now()+interval '5 minutes');
 begin
  insert into public.bookings(user_id,deal_id,slot_at) values('00000000-0000-4000-8000-000000000001','00000000-0000-4000-8000-000000000004',now()+interval '6 minutes');
  raise exception 'FAIL: duplicate booking allowed';
 exception when unique_violation then null; end;
 update public.bookings set status='redeemed' where user_id='00000000-0000-4000-8000-000000000001';
 if not exists(select 1 from public.bookings where user_id='00000000-0000-4000-8000-000000000001' and redeemed_at is not null) then raise exception 'FAIL: redemption not stamped'; end if;
 update public.bookings set rating=5 where user_id='00000000-0000-4000-8000-000000000001';
 if not exists(select 1 from public.venues where name='Test' and visits=1 and stars=5 and votes=1) then raise exception 'FAIL: aggregates'; end if;
 perform public.claim_loyalty('00000000-0000-4000-8000-000000000005',false);
 if not exists(select 1 from public.loyalty_cards where user_id='00000000-0000-4000-8000-000000000001' and stamps=1) then raise exception 'FAIL: stamp not granted'; end if;
 begin
  perform public.claim_loyalty('00000000-0000-4000-8000-000000000005',false);
  raise exception 'FAIL: reused code allowed';
 exception when raise_exception then if sqlerrm like 'FAIL:%' then raise; end if; end;
end $$;
select set_config('request.jwt.claim.sub','00000000-0000-4000-8000-000000000002',true);
do $$ begin
 if exists(select 1 from public.favorites) or exists(select 1 from public.bookings) or exists(select 1 from public.loyalty_cards) then raise exception 'FAIL: cross-user data leak'; end if;
end $$;
reset role;
select 'PASS: ownership, membership protection, booking lifecycle, duplicate rejection, loyalty single-use and cross-user isolation' as result;
rollback;
