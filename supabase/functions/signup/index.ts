// Edge Function: signup
// ໃຫ້ສະມາຊິກສ້າງບັນຊີເອງຈາກແອັບ (ບໍ່ຕ້ອງລໍ Admin)
//  - ກວດວ່າເປີດການສະໝັກຢູ່ ແລະ ລະຫັດວົງຖືກ (ຖ້າ Admin ຕັ້ງໄວ້)
//  - ສ້າງບັນຊີເປັນ "member" ສະເໝີ (ສະໝັກເປັນ Admin ເອງບໍ່ໄດ້)
// Deploy:  npx supabase@latest functions deploy signup --no-verify-jwt --project-ref <ref>

import { createClient } from "npm:@supabase/supabase-js@2";

const MEMBER_EMAIL_DOMAIN = Deno.env.get("MEMBER_EMAIL_DOMAIN") ?? "hms.local";
const MAX_SIGNUPS_PER_10_MIN = 20; // ກັນການສ້າງບັນຊີຂີ້ເຫຍື້ອຈຳນວນຫຼາຍ

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const admin = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false } },
);

function reply(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });

  try {
    const body = await req.json().catch(() => ({}));
    const action = String(body.action ?? "info");

    const { data: settings, error: sErr } = await admin
      .from("app_settings")
      .select("signup_enabled, signup_code")
      .eq("id", 1)
      .single();
    if (sErr) throw sErr;

    const enabled = settings?.signup_enabled !== false;
    const requiredCode = String(settings?.signup_code ?? "").trim();

    if (action === "info") {
      return reply({ enabled, code_required: requiredCode.length > 0 });
    }

    if (action !== "signup") return reply({ error: "unknown_action" }, 400);
    if (!enabled) return reply({ error: "signup_disabled" }, 403);

    if (requiredCode.length > 0) {
      const given = String(body.code ?? "").trim();
      if (given.toLowerCase() !== requiredCode.toLowerCase()) return reply({ error: "wrong_code" }, 403);
    }

    const username = String(body.username ?? "").trim().toLowerCase();
    const password = String(body.password ?? "");
    const displayName = String(body.display_name ?? "").trim().slice(0, 40);
    if (!/^[a-z0-9._-]{3,30}$/.test(username)) return reply({ error: "invalid_username" }, 400);
    if (password.length < 6) return reply({ error: "password_too_short" }, 400);
    if (displayName.length === 0) return reply({ error: "display_name_required" }, 400);

    // ກັນ spam: ຈຳກັດຈຳນວນບັນຊີໃໝ່ໃນ 10 ນາທີ
    const since = new Date(Date.now() - 10 * 60 * 1000).toISOString();
    const { count } = await admin.from("profiles").select("id", { count: "exact", head: true }).gte("created_at", since);
    if ((count ?? 0) >= MAX_SIGNUPS_PER_10_MIN) return reply({ error: "too_many_requests" }, 429);

    const { data: exists } = await admin.from("profiles").select("id").eq("username", username).maybeSingle();
    if (exists) return reply({ error: "username_taken" }, 409);

    const { data, error } = await admin.auth.admin.createUser({
      email: `${username}@${MEMBER_EMAIL_DOMAIN}`,
      password,
      email_confirm: true,
      user_metadata: { username, display_name: displayName },
      app_metadata: { role: "member" },
    });
    if (error) {
      if (/already|registered|exists/i.test(error.message)) return reply({ error: "username_taken" }, 409);
      return reply({ error: error.message }, 400);
    }
    return reply({ ok: true, user_id: data.user?.id });
  } catch (e) {
    console.error(e);
    return reply({ error: String((e as Error)?.message ?? e) }, 500);
  }
});
