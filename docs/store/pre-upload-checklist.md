# قائمة ما قبل الرفع إلى Google Play

🤖 = أُنجز في الكود. 👤 = خطوة تحتاج حسابك أو جهازك.

## الحزمة
- 🤖 الإصدار `2.0.0+16` (أكبر من المنشور 1.0.7+7). 👤 تأكد من آخر versionCode في Play Console؛ إن كان ≥ 8 ارفع الرقم بعد `+` في `pubspec.yaml`.
- 🤖 `applicationId` = `com.ezzcode.nabdh_alyaman` (تحديث للتطبيق القديم)، توقيع بمفتاح الرفع القديم (بصمة SHA-1 تبدأ `ee:5b:91:bb`). 👤 احتفظ بنسخة مشفّرة من `android/app/upload-keystore.jks` و`android/key.properties` في مكانين.
- 🤖 R8 وتقليص الموارد وproguard مفعّلة، `allowBackup=false`، ولا صلاحيات تخزين، والموقع للمقدمة فقط.
- 🤖 الحزمة: `build/app/outputs/bundle/release/app-release.aab` (62MB). الأمر لإعادة البناء:
```bash
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols --dart-define-from-file=config/release.json
```
- ⚠️ بدون `--dart-define-from-file=config/release.json` يختفي زر «المتابعة بجوجل» من النسخة.
- 👤 احفظ `build/symbols` مع كل إصدار (لقراءة الأعطال). ارفع أيضاً ملف رموز التشويش إن طلبه Play.
- 🤖 جُرّب الإصدار الموقّع على محاكي أندرويد 14: يقلع، البحث يعمل، لا استثناءات.

## Play Console
1. 👤 Play App Signing: فعّله (يحمي مفتاح التوقيع الحقيقي). خذ بصمة SHA-1 لمفتاح Play من «App integrity» وأضفها في تقييد مفاتيح Firebase وGoogle.
2. 👤 أنشئ إصداراً في مسار **Internal testing** أولاً، وأضف بريدك ومختبريك (انظر `docs/testing/real-user-testing.md`).
3. 👤 صفحة المتجر: انسخ النصوص من `listing.md`، وارفع الأيقونة والصورة المميزة واللقطات من `graphics/` و`screenshots/`.
4. 👤 App content: Privacy policy URL، Data safety، Health apps، Content rating، Target audience، Ads=لا، App access (حساب تجريبي)، Account deletion URL. الأجوبة في `data-safety.md`.
5. 👤 بعد نجاح الاختبار الداخلي: **Closed testing** (حسابات شخصية جديدة تحتاج 12 مختبراً لمدة 14 يوماً قبل الإنتاج، وفق سياسة Google الحالية؛ راجع الشرط في حسابك)، ثم Production بنسبة تدريجية 10% ثم 50% ثم 100%.

## الخادم قبل الرفع (يجب أن يسبق التطبيق)
- 🤖 حُذف `temp-test-bypass` وأضيف فحص إعدادات الإنتاج وسكربت النسخ الاحتياطي (فرع `feat/release-hardening`).
- 👤 ادفع الفرع إلى `main` (ينشر تلقائياً)، ثم نفّذ `docs/operations/production-readiness.md`: النسخ الاحتياطي، Sentry، مراقب التوقف، تنظيف حسابات الاختبار، حذف مستخدمي SSH المؤقتين، قاعدة Cloudflare، HSTS.
- 👤 تأكد أن بريد الدعم `support@nabdh.telqaia.com` يستقبل الرسائل (الشروط تَعِد بمراجعة البلاغات خلال 24 ساعة).
- 👤 قيّد مفاتيح Firebase في Google Cloud Console بالحزمة والبصمة، وفعّل App Check.
- 👤 أنشئ حساب متبرع تجريبياً للمراجعين على الإنتاج، وسجّل بياناته في Play Console فقط.

## قبل الضغط على Publish
- [ ] الاختبار الداخلي نجح على جهازين حقيقيين على الأقل (دخول، بحث، استغاثة، وصول إشعار).
- [ ] لا حسابات `sectest-` أو `loadtest-` في القاعدة.
- [ ] `curl https://nabdh.telqaia.com/api/v1/health` سليم، وسجل pm2 بلا تحذيرات `production-config`.
- [ ] روابط السياسة والشروط وحذف الحساب تفتح (200).
- [ ] نسخة احتياطية حديثة للقاعدة موجودة.

## معروف ومؤجل
- iOS: مؤجل حتى حساب Apple Developer. أيقونات iOS الحالية هي أيقونة Flutter الافتراضية؛ أعد توليدها من `assets/images/nabdh square.png` قبل أي رفع لـ App Store (`dart run flutter_launcher_icons`).
- التطبيق بتصميم فاتح فقط (لا وضع داكن). النظام الداكن لا يكسر شيئاً لكن الواجهة تبقى فاتحة.
- P11 (تأكيد البريد الإلزامي) مؤجلة بقرارك.
