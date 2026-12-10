// send-welcome: emails a new ARISE client his welcome link through Resend.
// Only admins (emails in public.admins) can call it. Needs one secret set in
// Supabase (Edge Functions -> Secrets): RESEND_API_KEY.
import { createClient } from "jsr:@supabase/supabase-js@2";

const FROM = "Live Steadfast <hello@livesteadfast.co>";
const REPLY_TO = "clay@livesteadfast.co";
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });
const esc = (s: unknown) =>
  String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]!));

function niceDate(iso: string) {
  const [y, m, d] = iso.split("-").map(Number);
  if (!y || !m || !d) return "";
  return new Date(Date.UTC(y, m - 1, d)).toLocaleDateString("en-US", {
    weekday: "long", month: "long", day: "numeric", timeZone: "UTC",
  });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "POST only" }, 405);

  const key = Deno.env.get("RESEND_API_KEY");
  if (!key) return json({ error: "missing_resend_key" }, 500);

  const auth = req.headers.get("Authorization") ?? "";
  const apikey = req.headers.get("apikey") ?? Deno.env.get("SUPABASE_ANON_KEY") ?? "";
  const sb = createClient(Deno.env.get("SUPABASE_URL")!, apikey, { global: { headers: { Authorization: auth } } });

  // Caller must be an admin. RLS only returns his own admin row.
  const { data: adm } = await sb.from("admins").select("email").limit(1);
  if (!adm?.length) return json({ error: "not_admin" }, 403);

  let body: { clientId?: string; portalUrl?: string };
  try { body = await req.json(); } catch { return json({ error: "bad_json" }, 400); }
  const clientId = String(body.clientId ?? "");
  const portalUrl = String(body.portalUrl ?? "");
  if (!clientId) return json({ error: "missing_client" }, 400);
  if (!/^https:\/\/[^\s"'<>]+$/.test(portalUrl)) return json({ error: "bad_portal_url" }, 400);

  const { data: row, error } = await sb.from("docs").select("data").eq("collection", "clients").eq("id", clientId).maybeSingle();
  if (error || !row) return json({ error: "client_not_found" }, 404);
  const c = row.data as Record<string, unknown>;
  const email = String(c.email ?? "").trim().toLowerCase();
  if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) return json({ error: "client_has_no_email" }, 400);

  const first = String(c.name ?? "").split(" ")[0] || "there";
  const start = niceDate(String(c.start ?? ""));
  const tookQuiz = !!c.scores;
  const link = portalUrl.split("#")[0] + "#welcome";
  const steps = tookQuiz
    ? "Sign in with this email address. We'll send you a code, and your 12 weeks will be waiting."
    : "Sign in with this email address. We'll send you a code, you'll take a short identity quiz, and your 12 weeks open.";

  const html = `<div style="font-family:-apple-system,Segoe UI,Roboto,Helvetica,Arial,sans-serif;max-width:520px;color:#14261A;line-height:1.55">
  <h2 style="margin:0 0 12px">Welcome to ARISE, ${esc(first)}</h2>
  <p>I'm glad you're here. Your Live Steadfast portal is ready.</p>
  <p>${esc(steps)}</p>
  <p style="margin:24px 0"><a href="${esc(link)}" style="background:#14261A;color:#F2EBDD;text-decoration:none;padding:14px 26px;border-radius:2px;font-weight:700;display:inline-block">Open my portal</a></p>
  ${start ? `<p>We start <b>${esc(start)}</b>.</p>` : ""}
  <p>Looking forward to it.<br>Clay</p>
  <p style="font-size:13px;color:#5E5B50;margin-top:28px">Sign in with ${esc(email)}. If the button doesn't work, copy this link: ${esc(link)}</p>
</div>`;
  const text = `Welcome to ARISE, ${first}\n\nI'm glad you're here. Your Live Steadfast portal is ready.\n\n${steps}\n\nOpen your portal: ${link}\n${start ? `\nWe start ${start}.\n` : ""}\nLooking forward to it.\nClay`;

  const res = await fetch("https://api.resend.com/emails", {
    method: "POST",
    headers: { Authorization: `Bearer ${key}`, "Content-Type": "application/json" },
    body: JSON.stringify({ from: FROM, to: [email], reply_to: REPLY_TO, subject: "Welcome to ARISE", html, text }),
  });
  if (!res.ok) {
    const detail = await res.text();
    return json({ error: "send_failed", detail: detail.slice(0, 300) }, 502);
  }

  await sb.rpc("doc_merge", { p_collection: "clients", p_id: clientId, p_patch: { welcomeSentAt: Date.now() } });
  return json({ ok: true, to: email });
});
