revoke all on public.venues,public.deals,public.profiles,public.favorites,public.bookings,public.memberships from anon,authenticated;
grant select on public.venues,public.deals to anon,authenticated;
grant select,insert,update on public.profiles to authenticated;
grant select,insert,delete on public.favorites to authenticated;
grant select on public.bookings,public.memberships to authenticated;
grant insert(user_id,deal_id,slot_at) on public.bookings to authenticated;
grant update(status) on public.bookings to authenticated;
do $$ begin
 if to_regprocedure('public.rls_auto_enable()') is not null then
  revoke execute on function public.rls_auto_enable() from public,anon,authenticated;
 end if;
end $$;
revoke execute on function public.validate_booking_transition() from public,anon,authenticated;
