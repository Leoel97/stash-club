-- Stash Club – schema database (Cloudflare D1 / SQLite)
-- Si può rilanciare senza perdere dati: crea solo ciò che manca.

CREATE TABLE IF NOT EXISTS users (
  id          TEXT PRIMARY KEY,              -- uuid interno
  google_sub  TEXT NOT NULL UNIQUE,          -- id stabile dell'account Google
  email       TEXT,
  created_at  INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS profiles (
  user_id     TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  username    TEXT UNIQUE COLLATE NOCASE,    -- nome pubblico, scelto al primo accesso
  platform    TEXT CHECK (platform IN ('ps', 'xbox') OR platform IS NULL),
  gamertag    TEXT,
  updated_at  INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS collection (
  user_id     TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  card_id     TEXT NOT NULL,                 -- es. "fla-01"
  spares      INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (user_id, card_id)
);

CREATE TABLE IF NOT EXISTS trophies (
  user_id     TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  trophy_id   TEXT NOT NULL,
  PRIMARY KEY (user_id, trophy_id)
);

CREATE TABLE IF NOT EXISTS friendships (
  user_id     TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,  -- chi invia
  friend_id   TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,  -- chi riceve
  status      TEXT NOT NULL CHECK (status IN ('pending', 'accepted')),
  created_at  INTEGER NOT NULL,
  PRIMARY KEY (user_id, friend_id)
);
CREATE INDEX IF NOT EXISTS idx_friend_in ON friendships(friend_id, status);

CREATE TABLE IF NOT EXISTS spots (
  id          TEXT PRIMARY KEY,
  card_id     TEXT NOT NULL,
  user_id     TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  x           REAL NOT NULL,                 -- coordinate mappa 0..1060
  y           REAL NOT NULL,                 -- coordinate mappa 0..1403
  area        TEXT,
  text        TEXT NOT NULL,
  lang        TEXT NOT NULL DEFAULT 'en',
  hidden      INTEGER NOT NULL DEFAULT 0,    -- 1 = nascosto dalle segnalazioni
  created_at  INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_spots_card ON spots(card_id);
CREATE INDEX IF NOT EXISTS idx_spots_user ON spots(user_id);

-- Foto degli spot (max 2 per spot), salvate già compresse dall'app.
CREATE TABLE IF NOT EXISTS spot_photos (
  id          TEXT PRIMARY KEY,
  spot_id     TEXT NOT NULL REFERENCES spots(id) ON DELETE CASCADE,
  idx         INTEGER NOT NULL,
  mime        TEXT NOT NULL,
  data        BLOB NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_photos_spot ON spot_photos(spot_id);

CREATE TABLE IF NOT EXISTS spot_confirmations (
  spot_id     TEXT NOT NULL REFERENCES spots(id) ON DELETE CASCADE,
  user_id     TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at  INTEGER NOT NULL,
  PRIMARY KEY (spot_id, user_id)
);

CREATE TABLE IF NOT EXISTS spot_reports (
  spot_id     TEXT NOT NULL REFERENCES spots(id) ON DELETE CASCADE,
  user_id     TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  reason      TEXT,
  created_at  INTEGER NOT NULL,
  PRIMARY KEY (spot_id, user_id)
);
