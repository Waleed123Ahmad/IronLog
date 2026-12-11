# IronLog

A fast, offline strength-training log built with Flutter. It remembers every set, shows last time's numbers behind today's, and runs a rest timer that reaches your lock screen. No account and no server: data stays on the phone.

**Publishing to the stores? Start with [FOR_ABDULLAH.md](FOR_ABDULLAH.md).**

- **Free:** logging, last-time "ghost" numbers, supersets, set types, RPE, warm-up calculator, notes, rest timer (live lock-screen countdown on Android), history, records, CSV import from Strong/Hevy and CSV export.
- **Pro ($9.99 one-time, product `ironlog_pro`):** full progress history, plate calculator, auto-progressing programs, muscle map, automatic backups, accent themes.

## Develop

```
flutter pub get
flutter test
flutter run
```

Data is one JSON file in app storage (`lib/data/storage_io.dart`); the web build uses local storage.

## Release

See [store/RELEASE.md](store/RELEASE.md) for the step-by-step guide to Google Play and the App Store, [store/LISTING.md](store/LISTING.md) for the store text, and [PRIVACY.md](PRIVACY.md) for the privacy policy. Store screenshots, icons and videos are in `store/`; the scripts that make them are in `branding/`.
