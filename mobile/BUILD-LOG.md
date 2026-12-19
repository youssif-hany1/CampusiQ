# CampusIQ Mobile — Build Log

Standing rule: dedicated log, evidence first. Steps, decisions,
verification results, honest gaps.

## 2026-12-15 — Initial build

### Inputs read
- Mobile design PDF `CampusIQ___Login.pdf` (6 screens rendered
  and inspected: Login navy hero, Home stats + energy chart,
  Rooms, Sensors 144/138/6, Devices Control, Energy Analytics).
- Web app `campusiq-web/src/config.js`, `src/data/seed.js`,
  `docs/API-CONTRACT.md` — data model/numbers/topics ported 1:1.
- Flutter-course requirements map (BLoC, Hive/SQFlite, Dio,
  forms/validation). Eng. Hossam approval to reuse for the
  course still pending; user said build anyway.

### Decisions
- Branding: Banha University, Team Top 10, generic
  "Administrator" user. No personal name anywhere (grep-checked).
- State: flutter_bloc Cubits (AuthCubit, BuildingCubit).
- Storage: Hive (over SQFlite — simpler, web-safe).
- Networking: Dio (api mode), mqtt_client (live mode).
- Charts: CustomPainter, no fl_chart dependency.
- Sensors seeded 138 online / 6 offline to match mobile design
  (web seed shows 141/3; rooms/devices numbers identical).
- Energy today 326.4 kWh per mobile Home design.
- FCM: documented stub only, not faked.

### Environment
- No Flutter/Dart preinstalled. Downloading Flutter stable
  3.50.3 (Dart 3.14.3) tarball to ~/workspace/tools/ in
  background while writing code; Android SDK 34 + JDK 17
  already present under ~/android.

### Verification
- (pending SDK) flutter create scaffold for android/, pub get,
  analyze, test, build apk --debug.

### Verification results (2026-12-15)
- Installed Flutter 3.50.3 / Dart 3.14.3 locally (~/workspace/tools)
  purely for verification; Android scaffold generated with
  `flutter create --org edu.banha --platforms=android`, app label
  set to CampusIQ, INTERNET permission added for live/api modes.
- `flutter pub get` OK (66 dependencies resolved).
- `flutter analyze`: no errors/warnings. Only info-level
  deprecation notices that `package:flutter/material.dart` is
  deprecated on this future SDK (3.50) — standard import kept
  deliberately for compatibility with older Flutter installs.
- `flutter test`: 10/10 passed (seed numbers 48/144/96,
  32/15/1 rooms, 138/6 sensors, 36 lights + 28 AC on, avg temp
  23.2 °C, energy design values, simulation live-room safety,
  validators, JSON round-trip).
- Grep: no personal name, no Northbridge/Alex Morgan.
- APK build NOT completed in this sandbox: Gradle wrapper
  download and daemon dispatch are blocked by the sandbox
  proxy/socket restrictions (known limitation). Code is
  analyze+test verified; first APK build is on the user's
  laptop: `flutter pub get && flutter build apk --debug`.
- android/gradle.properties heap lowered to -Xmx2G (template
  default 8G is heavy for a student laptop).

### Emerald settings drawer (2026-12-15, user request)
- Hamburger button in the header opens an emerald side drawer
  (matched to the web sidebar) with navigation, settings, and
  building/alerts/schedules/help/about/sign-out entries.
- New `AppSettings` model + `SettingsCubit`: data mode
  (demo/live/api), broker URL/username/password, API base URL,
  refresh interval (1/2/5s), alert notifications, compact
  density, reduce motion — persisted in Hive, applied at
  runtime. `BuildingCubit.applySettings` restarts the data
  source on change; defaults still come from `lib/config.dart`.
- Header building bar now opens the building selector sheet.
- Verification: `flutter pub get` OK; `flutter analyze` no
  errors/warnings (info-level material deprecation notices on
  this future SDK only); `flutter test` 14/14 passed (10 seed/
  simulation/validator tests + 4 new settings tests incl. Hive
  persistence). Name grep clean.
- APK still not built here (Gradle blocked in sandbox, as
  before); GitHub Actions / laptop build unchanged.

## Swipe tab navigation (15 Dec 2026, evening)
- User: swiping right/left did not move between tabs. Shell
  IndexedStack replaced with PageView + PageController in
  app_shell.dart; bottom bar, drawer and in-page shortcuts
  animate to the page (jump when Reduce motion is on), swiping
  updates the selected tab via onPageChanged. Pages wrapped in
  AutomaticKeepAlive so scroll/state survive switches. Inner
  horizontal scrollers/sliders keep gesture priority; drawer
  edge-drag width 28.
- New widget test test/swipe_navigation_test.dart (fling left
  Home->Rooms, fling right back, tap Energy). Full suite 15/15
  passed; analyze info-only (future-SDK material deprecations).
  Name grep clean. APK rebuilds on GitHub Actions after push.

## Fixed header above swipeable pages (16 Dec 2026)
- User: swipe works, but the whole header slid with the page.
  Per-page CampusHeader removed from Home/Rooms/Sensors/Devices/
  Energy; one fixed CampusHeader now lives in app_shell.dart
  above the PageView (hamburger, logo, avatar, bell, building
  selector). Only the page body swipes. Title/subtitle text
  changes in place per tab with a subtle 180ms fade
  (AnimatedSwitcher, no horizontal slide; instant when Reduce
  motion is on). Home greeting/date and live counts moved to
  the shell header text; avatar moved from overlay into the
  header trailing slot. Unused onBell params dropped from
  Rooms/Sensors/Devices/Energy.
- Swipe widget test extended: exactly one CampusHeader, not a
  descendant of PageView, same top-left position after fling,
  title text becomes "Rooms". Suite 15/15 passed; analyze
  info-only. Name grep clean. APK rebuilds on GitHub Actions
  after push (debug auto; release needs dispatch).

## Energy month selector fix (19 Dec 2026)
- Bug (Youssif screenshot): "December 2026" selector on Energy
  Analytics does nothing when tapped.
- Evidence: lib/features/energy/energy_page.dart month row was a
  Card > ListTile with calendar icon, title from DateTime.now(),
  chevron trailing — and NO onTap handler at all. Purely decorative.
- Fix plan: selected-month state + bottom-sheet month/year picker
  (emerald/navy style, no future months); demo figures scale
  deterministically per month; live/api keep real figures and show
  a "historical data not available" note for past months.
- Fix: month row onTap opens bottom-sheet month/year picker
  (emerald/navy, no future months, back 3 years). Demo figures
  scale deterministically (seasonal factor anchored to current
  month = seed 9826.4 kWh); past months show Daily/Weekly average;
  monthly chart + breakdown scale too. Live/API: label changes,
  real figures kept, honest "historical data not available" note.
- Language selector (Youssif, same day): 6 languages in drawer
  Settings (English, العربية, Français, Deutsch, Español, Türkçe),
  Hive-persisted via AppSettings.language, applied immediately.
  Direction follows language: Arabic RTL, others LTR.
  lib/l10n.dart: ar ~230 keys, fr/de/es/tr 164+ core keys each;
  missing keys fall back to English (seed room/device names and
  alert detail text remain English). Default English.
- Tests: energy_month_selector_test + language_test added.
- Verified lab-only: flutter analyze 0 errors (info-level
  deprecations only), flutter test 20/20 passed. Not yet on
  Youssif's phone. Pushed mobile/ to youssif-hany1/CampusiQ main
  (commit ce8a778); he runs Release APK workflow_dispatch.

## Course-sections gaps fixed (19 Dec 2026)
- Gap review vs sections zip: Cubit instead of Bloc events,
  Hive without TypeAdapters, no SQLite, Dio never actually
  sending a request in demo. Youssif: "اظبطلي الكلام دا".
- New Maintenance Reports screen (drawer > Campus section):
  Dio GET https://jsonplaceholder.typicode.com/posts?_limit=20
  (same API as sections), list of report cards, refresh,
  offline banner. lib/features/maintenance/.
- Real Bloc<Event,State>: lib/blocs/maintenance/
  (maintenance_event.dart / maintenance_state.dart /
  maintenance_bloc.dart) with FetchReportsEvent,
  SaveReportEvent, DeleteSavedReportEvent and
  Initial/Loading/Loaded/Error states, on<Event> handlers.
- SQLite (sqflite + path added): lib/data/
  maintenance_db_helper.dart, singleton DatabaseHelper style
  like sections contacts DB; table maintenance_reports
  (id/userId/title/body), insert/replace, query, delete.
  Fetched reports cached; offline fetch falls back to cache.
- Hive TypeAdapter: MaintenanceReport is @HiveType(typeId: 1)
  with @HiveField 0-3; maintenance_report.g.dart generated by
  build_runner + hive_generator (dev deps added), adapter
  registered in StorageService.init, typed box 'savedReports'.
  Bookmark on a report saves object in Hive + row in SQLite;
  delete removes both. Existing 4 Hive boxes unchanged.
- l10n: Maintenance Reports strings added in ar/fr/de/es/tr.
- Verified lab-only: flutter analyze 0 errors/warnings
  (info deprecations only), flutter test 26/26 passed
  (6 new in test/maintenance_reports_test.dart: model,
  Hive adapter round-trip, Bloc fetch/cache/save/delete).
  JSONPlaceholder endpoint checked live. Not yet on phone.

## Real login: Firebase Auth + Google Sign-In (19 Dec 2026)
- Youssif: "صفحة لوجن حقيقيه" + create account with email
  verification + Google photo in the header AD circle.
- Deps: firebase_core, firebase_auth, google_sign_in.
- lib/services/auth_service.dart: init() tries
  Firebase.initializeApp(); without google-services.json it
  fails quietly, isAvailable=false, app falls back to demo
  login with an on-screen notice (no crash, builds fine).
- Create Account screen (name/email/password/confirm,
  validation) -> Firebase createUser + display name +
  sendEmailVerification (LINK, not 6-digit code; code needs
  a custom backend, noted honestly in setup doc).
- VerifyEmailPage: "I verified my email" reloads the user,
  resend button, sign out. Unverified users cannot enter.
- Email/password login, Google sign-in (tokens exchanged
  for Firebase session), password reset email, logout signs
  out of Firebase + Google. Firebase session persists across
  restarts; restoreSession reads currentUser.
- UserAvatar widget: Google photoUrl in header circle,
  profile sheet and drawer; initials (AD) when no photo.
- Gradle: google-services plugin declared apply-false and
  applied in app module ONLY if google-services.json exists.
- docs/FIREBASE-SETUP-AR.md: Arabic step-by-step (create
  project, package edu.banha.campusiq_mobile, place json in
  android/app/, enable Email/Password + Google, SHA-1).
- l10n: auth strings in ar/fr/de/es/tr.
- Verified lab-only: flutter analyze 0 errors/warnings
  (info only), flutter test 38/38 (7 new auth fallback /
  avatar tests). Real Firebase flow untested until the team
  adds google-services.json and builds on a phone.

## 2026-12-19 — Cover remaining sections gaps
- SharedPreferences (shared_preferences added):
  lib/data/preferences_service.dart remembers last opened tab
  (AppShell restores/saves it); also stores report photo paths.
- Named routes: routes table in MaterialApp (app.dart)
  /alerts /schedules /maintenance; drawer + header bell use
  Navigator.pushNamed.
- Assets + custom font: assets/images/campusiq_logo.png shown
  with Image.asset in drawer header and login; CampusIQ font
  family (assets/fonts/CampusIQ-Regular/Bold.ttf) declared in
  pubspec and used for the CampusIQ wordmark.
- Radio: All reports / Saved only RadioListTile filter on
  Maintenance Reports. ListView.separated with dividers there.
- image_picker + path_provider: attach gallery photo to a
  report, copied to app documents/report_photos, path stored
  via AttachPhotoEvent; cancel/error handled with a message.
  Untested on a real phone yet.
- Partial items: MaintenanceReport implements Comparable,
  ReportLabel mixin, LiveClock (Stream.periodic +
  StreamBuilder) in drawer header, AnimatedContainer on the
  report icon when saved.
- l10n: new strings in ar/fr/de/es/tr.
- Verified lab-only: flutter analyze 0 errors/warnings,
  flutter test 38/38 (5 new in test/sections_gaps_test.dart;
  suite also includes parallel auth work). Not yet on phone.
