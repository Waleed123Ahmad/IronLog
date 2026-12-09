# Releasing IronLog

A step-by-step guide to putting IronLog on Google Play and the App Store. The store text is in [LISTING.md](LISTING.md), and the images and videos are in this folder.

## 0. Decide once, before the first upload

**App ID.** It is currently `com.ironlog.ironlog` on both platforms. It can never change after the first upload, so if you want it under your own developer name, change it first:

- Android: `applicationId` and `namespace` in `android/app/build.gradle.kts`, and the Kotlin package folder under `android/app/src/main/kotlin/`.
- iOS: `PRODUCT_BUNDLE_IDENTIFIER` in Xcode (Runner target → Signing & Capabilities).

**Version.** This is `version: 1.0.0+1` in `pubspec.yaml`. Raise the `+N` build number for every upload.

## 1. Set up the project

```
git clone https://github.com/Waleed123Ahmad/IronLog.git
cd IronLog
flutter pub get
flutter test
```

You need Flutter 3.38 or newer (it was built with 3.50) and Android SDK platform 37.

## 2. Google Play

### 2.1 Create the upload key (once)

```
keytool -genkey -v -keystore ~/ironlog-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Then create `android/key.properties`. Git ignores this file; never commit it.

```
storePassword=<the password you chose>
keyPassword=<the password you chose>
keyAlias=upload
storeFile=/full/path/to/ironlog-upload.jks
```

Back up the `.jks` file and its passwords somewhere safe. Play App Signing holds the real signing key, so a lost upload key can be reset, but resetting it is slow.

### 2.2 Build

```
flutter build appbundle --release
```

The output is `build/app/outputs/bundle/release/app-release.aab`. With `key.properties` present, the build is signed with your upload key.

### 2.3 Play Console

1. **Create app:** name IronLog, App, Free. Accept the declarations.
2. **Set up your app** (dashboard checklist). Answers are in [LISTING.md](LISTING.md):
   - Privacy policy URL
   - App access: all features available
   - Ads: no
   - Content rating
   - Target audience
   - Data safety: no data collected
   - Government app: no
   - Health apps: it is a fitness log. Declare "Fitness/activity tracking" if the form asks, with no health data shared.
3. **Store listing:** name, short and full description, `google/icon-512.png`, `google/feature-graphic-1024x500.png` and the 7 images in `google/screenshots/`. Upload `google/promo-1080x1920.mp4` to YouTube and paste the link as the video.
4. **Monetize → Products → In-app products:** create `ironlog_pro`, name "IronLog Pro", price $9.99, then **Activate** it. The app looks up this exact ID.
5. **Testing → Internal testing:** create a release and upload the `.aab`. Add testers, install from the opt-in link and check that the purchase works with a license-tester account (Setup → License testing).
6. **New personal developer accounts:** Google requires a closed test with at least 12 testers for 14 days before production access. Organization accounts skip this.
7. **Production:** create a release, add the same `.aab` (or a newer build), roll out, and submit for review.

## 3. App Store (needs a Mac with Xcode)

### 3.1 Signing

1. Open `ios/Runner.xcworkspace` in Xcode.
2. Runner target → **Signing & Capabilities:** pick your Team. Keep "Automatically manage signing" on, and set the bundle ID (see step 0).
3. **+ Capability → In-App Purchase.**
4. The app is set to iPhone only, so no iPad screenshots are needed.

### 3.2 App Store Connect

1. **Apps → + → New App:** iOS, name IronLog, language English, your bundle ID, any SKU (e.g. `ironlog-ios`).
2. **App Information:** category Health & Fitness, privacy policy URL, age rating questionnaire (all No, so 4+).
3. **App Privacy:** "Data Not Collected".
4. **Monetization → In-App Purchases → +:** type Non-Consumable, reference name "IronLog Pro", product ID `ironlog_pro`, price $9.99. Add a display name and description, plus a review screenshot (use `apple/screenshots-6.9/06-pro.png`).
5. **Version 1.0:**
   - Upload the 6 images from `apple/screenshots-6.9/`; `screenshots-6.5/` is optional.
   - Add `apple/app-preview-886x1920.mp4` as the app preview.
   - Paste the promotional text, description, keywords, support URL and review notes from [LISTING.md](LISTING.md).
   - Under In-App Purchases, attach `ironlog_pro` to this version (Apple reviews the first purchase with the app).

### 3.3 Build and upload

```
flutter build ipa --release
```

Then open `build/ios/archive/Runner.xcarchive` in Xcode (Window → Organizer) and choose **Distribute App → App Store Connect → Upload**. You can also drag `build/ios/ipa/*.ipa` into the Transporter app.

When the build finishes processing (10–30 minutes), select it on the version page, answer the export compliance question (no non-exempt encryption; the Info.plist already says so) and click **Add for Review**.

### 3.4 Before submitting, test on a real iPhone

- Tick a set, lock the phone and check the "Rest over" alert arrives.
- Buy Pro with a Sandbox account (Settings → App Store → Sandbox Account), then delete and reinstall the app and use **Restore purchase**.

## 4. Updating the app later

1. Bump `version:` in `pubspec.yaml`, e.g. `1.0.1+2`.
2. `flutter build appbundle` / `flutter build ipa`.
3. Upload to each store with release notes.

## 5. Rebuilding store images

```
pip install pillow av numpy
python branding/logos.py apply bar      # app icons for every platform
python branding/store_assets.py         # screenshots, store icons, feature graphic
python branding/make_video.py           # app preview + promo video
```

The raw app captures are in `branding/screens/` and the raw recording is in `branding/video/raw.mp4`. To retake them, build with `flutter build apk --release --dart-define=IRONLOG_DEMO=true`. That build shows "Load demo history" and a free Pro unlock under More; store builds never include them.
