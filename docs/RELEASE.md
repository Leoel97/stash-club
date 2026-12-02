# Stash Club – configurazione da app ufficiale

Passi da fare **una volta sola** dopo aver copiato i file della v0.2.

## 1. Icona e schermata di avvio

```bash
flutter pub get
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

Generano da soli icone Android (anche adattiva e monocromatica per Android 13+) e iOS,
e la schermata di avvio nera con il logo (anche Android 12+). Rilanciali solo se cambi i PNG in `assets/brand/`.

## 2. Nome sotto l'icona

- **Android** – `android/app/src/main/AndroidManifest.xml`, nel tag `<application>`:
  `android:label="Stash Club"`
- **iOS** – `ios/Runner/Info.plist`:
  `<key>CFBundleDisplayName</key><string>Stash Club</string>`

## 3. Firma dell'APK di rilascio

1. Crea la chiave (una volta, conservala al sicuro: senza non puoi aggiornare l'app):
   ```bash
   keytool -genkey -v -keystore android/app/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Copia `android/key.properties.example` in `android/key.properties` e inserisci le password.
3. In `android/app/build.gradle.kts`:

   In cima al file, prima di `plugins {`:
   ```kotlin
   import java.io.FileInputStream
   import java.util.Properties

   val keystoreProperties = Properties()
   val keystorePropertiesFile = rootProject.file("key.properties")
   if (keystorePropertiesFile.exists()) {
       keystoreProperties.load(FileInputStream(keystorePropertiesFile))
   }
   ```
   Dentro `android { ... }`, prima di `buildTypes`:
   ```kotlin
   signingConfigs {
       create("release") {
           keyAlias = keystoreProperties["keyAlias"] as String?
           keyPassword = keystoreProperties["keyPassword"] as String?
           storeFile = keystoreProperties["storeFile"]?.let { file(it) }
           storePassword = keystoreProperties["storePassword"] as String?
       }
   }
   ```
   E in `buildTypes { release { ... } }` sostituisci la riga `signingConfig = ...` con:
   ```kotlin
   signingConfig = if (keystorePropertiesFile.exists()) signingConfigs.getByName("release")
                   else signingConfigs.getByName("debug")
   ```
4. Aggiungi a `.gitignore`:
   ```
   android/key.properties
   *.jks
   *.keystore
   ```
5. APK firmato in locale: `flutter build apk --release`
   → `build/app/outputs/flutter-apk/app-release.apk`

## 4. Release automatiche su GitHub

GitHub compila e pubblica l'APK da solo ogni volta che crei un tag di versione.

**4.1 – Repository.** Crea su GitHub un repository (es. `Leoel97/stash-club`) e carica il progetto:
```bash
git init
git add .
git commit -m "Stash Club 0.2.0"
git branch -M main
git remote add origin https://github.com/Leoel97/stash-club.git
git push -u origin main
```
Prima del primo commit controlla con `git status` che `key.properties` e `upload-keystore.jks` NON compaiano (sezione 3, punto 4).

**4.2 – Chiave in formato testo.** GitHub non accetta file come Secret, quindi la chiave va convertita in testo (Base64).
Su Windows, in PowerShell dalla cartella del progetto:
```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("android\app\upload-keystore.jks")) | Set-Clipboard
```
Il testo finisce negli appunti, pronto da incollare.

**4.3 – Secrets.** Su GitHub: repository → Settings → Secrets and variables → Actions → New repository secret. Crea questi 4:

| Nome | Valore |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | il testo copiato al punto 4.2 |
| `ANDROID_KEYSTORE_PASSWORD` | la password del keystore |
| `ANDROID_KEY_PASSWORD` | la stessa password del keystore |
| `ANDROID_KEY_ALIAS` | `upload` |

**4.4 – Pubblicare una versione.**
```bash
git tag v0.2.0
git push origin v0.2.0
```
Nella scheda **Actions** parte "Release APK" (circa 5–10 minuti). Alla fine, in **Releases** trovi la release `v0.2.0` con `StashClub-v0.2.0.apk` allegato e le note generate dai commit.
Se fallisce, apri il job in Actions: l'errore più comune è un Secret scritto male.

## 5. Versionamento

Formato `MAGGIORE.MINORE.CORREZIONE+BUILD` (es. `0.2.0+2`), da aggiornare insieme in `pubspec.yaml` e `lib/app/version.dart`.

- **CORREZIONE** (0.2.0 → 0.2.1): solo bug fix di una versione già pubblicata.
- **MINORE** (0.2 → 0.3): nuove funzioni.
- **MAGGIORE** (0.x → 1.0): prima uscita pubblica ufficiale.
- **BUILD** (+2 → +3): sale di 1 a ogni APK che distribuisci, sempre (Android rifiuta un aggiornamento con build uguale o più bassa).
- Le correzioni fatte **prima** di pubblicare una versione restano dentro quella versione: niente nuovo numero.
- Un tag `vX.Y.Z` si crea solo quando pubblichi davvero, mai per lavoro in corso.
