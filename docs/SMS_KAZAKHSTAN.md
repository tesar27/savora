# Kazakhstan SMS authentication decision — 17 December 2026

Use Supabase Phone Auth for generating/verifying OTPs and session management. Use its signed Send SMS hook for a local provider. Do not implement a second OTP database.

Recommendation: **Mobizon.kz, national verification/service route with a registered idealapp sender**, subject to a written classification/coverage quote and carrier testing. Its published unit prices beat the directly comparable SMSC.kz local routes below. This is a pricing-led shortlist recommendation, not proof of superior delivery performance. No paid account has been opened and no SMS sent.

| Starting published local rate, ₸ per segment | Mobizon.kz | SMSC.kz |
|---|---:|---:|
| Beeline | 17.80 | 19.70 |
| Kcell | 16.60 | 17.60 |
| Tele2/Altel service | 16.60 | 17.60 |
| Tele2/Altel verification | 10.40 | No separate comparable verification row found |
| Tele2/Altel transactional | 11.40 | 12.10 |

Sources: [Mobizon official pricing](https://mobizon.kz/prices), [SMSC.kz official tariffs](https://smsc.kz/tariffs/). Rates depend on route, classification, sender, and volume. Do not assume a login OTP qualifies for the banking/transactional route. Mobizon states its prices include VAT; confirm tax treatment in the final SMSC quote.

Mobizon's listed monthly branded sender fees are 17,400 ₸ Beeline, 14,500 ₸ Kcell, and 20,800 ₸ Tele2/Altel: **52,700 ₸/month** for all three groups. SMSC lists 17,500 / 14,500 / 20,800 respectively, totaling 52,800 ₸. Mobizon's default shared-sender plan excludes Beeline, so it is unsuitable for full-carrier login coverage. Sender fees dominate a small pilot's cost. Ask whether approved shared service senders or fee waivers are available before buying a branded package.

Illustration, not a carrier-mix prediction: equal traffic across the three groups, Mobizon verification pricing where approved, one segment per attempt, no retries. At 1,000 sends: (17.8+16.6+10.4)/3 × 1,000 + 52,700 ≈ **67,633 ₸/month**. At 10,000 sends ≈ **202,033 ₸/month**. If Tele2 uses service pricing instead, the same totals are 69,700 / 222,700 ₸. VAT, route approval, discounts and retries can change the quote. Budget per successful login, not per SMS API request.

[SMSC.kz](https://smsc.kz/) is the fallback shortlist candidate, with published API documentation, local pricing and sender registration. [Cascade](https://cascade.kz/ru/pricing) advertises cheaper WhatsApp/Telegram OTP units, but its pricing page says public SMS delivery is not yet launched. It is not an equivalent nationwide SMS replacement today.

No independently verified Kazakhstan carrier latency/SLA benchmark was found. Before calling any provider “best performance,” test at least 100 consented OTPs per carrier group across busy and quiet periods; record acceptance, delivery receipt, verification success, p50/p95 delivery time, resend frequency, and total cost per verified login. Include ported numbers. Target p95 under 10 seconds and >98% verification delivery as acceptance goals, not provider guarantees. Ask both providers about local routes, sender/template approval, failover, DLR callbacks, escalation support, and service-message routing outside office hours. Never automatically switch providers after an ambiguous timeout: the first send may already have been accepted and duplicate sends incur cost.

## Prepared integration

`supabase/functions/send-sms/index.ts` verifies the Standard Webhooks signature before reading the Supabase-generated code, restricts Kazakhstan-shaped numbers, and sends a short Latin message through Mobizon over HTTPS. It never logs OTPs, phone numbers or provider secrets. Delivery acceptance is checked; real delivery still needs DLR monitoring. The hook is **not deployed or configured** because provider credentials and sender approval are missing.

1. Register a Kazakhstan business account and get written national-route/OTP classification and all-carrier pricing. Register sender and message template.
2. Enable phone authentication and six-digit OTPs in the `idealapp` Auth dashboard. Keep auto-confirmation off. Set an appropriate OTP expiry, server resend limits and hourly SMS limits. Enable CAPTCHA protection before public rollout and wire the supported CAPTCHA token flow into the mobile client.
3. Add `MOBIZON_API_KEY`, `MOBIZON_SENDER`, and `SEND_SMS_HOOK_SECRET` using Supabase's secret-management UI. Do not put these into Flutter, Git, or chat. If IP restrictions are required, confirm Supabase egress compatibility with the provider.
4. Deploy `send-sms` with gateway JWT verification disabled because Supabase Auth authenticates using its signed webhook headers. The function itself rejects unsigned/invalid requests. Set the same hook signing secret and HTTPS endpoint under Auth → Hooks → Send SMS.
5. Test actual send, expiry, wrong code, replay, resend limits and delivery on Kcell, Beeline and Tele2/Altel. Test secrets and unsigned requests do not send messages.

[Supabase Send SMS hook documentation](https://supabase.com/docs/guides/auth/auth-hooks/send-sms-hook), [Mobizon Message API](https://mobizon.kz/help/api-docs/message).

The app already calls `signInWithOtp` and `verifyOTP`, persists sessions through supabase_flutter, validates number format, and displays provider/Auth errors. Its 60-second resend timer is a UX aid; Auth must enforce rate limits server-side.
