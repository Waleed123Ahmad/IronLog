# IronLog store listing

Copy these into App Store Connect and Google Play Console. Character limits are noted; every field below fits.

The app is in English, Arabic and Turkish. Arabic and Turkish store text: [LISTING.ar.md](LISTING.ar.md), [LISTING.tr.md](LISTING.tr.md).

Before release, a native speaker should check each language. Send them `translation-review-ar.csv` or `translation-review-tr.csv` (opens in Excel or Google Sheets; every app string and exercise name, with a column for corrections) together with the matching LISTING file.

## Shared

| Field | Value |
|---|---|
| App name | IronLog |
| Category | Health & Fitness |
| Price | Free, with one in-app purchase |
| In-app purchase | **IronLog Pro**, product ID `ironlog_pro`, one-time (non-consumable), $9.99 |
| Privacy policy URL | https://github.com/Waleed123Ahmad/IronLog/blob/main/PRIVACY.md |
| Support URL | https://github.com/Waleed123Ahmad/IronLog/issues (or the developer's support email/site) |
| Age rating | 4+ (Apple) / Everyone (Google): no user content, ads, gambling or mature themes |

## App Store (Apple)

**Subtitle** (30 max)

> Offline gym log & rest timer

**Promotional text** (170 max)

> Log every set against last time, rest with a timer that buzzes on your lock screen, and watch your lifts climb. No account, no subscription. Your data stays on your phone.

**Keywords** (100 max, comma separated, no spaces)

> workout,gym,log,lifting,strength,tracker,weightlifting,rest timer,progressive overload,plates

**Description** (4000 max)

> IronLog is a fast, offline workout log for people who lift. It remembers every set and shows you what to beat next time.
>
> LOG FAST
> • Last session's weight and reps sit faintly behind today's numbers, so you always know what to beat
> • Tap +/− or type a number; tick a set and the rest timer starts
> • Warm-up, drop and failure sets, RPE, supersets and notes
> • Warm-up calculator that builds your ramp-up sets for you
>
> REST TIMER
> • Starts when you tick a set; −15 s, +15 s or skip
> • Alerts you when rest is over, even with the screen locked
>
> SEE YOUR PROGRESS
> • Estimated max, top set and volume charts for every lift
> • Personal records called out the moment you hit them
> • Full history, week streaks and a summary after every workout
>
> YOUR DATA, YOUR PHONE
> • No account, no sign-up, no ads, no tracking
> • Works with no signal
> • Import your history from Strong or Hevy; export to CSV any time
> • In English, Arabic and Turkish
>
> IRONLOG PRO, ONE PAYMENT
> One $9.99 purchase unlocks Pro for good. No subscription.
> • Full progress history beyond 3 months
> • Plate calculator for your gym's plates, in kg or lb
> • Programs that set your next weights after every session
> • Muscle map: weekly sets per muscle group
> • Automatic daily backups, plus one tap to save to iCloud Drive
> • Accent colour themes
>
> Logging, last-time numbers, the rest timer, history and CSV export are free forever.

**What's New** (version 1.0.0)

> First release.

**App Review notes**

> IronLog has no account or login and works fully offline. To see a populated app quickly: tap "Let's lift", pick "Push, pull, legs", start a routine and tick a few sets. Pro is a non-consumable in-app purchase (ironlog_pro); "Restore purchase" is on the Pro screen (More → IronLog Pro).

**App Privacy (nutrition label):** Data Not Collected.

**Export compliance:** the app uses no non-exempt encryption (`ITSAppUsesNonExemptEncryption = NO` is already in Info.plist).

## Google Play

**Short description** (80 max)

> Offline gym log: beat last time on every set. Rest timer on your lock screen.

**Full description** (4000 max): use the App Store description above. For Play, add this line to the REST TIMER section:

> • Live countdown on your lock screen with −15 s, +15 s and Skip buttons

**Data safety form**

- Does your app collect or share any of the required user data types? **No**
- Is all of the user data collected by your app encrypted in transit? Not applicable (no data collected)
- Do you provide a way for users to request that their data is deleted? Not applicable: data is only on the device and is removed when the app is uninstalled

**Content rating (IARC questionnaire):** category "Utility, Productivity, Communication or Other"; answer No to violence, sexuality, language, controlled substances, gambling and user-to-user interaction. Expected rating: Everyone / PEGI 3.

**Ads:** No ads.

**Target audience:** 18+ (or 13+). It is not designed for children.

**App access:** all functionality is available without special access.

**Permissions you may be asked to justify**

- `SCHEDULE_EXACT_ALARM`: the rest timer alert fires exactly when the user's rest ends. Android asks the user to allow it.
- `POST_PROMOTED_NOTIFICATIONS`: shows the rest countdown as a Live Update on Android 16.

## Assets in this folder

| File | Use |
|---|---|
| `apple/app-icon-1024.png` | App Store icon (already in the Xcode asset catalog, so Xcode uploads it) |
| `apple/screenshots-6.9/` | iPhone 6.9" screenshots, 1320×2868 (required) |
| `apple/screenshots-6.5/` | iPhone 6.5" screenshots, 1284×2778 (optional; Apple scales 6.9" if missing) |
| `apple/app-preview-886x1920.mp4` | App preview video, 28.6 s, 30 fps, H.264 + AAC |
| `google/icon-512.png` | Play Store icon, 512×512 |
| `google/feature-graphic-1024x500.png` | Play feature graphic |
| `google/screenshots/` | Phone screenshots, 1080×1920 |
| `google/promo-1080x1920.mp4` | Upload to YouTube (unlisted is fine) and paste the link in Play Console as the promo video |

To rebuild them: `python branding/store_assets.py` (screenshots, icons, feature graphic) and `python branding/make_video.py` (videos). To change the logo: `python branding/logos.py apply <plate|bar|mono>` then rebuild.
