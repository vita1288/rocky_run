![Rocky Run](docs/store/feature_graphic_1024x500.png)

# Rocky Run 🐩

An endless runner starring **Rocky**, a fluffy caramel toy poodle. Jump over rocks, grab bones, keep your 3 hearts and beat your best score.
Built with Flutter for **Android**, **Web** and **Windows**. Created by Vitashopper.

🎮 **Play online:** https://rockyrunwafel.vercel.app

![Gameplay and game over](docs/images/gameplay.png)

## Features
- **Rocky**: curly caramel toy poodle drawn in code (or your own painted frames, see [Custom Rocky art](#custom-rocky-art)), with run, jump, idle-blink and crash animations
- **Controls**: tap / Space to jump, tap again for a double jump, hold for a higher jump
- **3 hearts** with short invincibility after a hit; bones worth **+25**; a chime every **500** points
- **4 worlds** that change every 1500 points: Sunny Meadow, Autumn Woods, Sunset Valley and Starry Night (layered mountains, trees, bushes, flowers, stars and fireflies)
- **Birds** from 1200 points: run under them or double jump over
- **Power-ups**: shield (rocks and birds burst), bone magnet, extra heart
- **Bone combos**: 10 in a row = x2 points, 20 in a row = x3; bone rows, arcs over rocks and high rows for double jumps
- **Finish line at 999,999**: reach it and the run ends with a win screen
- **Google sign-in (optional, Firebase)**: best score saved to the cloud, global **leaderboard** (top 20 + your rank), in-app account deletion. Setup: `tools\setup_firebase.ps1`
- **2.5D look**: depth-shaded ground with parallax pebble rows, shadows under every object, chunky raised UI; on-screen pause button
- **Hard mode at 10,000 points**: orange sky, much higher speed, more birds, tighter rock gaps and back-to-back rock combos
- **Pause**: the Back button (or Esc), switching apps or hiding the browser tab pauses the run; tap to continue
- **Modern original audio**: plucked guitar, marimba, pad and drums loop (`tools/gen_audio.py`) plus punchy runner-style sound effects: whooshes, coin-like bone blings, power-up sweeps, shield smash, combo jingle (`tools/gen_sfx.py`), all synthesised, no samples
- **How to Play** guide before every run, **Settings** page (music / sound volume, English / Bahasa Indonesia, best score, about)
- Landscape and portrait, phone-friendly wording, iPhone Safari optimisations (no zoom / scroll, instant Web Audio sound effects)
- Custom app icon for Android (adaptive), Windows and Web; Play Store ready (package `com.jovita.rockyrun`, target API 36)

## How to Play guide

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
| Dodge the rocks | 3 hearts; each rock bump costs one, lose all 3 and it's game over |
| Watch the birds | From 1200 points; stay on the ground to pass under, or double jump over |
| Grab bones & combos | +25 each; 10 in a row = x2, 20 in a row = x3 |
| Power-ups | Shield (6 s, obstacles burst), magnet (8 s), extra heart |
| New worlds | Scenery changes every 1500 points |
| Hard mode at 10,000 | Sky turns orange: much faster, more birds, closer rocks and rock combos |
| Pause | Back button or leaving the app pauses the run; tap to continue |
| Sound & language | ⚙ Settings on the title screen; speaker button for a quick mute |

## Controls
| Action | Phone | Keyboard |
| --- | --- | --- |
| Jump / start | Tap | Space, ↑, W |
| Double jump | Tap again in the air | Press again in the air |
| Pause / back | Phone Back button | Esc |
| How to Play / Settings | ? / ⚙ buttons | H / S |
| Mute | Speaker button | M |

## Settings

![Settings](docs/images/settings.png)

## Run it
```bash
flutter pub get
flutter run            # pick Chrome, Windows or an Android device
```

## Build a release
One click (analyze + tests + APK + AAB + website, results in `release\`):
```powershell
powershell -ExecutionPolicy Bypass -File tools\build_release.ps1          # build everything
powershell -ExecutionPolicy Bypass -File tools\build_release.ps1 -Deploy  # ...and publish the website to Vercel
```
Or step by step:
```bash
flutter build appbundle --release   # Google Play -> build/app/outputs/bundle/release/app-release.aab
flutter build apk --release         # Android APK -> build/app/outputs/flutter-apk/app-release.apk
flutter build web --release         # Website     -> build/web (deploy to Vercel)
```

## Guides
| Guide | What's inside |
| --- | --- |
| [Release Guide (PDF)](docs/Rocky_Run_Release_Guide.pdf) | APK + signing key, website (now on Vercel, see build_release.ps1), release checklist, troubleshooting |
| [Play Store listing](docs/play_store_listing.md) | Store texts (EN / ID), graphics, App content answers, release steps |
| [Store graphics](docs/store/) | 512 × 512 icon and 1024 × 500 feature graphic |
| [Privacy policy](https://rockyrunwafel.vercel.app/privacy.html) | No data collected; best score and settings stay on the device |

Signing key for Google Play (one time): `powershell -ExecutionPolicy Bypass -File tools\create_upload_key.ps1`

## Custom Rocky art
Put painted frames (Rocky facing right, plain background) named `run_1` … `run_4`, `jump`, `idle_1`, `idle_2`, `hurt` in a folder and run:
```bash
python tools/prepare_sprites.py <folder>
```
They are cleaned up and saved to `assets/sprites/`; the game uses them automatically instead of the drawn Rocky.

## Project structure
```
lib/main.dart                     game screen: world, score bar, title / pause / game-over cards, back button
lib/game.dart                     game state, physics, spawning, collisions, hearts, hard mode
lib/painters.dart                 sky / hills / ground / rocks / bones + the drawn Rocky
lib/rocky_sprites.dart            optional painted Rocky frames (assets/sprites/)
lib/game_audio.dart               sound effects + looping music
lib/web_sfx*.dart                 Web Audio sound effects + tab-visibility hook (web only)
lib/strings.dart                  English / Indonesian text, keyboard vs touch wording
lib/pages/how_to_play_page.dart   How to Play guide (wide-screen panel + phone layout)
lib/pages/settings_page.dart      Settings page
lib/ui/                           shared colours, styles and small art icons
assets/audio/                     music and sound effects (.wav)
assets/icon/                      app icon source images (1024 px)
tools/gen_audio.py                regenerates all audio (needs numpy)
tools/prepare_sprites.py          prepares painted Rocky frames
tools/create_upload_key.ps1       creates the Google Play upload key
web/privacy.html                  privacy policy page
```
