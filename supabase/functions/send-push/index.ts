// Edge Function: send-push
// ຖືກເອີ້ນທຸກ 5 ນາທີ ຈາກ pg_cron → ຫາແຈ້ງເຕືອນທີ່ຮອດເວລາ → ສົ່ງຜ່ານ FCM
// Deploy:  supabase functions deploy send-push --no-verify-jwt
// Secrets: CRON_SECRET, FCM_SERVICE_ACCOUNT (JSON ທັງໝົດຂອງ Firebase service account)

import { createClient } from "npm:@supabase/supabase-js@2";
import { getAccessToken, sendFcm, type ServiceAccount } from "../_shared/fcm.ts";

const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false } },
);

Deno.serve(async (req) => {
  const secret = Deno.env.get("CRON_SECRET");
  if (!secret || req.headers.get("x-cron-secret") !== secret) {
    return new Response("unauthorized", { status: 401 });
  }

  try {
    const { data: enq, error: enqErr } = await supabase.rpc("enqueue_due_notifications");
    if (enqErr) throw enqErr;

    const { data: queue, error: qErr } = await supabase
      .from("notification_queue")
      .select("id, user_id, kind, title, body")
      .is("sent_at", null)
      .lte("send_after", new Date().toISOString())
      .order("id")
      .limit(500);
    if (qErr) throw qErr;
    if (!queue || queue.length === 0) {
      return Response.json({ enqueued: enq, sent: 0 });
    }

    const userIds = [...new Set(queue.map((q) => q.user_id))];
    const { data: tokens, error: tErr } = await supabase
      .from("device_tokens")
      .select("token, user_id")
      .in("user_id", userIds);
    if (tErr) throw tErr;

    const byUser = new Map<string, string[]>();
    for (const t of tokens ?? []) {
      const list = byUser.get(t.user_id) ?? [];
      list.push(t.token);
      byUser.set(t.user_id, list);
    }

    const sa: ServiceAccount = JSON.parse(Deno.env.get("FCM_SERVICE_ACCOUNT")!);
    const accessToken = await getAccessToken(sa);

    let sent = 0;
    const invalid: string[] = [];
    for (const q of queue) {
      const userTokens = byUser.get(q.user_id) ?? [];
      let anyOk = false;
      let lastError: string | null = userTokens.length === 0 ? "no_device" : null;
      for (const token of userTokens) {
        const r = await sendFcm(sa, accessToken, token, q.title, q.body, { kind: q.kind });
        if (r.result === "ok") { anyOk = true; sent++; }
        else if (r.result === "invalid_token") invalid.push(token);
        else lastError = r.detail ?? "error";
      }
      await supabase
        .from("notification_queue")
        .update({ sent_at: new Date().toISOString(), error: anyOk ? null : lastError })
        .eq("id", q.id);
    }

    if (invalid.length > 0) {
      await supabase.from("device_tokens").delete().in("token", invalid);
    }

    return Response.json({ enqueued: enq, processed: queue.length, sent, removed_tokens: invalid.length });
  } catch (e) {
    console.error(e);
    return Response.json({ error: String((e as Error)?.message ?? e) }, { status: 500 });
  }
});
