# Stash Club – Backend (Cloudflare Worker + D1) e accesso con Google

Il backend vive nella cartella `backend/` del repo. È un **Cloudflare Worker**
(TypeScript, nessun framework) con un database **D1** (SQLite gestito).
Tutto rientra nel piano gratuito di Cloudflare e non serve una carta di credito:
anche le foto degli spot (max 2, max 400 KB ciascuna, compresse dall'app) stanno in D1.

```
backend/
├── package.json      script npm (dev, deploy, typecheck, db:init…)
├── wrangler.toml     configurazione del Worker: nome, database, Web Client ID
├── schema.sql        tabelle del database (si può rilanciare: crea solo ciò che manca)
├── tsconfig.json     configurazione TypeScript
├── src/pages.ts      home page e informativa privacy (richieste da Google)
├── .gitignore        esclude node_modules, .wrangler, .dev.vars
└── src/index.ts      tutto il codice dell'API
```

Come funziona l'accesso:

1. L'app chiede a Google di far accedere l'utente e riceve un **ID token** (firmato da Google).
2. L'app lo manda a `POST /auth/google`.
3. Il Worker controlla la firma con le chiavi pubbliche di Google, verifica che il token
   sia stato emesso per **il nostro** Web Client ID e che non sia scaduto.
4. Se tutto va bene crea l'utente (solo la prima volta) e restituisce un **token di sessione**
   firmato con il nostro segreto `JWT_SECRET`, valido 30 giorni.
5. Tutte le altre chiamate usano l'header `Authorization: Bearer <token di sessione>`.

Il Worker non salva nome, foto o altri dati di Google: solo l'id stabile dell'account (`sub`)
e l'email. Il nome pubblico è lo **username** scelto dall'utente nell'app.

---

## 1. Google Cloud – credenziali per "Accedi con Google"

Serve una volta sola. Tutto dal browser.

### 1.1 Progetto

1. Vai su <https://console.cloud.google.com/> con l'account Google che userai per l'app.
2. In alto, selettore progetti → **Nuovo progetto** → nome `Stash Club` → **Crea**.
3. Assicurati che il progetto selezionato in alto sia `Stash Club`.

### 1.2 Schermata di consenso (Google Auth Platform)

1. Menu ☰ → **API e servizi** → **Schermata consenso OAuth**
   (si apre "Google Auth Platform"). Clicca **Inizia**.
2. **Informazioni sull'app**: nome `Stash Club`, email di assistenza = la tua. Avanti.
3. **Pubblico**: **Esterno**. Avanti.
4. **Dati di contatto**: la tua email. Avanti, accetta le norme, **Crea**.
5. **Non pubblicare ancora**: per farlo Google vuole la home page e l'informativa privacy,
   che sono servite dal Worker stesso. Si pubblica alla fine, al punto 2.6.

### 1.3 Client "Applicazione web" (quello che legge il backend)

1. Google Auth Platform → **Client** → **Crea client**.
2. Tipo: **Applicazione web**, nome `Stash Club API`. Non compilare altro → **Crea**.
3. Copia l'**ID client** (finisce con `.apps.googleusercontent.com`).
   Lo incolli in **due** posti:
   - `backend/wrangler.toml` → `GOOGLE_WEB_CLIENT_ID`
   - nell'app (Passo B, te lo dirò io dove).

   Il "client secret" **non serve**: non copiarlo da nessuna parte.

### 1.4 Client "Android" (uno per ogni chiave che firma l'app)

Google lascia accedere solo un'app con quel package **e** firmata con una chiave nota.
Ne servono due: la chiave di debug (`flutter run`) e la tua upload key (APK di release).

Recupera le impronte SHA-1 dal PC, in PowerShell dalla cartella del progetto:

```powershell
cd android
.\gradlew signingReport
cd ..
```

Nell'output cerca i blocchi `Variant: debug` e `Variant: release` e copia le righe `SHA1:`.
(Se la release non compare, in alternativa:
`keytool -list -v -keystore android\app\upload-keystore.jks -alias upload` e inserisci la password.)

Poi, per **ciascuna** delle due SHA-1:

1. Google Auth Platform → **Client** → **Crea client** → tipo **Android**.
2. Nome `Stash Club Android debug` (o `release`).
3. Nome pacchetto: `com.twofriends.lab.stash_club`
4. Impronta SHA-1: incolla quella corrispondente → **Crea**.

L'ID di questi client Android **non va copiato** da nessuna parte: Google li usa da solo
per riconoscere l'app.

---

## 2. Cloudflare – database e Worker

Ti serve un account gratuito su <https://dash.cloudflare.com/sign-up> (nessuna carta).
Prima di tutto, in `backend/wrangler.toml` compila `CONTACT_EMAIL` con l'email di assistenza
(la stessa della schermata di consenso): compare pubblicamente nell'informativa privacy.
Node.js è già installato sul tuo PC (lo usi per gli altri progetti).

Tutti i comandi sono in PowerShell, dalla **cartella `backend`** del repo.

> **Account dedicato.** Il sottodominio `*.workers.dev` è uno per account, e i limiti del
> piano gratuito (richieste al giorno, spazio D1) sono condivisi tra tutti i Worker dell'account.
> Per questo Stash Club usa un **account Cloudflare suo** (es. sottodominio `stashclub`),
> separato da quello di tombola e SudoSchool.
> Wrangler è collegato a un account alla volta: per passare da uno all'altro
> `npx wrangler logout` e poi `npx wrangler login` (nel browser scegli l'account giusto).

### 2.1 Dipendenze e login

```powershell
cd backend
npm install
npx wrangler login
```

`wrangler login` apre il browser: accedi a Cloudflare e clicca **Allow**.

### 2.2 Database D1

```powershell
npx wrangler d1 create stash-club
```

Nell'output trovi `database_id = "xxxxxxxx-xxxx-..."`. Copialo in `backend/wrangler.toml`
al posto di `INCOLLA_QUI_IL_DATABASE_ID`.
Se Wrangler ti chiede se vuoi aggiungere la configurazione al file in automatico,
rispondi **No**: il blocco `[[d1_databases]]` c'è già.

Crea le tabelle sul database online:

```powershell
npm run db:init:remote
```

(Wrangler chiede conferma per un'operazione remota: rispondi **y**.)

### 2.3 Segreto per i token di sessione

Genera una stringa casuale lunga:

```powershell
node -e "console.log(require('crypto').randomBytes(48).toString('base64url'))"
```

e salvala come segreto del Worker (te la chiede, incollala e premi Invio):

```powershell
npx wrangler secret put JWT_SECRET
```

Se il Worker non esiste ancora, Wrangler chiede di crearlo: rispondi **y**.

> Il segreto vive **solo** su Cloudflare. Non scriverlo in nessun file del repo.
> Se un giorno lo cambi, tutti gli utenti dovranno rifare l'accesso (nessun dato perso).

### 2.4 Pubblicazione

```powershell
npx wrangler deploy
```

La prima volta Cloudflare può chiederti di scegliere il tuo sottodominio `workers.dev`
(es. `lello`). Alla fine stampa l'indirizzo dell'API, tipo:

```
https://stash-club-api.<tuo-sottodominio>.workers.dev
```

**Annotalo**: serve all'app nel Passo B.

### 2.5 Verifica

```powershell
curl.exe https://stash-club-api.<tuo-sottodominio>.workers.dev/health
curl.exe https://stash-club-api.<tuo-sottodominio>.workers.dev/spots
curl.exe https://stash-club-api.<tuo-sottodominio>.workers.dev/me
```

Risultati attesi:

| Chiamata  | Risposta corretta                                   |
|-----------|-----------------------------------------------------|
| `/health` | `{"ok":true,"service":"stash-club-api"}`            |
| `/spots`  | `{"spots":[]}` (database collegato e tabelle create) |
| `/me`     | `{"error":"unauthorized"}` (protezione attiva)       |

Apri anche nel browser `https://stash-club-api.<tuo-sottodominio>.workers.dev/` (home page)
e `/privacy` (informativa EN/IT): devono comparire le due pagine con i tuoi dati.

### 2.6 Google: Branding e pubblicazione del login

Ora che le pagine esistono, torna su Google Auth Platform:

1. **Branding**:
   - Home page dell'applicazione: `https://stash-club-api.<tuo-sottodominio>.workers.dev/`
   - Link alle norme sulla privacy: `https://stash-club-api.<tuo-sottodominio>.workers.dev/privacy`
   - Termini di servizio: lascia vuoto (facoltativo)
   - **Domini autorizzati** → Aggiungi dominio: `<tuo-sottodominio>.workers.dev`
   - Logo: **lascialo vuoto** (caricare un logo obbliga alla verifica di Google, che richiede settimane)
   - Salva.
2. **Pubblico** → **Pubblica app** → Conferma. Lo stato diventa "In produzione".

Il login vero con Google lo verifichiamo nel Passo B, dal telefono.

---

## 3. Aggiornamenti futuri

| Cosa è cambiato                | Comando (da `backend/`)       |
|--------------------------------|-------------------------------|
| `src/index.ts`                 | `npx wrangler deploy`         |
| `schema.sql` (nuove tabelle)   | `npm run db:init:remote`, poi `npx wrangler deploy` |
| `wrangler.toml`                | `npx wrangler deploy`         |
| Controllo del codice           | `npm run typecheck`           |

Il backend **non** passa dal workflow di GitHub delle release: si pubblica con
`wrangler deploy` dal tuo PC. Il codice però sta nel repo, versionato insieme all'app.

Log in tempo reale (utile se qualcosa non va): `npx wrangler tail`.

---

### Aggiornare il catalogo delle carte

Il catalogo è **un solo file**, `assets/data/catalog.json`, usato sia dall'app (copia inclusa
nell'APK) sia dal Worker (`GET /catalog`). Per pubblicare nomi o colori nuovi:

1. modifica `assets/data/catalog.json` e **aumenta `version` di 1**;
2. da `backend/`: `npx wrangler deploy`.

Le app installate lo scaricano in background e lo usano dal **prossimo avvio**.
Non cambiare mai l'`id` di una carta già pubblicata: è quello salvato nelle collezioni
e negli spot. Si possono cambiare nome, colore e numero, e aggiungere carte nuove.

## 4. Elenco delle API

Legenda: 🔓 senza accesso · 🔐 serve il token di sessione

| Metodo e percorso | | Cosa fa |
|---|---|---|
| `GET /` | 🔓 | Home page del progetto (HTML) |
| `GET /privacy` | 🔓 | Informativa privacy EN/IT (HTML) |
| `GET /health` | 🔓 | Controllo che il servizio sia su |
| `GET /app/latest` | 🔓 | Ultima release su GitHub (versione, link all'APK, note), in cache 30 minuti: serve all'avviso di aggiornamento |
| `GET /catalog?v=N` | 🔓 | Catalogo carte; se `N` è già l'ultima versione risponde `{upToDate:true}` |
| `POST /auth/google` `{idToken}` | 🔓 | Accesso: restituisce `{token, userId, isNew, profile}` |
| `GET /me` | 🔐 | Il mio profilo |
| `PUT /me/profile` `{username?, platform?, gamertag?}` | 🔐 | Username 3–20 caratteri (lettere, numeri, `_` `.`), unico senza distinzione maiuscole; platform `ps`/`xbox` |
| `DELETE /me` | 🔐 | Cancella l'account e **tutti** i dati collegati (richiesto da GDPR/Play Store) |
| `GET` / `PUT /me/collection` `{owned:[], spares:{}}` | 🔐 | Collezione completa (il PUT sostituisce tutto in un colpo solo) |
| `GET` / `PUT /me/trophies` `{trophies:[]}` | 🔐 | Trofei spuntati a mano |
| `GET /me/stats` | 🔐 | Numeri per le medaglie: spot pubblicati, spot verificati (≥3 conferme di altri), conferme date agli altri, amici, `founder` |
| `GET /spots/:id` | — | Un solo spot (usato quando l'app si apre da un link condiviso) |
| `GET /s/:id` | — | Pagina pubblica dello spot condiviso: anteprima Open Graph per WhatsApp/Instagram/Telegram, pulsante "Apri in Stash Club" (intent `stashclub://spot/<id>`, se l'app non c'è porta alla release) |
| `GET /users/search?q=` | 🔐 | Cerca username che iniziano con `q` (min 2 caratteri) |
| `GET /users/:username` | 🔐 | Profilo pubblico con numero di carte e trofei |
| `GET /friends` | 🔐 | Amici e richieste (`direction`: `in` ricevute, `out` inviate) |
| `POST /friends/request` `{username}` | 🔐 | "Add friend". Se l'altro ti aveva già chiesto l'amicizia, diventa subito accettata |
| `POST /friends/:userId/accept` | 🔐 | Accetta una richiesta ricevuta |
| `DELETE /friends/:userId` | 🔐 | Rifiuta, annulla o rimuove un'amicizia |
| `GET /friends/:userId/spots` | 🔐 | Spot condivisi da un amico (solo se l'amicizia è accettata) |
| `GET /spots[?card=fla-04]` | 🔓 | Spot visibili, con conteggio "Found" e id delle foto |
| `POST /spots` (multipart) | 🔐 | Nuovo spot: `cardId, x, y, text, area?, lang, photo0?, photo1?` |
| `DELETE /spots/:id` | 🔐 | Cancella un mio spot |
| `POST /spots/:id/confirm` | 🔐 | "Found": aggiunge o toglie la mia conferma (non tocca la collezione) |
| `POST /spots/:id/report` `{reason?}` | 🔐 | Segnala. Con 3 segnalazioni di utenti diversi lo spot viene nascosto |
| `GET /photos/:id` | 🔓 | Immagine di uno spot (messa in cache per un anno dal telefono) |

### Regole sugli spot

- **Doppioni**: se esiste già uno spot visibile per la **stessa carta** entro 40 unità di mappa (mappa 1060×1403)
  (≈ un isolato), la richiesta viene rifiutata con `409 duplicate_spot` e la risposta contiene
  lo spot esistente, così l'app può mostrarlo e proporre "Found" invece di crearne un altro.
  La stessa carta in un **altro punto** della mappa è ammessa.
- Max 2 foto per spot, JPEG/PNG/WebP, 400 KB ciascuna (l'app le comprime prima dell'invio).
- Testo da 3 a 280 caratteri. Per pubblicare serve aver scelto uno username.
- Max 20 spot al giorno per utente (anti-spam).
- Non si può segnalare un proprio spot.

### Errori

Ogni errore ha la forma `{"error":"codice"}` con lo stato HTTP adatto (400, 401, 403, 404, 409,
413, 429). L'app traduce il codice in un messaggio EN/IT.
