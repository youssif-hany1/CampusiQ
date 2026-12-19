# تفعيل اللوجين الحقيقي (Firebase) — خطوة خطوة

التطبيق جاهز بالكود: إنشاء حساب، تأكيد الإيميل، الدخول
بالإيميل والباسورد، والدخول بحساب جوجل (وصورة جوجل بتظهر
مكان دايرة AD فوق). اللي ناقص بس ملف إعدادات مشروع Firebase
بتاع الفريق. لحد ما يتحط، التطبيق بيشتغل بالدخول التجريبي
ومبيقعش.

ملحوظة مهمة: Firebase بيبعت **لينك تأكيد** على الإيميل، مش
كود 6 أرقام. الكود الرقمي محتاج باك إند خاص. المستخدم بيفتح
اللينك من إيميله وبعدين يرجع يدوس «أكدت إيميلي» في التطبيق.

## الخطوات

1. افتح https://console.firebase.google.com وسجل دخول بحساب جوجل.
2. دوس **Create a project** وسميه `CampusIQ` وكمل الإنشاء
   (Google Analytics اختياري، ممكن تقفله).
3. في صفحة المشروع دوس أيقونة **Android** لإضافة تطبيق أندرويد.
4. في خانة **Android package name** اكتب بالظبط:
   `edu.banha.campusiq_mobile`
5. نزل ملف **`google-services.json`** وحطه في المشروع هنا:
   `android/app/google-services.json`
   (جنب ملف `build.gradle.kts` بتاع الـ app).
   الكود بيكتشف الملف تلقائيًا ويفعّل Firebase؛ من غيره
   بيشتغل الدخول التجريبي.
6. من القائمة الشمال: **Build → Authentication → Get started**.
7. تبويب **Sign-in method**: فعّل **Email/Password**.
8. فعّل كمان **Google** واختار إيميل الدعم (support email).
9. عشان الدخول بجوجل يشتغل على موبايلك، لازم تضيف بصمة
   **SHA-1** بتاعة مفتاح التوقيع:
   - في Android Studio: Gradle → app → Tasks → android →
     `signingReport`، أو من الترمينال:
     `keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android`
   - انسخ قيمة SHA-1 وحطها في Firebase:
     **Project settings → Your apps → Android app → Add fingerprint**.
   - بعد إضافة SHA-1، نزل `google-services.json` تاني واستبدل
     القديم (عشان يبقى فيه OAuth client بتاع جوجل).
10. ابني الـ APK من جديد (GitHub Actions → Build release APK)
    وثبته على الموبايل.

## بعد التفعيل

- **Create Account**: الاسم والإيميل والباسورد، ويتبعت لينك
  تأكيد على الإيميل. الحساب ميدخلش التطبيق غير بعد التأكيد.
- **Sign In**: بالإيميل والباسورد الحقيقيين، والجلسة بتفضل
  محفوظة بعد قفل التطبيق.
- **Continue with Google**: اختيار حساب جوجل، وصورة الحساب
  بتظهر في الدايرة فوق وفي الدرج. لو مفيش صورة، بتفضل
  الحروف الأولى (AD للمسؤول التجريبي).
- **Forgot Password**: بيبعت إيميل استعادة كلمة المرور.
- **Sign out**: بيخرج من Firebase وجوجل ويمسح الجلسة المحلية.

## أمان

- ملف `google-services.json` مش سرّي بطبيعته (بيعرّف المشروع
  بس)، وبيتحط في الريبو عادي. الحماية الحقيقية من قواعد
  Firebase ومن تفعيل طرق الدخول اللي انت عايزها بس.
- متشاركش باسورد حساب جوجل بتاع المشروع مع حد بره الفريق.
