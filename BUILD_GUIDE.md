# دليل بناء التطبيق
## Windows — إعداد مرة واحدة
- Flutter SDK 3.38.9 من https://docs.flutter.dev/install/archive ثم إضافة bin إلى PATH.
- Android Studio من https://developer.android.com/studio ، وثبّت SDK Platform 36 وBuild Tools 36 وCommand-line Tools وPlatform Tools. JDK 17 أو JDK الذي يوصي به Flutter/Gradle.
- Python 3، ثم افتح PowerShell داخل مجلد المشروع.

```powershell
flutter doctor -v
flutter doctor --android-licenses
python tool/bootstrap.py
flutter pub get
dart format lib test
flutter analyze --no-fatal-infos
flutter test
flutter devices
flutter run
flutter build apk --debug
```
APK الاختبار في `build/app/outputs/flutter-apk/app-debug.apk` عند النجاح. لا يرفع إلى Play كإصدار نهائي.

## GitHub Actions (بناء اختبار فقط)
أنشئ مستودعًا خاصًا بنفسك (لم ننشئه)، وارفع الملفات بما فيها `.github`، ثم Actions > Android test build > Run workflow. بعد النجاح نزّل artifact. قد توجد حدود أو تكلفة حساب GitHub. لم يتم تشغيل هذا المسار هنا.

## AAB للنشر
أولًا نفّذ الاختبارات وراجع توافق التبعيات وبيانات الأمان، وتحقق من معرف الحزمة. احتفظ بمفتاح upload عندك فقط. اتبع https://docs.flutter.dev/deployment/android لإنشاء مفتاح الرفع وإضافة `signingConfigs` في `android/app/build.gradle.kts` وإعداد `android/key.properties` محليًا. لا ترفع الملف أو المفتاح إلى GitHub؛ `.gitignore` يستبعده. سكربت bootstrap يزيل توقيع debug الافتراضي من release، فلا تعتبر الإصدار المرفوع صالحًا قبل إعداد التوقيع. بعد الإعداد:

```powershell
flutter build apk --release
flutter build appbundle --release
```
المخرجات المعتادة: `build/app/outputs/flutter-apk/app-release.apk` و`build/app/outputs/bundle/release/app-release.aab`. افحص التوقيع باستخدام apksigner للـAPK وjarsigner للـAAB. لا يوجد ملف AAB جاهز في هذا التسليم. احتفظ بمفتاح الرفع احتياطيًا بطريقة آمنة. راجع Google Play App Signing.

## فهم الكود للمبتدئ
ابدأ بـ main.dart، وابحث عن dashboard/inbox/history/settings؛ غيّر لون seedColor داخل theme. تابع newMail إلى repo.create في mail.dart. controller.refresh يدير إعادة تحميل الوارد والحذف. Vault يحفظ الحالة. لا تعدّل المهلة أو تخزين الأسرار دون اختبار. شغّل الاختبارات بعد كل تغيير. لا تعتمد على `flutter doctor` وحده لإثبات عمل التطبيق.
