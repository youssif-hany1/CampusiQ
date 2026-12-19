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

## Real login v2: Supabase email OTP (19 Dec 2026)
- Correction: Youssif asked for an OTP code by email
  ("يبعتلي otp ع الايميل") + real login page. The Firebase
  build sent a verification LINK, not a code, so Firebase
  Auth is replaced by Supabase Auth. Web app untouched.
- Deps: firebase_core / firebase_auth / google_sign_in
  REMOVED; supabase_flutter ^2.9.0 added (resolved 2.18.5).
  Gradle google-services plugin wiring removed from
  android/settings.gradle.kts + android/app/build.gradle.kts;
  no google-services.json needed anymore.
- lib/config.dart: supabaseUrl + supabaseAnonKey placeholders
  (empty by default) + authRedirectUrl
  edu.banha.campusiq://login-callback/. Empty config = demo
  login fallback with on-screen notice, no crash (same as
  before, notice now says Supabase).
- lib/services/auth_service.dart rewritten on Supabase:
  signUp with full_name metadata -> OTP screen -> verifyOTP
  (OtpType.signup); resend via auth.resend; signInWithPassword;
  Google via signInWithOAuth(google, redirectTo deep link),
  session arrives on onAuthStateChange; resetPasswordForEmail;
  signOut. Avatar photo from user metadata avatar_url/picture
  (Google), AD initials fallback via existing UserAvatar in
  header/drawer/profile. Session persists via the SDK.
- AuthCubit: firebaseAvailable -> supabaseAvailable,
  needsVerification -> needsOtpVerification, verifyOtp /
  resendOtp added, unconfirmed-email login resends a code and
  opens the OTP screen, authChanges listener completes Google
  sign-in (cancelling in the browser cannot stick the spinner).
- verify_email_page.dart is now the 6-digit OTP screen (same
  file name so the GitHub snapshot, which cannot delete
  files, does not leave a stale broken copy): digits-only
  field, Validators.otp, 30 s resend cooldown, sign out.
- AndroidManifest: VIEW/BROWSABLE intent-filter for
  edu.banha.campusiq://login-callback (Google return).
- l10n: OTP + auth error strings in ar/fr/de/es/tr; error
  snackbars now go through context.t(...).
- docs/SUPABASE-SETUP-AR.md added (Arabic, beginner steps:
  create project, URL + anon public key, never service_role,
  enable Email + Confirm email, CRITICAL edit Confirm signup
  template to include {{ .Token }}, Google provider + Google
  Cloud OAuth client + redirect URL, rebuild + test).
  docs/FIREBASE-SETUP-AR.md deleted locally (was never pushed
  to GitHub). README auth section updated.
- Verified lab-only: flutter pub get --offline OK (pub.dev
  tunnel blocked in this sandbox; packages seeded into the
  local pub cache from pub.dev archives, same versions pub
  would fetch), flutter analyze 0 errors / 0 warnings
  (154 info, mostly new-Flutter material deprecations),
  flutter test 45/45 (was 38; auth test file rewritten:
  fallback, config detection, friendlyError mapping, OTP
  validator, OTP screen validation, avatar photo vs AD).
- Honest gaps: real OTP email + Google photo flow UNTESTED
  until Youssif creates the Supabase project, pastes URL +
  anon key, edits the email template to {{ .Token }}, and
  tests on his phone. No credentials in the repo.
- Unchanged blocker: assets/fonts + assets/images binaries
  are NOT on GitHub; GitHub Actions build fails until he
  uploads mobile/assets manually. Zip includes them.

## Supabase project wired (19 Dec 2026)
- Youssif created Supabase project CampusIQ and provided the
  Project URL + publishable key (public by design; no secret
  key involved). Wired into lib/config.dart supabaseUrl /
  supabaseAnonKey; demo-login fallback now inactive when the
  service initializes.
- Endpoint verification (no user created): GET
  /auth/v1/health -> HTTP 200 GoTrue v2.200.0; GET
  /auth/v1/settings with publishable key -> HTTP 200,
  email provider enabled, mailer_autoconfirm=false (email
  confirmation required, so OTP flow applies), Google
  provider still disabled in dashboard.
- Test updated: default AuthService config is now wired
  (isConfigured true, unavailable before init).
- Verified: flutter analyze 0 errors / 0 warnings (154 info
  deprecations on this SDK), flutter test 45/45 passed.
- Remaining dashboard steps for Youssif: paste OTP template
  containing {{ .Token }} in Authentication > Email
  Templates > Confirm signup; enable Google provider (with
  redirect URL) if Google login is wanted. Real OTP email
  still untested until he creates an account on his phone.
- Assets binary limitation unchanged: logo/font binaries in
  zip only, not on GitHub; Actions build needs manual
  mobile/assets upload.

- 19 Dec 2026: binary PNG/font assets cannot upload via connector (UTF-8 only, PNG corrupted then deleted c8617a7). Logo converted to text SVG asset mobile/assets/images/campusiq_logo.svg via flutter_svg, custom font declaration removed (fallback font), pushed 4c84357. Tests 45/45, analyze 0 errors. Actions build no longer blocked by assets.

## Release run #7 failure diagnosis (19 Dec 2026, evening)
- Run 50504783588 at c8617a7: job build-release failed ONLY at
  step "Build release APK (arm64)" after 36 s (15:27:12-15:27:48Z);
  checkout/java/flutter/scaffold/pub get all succeeded. Logs
  download needs auth (public API 403), annotations only say
  exit code 1.
- Same commit c8617a7: debug workflow run #12 (50504711299)
  SUCCEEDED incl. analyze + tests + debug APK (build 4m27s).
  So Dart code, pub resolution, assets (SVG), and debug Gradle
  build are fine; failure is release-specific and early.
- Last release success was run #6 at ffa6a55 (before
  shared_preferences/image_picker/supabase_flutter/flutter_svg).
- Local reproduction blocked: sandbox proxy prevents Gradle
  wrapper download (SSL tunnel 403), same known limitation.
  Local flutter create + pub get --offline OK; repo file sizes
  match local (no missing/stale lib file).
- Next: diagnostic workflow change so the release build prints
  its error tail as ::error:: annotations (readable via public
  API), push triggers release workflow (path filter), then fix
  the actual cause. No blind rebuilds.
- Precedent: release run #4 failed at the same step after 46 s
  at ce8a778, then run #5 at the SAME commit succeeded. Run #7's
  36 s early failure matches that transient signature (Gradle/
  SDK/Maven download phase), not a deterministic code error.
- Local checks on repo-equivalent copy (/tmp/ci/mobile, SVG only,
  no PNG/fonts): flutter create OK (does not overwrite repo
  android gradle/manifest), pub get --offline OK, analyze
  0 errors (154 info), flutter test 45/45, flutter build bundle
  --release OK incl. campusiq_logo.svg asset. Full APK build
  still blocked locally by proxy (Gradle wrapper download).
- Attempted diagnostic workflow push (surface error tail as
  ::error:: annotation; prepared at
  ~/workspace/projects/campusiq-repo/.github/workflows/
  build-campusiq-release.yml): GitHub write DENIED in this
  background session (policy_denied). Not retried via another
  route. Parent/Youssif: either re-run Release APK (likely
  transient, cf. #4->#5) or push the diagnostic workflow from
  main chat, which auto-triggers release and exposes the error
  via annotations if it fails again.

## 2026-12-19 release lint fix
- Root cause from Youssif's screenshot: assembleRelease failed at
  ':image_picker_android:lintVitalAnalyzeRelease', lint bug
  'java.lang.Object java.util.List.removeLast()' (JDK mismatch).
- Fix: android { lint { checkReleaseBuilds = false } } in
  android/app/build.gradle.kts. Minimal, no workflow edit.
- Local: analyze 0 errors (154 info), test 45/45.

## 2026-12-19 Create Account button appeared dead (OTP hidden)
- Root cause: CreateAccountPage is pushed on top of LoginPage,
  while app.dart swaps the root home to VerifyEmailPage when
  status becomes needsOtpVerification. The OTP screen opened
  UNDER the pushed Create Account route, so tapping the button
  looked like nothing happened (spinner, then back to the form).
- Fix: CreateAccountPage listens for needsOtpVerification /
  signedIn and popUntil first route, revealing the OTP screen
  (6-digit field, Verify button). Resend countdown now starts
  at 30s when the OTP screen opens. Keyboard unfocus on submit.
- Hardening: 25s timeouts on signUp/verifyOTP/resend with a
  clear no-connection message; already-registered emails (empty
  identities, no email sent) now error visibly; SMTP send
  failures map to a clear message.
- New widget test reproduces the pushed-route setup and asserts
  the OTP screen becomes visible. analyze 0 errors, test 46/46.

## 2026-12-19 Auth security fixes (any-password after sign out)
- Report: after sign out, signing in with any password entered
  the app; no success messages after OTP/login.
- Root cause: AuthCubit listened to Supabase authChanges and
  signed in on ANY session event (token refresh / leftover
  session) whenever status was not signedIn — including while
  a password login was in flight or right after sign out, so a
  stale session event could race and beat the password check.
- Fix: session events are ignored after explicit sign out and
  during password login; only the login/verify result itself
  (requiring a real session from Supabase) signs in. Sign out
  uses local scope + always clears local session. Wrong
  password/OTP throw and stay out with a clear error.
- Added 'Login successful' / 'Sign up successfully' snackbar
  (translated in 6 languages) on entering the app.
- New test/auth_security_test.dart (fake auth): wrong password
  rejected, stale session after sign out cannot re-enter,
  wrong OTP rejected, notices set. analyze 0 errors, test 49/49.

## 2026-12-19 Centered success dialog (not bottom snackbar)
- Report: success message must appear in the middle of the
  screen before entering: stay on the OTP page, code checked,
  then a centered dialog with green circular check icon and
  'Sign up successfully'; same for 'Login successful'.
- Fix: AuthCubit holds the signed-in state back
  (_pendingSignedIn + successMessage) and stays on the login /
  OTP screen; app.dart shows widgets/success_dialog.dart
  (emerald gradient check circle, navy title, Continue button,
  not dismissible by tapping outside). Continue calls
  confirmSuccess() which enters the account. Applies to OTP
  signup, straight-in signup, email login, Google login and
  demo/api login. Wrong OTP/password still rejected as before.
- OTP screen now stays up while verifying (verifyingOtp status).
- 'Continue' / 'Welcome to CampusIQ' translated in 6 languages.
- Tests: auth_security + auth_fallback updated for the
  wait-for-Continue flow; new success_dialog widget test
  (dialog, check icon, no SnackBar, outside tap ignored).
  analyze 0 errors/warnings, test 50/50.
