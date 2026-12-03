/**
 * Pagine pubbliche servite dal Worker:
 *   GET /         → home page del progetto (richiesta da Google per pubblicare il login)
 *   GET /privacy  → informativa privacy EN/IT (richiesta da Google e linkata dall'app)
 * Nessun file esterno, nessun font o script di terze parti.
 */

const UPDATED = "2 December 2026";

const page = (title: string, content: string, head = "") => `<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>${title}</title>${head}
<style>
  :root{--bg:#0B0A0A;--bord:#7A1A2C;--white:#F7F3EE;--gold:#D4AF5A;--muted:#b9ada6}
  *{box-sizing:border-box}
  body{margin:0;background:radial-gradient(120% 60% at 50% 0%,#3a0d18 0%,var(--bg) 60%);color:var(--white);
       font:16px/1.6 system-ui,-apple-system,"Segoe UI",Roboto,sans-serif;min-height:100vh}
  main{max-width:720px;margin:0 auto;padding:48px 22px 64px}
  h1{font:italic 700 2.4rem/1.1 Georgia,"Times New Roman",serif;margin:.2em 0}
  h2{font-size:1.15rem;margin:2em 0 .4em;color:var(--gold)}
  h3{font-size:1rem;margin:1.4em 0 .3em}
  p,li{color:var(--muted)} strong{color:var(--white)}
  a{color:var(--gold)}
  .tag{letter-spacing:.18em;text-transform:uppercase;font-size:.75rem;color:var(--gold)}
  .card{background:rgba(255,255,255,.05);border:1px solid rgba(255,255,255,.1);border-radius:18px;padding:18px 22px;margin:22px 0}
  .btn{display:inline-block;background:var(--bord);color:var(--white);text-decoration:none;padding:12px 22px;border-radius:999px;font-weight:600;margin:6px 8px 6px 0}
  .btn.ghost{background:transparent;border:1px solid rgba(255,255,255,.25)}
  footer{margin-top:48px;font-size:.85rem;color:#8a7f79;border-top:1px solid rgba(255,255,255,.08);padding-top:18px}
  hr{border:0;border-top:1px solid rgba(255,255,255,.1);margin:40px 0}
</style></head><body><main>${content}
<footer>Unofficial fan app · not affiliated with Rockstar Games or Take-Two Interactive.
Game names are used only to identify the items tracked.<br>
<a href="/">Home</a> · <a href="/privacy">Privacy</a></footer>
</main></body></html>`;

export function homePage(repoUrl: string): string {
  return page("Stash Club — Collect. Flex. Stash in.", `
<div class="tag">Stash Club</div>
<h1>Collect. Flex. Stash in.</h1>
<p>Stash Club is a free, unofficial companion app to track the collectible cards hidden in GTA&nbsp;VI:
a showcase of your collection, a community map of card spots, friends and per-platform trophies.</p>
<div class="card">
  <strong>Download</strong>
  <p>The Android app is distributed as an APK through GitHub Releases.</p>
  <a class="btn" href="${repoUrl}/releases/latest">Latest release</a>
  <a class="btn ghost" href="/privacy">Privacy policy</a>
</div>
<p lang="it"><strong>IT</strong> — Stash Club è un'app gratuita e non ufficiale per tenere traccia delle carte
collezionabili di GTA&nbsp;VI: vetrina della collezione, mappa degli spot della community, amici e trofei.</p>`);
}

export function privacyPage(contact: string): string {
  const mail = `<a href="mailto:${contact}">${contact}</a>`;
  return page("Stash Club — Privacy policy", `
<div class="tag">Stash Club</div>
<h1>Privacy policy</h1>
<p>Last updated: ${UPDATED}</p>

<h2>In short</h2>
<p>You can use Stash Club <strong>without an account</strong>: your collection then stays only on your phone.
If you sign in with Google, we store the minimum needed to sync your collection and use the social features.
No ads, no tracking, no analytics SDKs, and we never sell or share your data.</p>

<h2>What we store when you sign in</h2>
<ul>
  <li><strong>Google account identifier and email address</strong> — to recognise you. We do not store your name or photo from Google, and we never get your Google password.</li>
  <li><strong>Profile</strong> — the username you choose, and optionally your platform (PlayStation/Xbox) and gamertag.</li>
  <li><strong>Collection and trophies</strong> — which cards you own, your spares, and the trophies you tick.</li>
  <li><strong>Friends</strong> — friend requests and accepted friendships.</li>
  <li><strong>Spots you share</strong> — card, map position, description and up to two in-game screenshots. Spots are public and show your username. "Found" confirmations and reports are linked to your account.</li>
</ul>
<p>Your email is never shown to other users. Other users can see your username, platform, gamertag, how many cards and trophies you have, and your public spots.</p>

<h2>Why (legal basis)</h2>
<p>We process this data only to provide the service you request (performance of a contract, GDPR art.&nbsp;6(1)(b)),
and to keep the community map free of spam and abuse (legitimate interest, art.&nbsp;6(1)(f)).</p>

<h2>Where it is stored</h2>
<p>Data is stored on Cloudflare (Workers and D1 database), which acts as our processor.
Sign-in is handled by Google. Both may process data outside the UK/EU under standard contractual safeguards.</p>

<h2>How long</h2>
<p>As long as your account exists. When you delete your account, all the data above is erased immediately and permanently,
including your spots and photos. Technical server logs are kept by Cloudflare for a few days at most.</p>

<h2>Your rights</h2>
<p>You can access, correct, export or delete your data at any time. You can <strong>delete your account directly in the app</strong>
(Profile → Delete account) or by writing to ${mail}. You can also lodge a complaint with your data protection authority
(e.g. ICO in the UK, Garante Privacy in Italy).</p>

<h2>Children</h2>
<p>Stash Club is not directed at children under 16, and GTA VI is rated for adults.</p>

<h2>Contact</h2>
<p>${mail}</p>

<hr>

<h2 lang="it">Informativa privacy (IT)</h2>
<div lang="it">
<p>Puoi usare Stash Club <strong>senza account</strong>: la collezione resta solo sul tuo telefono.
Se accedi con Google salviamo il minimo indispensabile per sincronizzare la collezione e usare le funzioni social.
Niente pubblicità, niente tracciamento, nessun SDK di analisi; non vendiamo né cediamo i tuoi dati.</p>
<h3>Cosa salviamo</h3>
<ul>
  <li><strong>Identificativo dell'account Google ed email</strong>, per riconoscerti (non salviamo nome e foto di Google e non riceviamo mai la tua password).</li>
  <li><strong>Profilo</strong>: lo username scelto e, se vuoi, piattaforma e gamertag.</li>
  <li><strong>Collezione e trofei</strong>: carte possedute, doppioni, trofei spuntati.</li>
  <li><strong>Amici</strong>: richieste e amicizie accettate.</li>
  <li><strong>Spot condivisi</strong>: carta, posizione, descrizione e fino a due screenshot del gioco. Gli spot sono pubblici e mostrano il tuo username.</li>
</ul>
<p>La tua email non è mai visibile agli altri utenti.</p>
<h3>Base giuridica, conservazione e diritti</h3>
<p>Trattiamo i dati per fornirti il servizio (art. 6.1.b GDPR) e per proteggere la mappa da spam e abusi (art. 6.1.f).
I dati sono ospitati su Cloudflare; l'accesso è gestito da Google. Restano finché esiste il tuo account:
cancellandolo dall'app (Profilo → Elimina account) o scrivendo a ${mail}, vengono eliminati subito e per sempre.
Puoi chiedere accesso, rettifica o esportazione e rivolgerti al Garante Privacy.</p>
</div>`);
}

// ───────────────────────────── spot condiviso ─────────────────────────────

const esc = (s: string) =>
  s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;").replace(/'/g, "&#39;");

export type SharedSpot = {
  id: string; card: string; set: string; setId: string; colour: string;
  area: string | null; text: string; author: string | null; found: number; photo: string | null;
};

const COLOURS_IT: Record<string, string> = {
  STANDARD: "Standard", GOLD: "Oro", SILVER: "Argento", BRONZE: "Bronzo", MAROON: "Bordeaux", GREEN: "Verde",
  TEAL: "Verde acqua", ORANGE: "Arancione", BRIGHT_ORANGE: "Arancione acceso", WHITE: "Bianco", PINK: "Rosa",
  PURPLE: "Viola", YELLOW: "Giallo", RED: "Rosso", BLUE: "Blu",
};

/**
 * Pagina di uno spot condiviso. Le app di messaggistica leggono i tag Open Graph
 * per l'anteprima; "Apri in Stash Club" usa un intent Android che apre l'app
 * sullo spot se è installata, altrimenti porta alla pagina di download.
 */
export function spotPage(sp: SharedSpot | null, o: { it: boolean; origin: string; repo: string }): string {
  const t = o.it
    ? { open: "Apri in Stash Club", get: "Scarica l'app", gone: "Spot non trovato", goneText: "Questo spot è stato rimosso o il link non è valido.", by: "segnalato da", conf: "conferme", photo: "Screenshot del giocatore" }
    : { open: "Open in Stash Club", get: "Get the app", gone: "Spot not found", goneText: "This spot was removed or the link is not valid.", by: "shared by", conf: "confirmations", photo: "Player screenshot" };
  const releases = `${o.repo}/releases/latest`;
  if (!sp) {
    return page(`Stash Club — ${t.gone}`, `
<div class="tag">Stash Club</div>
<h1>${t.gone}</h1>
<p>${t.goneText}</p>
<a class="btn" href="${esc(releases)}">${t.get}</a>`);
  }
  const colour = sp.colour === "UNKNOWN" || !sp.colour ? ""
    : o.it ? (COLOURS_IT[sp.colour] ?? sp.colour)
    : sp.colour.charAt(0) + sp.colour.slice(1).toLowerCase().replace(/_/g, " ");
  const meta = [sp.set, colour, sp.area].filter(Boolean).join(" · ");
  const title = `${sp.card} — Stash Club`;
  const desc = `${meta}. ${sp.text}`.slice(0, 280);
  // Senza screenshot: l'illustrazione della serie dal repository pubblico.
  const image = sp.photo ?? `${o.repo.replace("https://github.com/", "https://raw.githubusercontent.com/")}/HEAD/assets/cards/${sp.setId}.webp`;
  const intent = `intent://spot/${encodeURIComponent(sp.id)}#Intent;scheme=stashclub;package=com.twofriends.lab.stash_club;S.browser_fallback_url=${encodeURIComponent(releases)};end`;
  const head = `
<meta property="og:type" content="website">
<meta property="og:site_name" content="Stash Club">
<meta property="og:title" content="${esc(title)}">
<meta property="og:description" content="${esc(desc)}">
<meta property="og:image" content="${esc(image)}">
<meta property="og:url" content="${esc(`${o.origin}/s/${sp.id}`)}">
<meta name="twitter:card" content="summary_large_image">
<meta name="description" content="${esc(desc)}">`;
  return page(esc(title), `
<div class="tag">Stash Club · ${esc(meta)}</div>
<h1>${esc(sp.card)}</h1>
<div class="card">
  <p style="color:var(--white);font-size:1.1rem">${esc(sp.text)}</p>
  ${sp.photo ? `<img src="${esc(sp.photo)}" alt="${t.photo}" style="width:100%;border-radius:14px;margin:6px 0 10px">` : ""}
  <p>${sp.author ? `${t.by} <strong>@${esc(sp.author)}</strong> · ` : ""}${sp.found} ${t.conf}</p>
</div>
<a class="btn" href="${esc(intent)}">${t.open}</a>
<a class="btn ghost" href="${esc(releases)}">${t.get}</a>`, head);
}
