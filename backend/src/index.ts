/**
 * Stash Club API — Cloudflare Worker + D1.
 *
 * Accesso: l'app ottiene un ID token da Google e lo manda a POST /auth/google.
 * Il Worker verifica la firma con le chiavi pubbliche di Google e risponde con
 * un token di sessione firmato da noi (HS256, 30 giorni). Tutte le altre
 * chiamate usano "Authorization: Bearer <token di sessione>".
 */

import { homePage, privacyPage, spotPage } from "./pages";
// Il catalogo delle carte è lo stesso file usato dall'app (una sola fonte):
// per aggiornarlo si modifica assets/data/catalog.json e si fa `wrangler deploy`.
import catalog from "../../assets/data/catalog.json";

export interface Env {
  DB: D1Database;
  GOOGLE_WEB_CLIENT_ID: string;
  CONTACT_EMAIL: string;
  REPO_URL: string;
  JWT_SECRET: string;
}

// ───────────────────────────── costanti ─────────────────────────────
const SESSION_DAYS = 30;
const MAX_PHOTO_BYTES = 400 * 1024;          // foto già compresse dall'app
const PHOTO_TYPES = ["image/jpeg", "image/png", "image/webp"];
const DEDUP_RADIUS = 40;                     // unità mappa (1060×1403): circa un isolato ampio
const MAP_W = 1060, MAP_H = 1403;            // coordinate della mappa di Leonida (app 0.4.0+)
const REPORTS_TO_HIDE = 3;
const SPOTS_PER_DAY = 20;
const USERNAME_RE = /^[a-zA-Z0-9_.]{3,20}$/;
const CARD_RE = /^[a-z0-9]{2,6}-[0-9]{1,3}$/;
const enc = new TextEncoder();

// ───────────────────────────── helper HTTP ─────────────────────────────
class HttpError extends Error {
  constructor(public status: number, public code: string, public extra?: unknown) {
    super(code);
  }
}
const json = (data: unknown, status = 200) =>
  new Response(JSON.stringify(data), {
    status,
    headers: { "content-type": "application/json; charset=utf-8" },
  });
const now = () => Math.floor(Date.now() / 1000);
const uuid = () => crypto.randomUUID();

async function body<T = Record<string, unknown>>(req: Request): Promise<T> {
  try {
    return (await req.json()) as T;
  } catch {
    throw new HttpError(400, "invalid_json");
  }
}

// ───────────────────────────── base64url ─────────────────────────────
function b64urlEncode(bytes: Uint8Array | ArrayBuffer): string {
  const b = bytes instanceof Uint8Array ? bytes : new Uint8Array(bytes);
  let s = "";
  for (const c of b) s += String.fromCharCode(c);
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}
function b64urlDecode(s: string): Uint8Array {
  const pad = s.replace(/-/g, "+").replace(/_/g, "/") + "===".slice((s.length + 3) % 4);
  const bin = atob(pad);
  const out = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
  return out;
}
const decodeJson = (s: string) => JSON.parse(new TextDecoder().decode(b64urlDecode(s)));

// ───────────────────────────── verifica token Google ─────────────────────────────
type GoogleClaims = { sub: string; email?: string; email_verified?: boolean; aud: string; iss: string; exp: number };
let jwksCache: { keys: JsonWebKey[]; until: number } | null = null;

async function googleKeys(): Promise<JsonWebKey[]> {
  if (jwksCache && jwksCache.until > Date.now()) return jwksCache.keys;
  const res = await fetch("https://www.googleapis.com/oauth2/v3/certs").catch(() => null);
  if (!res?.ok) throw new HttpError(503, "google_unreachable");
  const maxAge = Number(/max-age=(\d+)/.exec(res.headers.get("cache-control") ?? "")?.[1] ?? 3600);
  const { keys } = (await res.json()) as { keys: JsonWebKey[] };
  jwksCache = { keys, until: Date.now() + maxAge * 1000 };
  return keys;
}

async function verifyGoogleIdToken(idToken: string, clientId: string): Promise<GoogleClaims> {
  const parts = idToken.split(".");
  if (parts.length !== 3) throw new HttpError(401, "bad_id_token");
  let header: { kid?: string; alg?: string }, claims: GoogleClaims;
  try {
    header = decodeJson(parts[0]);
    claims = decodeJson(parts[1]);
  } catch {
    throw new HttpError(401, "bad_id_token");
  }
  const jwk = (await googleKeys()).find((k) => (k as { kid?: string }).kid === header.kid);
  if (!jwk || header.alg !== "RS256") throw new HttpError(401, "bad_id_token");
  const key = await crypto.subtle.importKey("jwk", jwk, { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["verify"]);
  const ok = await crypto.subtle.verify("RSASSA-PKCS1-v1_5", key, b64urlDecode(parts[2]), enc.encode(`${parts[0]}.${parts[1]}`));
  if (!ok) throw new HttpError(401, "bad_id_token");
  if (!["accounts.google.com", "https://accounts.google.com"].includes(claims.iss)) throw new HttpError(401, "bad_issuer");
  if (claims.aud !== clientId) throw new HttpError(401, "bad_audience");
  if (claims.exp < now()) throw new HttpError(401, "id_token_expired");
  if (claims.email && claims.email_verified === false) throw new HttpError(401, "email_not_verified");
  return claims;
}

// ───────────────────────────── token di sessione (HS256) ─────────────────────────────
async function hmacKey(secret: string) {
  return crypto.subtle.importKey("raw", enc.encode(secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign", "verify"]);
}
export async function signSession(userId: string, secret: string): Promise<string> {
  const h = b64urlEncode(enc.encode(JSON.stringify({ alg: "HS256", typ: "JWT" })));
  const p = b64urlEncode(enc.encode(JSON.stringify({ sub: userId, iat: now(), exp: now() + SESSION_DAYS * 86400 })));
  const sig = await crypto.subtle.sign("HMAC", await hmacKey(secret), enc.encode(`${h}.${p}`));
  return `${h}.${p}.${b64urlEncode(sig)}`;
}
async function verifySession(token: string, secret: string): Promise<string | null> {
  const parts = token.split(".");
  if (parts.length !== 3) return null;
  try {
    const ok = await crypto.subtle.verify("HMAC", await hmacKey(secret), b64urlDecode(parts[2]), enc.encode(`${parts[0]}.${parts[1]}`));
    if (!ok) return null;
    const c = decodeJson(parts[1]) as { sub: string; exp: number };
    return c.exp > now() ? c.sub : null;
  } catch {
    return null;
  }
}

async function userIdFrom(req: Request, env: Env): Promise<string | null> {
  const auth = req.headers.get("authorization") ?? "";
  if (!auth.startsWith("Bearer ")) return null;
  const id = await verifySession(auth.slice(7), env.JWT_SECRET);
  if (!id) return null;
  const row = await env.DB.prepare("SELECT id FROM users WHERE id = ?").bind(id).first();
  return row ? id : null; // account cancellato → token non più valido
}
async function requireUser(req: Request, env: Env): Promise<string> {
  const id = await userIdFrom(req, env);
  if (!id) throw new HttpError(401, "unauthorized");
  return id;
}

// ───────────────────────────── letture comuni ─────────────────────────────
async function profileOf(env: Env, userId: string) {
  return env.DB.prepare("SELECT username, platform, gamertag FROM profiles WHERE user_id = ?").bind(userId).first();
}
async function areFriends(env: Env, a: string, b: string) {
  const r = await env.DB.prepare(
    "SELECT 1 FROM friendships WHERE status='accepted' AND ((user_id=?1 AND friend_id=?2) OR (user_id=?2 AND friend_id=?1))",
  ).bind(a, b).first();
  return !!r;
}

const SPOT_SELECT = `
  SELECT s.id, s.card_id AS cardId, s.x, s.y, s.area, s.text, s.lang, s.created_at AS createdAt,
         p.username AS author,
         (SELECT COUNT(*) FROM spot_confirmations c WHERE c.spot_id = s.id) AS found,
         (SELECT COUNT(*) FROM spot_confirmations c WHERE c.spot_id = s.id AND c.user_id = ?1) AS foundByMe,
         (SELECT group_concat(id) FROM (SELECT id FROM spot_photos ph WHERE ph.spot_id = s.id ORDER BY idx)) AS photoIds
  FROM spots s LEFT JOIN profiles p ON p.user_id = s.user_id`;

function mapSpot(r: Record<string, unknown>) {
  return {
    ...r,
    foundByMe: Number(r.foundByMe) > 0,
    photoIds: r.photoIds ? String(r.photoIds).split(",") : [],
  };
}

// ───────────────────────────── handler ─────────────────────────────
type Handler = (req: Request, env: Env, p: string[]) => Promise<Response>;
const routes: [string, RegExp, Handler][] = [];
const route = (method: string, path: string, h: Handler) =>
  routes.push([method, new RegExp("^" + path.replace(/:[a-z]+/g, "([^/]+)") + "$"), h]);

const html = (s: string, status = 200) =>
  new Response(s, { status, headers: { "content-type": "text/html; charset=utf-8", "cache-control": "public, max-age=3600" } });
route("GET", "/", async (_r, env) => html(homePage(env.REPO_URL)));
route("GET", "/privacy", async (_r, env) => html(privacyPage(env.CONTACT_EMAIL)));

// ── Catalogo carte ──
// ?v=<versione dell'app>: se è già aggiornata risponde solo {upToDate:true}.
route("GET", "/catalog", async (req) => {
  const v = Number(new URL(req.url).searchParams.get("v") ?? 0);
  const headers = { "content-type": "application/json; charset=utf-8", "cache-control": "public, max-age=300" };
  if (v >= catalog.version) return new Response(JSON.stringify({ upToDate: true, version: catalog.version }), { headers });
  return new Response(JSON.stringify(catalog), { headers });
});

// ── Ultima versione dell'app (avviso di aggiornamento) ──
// Legge l'ultima Release di GitHub e la tiene in cache 30 minuti nella rete
// Cloudflare: le app chiedono a noi, non a GitHub (niente limiti di GitHub
// e un solo servizio esterno contattato dal telefono).
route("GET", "/app/latest", async (_req, env) => {
  const repo = new URL(env.REPO_URL).pathname.replace(/^\/|\/$/g, ""); // "Leoel97/stash-club"
  // In cache solo le risposte buone, per 5 minuti: una release nuova arriva
  // alle app quasi subito, e GitHub riceve al massimo ~12 richieste l'ora
  // (il limite senza token è 60). Gli errori quasi niente, così un 404
  // temporaneo non resta "incollato".
  // `?sc=3` cambia la chiave di cache: la vecchia risposta da 30 minuti non vale più.
  const res = await fetch(`https://api.github.com/repos/${repo}/releases/latest?sc=3`, {
    headers: { "user-agent": "stash-club-api", accept: "application/vnd.github+json" },
    cf: { cacheEverything: true, cacheTtlByStatus: { "200-299": 300, "404": 30, "500-599": 0 } },
  }).catch(() => null);
  // 404 = repository privato (o nessuna release pubblicata): GitHub non mostra le release senza login.
  if (!res?.ok) throw new HttpError(503, "github_unreachable", { githubStatus: res?.status ?? 0 });
  const r = (await res.json()) as {
    tag_name: string; html_url: string; body?: string; published_at?: string;
    assets?: { name: string; browser_download_url: string }[];
  };
  const apk = r.assets?.find((a) => a.name.toLowerCase().endsWith(".apk"));
  return new Response(
    JSON.stringify({
      version: r.tag_name.replace(/^v/, ""),
      pageUrl: r.html_url,
      apkUrl: apk?.browser_download_url ?? r.html_url,
      notes: (r.body ?? "").slice(0, 1500),
      publishedAt: r.published_at ?? null,
    }),
    { headers: { "content-type": "application/json; charset=utf-8", "cache-control": "public, max-age=300" } },
  );
});

route("GET", "/health", async () => json({ ok: true, service: "stash-club-api" }));

// ── Accesso ──
route("POST", "/auth/google", async (req, env) => {
  const { idToken } = await body<{ idToken?: string }>(req);
  if (!idToken) throw new HttpError(400, "missing_id_token");
  const g = await verifyGoogleIdToken(idToken, env.GOOGLE_WEB_CLIENT_ID);
  let user = await env.DB.prepare("SELECT id FROM users WHERE google_sub = ?").bind(g.sub).first<{ id: string }>();
  const isNew = !user;
  if (!user) {
    user = { id: uuid() };
    await env.DB.batch([
      env.DB.prepare("INSERT INTO users (id, google_sub, email, created_at) VALUES (?, ?, ?, ?)").bind(user.id, g.sub, g.email ?? null, now()),
      env.DB.prepare("INSERT INTO profiles (user_id, updated_at) VALUES (?, ?)").bind(user.id, now()),
    ]);
  }
  const token = await signSession(user.id, env.JWT_SECRET);
  return json({ token, userId: user.id, isNew, profile: await profileOf(env, user.id) });
});

// ── Il mio account ──
route("GET", "/me", async (req, env) => {
  const uid = await requireUser(req, env);
  return json({ userId: uid, profile: await profileOf(env, uid) });
});

// Medaglie "Fondatore": account creati prima di questa data (secondi Unix).
// null finché non esce la 1.0.0: fino ad allora ogni account è fondatore.
const FOUNDER_UNTIL: number | null = null;

// Numeri per le medaglie della community (blocco 0.6.0).
// Le conferme ai propri spot non contano, né per "Testimone" né per "Verificato".
route("GET", "/me/stats", async (req, env) => {
  const uid = await requireUser(req, env);
  const r = await env.DB.prepare(
    `SELECT
       (SELECT COUNT(*) FROM spots WHERE user_id = ?1 AND hidden = 0) AS spots,
       (SELECT COUNT(*) FROM spots s WHERE s.user_id = ?1 AND s.hidden = 0 AND
          (SELECT COUNT(*) FROM spot_confirmations c WHERE c.spot_id = s.id AND c.user_id <> s.user_id) >= 3) AS verifiedSpots,
       (SELECT COUNT(*) FROM spot_confirmations c JOIN spots s ON s.id = c.spot_id
          WHERE c.user_id = ?1 AND s.user_id <> ?1) AS confirmations,
       (SELECT COUNT(*) FROM friendships WHERE (user_id = ?1 OR friend_id = ?1) AND status = 'accepted') AS friends,
       (SELECT created_at FROM users WHERE id = ?1) AS createdAt`,
  ).bind(uid).first<{ spots: number; verifiedSpots: number; confirmations: number; friends: number; createdAt: number }>();
  const createdAt = r?.createdAt ?? now();
  return json({
    spots: r?.spots ?? 0,
    verifiedSpots: r?.verifiedSpots ?? 0,
    confirmations: r?.confirmations ?? 0,
    friends: r?.friends ?? 0,
    founder: FOUNDER_UNTIL === null || createdAt < FOUNDER_UNTIL,
  });
});

route("PUT", "/me/profile", async (req, env) => {
  const uid = await requireUser(req, env);
  const b = await body<{ username?: string; platform?: string | null; gamertag?: string | null }>(req);
  if (b.username !== undefined && !USERNAME_RE.test(b.username)) throw new HttpError(400, "invalid_username");
  if (b.platform !== undefined && b.platform !== null && !["ps", "xbox"].includes(b.platform)) throw new HttpError(400, "invalid_platform");
  if (b.gamertag && b.gamertag.length > 32) throw new HttpError(400, "invalid_gamertag");
  if (b.username) {
    const taken = await env.DB.prepare("SELECT user_id FROM profiles WHERE username = ? AND user_id <> ?").bind(b.username, uid).first();
    if (taken) throw new HttpError(409, "username_taken");
  }
  await env.DB.prepare(
    `UPDATE profiles SET
       username = COALESCE(?1, username),
       platform = CASE WHEN ?2 = 1 THEN ?3 ELSE platform END,
       gamertag = CASE WHEN ?4 = 1 THEN ?5 ELSE gamertag END,
       updated_at = ?6
     WHERE user_id = ?7`,
  ).bind(
    b.username ?? null,
    b.platform !== undefined ? 1 : 0, b.platform ?? null,
    b.gamertag !== undefined ? 1 : 0, b.gamertag ?? null,
    now(), uid,
  ).run();
  return json({ profile: await profileOf(env, uid) });
});

route("DELETE", "/me", async (req, env) => {
  const uid = await requireUser(req, env);
  await env.DB.prepare("DELETE FROM users WHERE id = ?").bind(uid).run(); // a cascata: tutto il resto
  return json({ deleted: true });
});

// ── Collezione ──
route("GET", "/me/collection", async (req, env) => {
  const uid = await requireUser(req, env);
  const { results } = await env.DB.prepare("SELECT card_id, spares FROM collection WHERE user_id = ?").bind(uid).all<{ card_id: string; spares: number }>();
  const spares: Record<string, number> = {};
  for (const r of results) if (r.spares > 0) spares[r.card_id] = r.spares;
  return json({ owned: results.map((r) => r.card_id), spares });
});

route("PUT", "/me/collection", async (req, env) => {
  const uid = await requireUser(req, env);
  const b = await body<{ owned?: string[]; spares?: Record<string, number> }>(req);
  const owned = [...new Set(b.owned ?? [])];
  if (owned.length > 2000 || owned.some((id) => !CARD_RE.test(id))) throw new HttpError(400, "invalid_cards");
  const stmts = [env.DB.prepare("DELETE FROM collection WHERE user_id = ?").bind(uid)];
  for (const id of owned) {
    const sp = Math.max(0, Math.min(999, Math.floor(Number(b.spares?.[id] ?? 0))));
    stmts.push(env.DB.prepare("INSERT INTO collection (user_id, card_id, spares) VALUES (?, ?, ?)").bind(uid, id, sp));
  }
  await env.DB.batch(stmts); // tutto o niente
  return json({ saved: owned.length });
});

// ── Trofei (spuntati a mano) ──
route("GET", "/me/trophies", async (req, env) => {
  const uid = await requireUser(req, env);
  const { results } = await env.DB.prepare("SELECT trophy_id FROM trophies WHERE user_id = ?").bind(uid).all<{ trophy_id: string }>();
  return json({ trophies: results.map((r) => r.trophy_id) });
});

route("PUT", "/me/trophies", async (req, env) => {
  const uid = await requireUser(req, env);
  const { trophies = [] } = await body<{ trophies?: string[] }>(req);
  const ids = [...new Set(trophies)];
  if (ids.length > 500 || ids.some((t) => !/^[a-z0-9_-]{1,40}$/.test(t))) throw new HttpError(400, "invalid_trophies");
  await env.DB.batch([
    env.DB.prepare("DELETE FROM trophies WHERE user_id = ?").bind(uid),
    ...ids.map((t) => env.DB.prepare("INSERT INTO trophies (user_id, trophy_id) VALUES (?, ?)").bind(uid, t)),
  ]);
  return json({ saved: ids.length });
});

// ── Utenti ──
route("GET", "/users/search", async (req, env) => {
  await requireUser(req, env);
  const q = (new URL(req.url).searchParams.get("q") ?? "").trim();
  if (q.length < 2) return json({ users: [] });
  const { results } = await env.DB.prepare(
    "SELECT username, platform FROM profiles WHERE username LIKE ? ESCAPE '\\' ORDER BY username LIMIT 20",
  ).bind(q.replace(/[\\%_]/g, "\\$&") + "%").all();
  return json({ users: results });
});

route("GET", "/users/:username", async (req, env, [username]) => {
  await requireUser(req, env);
  const p = await env.DB.prepare(
    `SELECT p.user_id AS userId, p.username, p.platform, p.gamertag,
            (SELECT COUNT(*) FROM collection c WHERE c.user_id = p.user_id) AS stashed,
            (SELECT COUNT(*) FROM trophies t WHERE t.user_id = p.user_id) AS trophies
     FROM profiles p WHERE p.username = ?`,
  ).bind(decodeURIComponent(username)).first();
  if (!p) throw new HttpError(404, "user_not_found");
  return json({ user: p });
});

// ── Amici ──
route("GET", "/friends", async (req, env) => {
  const uid = await requireUser(req, env);
  const { results } = await env.DB.prepare(
    `SELECT f.status, f.created_at AS since,
            CASE WHEN f.user_id = ?1 THEN 'out' ELSE 'in' END AS direction,
            p.user_id AS userId, p.username, p.platform
     FROM friendships f
     JOIN profiles p ON p.user_id = CASE WHEN f.user_id = ?1 THEN f.friend_id ELSE f.user_id END
     WHERE f.user_id = ?1 OR f.friend_id = ?1
     ORDER BY p.username`,
  ).bind(uid).all();
  return json({ friends: results });
});

route("POST", "/friends/request", async (req, env) => {
  const uid = await requireUser(req, env);
  const { username } = await body<{ username?: string }>(req);
  const other = await env.DB.prepare("SELECT user_id FROM profiles WHERE username = ?").bind(username ?? "").first<{ user_id: string }>();
  if (!other) throw new HttpError(404, "user_not_found");
  if (other.user_id === uid) throw new HttpError(400, "cannot_add_yourself");
  const existing = await env.DB.prepare(
    "SELECT user_id, status FROM friendships WHERE (user_id=?1 AND friend_id=?2) OR (user_id=?2 AND friend_id=?1)",
  ).bind(uid, other.user_id).first<{ user_id: string; status: string }>();
  if (existing?.status === "accepted") return json({ status: "accepted" });
  if (existing && existing.user_id === other.user_id) {
    // l'altro mi aveva già chiesto l'amicizia → accetto direttamente
    await env.DB.prepare("UPDATE friendships SET status='accepted' WHERE user_id=? AND friend_id=?").bind(other.user_id, uid).run();
    return json({ status: "accepted" });
  }
  if (!existing) {
    await env.DB.prepare("INSERT INTO friendships (user_id, friend_id, status, created_at) VALUES (?, ?, 'pending', ?)").bind(uid, other.user_id, now()).run();
  }
  return json({ status: "pending" }, 201);
});

route("POST", "/friends/:id/accept", async (req, env, [fid]) => {
  const uid = await requireUser(req, env);
  const r = await env.DB.prepare("UPDATE friendships SET status='accepted' WHERE user_id=? AND friend_id=? AND status='pending'").bind(fid, uid).run();
  if (!r.meta.changes) throw new HttpError(404, "request_not_found");
  return json({ status: "accepted" });
});

route("DELETE", "/friends/:id", async (req, env, [fid]) => {
  const uid = await requireUser(req, env); // rifiuta, annulla o rimuove
  await env.DB.prepare("DELETE FROM friendships WHERE (user_id=?1 AND friend_id=?2) OR (user_id=?2 AND friend_id=?1)").bind(uid, fid).run();
  return json({ removed: true });
});

route("GET", "/friends/:id/spots", async (req, env, [fid]) => {
  const uid = await requireUser(req, env);
  if (!(await areFriends(env, uid, fid))) throw new HttpError(403, "not_friends");
  const { results } = await env.DB.prepare(`${SPOT_SELECT} WHERE s.user_id = ?2 AND s.hidden = 0 ORDER BY s.created_at DESC`).bind(uid, fid).all();
  return json({ spots: results.map(mapSpot) });
});

// ── Spot ──
route("GET", "/spots", async (req, env) => {
  const uid = (await userIdFrom(req, env)) ?? ""; // leggibili anche senza account
  const card = new URL(req.url).searchParams.get("card");
  const where = card ? "WHERE s.hidden = 0 AND s.card_id = ?2" : "WHERE s.hidden = 0";
  const stmt = env.DB.prepare(`${SPOT_SELECT} ${where} ORDER BY s.created_at DESC LIMIT 2000`);
  const { results } = await (card ? stmt.bind(uid, card) : stmt.bind(uid)).all();
  return json({ spots: results.map(mapSpot) });
});

// Un solo spot (pubblico): usato dall'app quando si apre un link condiviso.
route("GET", "/spots/:id", async (req, env, [sid]) => {
  const uid = (await userIdFrom(req, env)) ?? "";
  const r = await env.DB.prepare(`${SPOT_SELECT} WHERE s.hidden = 0 AND s.id = ?2`).bind(uid, sid).first();
  if (!r) throw new HttpError(404, "spot_not_found");
  return json({ spot: mapSpot(r) });
});

// Pagina pubblica di uno spot condiviso (WhatsApp, Instagram, Telegram…):
// anteprima con titolo, testo e foto (Open Graph), pulsante "Apri in Stash Club"
// e link per scaricare l'app. Italiano se il browser lo chiede, altrimenti inglese.
route("GET", "/s/:id", async (req, env, [sid]) => {
  const r = await env.DB.prepare(`${SPOT_SELECT} WHERE s.hidden = 0 AND s.id = ?2`).bind("", sid).first();
  const it = (req.headers.get("accept-language") ?? "").toLowerCase().startsWith("it");
  const origin = new URL(req.url).origin;
  if (!r) return html(spotPage(null, { it, origin, repo: env.REPO_URL }), 404);
  const sp = mapSpot(r) as Record<string, unknown> & { photoIds: string[] };
  const cardId = String(sp.cardId);
  const set = catalog.sets.find((x: { id: string }) => cardId.startsWith(x.id + "-"));
  const card = set?.cards.find((c: { id: string }) => c.id === cardId);
  return html(spotPage({
    id: String(sp.id),
    card: card?.name ?? cardId,
    set: set?.name ?? "",
    setId: set?.id ?? "",
    colour: card?.colour ?? "",
    area: (sp.area as string | null) ?? null,
    text: String(sp.text),
    author: (sp.author as string | null) ?? null,
    found: Number(sp.found) || 0,
    photo: sp.photoIds[0] ? `${origin}/photos/${sp.photoIds[0]}` : null,
  }, { it, origin, repo: env.REPO_URL }));
});

route("POST", "/spots", async (req, env) => {
  const uid = await requireUser(req, env);
  const prof = await profileOf(env, uid);
  if (!prof?.username) throw new HttpError(403, "username_required");

  let form: FormData;
  try {
    form = await req.formData();
  } catch {
    throw new HttpError(400, "multipart_required");
  }
  const cardId = String(form.get("cardId") ?? "");
  const x = Number(form.get("x")), y = Number(form.get("y"));
  const text = String(form.get("text") ?? "").trim();
  const area = String(form.get("area") ?? "").trim().slice(0, 60) || null;
  // Lingua riconosciuta dall'app sul telefono (codice BCP-47: "en", "it", "nl", "zh-Latn"…).
  const rawLang = String(form.get("lang") ?? "en");
  const lang = /^[a-z]{2,3}(-[A-Za-z]{2,4})?$/.test(rawLang) ? rawLang : "en";
  if (!CARD_RE.test(cardId)) throw new HttpError(400, "invalid_card");
  if (!(x >= 0 && x <= MAP_W && y >= 0 && y <= MAP_H)) throw new HttpError(400, "invalid_position");
  if (text.length < 3 || text.length > 280) throw new HttpError(400, "invalid_text");

  const photos = ["photo0", "photo1"].map((k) => form.get(k)).filter((f): f is File => f instanceof File && f.size > 0);
  if (form.getAll("photo2").length) throw new HttpError(400, "too_many_photos");
  for (const f of photos) {
    if (!PHOTO_TYPES.includes(f.type)) throw new HttpError(400, "invalid_photo_type");
    if (f.size > MAX_PHOTO_BYTES) throw new HttpError(413, "photo_too_large");
  }

  // Limite giornaliero contro lo spam
  const today = await env.DB.prepare("SELECT COUNT(*) AS n FROM spots WHERE user_id = ? AND created_at > ?").bind(uid, now() - 86400).first<{ n: number }>();
  if ((today?.n ?? 0) >= SPOTS_PER_DAY) throw new HttpError(429, "daily_limit");

  // Doppione: stessa carta a meno di DEDUP_RADIUS dalla posizione indicata.
  // La stessa carta in un altro punto della mappa è invece ammessa.
  const near = await env.DB.prepare(
    `${SPOT_SELECT} WHERE s.card_id = ?2 AND s.hidden = 0 AND ((s.x-?3)*(s.x-?3) + (s.y-?4)*(s.y-?4)) <= ?5 LIMIT 1`,
  ).bind(uid, cardId, x, y, DEDUP_RADIUS * DEDUP_RADIUS).first();
  if (near) throw new HttpError(409, "duplicate_spot", { existing: mapSpot(near) });

  const id = uuid();
  const stmts = [
    env.DB.prepare("INSERT INTO spots (id, card_id, user_id, x, y, area, text, lang, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)")
      .bind(id, cardId, uid, x, y, area, text, lang, now()),
  ];
  for (const [i, f] of photos.entries()) {
    stmts.push(env.DB.prepare("INSERT INTO spot_photos (id, spot_id, idx, mime, data) VALUES (?, ?, ?, ?, ?)")
      .bind(uuid(), id, i, f.type, await f.arrayBuffer()));
  }
  await env.DB.batch(stmts);
  const created = await env.DB.prepare(`${SPOT_SELECT} WHERE s.id = ?2`).bind(uid, id).first();
  return json({ spot: mapSpot(created!) }, 201);
});

route("DELETE", "/spots/:id", async (req, env, [sid]) => {
  const uid = await requireUser(req, env);
  const r = await env.DB.prepare("DELETE FROM spots WHERE id = ? AND user_id = ?").bind(sid, uid).run();
  if (!r.meta.changes) throw new HttpError(404, "spot_not_found");
  return json({ deleted: true });
});

route("POST", "/spots/:id/confirm", async (req, env, [sid]) => {
  const uid = await requireUser(req, env);
  if (!(await env.DB.prepare("SELECT 1 FROM spots WHERE id = ? AND hidden = 0").bind(sid).first())) throw new HttpError(404, "spot_not_found");
  const del = await env.DB.prepare("DELETE FROM spot_confirmations WHERE spot_id = ? AND user_id = ?").bind(sid, uid).run();
  if (!del.meta.changes) {
    await env.DB.prepare("INSERT INTO spot_confirmations (spot_id, user_id, created_at) VALUES (?, ?, ?)").bind(sid, uid, now()).run();
  }
  const c = await env.DB.prepare("SELECT COUNT(*) AS n FROM spot_confirmations WHERE spot_id = ?").bind(sid).first<{ n: number }>();
  return json({ foundByMe: !del.meta.changes, found: c?.n ?? 0 });
});

route("POST", "/spots/:id/report", async (req, env, [sid]) => {
  const uid = await requireUser(req, env);
  const { reason } = await body<{ reason?: string }>(req);
  const spot = await env.DB.prepare("SELECT user_id FROM spots WHERE id = ?").bind(sid).first<{ user_id: string }>();
  if (!spot) throw new HttpError(404, "spot_not_found");
  if (spot.user_id === uid) throw new HttpError(400, "cannot_report_own_spot");
  await env.DB.prepare("INSERT OR IGNORE INTO spot_reports (spot_id, user_id, reason, created_at) VALUES (?, ?, ?, ?)")
    .bind(sid, uid, (reason ?? "").slice(0, 200) || null, now()).run();
  const n = await env.DB.prepare("SELECT COUNT(*) AS n FROM spot_reports WHERE spot_id = ?").bind(sid).first<{ n: number }>();
  const hidden = (n?.n ?? 0) >= REPORTS_TO_HIDE;
  if (hidden) await env.DB.prepare("UPDATE spots SET hidden = 1 WHERE id = ?").bind(sid).run();
  return json({ reported: true, hidden });
});

route("GET", "/photos/:id", async (_req, env, [pid]) => {
  const p = await env.DB.prepare("SELECT mime, data FROM spot_photos WHERE id = ?").bind(pid).first<{ mime: string; data: ArrayBuffer | number[] }>();
  if (!p) throw new HttpError(404, "photo_not_found");
  const bytes = p.data instanceof ArrayBuffer ? p.data : new Uint8Array(p.data);
  return new Response(bytes, {
    headers: { "content-type": p.mime, "cache-control": "public, max-age=31536000, immutable" },
  });
});

// ───────────────────────────── entry point ─────────────────────────────
export default {
  async fetch(req: Request, env: Env): Promise<Response> {
    const path = new URL(req.url).pathname.replace(/\/+$/, "") || "/";
    try {
      let pathMatched = false;
      for (const [method, re, h] of routes) {
        const m = re.exec(path);
        if (!m) continue;
        pathMatched = true;
        if (method === req.method) return await h(req, env, m.slice(1));
      }
      throw new HttpError(pathMatched ? 405 : 404, pathMatched ? "method_not_allowed" : "not_found");
    } catch (e) {
      if (e instanceof HttpError) return json({ error: e.code, ...(e.extra as object | undefined) }, e.status);
      console.error(e);
      return json({ error: "internal" }, 500);
    }
  },
} satisfies ExportedHandler<Env>;
