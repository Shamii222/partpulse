// Database Webhook target: Supabase Dashboard > Database > Webhooks >
//   table: public.notifications, event: INSERT,
//   URL: https://<project>.supabase.co/functions/v1/send-push
//   HTTP header: x-webhook-secret: <same value as PUSH_WEBHOOK_SECRET secret>
// Sends the notification row as an FCM push to every device of that user.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { googleAccessToken, serviceAccount } from "../_shared/google_auth.ts";

Deno.serve(async (req) => {
  if (req.headers.get("x-webhook-secret") !== Deno.env.get("PUSH_WEBHOOK_SECRET")) {
    return new Response("forbidden", { status: 403 });
  }
  const payload = await req.json();
  const n = payload.record;
  if (!n?.user_id) return new Response("no record", { status: 400 });

  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { data: devices } = await admin.from("device_tokens").select("token").eq("user_id", n.user_id);
  if (!devices?.length) return new Response("no devices");

  const projectId = Deno.env.get("FIREBASE_PROJECT_ID") ?? serviceAccount().project_id;
  const access = await googleAccessToken("https://www.googleapis.com/auth/firebase.messaging");
  const data: Record<string, string> = { type: String(n.type), role: String(n.role ?? "") };
  for (const [k, v] of Object.entries(n.data ?? {})) data[k] = String(v);

  let sent = 0;
  for (const d of devices) {
    const res = await fetch(`https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`, {
      method: "POST",
      headers: { Authorization: `Bearer ${access}`, "Content-Type": "application/json" },
      body: JSON.stringify({
        message: {
          token: d.token,
          notification: { title: n.title, body: n.body },
          data,
          android: { priority: "high", notification: { channel_id: "partpulse_default" } },
        },
      }),
    });
    if (res.ok) sent++;
    else if (res.status === 404 || res.status === 400) {
      await admin.from("device_tokens").delete().eq("token", d.token); // stale token
    }
  }
  return new Response(JSON.stringify({ sent }), { headers: { "Content-Type": "application/json" } });
});
