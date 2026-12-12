# void Temp Mail | VOID STUDIO
مشروع Flutter حقيقي بالكود المصدري، وليس ملف APK مبنيًا. المشروع غير مختبر بالتشغيل بعد.

## تشغيل سريع على Windows
1. فك الضغط وافتح المجلد الذي يحتوي على `pubspec.yaml`.
2. ثبّت Flutter 3.38.9 وAndroid Studio وAndroid SDK 36 وJDK 17 وPython 3. أضف Flutter إلى PATH.
3. افتح PowerShell داخل المجلد ونفّذ الأوامر في BUILD_GUIDE.md. سكربت bootstrap يولد مشروع Android القياسي ويضيف الملفات الأصلية الموجودة هنا، من غير استبدال lib.
4. استخدم هاتفًا أو محاكيًا لاختبار إنشاء بريد واستقبال رسالة من عنوان تملكه. الخدمة تحتاج إنترنت؛ لا يوجد حساب API مطلوب.

## خريطة المشروع
- lib/main.dart: الشاشات والألوان، إدارة اللغة والتنقل.
- lib/mail.dart: اتصال Mail.tm ونموذج البريد، تنظيف محتوى HTML.
- lib/controller.dart: منطق التطبيق، التحديث والمدة والحذف.
- lib/store.dart: حفظ محلي مشفر.
- android_overlay: الكود الأصلي لأندرويد، الإشعارات وحفظ المرفقات.
- tool/bootstrap.py: توليد ملفات Gradle وأندرويد القياسية.
- test/mail_test.dart: اختبارات وحدات لم تُشغّل هنا.
- store/: مواد نشر أولية؛ لا توجد لقطات شاشة حقيقية.
- .github/workflows/build.yml: بناء APK اختبار عند تشغيله في GitHub Actions.

راجع APP_SPEC.md وTEST_REPORT.md قبل اعتبار المشروع جاهزًا. البريد مجاني، VIP مخطط له فقط. لا تستخدم بريدًا مؤقتًا لحسابات حساسة، ولا تخالف شروط المواقع أو Mail.tm.
