# idealapp | December 18, 2026

## Research and scope

[Apple’s release history](https://apps.apple.com/us/app/neotaste/id1484512399) gives general release notes without layout details. The five supplied Frankfurt screenshots and the gesture instructions guide Home, Cities, Discover and the floating navigation. The earlier Freiburg design has been superseded. Signed-in screens follow public descriptions. No installed NeoTaste build was inspected.

[NeoTaste](https://neotaste.com/gb) describes discovery and deals. Its [consumer terms, sections 5 and 6](https://neotaste.com/gb/terms-and-conditions) describe reserving a deal separately from a table, showing staff before ordering, swiping before payment, and on-site loyalty. idealapp uses its own data, brand and original navigation icons. Feed remains excluded.

## Implemented

- Almaty and Astana, 13 demo places, horizontal categories and shelves, distance by selected city center or optional location, search including deal text, 2-for-1 filtering, map/list, favorites, sharing and directions.
- Half-hour choices in UTC+5 during a single daily opening interval. Upcoming bookings, cancellation, swipe redemption, history, estimated savings, one rating per redeemed visit and aggregate venue statistics. Highlight order uses redemption counts with proximity as the initial ordering.
- Supabase account, email/password fallback, OTP client, name, city, membership status, logout, QR scanner and manual loyalty code. Encode a staff UUID as plain QR text. Scanning fills the field and the user submits separately.
- Pilot assumptions include a seven-day booking horizon, 30-day reuse rule, and 5 stamps for coffee. Server controls ownership, transitions and loyalty. Opening hours are filtered by the client. No capacity limits or independent merchant confirmation.

## Checking the reference screens

1. Open Home. The city button opens a sheet just below the status bar. The counts come from currently active deals. Pick Astana or Almaty and check that the shelves and map move to the same city.
2. Open Discover. Two restaurant rows should fit above navigation when the catalog contains at least two results. Pan the map to reveal the handle and heading alone.
3. Pull upward slightly from either position. The sheet reaches the filters and the background behind search turns white. Scroll up through the list. Pull down slightly on a row, even while the list is scrolled, to restore the preview. The Map button does the same.
4. Search and filter by cuisine, time, price offer or saved places. The same results drive the list and markers. The time picker uses Kazakhstan local time. The clear button resets the query and filters.

Flutter keeps the map mounted to preserve its camera. The expanded sheet hides the map from painting and hit testing and pauses its tickers. Dragging translates a separate list layer. The test in `integration_test/discover_test.dart` reads the demo catalog and checks these panel transitions on a phone.

## Remaining differences

The design uses idealapp branding, the repository’s navigation icons, Poppins, Kazakhstan demo venues and OpenStreetMap. Map styling, imagery, counts and ratings differ from the references. Review [tile usage](https://operations.osmfoundation.org/policies/tiles/) before production. The Friends tab offers invitations and saved places. The gift banner shares an invitation. Live SMS requires credentials and activation. Subscription checkout, renewals, a friend network, gift purchases, referrals, push, NFC, geofenced check-in and a merchant dashboard remain outside the pilot. New screens use English. Camera, sharing, GPS and SMS delivery still need physical-device testing. Demo listings and estimated savings do not represent contracted offers. Account deletion remains disabled.

## Operator workflow


Edit restaurants and deals in the Supabase dashboard. Disable demo venues instead of deleting history. Each deal stores a saving estimate, expiry and clear terms. Use authenticated user ownership for private data; client apps cannot edit catalog or grant memberships.

Issue a staff loyalty code with an operator-only SQL query, replacing the venue UUID:

```sql
insert into private.loyalty_codes(venue_id)
values ('VENUE_UUID') returning code, expires_at;
```

The returned code expires in ten minutes and can be used once, either for a visit stamp or a reward. Only trusted operators should access this table. No client is allowed to mint codes.

Account deletion is disabled by default (`ENABLE_ACCOUNT_DELETION=false`). The local endpoint accepts no user ID, validates the access token, revokes sessions and deletes only that account. Enable the UI flag only after approved deployment and verification.
