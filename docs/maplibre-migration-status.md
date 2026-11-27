# حالة نقل الخريطة إلى MapLibre + OpenFreeMap

الفرع: `claude/maplibre-maps` (من `restructure`). لم يُدمج بعد في `restructure`.

## ما تم

- `lib/presentation/pages/search_map_page.dart` يستخدم `maplibre_gl` بدل `google_maps_flutter`:
  متبرعون = دوائر زرقاء (الضغط يفتح نافذة فيها زر اتصال)، طلبات استغاثة مفتوحة = دوائر حمراء
  (الضغط يفتح صفحة الطلب)، والموقع الحالي ظاهر.
- رابط ستايل الخريطة: الافتراضي `https://tiles.openfreemap.org/styles/liberty`، ويمكن تغييره من
  السيرفر بإضافة مفتاح `map_style_url` في app-config (رابط https فقط، غير ذلك يرجع للافتراضي).
  الكود: `GlobalAppData.mapStyleUrl` و`AppConfigMapper`. اختبار: `test/models/map_style_url_test.dart`.
- حُذفت إعدادات مفتاح Google Maps: Android (`build.gradle.kts`، `AndroidManifest.xml`،
  `secrets.properties.example`) وiOS (`AppDelegate.swift`، `Info.plist`، `#include? "Secrets.xcconfig"`،
  `Secrets.xcconfig.example`). ملفاتك المحلية `android/secrets.properties` و`ios/Flutter/Secrets.xcconfig`
  لم تُحذف وما زالت في `.gitignore` ولم تعد مستخدمة (يمكنك حذفها يدوياً).
- `flutter analyze`: نفس الـ 60 ملاحظة السابقة، لا جديد. `flutter test`: 41 ناجح.
- محاكي iOS (iPhone 17 Pro) مع السيرفر `https://nabdh.telqaia.com`: البلاطات تظهر في صنعاء وعدن
  بأسماء عربية، الموقع الحالي يظهر، والضغط على العلامات يعمل (جُرّب بنقاط تجريبية مؤقتة لم تُحفظ،
  لأن السيرفر لا يحوي حالياً متبرعين بإحداثيات قريبة ولا طلبات استغاثة).

## ما بقي

1. بناء Android (أُوقف لأن تنزيلات Gradle كانت بطيئة). `maplibre_gl` يتطلب JDK 21:

   ```bash
   flutter build apk --debug
   ```

2. التجربة على جهاز Android حقيقي (فتح الخريطة، الموقع، الضغط على العلامات).
3. بعد نجاح الخطوتين، الدمج في `restructure`:

   ```bash
   git checkout restructure && git pull && git merge --ff-only claude/maplibre-maps && git push origin restructure
   ```

4. اختياري: إضافة مفتاح `map_style_url` في app-config بالسيرفر عند الحاجة لتغيير مزوّد الخرائط.

## ملاحظة

تحميل الستايل والبلاطات من OpenFreeMap كان بطيئاً من هذا الجهاز (حوالي 12 ثانية للستايل أول مرة)،
وبعدها تُخزَّن مؤقتاً. إن تكرر البطء للمستخدمين يمكن تغيير `map_style_url` لمزوّد آخر دون تحديث التطبيق.
