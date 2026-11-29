![Rocky Run](docs/store/feature_graphic_1024x500.png)

# Rocky Run 🐩

A free endless runner starring **Rocky**, a fluffy red toy poodle. Jump over rocks, dodge birds, grab bones, chain combos, collect power-ups, climb the global leaderboard and try to reach the finish line at **999,999**.
Built with Flutter for **Android**, **Web** and **Windows**. Created by Vitashopper.

🎮 **Play online:** https://rockyrunwafel.vercel.app
📲 **Get the app (PWA / APK / iPhone):** https://rockyrunwafel.vercel.app/download

![Gameplay and game over](docs/images/gameplay.png)

## What's new in v1.1
- 4 worlds, birds, power-ups, bone combos and a finish line at 999,999
- Much harder **hard mode from 10,000 points**
- 3D-style lighting on Rocky, rocks and power-ups, plus modern effects (speed lines, shockwaves, flashes, debris, squash & stretch)
- Punchy new sound effects
- Optional **Google sign-in**: cloud best score and a global **leaderboard**
- Website moved to **Vercel**, with "Get the app" (PWA install, APK download, iPhone Home Screen guide)
- Smoother, identical movement on iPhone Safari, Android and PC (fixed-step physics + sprite caching)

## Features

### Gameplay
- **One-tap controls**: tap / Space to jump, tap again in the air for a double jump, hold for a higher jump
- **3 hearts** with a short safe time after a hit
- **4 worlds**, changing every 1,500 points: Sunny Meadow → Autumn Woods → Sunset Valley → Starry Night (stars, moon, fireflies)
- **Birds** from 1,200 points: stay on the ground to run under them, or double jump over
- **Power-ups**: shield (6 s, rocks and birds burst), bone magnet (8 s), extra heart
- **Bones & combos**: +25 each; 10 in a row = **x2**, 20 in a row = **x3**; bone rows, arcs over rocks and high rows for double jumps
- **Hard mode at 10,000**: speed jumps to 950 and keeps climbing to 1,300, gaps keep shrinking, more and faster birds, more rock combos, rarer power-ups and a shorter safe time
- **Finish line at 999,999**: the run ends with a win screen
- **Pause**: on-screen button, phone Back button or Esc; switching apps or tabs pauses automatically

### Look & feel
- **Rocky**: drawn in code with 3D "toy figure" lighting (or your own painted / 3D-rendered frames, see [Custom Rocky art](#custom-rocky-art)), with run, jump, idle-blink and crash animations, squash & stretch
- **2.5D scenery**: layered mountains, hills, trees, bushes, depth-shaded ground with parallax pebble rows, shadows under every object, 3D rocks
- **Modern effects**: speed lines, power-up flash and shockwave rings, rock debris on shield smash, bones flying into the counter, popping score text, smooth fades (no blinking)
- **Chunky raised UI**: big PLAY button, raised score chips and cards
- **Audio**: original music loop (`tools/gen_audio.py`) and runner-style sound effects: whooshes, coin-like bone blings, power-up sweeps, shield smash, combo jingle (`tools/gen_sfx.py`), all synthesised, no samples
- **English / Bahasa Indonesia**, landscape and portrait, phone-friendly wording

### Online (optional)
- **Google sign-in** (Firebase Authentication) on the website and Android app
- **Cloud best score** that follows the player to any phone or browser
- **Global leaderboard**: top 20 plus your own rank; public first name + best score only
- **In-app account deletion** (Settings → Account), as Google Play requires
- **Firestore rules**: players can only write their own entry, scores are capped at 999,999 and can only go up
- The game works fully without signing in

### Performance
- **Fixed-step physics** (1/120 s): jumps and collisions are identical at 30, 60 or 120 fps, and a slow frame can never let Rocky pass through a rock
- **Sprite cache**: rocks, bones, birds, power-ups and Rocky's frames are drawn once into images and reused; gradients and text are cached too
- iPhone Safari tweaks: no zoom / scroll / bounce, instant Web Audio sound effects

## How to Play

**PC / web (wide screen)**

![How to Play on a wide screen](docs/images/how_to_play_wide.png)

**Phone (landscape and portrait)**

![How to Play on a phone](docs/images/how_to_play.png)

| Rule | What it means |
| --- | --- |
| Run! | Rocky runs on his own and gets faster over time |
| Jump | Tap anywhere (PC: Space / ↑ / W) |
| Double jump | Tap again while Rocky is in the air |
| High or low | Hold for a high jump, quick tap for a short hop |
| Dodge the rocks | 3 hearts; each bump costs one, lose all 3 and it's game over |
| Watch the birds | From 1,200 points; stay on the ground to pass under, or double jump over |
| Grab bones & combos | +25 each; 10 in a row = x2, 20 in a row = x3 |
| Shield / magnet / heart | 6 s of safety / bones fly to Rocky for 8 s / +1 heart |
| New worlds | Scenery changes every 1,500 points |
| Hard mode at 10,000 | Orange sky: much faster, more birds, closer rocks and rock combos |
| Finish line | Reach 999,999 and you win |
| Leaderboard | Sign in with Google (optional) to save your best and compete |

## Controls
| Action | Phone | Keyboard |
| --- | --- | --- |
| Jump / start | Tap | Space, ↑, W |
| Double jump | Tap again in the air | Press again in the air |
| Pause | ⏸ button or phone Back button | Esc |
| How to Play / Settings | ? / ⚙ buttons | H / S |
| Mute | Speaker button | M |

## Settings

![Settings](docs/images/settings.png)

Music and sound volume, language, best score, Google account (sign in / sign out / delete account) and about.

## Install
| Platform | How |
| --- | --- |
| Android | **Get the app** on the title screen → *Install app* (PWA) or *Download APK*; or open [/download](https://rockyrunwafel.vercel.app/download) |
| iPhone / iPad | Safari → Share → **Add to Home Screen** (full screen, like an app) |
| PC | Play in the browser, or use Chrome / Edge's install icon in the address bar |
| Google Play | Coming soon (package `com.jovita.rockyrun`) |

## Run it
```bash
flutter pub get
flutter run            # pick Chrome, Windows or an Android device
flutter test           # game logic tests
```

## Build & deploy
One click: analyze → tests → APK → AAB → website (results in `release\`, logs in `release\logs\`):
```powershell
powershell -ExecutionPolicy Bypass -File tools\build_release.ps1                  # build everything
powershell -ExecutionPolicy Bypass -File tools\build_release.ps1 -Deploy          # ...and publish to rockyrunwafel.vercel.app
powershell -ExecutionPolicy Bypass -File tools\build_release.ps1 -WebOnly -Deploy # website only
```
- The APK is also published on the website as `/rocky-run.apk` (used by "Get the app" and `/download`).
- Deploys always go to the Vercel project **rockyrunwafel** (`tools/vercel_project.json`). Vercel also prints a one-off snapshot link per deploy; share https://rockyrunwafel.vercel.app.

Step by step:
```bash
flutter build appbundle --release   # Google Play -> build/app/outputs/bundle/release/app-release.aab
flutter build apk --release         # Android APK -> build/app/outputs/flutter-apk/app-release.apk
flutter build web --release         # Website     -> build/web
```

## Firebase (Google sign-in + leaderboard)
Project **rockyrunwafel** (free Spark plan): Google sign-in, Firestore in Jakarta (`asia-southeast2`), rules in [`firestore.rules`](firestore.rules), config in `lib/firebase_options.dart`.
- Web sign-in runs through the game's own domain (`/__/auth` is forwarded to Firebase in `web/vercel.json`), so it works on Safari and new Chrome.
- Android sign-in needs the app's signing-key fingerprints in Firebase: run `tools\show_fingerprints.ps1` and add the SHA-1 / SHA-256 values (and, after the first Play upload, Play's app signing key).
- New Firebase project from scratch: `tools\setup_firebase.ps1`.

## Guides
| Guide | What's inside |
| --- | --- |
| [Release Guide (PDF)](docs/Rocky_Run_Release_Guide.pdf) | APK + signing key, release checklist, troubleshooting |
| [Play Store listing](docs/play_store_listing.md) | Store texts (EN / ID), graphics, Data safety and App content answers, release steps |
| [Store graphics](docs/store/) | 512 × 512 icon and 1024 × 500 feature graphic |
| [Privacy policy](https://rockyrunwafel.vercel.app/privacy.html) | Nothing collected without sign-in; optional Google sign-in stores name, email and best score; [account deletion](https://rockyrunwafel.vercel.app/privacy.html#delete-account) |

Signing key for Google Play (one time): `powershell -ExecutionPolicy Bypass -File tools\create_upload_key.ps1`

## Custom Rocky art
For a fully 3D-rendered Rocky, put painted or 3D-rendered frames (Rocky facing right, plain background) named `run_1` … `run_4`, `jump`, `idle_1`, `idle_2`, `hurt` in a folder and run:
```bash
python tools/prepare_sprites.py <folder>
```
They are cleaned up and saved to `assets/sprites/`; the game uses them automatically instead of the drawn Rocky.

## Project structure
```
lib/main.dart                       game screen: world, score bar, title / pause / game-over cards, sign-in, "Get the app"
lib/game.dart                       game state, fixed-step physics, spawning, collisions, power-ups, combos, hard mode
lib/painters.dart                   worlds (sky, mountains, trees, ground), objects, effects, sprite cache, the drawn Rocky
lib/cloud_save.dart                 Google sign-in, cloud best score, leaderboard (Firebase)
lib/firebase_options.dart           Firebase project settings (web + Android)
lib/rocky_sprites.dart              optional painted Rocky frames (assets/sprites/)
lib/game_audio.dart                 sound effects + looping music
lib/web_sfx*.dart                   Web Audio sound effects + tab-visibility hook (web only)
lib/web_install*.dart               PWA install / platform detection for "Get the app" (web only)
lib/strings.dart                    English / Indonesian text, keyboard vs touch wording
lib/pages/how_to_play_page.dart     How to Play guide
lib/pages/settings_page.dart        Settings (sound, language, best score, account)
lib/pages/leaderboard_page.dart     global leaderboard
lib/ui/                             colours, button styles, small art icons
assets/audio/                       music and sound effects (.wav)
assets/icon/                        app icon source images (1024 px)
web/                                index.html, manifest (PWA), privacy.html, download.html, vercel.json
firestore.rules                     Firestore security rules (leaderboard)
tools/build_release.ps1             one-click build + deploy
tools/setup_firebase.ps1            one-time Firebase setup
tools/show_fingerprints.ps1         signing-key fingerprints for Android sign-in
tools/gen_audio.py / gen_sfx.py     regenerate music / sound effects (needs numpy)
tools/prepare_sprites.py            prepares painted Rocky frames
tools/create_upload_key.ps1         creates the Google Play upload key
test/widget_test.dart               game logic tests
```

---
Created by **Vitashopper**. Rocky Run is free, with no ads.
