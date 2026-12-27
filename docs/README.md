# توثيق المشروع (`docs/`)

| المجلد | الغرض |
|--------|--------|
| [`developer-guide.md`](developer-guide.md) | تشغيل يومي: بيئة API (محلي/إنتاج)، تشخيص، DI، FCM/iOS |
| [`store/`](store/) | إجابات Play Console وقائمة ما قبل الرفع والرسوميات |
| [`plans/`](plans/) | الخطط الجارية والمؤجلة ([`deferred-features.md`](plans/deferred-features.md)) |
| [`testing/`](testing/) وios/ | تقارير الاختبار وملاحظات iOS |
| [`archive/`](archive/) | **مؤرشف، لا يُعتمد عليه**: خطط هجرة Firebase (`restructure`, `tasks`) ونسخ قديمة من توثيق الخادم (`backend_guide`, `backend_docs`) |

## مصدر الحقيقة

- **عقد API وسلوك الخادم:** مستودع الخادم، مجلد `docs/frontend/` (العقد) و`docs/architecture/`، ثم `openapi.json`. نسخ التطبيق القديمة في `archive/` تخلفت عنها.
- **رابط الإنتاج:** `https://nabdh.telqaia.com/api/v1`. **لوحة التحكم:** `https://nabdh-admin.telqaia.com`.
- **الكود يفوز** عند أي اختلاف مع التوثيق، فصحّح التوثيق.

## فهرس سريع

| الموضوع | المسار |
|---------|--------|
| تشغيل المشروع وبيئات API | [developer-guide.md](developer-guide.md) |
| عقد الـ API (يشمل المطالبة بالحساب، البلاغ عن متبرع، `phoneHiddenReason`) | [backend_guide/client-integration.md](archive/backend_guide/client-integration.md) |
| خطة الهجرة ومراحلها | [restructure/README.md](archive/restructure/README.md) |
| مهام التنفيذ المنجزة | [tasks/](archive/tasks/migration_master.md) |
| خطة المراجعة وقائمة الإصدار | [plans/](plans/) (`review-plan.md`، `release-checklist.md`) |
| إعداد iOS وFirebase | [ios-firebase-setup.md](ios-firebase-setup.md)، [ios/platform-notes.md](ios/platform-notes.md) |
| حالة الانتقال إلى MapLibre | [maplibre-migration-status.md](maplibre-migration-status.md) |
