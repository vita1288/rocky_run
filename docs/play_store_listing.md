# Rocky Run – Google Play listing

Copy these into Play Console → Grow → Store presence → Main store listing.

## App details
- **App name** (max 30): `Rocky Run`
- **Package name:** `com.jovita.rockyrun`
- **Category:** Game → Arcade
- **Tags:** Runner, Casual, Offline
- **Contact email:** jovitasutanto98@gmail.com
- **Privacy policy URL:** https://rockyrunwafel.vercel.app/privacy.html

## Short description (max 80)
EN: `Help Rocky the red toy poodle jump over rocks, grab bones and set a high score!`
ID: `Bantu Rocky si toy poodle merah lompati batu, ambil tulang, cetak skor tertinggi!`

## Full description (max 4000)
EN:
```
Meet Rocky, a fluffy red toy poodle who just loves to run!

Tap to jump over rocks, tap again in the air to double jump, and hold for an extra-high leap. Collect bones for bonus points, keep your 3 hearts safe, and see how far Rocky can go as the run gets faster and faster.

FEATURES
• Simple one-tap controls – easy to learn, hard to master
• Double jump and high jump for tricky rock combos
• 3 hearts per run, so one mistake isn't the end
• Collect bones for +25 points each – chain them for x2 and x3 combos
• 4 worlds to run through: Sunny Meadow, Autumn Woods, Sunset Valley and Starry Night
• Dodge rocks and birds
• Power-ups: shield, bone magnet and extra hearts
• Original music and punchy modern sound effects
• Play in portrait or landscape
• English and Bahasa Indonesia
• Optional Google sign-in: save your best score and climb the global leaderboard
• Works offline – no ads

How far can Rocky run? Beat your best score!
```

ID:
```
Kenalan dengan Rocky, toy poodle merah berbulu lembut yang hobinya berlari!

Ketuk untuk melompati batu, ketuk lagi di udara untuk lompat ganda, dan tahan untuk lompatan ekstra tinggi. Kumpulkan tulang untuk poin bonus, jaga 3 nyawamu, dan lihat seberapa jauh Rocky bisa berlari saat larinya makin cepat.

FITUR
• Kontrol satu ketukan – mudah dipelajari, seru untuk dikuasai
• Lompat ganda dan lompat tinggi untuk kombinasi batu yang sulit
• 3 nyawa per permainan
• Kumpulkan tulang, +25 poin per tulang – kombo berturut-turut untuk poin x2 dan x3
• 4 dunia: Padang Cerah, Hutan Musim Gugur, Lembah Senja, dan Malam Berbintang
• Hindari batu dan burung
• Power-up: perisai, magnet tulang, dan nyawa tambahan
• Musik orisinal dan efek suara modern yang seru
• Bisa dimainkan tegak maupun mendatar
• Bahasa Inggris dan Bahasa Indonesia
• Masuk dengan Google (opsional): simpan skor terbaik dan naik di papan peringkat global
• Bisa offline – tanpa iklan

Seberapa jauh Rocky bisa berlari? Kalahkan skor terbaikmu!
```

## Graphics checklist
| Asset | Size | Source |
| --- | --- | --- |
| App icon | 512 × 512 PNG | `docs/store/icon_512.png` |
| Feature graphic | 1024 × 500 PNG | `docs/store/feature_graphic_1024x500.png` |
| Phone screenshots | 2–8, 16:9 or 9:16, min 320 px | take from the release build on a phone |

## App content answers (Policy → App content)
- **Privacy policy:** URL above
- **Ads:** No, the app contains no ads
- **Account creation:** Yes, optional "Sign in with Google"; in-app deletion: Settings → Account → Delete account
- **App access:** All functionality available without special access
- **Content rating:** questionnaire → Game; no violence beyond cartoon obstacles. Answer **Yes** to "shares user info / users can see each other's info" (the public leaderboard shows first names), no chat → expected rating: Everyone / 3+
- **Target audience:** 13–15, 16–17, 18+ (do NOT tick under-13 groups; that triggers the Families policy)
- **Data safety** (because of the optional Google sign-in + leaderboard):
  - Data collected: **Personal info → Name, Email address**; **App activity → Other actions (best score)**; **App info → none**; Device IDs: none
  - Purpose: App functionality, Account management. Optional for the user: **Yes** (the game works without sign-in)
  - Data shared with third parties: **No** (Firebase is a service provider, not sharing)
  - Encrypted in transit: **Yes**. Users can request deletion: **Yes**
  - **Account deletion URL:** https://rockyrunwafel.vercel.app/privacy.html#delete-account
- **Government app / Financial features / Health:** No

## Release steps
1. `powershell -ExecutionPolicy Bypass -File tools\create_upload_key.ps1` (once; back up the key + password)
2. Raise `version:` in pubspec.yaml for every upload (now 1.1.0+2 → 1.1.1+3 ...)
3. `powershell -ExecutionPolicy Bypass -File tools\build_release.ps1` (analyze, tests, APK, AAB, website)
4. Upload `release\RockyRun-<version>.aab` to **Testing → Closed testing**
5. Keep ≥12 testers opted in for 14 consecutive days → Dashboard → **Apply for production**
