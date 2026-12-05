// Clicksyde admin: add an admin and email them the Clicksyde invite.
// Called from the Admins screen (js/admin.js) with the signed-in admin's session.
//
// Deploy once: Supabase > Edge Functions > Deploy a new function > Via editor,
// name it  admin-invite , paste this file, Deploy. Nothing else to set: Supabase
// provides SUPABASE_URL, SUPABASE_ANON_KEY and SUPABASE_SERVICE_ROLE_KEY to every
// function. The service key stays here on Supabase; it never reaches the browser.
//
// Needs supabase/migrations/20261204000000_clicksyde_admin_team.sql (add_admin).
// The email uses the "Invite user" template (supabase/email/invite.html).

import { createClient } from "npm:@supabase/supabase-js@2";

// Pages allowed to call this function (and where the invite link may return to)
const ALLOWED = /^(https:\/\/((www\.)?clicksyde\.com|([a-z0-9-]+--)?clicksyde\.netlify\.app)|http:\/\/(localhost|127\.0\.0\.1)(:\d+)?)$/;
const FALLBACK_ORIGIN = "https://clicksyde.com";

Deno.serve(async (req) => {
  const origin = req.headers.get("Origin") || "";
  const okOrigin = ALLOWED.test(origin);
  const cors: Record<string, string> = {
    "Access-Control-Allow-Origin": okOrigin ? origin : FALLBACK_ORIGIN,
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Vary": "Origin",
  };
  const reply = (status: number, body: unknown) =>
    new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return reply(405, { error: "Use POST." });

  const url = Deno.env.get("SUPABASE_URL")!;
  const anon = Deno.env.get("SUPABASE_ANON_KEY")!;
  const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const auth = req.headers.get("Authorization") || "";
  if (!/^Bearer\s+\S+/.test(auth)) return reply(401, { error: "Sign in to the admin first." });

  let body: { email?: string; resend?: boolean } = {};
  try { body = await req.json(); } catch (_) { return reply(400, { error: "Send the email address as JSON." }); }
  const email = String(body.email || "").trim().toLowerCase();
  if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email) || email.length > 254) {
    return reply(400, { error: "That doesn't look like an email address." });
  }

  // Act as the person calling: only admins get past is_admin() / add_admin()
  const asCaller = createClient(url, anon, {
    global: { headers: { Authorization: auth } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: isAdmin, error: adminErr } = await asCaller.rpc("is_admin");
  if (adminErr || isAdmin !== true) return reply(403, { error: "Only Clicksyde admins can add admins." });

  const { data: added, error: addErr } = await asCaller.rpc("add_admin", { p_email: email });
  if (addErr) return reply(400, { error: addErr.message });
  if (added === "added" && !body.resend) return reply(200, { result: "added" });

  // Email the invite. Creating their login fires the clicksyde_accept_admin_invite
  // trigger, which makes them an admin straight away (they still need the link to get in).
  const admin = createClient(url, service, { auth: { persistSession: false, autoRefreshToken: false } });
  const { error: invErr } = await admin.auth.admin.inviteUserByEmail(email, {
    redirectTo: (okOrigin ? origin : FALLBACK_ORIGIN) + "/admin.html",
  });
  if (invErr) {
    const m = invErr.message || "";
    const status = (invErr as { status?: number }).status || 0;
    // Supabase's mail sending can time out after the login was already created
    if (/timeout|timed out|deadline|upstream/i.test(m) || status === 502 || status === 504) {
      const { data: team } = await asCaller.rpc("admin_team");
      const created = Array.isArray(team) && team.some((r: { kind: string; email: string }) => r.kind === "admin" && (r.email || "").toLowerCase() === email);
      return reply(200, created
        ? { result: "created", warning: "Their login was created, but Supabase's email service timed out, so the invite may not arrive. Use Resend invite in a few minutes, or ask them to request a sign-in link at /admin.html." }
        : { result: "saved", warning: "Supabase's email service timed out. Try Send invite again in a minute; if it keeps happening, set up your own email sender (README > Admins)." });
    }
    const warning = /already.*registered|email_exists|already exists/i.test(m)
      ? "They've already set up their login, so no invite was needed. They can sign in at /admin.html with their password or a sign-in link."
      : /rate limit|too many/i.test(m)
        ? "Supabase's email limit was reached, so the invite email wasn't sent. Try Resend invite in an hour, or add your own email sender (SMTP) in Supabase."
        : "The invite email couldn't be sent: " + m;
    return reply(200, { result: added === "added" ? "added" : "saved", warning });
  }
  return reply(200, { result: "emailed" });
});
