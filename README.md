# idealapp — Kazakhstan restaurant-deals pilot

Flutter consumer MVP connected to Supabase **idealapp** (`nbcbuvtrcylmaaqjhibv`). The floating navigation uses the original icons for Home, Friends, Discover, Bookings and Profile. Feed is excluded.

Browse/search/filter restaurants in Almaty and Astana, view them on a map, inspect deals and conditions, save favorites, book/cancel/redeem deals, see booking history and savings, collect staff-issued loyalty stamps, and edit account name/city. Thirteen fictional demo listings are seeded and labeled. Phone OTP integration is prepared but SMS delivery requires provider activation.

## Run

```sh
flutter pub get
flutter run
```

The default backend URL and **public publishable key** point to idealapp. No service-role key or provider secret is included in the client. For another backend:

```sh
flutter run --dart-define=SUPABASE_URL=https://PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_YOUR_KEY
```

## Verification

```sh
flutter analyze
flutter test
flutter test integration_test/discover_test.dart -d DEVICE_ID
flutter build web --release
```

The integration test uses the live demo catalog and a phone simulator. It checks the Cities sheet, two visible deals, map panning, dragging, full-screen results and camera position after collapse. The unit and widget tests run without a network. See [the screen checklist](docs/MVP_SCOPE.md) for manual verification.

Run `supabase/tests/access_control.sql` through the Supabase SQL editor to repeat owner-isolation, duplicate-booking, forged-redemption, membership-write protection, loyalty single-use and cross-account checks. It runs within a rolled-back transaction.

## Backend

The five SQL migrations in `supabase/migrations/` have been applied to idealapp. **Do not reapply them to the same project.** They define catalog, profiles, favorites, bookings, memberships and loyalty with RLS and explicit grants. No client can mint memberships or staff loyalty codes.

- `lib/core/backend.dart`: Supabase data/state layer with protection against stale session responses.
- `lib/features/mvp/consumer_screen.dart`: pilot screens with feature files for browsing, venues, trips, accounts and authentication.
- `supabase/functions/send-sms/`: signed Supabase Auth hook → Mobizon; prepared, not deployed.
- `supabase/functions/delete-account/`: prepared, not deployed; disabled UI flag.

## What needs the operator

1. Approve/register an SMS sender, supply provider secrets in Supabase, deploy/activate the Send SMS hook and enable phone Auth. See [Kazakhstan SMS research](docs/SMS_KAZAKHSTAN.md).
2. Add contracted restaurants and real deal conditions; disable the fictional demo catalog.
3. Confirm the free pilot business rules and staff operation. Payments, NFC, merchant verification and full NeoTaste parity are outside the implemented pilot. See the exact [scope and remaining work](docs/MVP_SCOPE.md).
4. Keep `ENABLE_ACCOUNT_DELETION` disabled until the endpoint has been approved, deployed and tested.

The iOS target requires iOS 15 or later. Before distributing a build, configure the registered bundle identifier, signing team and app artwork in Xcode.
