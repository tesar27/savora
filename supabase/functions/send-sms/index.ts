import { Webhook } from 'npm:standardwebhooks@1.0.0';

// Supabase Send SMS Auth hook. Supabase verifies OTPs; this function only delivers.
// Deploy with JWT verification disabled: the webhook signature authenticates Auth.
Deno.serve(async (req: Request) => {
  if (req.method !== 'POST') return new Response('{}', { status: 405 });
  const secret = Deno.env.get('SEND_SMS_HOOK_SECRET');
  const apiKey = Deno.env.get('MOBIZON_API_KEY');
  const sender = Deno.env.get('MOBIZON_SENDER');
  if (!secret || !apiKey || !sender) return new Response('{}', { status: 503 });
  let event: { user: { phone: string }; sms: { otp: string } };
  try {
    const payload = await req.text();
    event = new Webhook(secret.replace('v1,whsec_', '')).verify(payload, Object.fromEntries(req.headers)) as typeof event;
  } catch {
    return new Response('{}', { status: 401 });
  }
  const phone = event?.user?.phone?.replace(/^\+/, '');
  if (!/^7[67]\d{9}$/.test(phone ?? '') || !/^\d{6}$/.test(event?.sms?.otp ?? '')) {
    return Response.json({ error: { http_code: 400, message: 'Kazakhstan mobile numbers only' } }, { status: 400 });
  }
  try {
    const body = new URLSearchParams({ apiKey, recipient: phone, from: sender, text: `idealapp code: ${event.sms.otp}. Do not share it.`, output: 'json' });
    const response = await fetch('https://api.mobizon.kz/service/message/sendsmsmessage', {
      method: 'POST', body, signal: AbortSignal.timeout(8000),
    });
    const result = await response.json();
    if (!response.ok || result.code !== 0) throw new Error('Provider rejected message');
    return Response.json({});
  } catch {
    // Do not log the OTP, API key, phone or provider response.
    return Response.json({ error: { http_code: 503, message: 'SMS delivery unavailable. Please retry later.' } }, { status: 503 });
  }
});
