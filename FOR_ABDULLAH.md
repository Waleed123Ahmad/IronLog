# Publishing IronLog: start here

Hi Abdullah, IronLog is ready to publish. Everything you need is in this repo. The full guide is [store/RELEASE.md](store/RELEASE.md), and the store text is in [store/LISTING.md](store/LISTING.md) (Arabic: [LISTING.ar.md](store/LISTING.ar.md), Turkish: [LISTING.tr.md](store/LISTING.tr.md)). Below is the short version.

You can also open this folder in Claude Code and say: "Read FOR_ABDULLAH.md and walk me through publishing IronLog step by step."

**About the app**
- It's built with Flutter. You need Flutter 3.38 or newer and Android SDK platform 37.
- There's no backend or account system. All data stays on the phone.
- It's in English, Arabic and Turkish.
- It has one in-app purchase, "IronLog Pro": $9.99, one-time, product ID `ironlog_pro`.

## 0. Before the first upload

- The app ID is `com.ironlog.ironlog` on both Android and iOS. It can never change after the first upload, so if you want your own, change it first. RELEASE.md step 0 says where.
- The version is `1.0.0+1` in `pubspec.yaml`. Raise the `+1` for every new upload.

## 1. Set up

```
git clone https://github.com/Waleed123Ahmad/IronLog.git
cd IronLog
flutter pub get
flutter test
```

## 2. Google Play

1. Create an upload key (once):
   ```
   keytool -genkey -v -keystore ~/ironlog-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
   Then create `android/key.properties`. Never commit this file; git already ignores it.
   ```
   storePassword=...
   keyPassword=...
   keyAlias=upload
   storeFile=/full/path/to/ironlog-upload.jks
   ```
   Back up the `.jks` file and its passwords.
2. Build:
   ```
   flutter build appbundle --release
   ```
   The bundle is at `build/app/outputs/bundle/release/app-release.aab`.
3. In Play Console, create the app (IronLog, App, Free). Then fill in the setup checklist with the answers in `store/LISTING.md`:
   - privacy policy URL
   - no ads
   - data safety: no data collected
   - content rating
   - target audience
4. Store listing: use the texts from LISTING.md and the images in `store/google/`, plus the Arabic and Turkish translations.
5. Monetize → In-app products: create `ironlog_pro`, set it to $9.99, and **activate** it.
6. Upload the `.aab` to **Internal testing** first. Test the purchase with a license-tester account.
7. If your developer account is personal and new, Google requires a closed test with 12 testers for 14 days before production.
8. Then create a production release and submit it for review.

## 3. App Store (needs a Mac with Xcode)

1. Open `ios/Runner.xcworkspace`. Under Runner → Signing & Capabilities, pick your team, set the bundle ID and add the **In-App Purchase** capability.
2. Make sure the Paid Apps agreement is signed in App Store Connect, or the purchase won't work.
3. In App Store Connect, create a new app (iOS, IronLog, Health & Fitness). Set App Privacy to "Data Not Collected" and the age rating to 4+.
4. Create the In-App Purchase: Non-Consumable, `ironlog_pro`, $9.99. Use `store/apple/screenshots-6.9/06-pro.png` as its review screenshot.
5. Version 1.0:
   - screenshots from `store/apple/screenshots-6.9/`
   - preview video `store/apple/app-preview-886x1920.mp4`
   - text and review notes from LISTING.md
   - Arabic and Turkish text from LISTING.ar.md and LISTING.tr.md
   - attach `ironlog_pro` to the version
6. Build and upload:
   ```
   flutter build ipa --release
   ```
   Then upload the archive from Xcode Organizer, or the `.ipa` through Transporter.
7. Before you submit, test on a real iPhone:
   - Tick a set, lock the phone, and check the "Rest over" alert arrives.
   - Buy Pro with a Sandbox account.
   - Delete and reinstall the app, then check that **Restore purchase** works.

## Links for the store forms

- Privacy policy: https://github.com/Waleed123Ahmad/IronLog/blob/main/PRIVACY.md
- Support: https://github.com/Waleed123Ahmad/IronLog/issues

Tell me if anything fails or a store rejects it, and send me the exact error message.
