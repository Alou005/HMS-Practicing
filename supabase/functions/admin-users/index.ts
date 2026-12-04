// Edge Function: admin-users
// ໃຫ້ Admin ເພີ່ມ / ຣີເຊັດລະຫັດຜ່ານ / ລຶບ ສະມາຊິກ ຈາກໃນແອັບ
// Deploy:  supabase functions deploy admin-users
// ຕ້ອງໃຊ້ MEMBER_EMAIL_DOMAIN ດຽວກັບໃນແອັບ (lib/config.dart)

import { createClient } from "npm:@supabase/supabase-js@2";

const MEMBER_EMAIL_DOMAIN = Deno.env.get("MEMBER_EMAIL_DOMAIN") ?? "hms.local";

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
    // 1) ກວດວ່າຜູ້ເອີ້ນເປັນ Admin
    const jwt = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
    const { data: userData, error: userErr } = await admin.auth.getUser(jwt);
    if (userErr || !userData?.user) return reply({ error: "not_authenticated" }, 401);
    const callerId = userData.user.id;
    const { data: caller } = await admin.from("profiles").select("role, active").eq("id", callerId).single();
    if (!caller || caller.role !== "admin" || !caller.active) return reply({ error: "admin_only" }, 403);

    const body = await req.json();
    const action = body.action as string;

    if (action === "create") {
      const username = String(body.username ?? "").trim().toLowerCase();
      const password = String(body.password ?? "");
      const displayName = String(body.display_name ?? "").trim() || username;
      const role = body.role === "admin" ? "admin" : "member";
      if (!/^[a-z0-9._-]{3,30}$/.test(username)) return reply({ error: "invalid_username" }, 400);
      if (password.length < 6) return reply({ error: "password_too_short" }, 400);

      const { data: exists } = await admin.from("profiles").select("id").eq("username", username).maybeSingle();
      if (exists) return reply({ error: "username_taken" }, 409);

      const { data, error } = await admin.auth.admin.createUser({
        email: `${username}@${MEMBER_EMAIL_DOMAIN}`,
        password,
        email_confirm: true,
        user_metadata: { username, display_name: displayName },
        app_metadata: { role },
      });
      if (error) return reply({ error: error.message }, 400);
      return reply({ ok: true, user_id: data.user?.id });
    }

    if (action === "reset_password") {
      const userId = String(body.user_id ?? "");
      const password = String(body.password ?? "");
      if (password.length < 6) return reply({ error: "password_too_short" }, 400);
      const { error } = await admin.auth.admin.updateUserById(userId, { password });
      if (error) return reply({ error: error.message }, 400);
      return reply({ ok: true });
    }

    if (action === "delete") {
      const userId = String(body.user_id ?? "");
      if (userId === callerId) return reply({ error: "cannot_delete_self" }, 400);
      const { error } = await admin.auth.admin.deleteUser(userId);
      if (error) return reply({ error: error.message }, 400);
      return reply({ ok: true });
    }

    return reply({ error: "unknown_action" }, 400);
  } catch (e) {
    console.error(e);
    return reply({ error: String((e as Error)?.message ?? e) }, 500);
  }
});
