# CampusIQ — Mobile App (Flutter)

**Smart College Building System · Banha University · Team Top 10**

Flutter mobile app for the CampusIQ graduation project, built to
the mobile UI design (Login, Home, Rooms, Sensors, Devices
Control, Energy Analytics) and sharing the exact data model,
numbers and MQTT contract with the CampusIQ web app.

---

## 🇪🇬 بالعربي — التشغيل بسرعة

### المتطلبات
- Flutter SDK (stable) + Android Studio أو VS Code مع إضافة Flutter
- أول مرة بس: `flutter pub get` محتاج إنترنت (بينزل الحزم). لو النت
  هوت سبوت ومحدود، اعملها على واي فاي الجامعة.

### التشغيل على الموبايل / الإيميوليتور
```bash
cd campusiq-mobile
flutter pub get
flutter run
```
تسجيل الدخول الحقيقي بـ Supabase: إنشاء حساب بيبعت كود OTP من
6 أرقام على الإيميل، وفيه دخول بجوجل وصورة الحساب بتظهر فوق.
الخطوات بالعربي في `docs/SUPABASE-SETUP-AR.md`. لحد ما تحط رابط
Supabase والمفتاح العام في `lib/config.dart`، الدخول تجريبي
(Demo): أي إيميل شكله صح + باسورد 6 حروف أو أكتر.

### بناء APK
```bash
flutter build apk --debug      # للتجربة على موبايلك
flutter build apk --release    # نسخة نهائية
```
الملف بيطلع في `build/app/outputs/flutter-apk/app-debug.apk`.

### الأوضاع التلاتة (ملف واحد بس: `lib/config.dart`)
| الوضع | معناه |
|---|---|
| `demo` | محاكاة كاملة 48 غرفة، بيشتغل أوفلاين من غير هاردوير ولا باك إند. للعرض والمناقشة. |
| `live` | الماكيت الحقيقي (4 غرف ESP32) بيتصل عن طريق MQTT Broker، وباقي الـ44 غرفة محاكاة. الغرف الحقيقية عليها علامة LIVE. |
| `api` | الباك إند ASP.NET Core لما يجهز (REST + JWT عن طريق Dio). |

### توصيل الماكيت في وضع Live
1. اعملوا حساب HiveMQ Cloud مجاني (cluster).
2. في `lib/config.dart`: حطوا `mqttBrokerUrl` و`mqttUsername`
   و`mqttPassword`، وخلوا `mode = DataMode.live`.
3. فريق الهاردوير يحط نفس بيانات البروكر والواي فاي في كود الـ
   ESP32 (موجود في فولدر الويب `hardware/esp32-room-node/`)، وكل
   بوردة ليها `DEVICE_ID` مختلف: `esp32-room1` لحد `esp32-room4`
   (مقابلة لغرف C-101 وC-102 وL-201 وO-301).
4. شغلوا الأبلكيشن: القراءات الحقيقية هتظهر لحظياً، وأي أمر
   تشغيل نور/تكييف من الأبلكيشن هيروح للـ ESP32 ويرجع تأكيد
   (ack) قبل ما الواجهة تعرض الحالة الجديدة.

### اللي محتاجينه من الفرق التانية
- **الهاردوير:** حساب البروكر + واي فاي 2.4GHz + توصيل الحساسات
  والريلايات زي ما هو موضح في كود الـ ESP32.
- **الباك إند:** تنفيذ `docs/API-CONTRACT.md` (نفس عقد الويب)،
  وبعدها نقلب الوضع لـ `api` من `lib/config.dart` بس.
- **الذكاء الاصطناعي:** خدمة التنبؤ بالطاقة وكشف الشذوذ هتغذي
  صفحة Energy والتنبيهات عن طريق الباك إند لاحقاً.
- **إشعارات FCM:** محتاجة إعداد Firebase من الفريق (منفصلة عن اللوجين اللي بقى Supabase؛ الخطوات في
  `lib/services/notification_service.dart`). التنبيهات جوه
  الأبلكيشن شغالة من غيرها.

---

## 🇬🇧 English

### Run
```bash
cd campusiq-mobile
flutter pub get   # first time needs internet (university Wi-Fi if hotspot is limited)
flutter run
```
Real login: Supabase Auth — create account, a 6-digit OTP code is
emailed to confirm it, then email/password login, plus Google
sign-in with the account photo in the header circle (AD initials
when there is no photo). Setup: docs/SUPABASE-SETUP-AR.md (Arabic,
step by step). Until the Supabase URL + anon key are pasted into
lib/config.dart, the app falls back to demo login (any valid-format
email + 6+ password) with an on-screen notice.

### Build APK
```bash
flutter build apk --debug
# -> build/app/outputs/flutter-apk/app-debug.apk
```

### Side menu & settings

Tap the hamburger (☰) button in the header: an emerald drawer
(same style as the web sidebar) opens with navigation and app
settings — data mode (Demo/Live/API), broker credentials, backend
URL, refresh interval, alert notifications, compact density and
reduce motion. Settings are saved on the phone (Hive) and applied
immediately, no restart and no code edit needed. `lib/config.dart`
still holds the factory defaults for a fresh install.

### Three data modes — one config file (`lib/config.dart`)
- **demo** — full 48-room simulation, 2 s tick, fully offline.
- **live** — 4 prototype rooms (ESP32) via MQTT broker
  (`college/{deviceId}/telemetry|commands|ack|availability`),
  LIVE-badged, remaining 44 rooms simulated. Commands show
  pending until the ESP32 acks; timeout reverts with an error.
- **api** — Dio REST client + JWT against `docs/API-CONTRACT.md`
  (same contract as the web app), graceful unreachable banner.

### Flutter-course requirements — where they live
| Requirement | Where |
|---|---|
| BLoC state management | Cubits for auth/building/settings, plus a full Bloc with events + states for Maintenance Reports: `lib/blocs/maintenance/` |
| Local storage | Hive boxes in `lib/data/storage_service.dart` (session, settings, schedules, cache) + `@HiveType` TypeAdapter model for saved reports (`lib/features/maintenance/maintenance_report.dart` + generated `.g.dart`). SQLite via sqflite: `lib/data/maintenance_db_helper.dart` (maintenance_reports table, insert/query/delete). |
| Dio networking | `lib/data/api_service.dart` (api mode) + `lib/data/maintenance_api_service.dart` (real GET to JSONPlaceholder for Maintenance Reports) |
| Forms + validation | `lib/features/login/login_page.dart` + `Validators` in `auth_cubit.dart`; schedule form in `lib/features/schedules/` |
| Navigation | Bottom navigation shell + pushed detail/alerts/schedules screens |
| Charts | Custom-painted (`lib/widgets/charts.dart`, CustomPainter) — no chart package, explainable in defense |

### Project structure
```
lib/
  config.dart            <- THE one config file (mode, broker, API URL)
  main.dart / app.dart   <- entry + providers + theme routing
  theme.dart             <- design tokens (navy/emerald/cream)
  models/models.dart     <- Room/Sensor/Device/Energy/Alert/Schedule
  models/app_settings.dart <- drawer settings model (Hive-persisted)
  blocs/settings_cubit.dart <- settings state (BLoC)
  features/shell/app_drawer.dart <- emerald side menu + settings UI
  data/
    seed.dart            <- deterministic 48/144/96 building (design numbers)
    simulation.dart      <- 2 s tick drift for simulated rooms
    storage_service.dart <- Hive (+ TypeAdapter registration)
    maintenance_db_helper.dart <- SQLite (sqflite)
    maintenance_api_service.dart <- Dio (JSONPlaceholder reports)
    api_service.dart     <- Dio (api mode)
    mqtt_service.dart    <- MQTT (live mode)
  blocs/                 <- AuthCubit, BuildingCubit + state
  features/              <- login, shell, home, rooms, sensors,
                            devices, energy, alerts, schedules,
                            maintenance (reports: Bloc+Dio+SQLite+Hive)
  widgets/               <- shared cards, header, charts, device control
  services/              <- auth_service (Supabase OTP/Google) + FCM stub
test/campusiq_test.dart  <- seed numbers, simulation, validators, JSON
docs/API-CONTRACT.md     <- backend + MQTT contract (shared with web)
```

### Defense talking points
- One codebase, three data sources: the UI never knows whether
  data came from simulation, MQTT, or REST — `BuildingCubit`
  owns the source, screens only render `BuildingState`.
- The app never lies about device state: controls stay
  "pending" until the ESP32 ack (or simulated/API confirmation)
  arrives; on timeout it reverts and tells the user.
- 48 rooms / 144 sensors / 96 devices are seeded
  deterministically to match the design; the 4 prototype rooms
  replace their simulated twins in live mode.
- Schedules and session persist locally in Hive; alerts work
  in-app today, FCM push is a documented stub pending Firebase
  setup by the team.
