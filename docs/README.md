# توثيق المشروع (`docs/`)

ثلاث طبقات مكملة — **ليس تكراراً**:

| المجلد | الجمهور | الغرض |
|--------|---------|--------|
| [**developer-guide.md**](developer-guide.md) | مطوّرو Flutter | **تشغيل يومي**: بيئة API (محلي/إنتاج)، تشخيص، DI، FCM/iOS، نتيجة تدقيق التوافق. |
| [**backend_guide/**](backend_guide/README.md) | مطوّرو موبايل وعقد API | **عقد REST**: مسارات، طلبات، أخطاء، throttling — مصدر الحقيقة للواجهة. |
| [**restructure/**](restructure/README.md) | مطوّرو Flutter + من يخطط الهجرة | **خطة تنفيذ** تحويل التطبيق من Firebase إلى الـ API (مراحل، Bloc، تخزين). |
| [**backend_docs/**](backend_docs/overview.md) | منتج + باكإند | **سياق السيرفر** (أدوار، قرارات، حالة تنفيذ تقريبية). قد تشير لملفات خارج هذا الريبو. |

## قواعد عدم التعارض

1. **عند اختلاف «سلوك السيرفر»:** يفوز **دليل API** (`backend_guide`) بعد التحقق من الخادم المنشور؛ `backend_docs/implementation-status` يُحدَّث ولا يُعارض العقد دون تاريخ/ملاحظة.
2. **رابط Base URL الإنتاج في المشروع:** `https://nabdh.telqaia.com/api/v1` (في `restructure` و`.cursor/rules`) — بينما `backend_guide/api/README.md` يستخدم `https://api.<your-domain>/api/v1` كقالب؛ أضف سطر «مثال المشروع» هناك إن لزم.
3. **مسار `متطلبات-الباكإند`:** فقط تحت `docs/restructure/` — الفجوات بين منطق العميل القديم والباكإند.

4. **أي مجلد توثيق خارج الجدول أعلاه** (نسخ مسودّة أو أشجار قديمة بأسماء مثل `1-project` أو forks محلية) **ليس مصدراً رسمياً** ما لم يُدرَج صراحةً هنا ويُتوافَق على محتواه؛ مصدر الطبقات الثلاث هو `backend_guide` + `restructure` + `backend_docs`.

## للنماذج اللغوية (Cursor / فريق)

- اسأل عن **كيف أشغّل المشروع أو أبدّل البيئة؟** → [`developer-guide.md`](developer-guide.md).
- اسأل عن **ماذا تنفّذ في الكود؟** → `restructure/` + `docs/tasks/migration_master.md`.
- اسأل عن **ماذا يرسل الطلب؟** → `backend_guide/`.
- اسأل عن **هل السيرفر ينفّذ X؟** → `backend_docs/implementation-status` ثم تأكيد على الخادم.
- **عميل رفيع:** [`restructure/المرحلة-0-الأساس/عميل-رفيع-ومصدر-الحقيقة.md`](restructure/المرحلة-0-الأساس/عميل-رفيع-ومصدر-الحقيقة.md) — القواعد على السيرفر؛ الخريطة في [`نقاط-الربط-مع-الباكإند-في-الكود.md`](restructure/نقاط-الربط-مع-الباكإند-في-الكود.md).

## فهرس سريع

| الموضوع | المسار |
|---------|--------|
| تشغيل المشروع وبيئات API | [developer-guide.md](developer-guide.md) |
| عقد الـ API (يشمل المطالبة بالحساب، البلاغ عن متبرع، `phoneHiddenReason`) | [backend_guide/client-integration.md](backend_guide/client-integration.md) |
| خطة الهجرة ومراحلها | [restructure/README.md](restructure/README.md) |
| مهام التنفيذ المنجزة | [tasks/](tasks/migration_master.md) |
| خطة المراجعة وقائمة الإصدار | [plans/](plans/) (`review-plan.md`، `release-checklist.md`) |
| إعداد iOS وFirebase | [ios-firebase-setup.md](ios-firebase-setup.md)، [ios/platform-notes.md](ios/platform-notes.md) |
| حالة الانتقال إلى MapLibre | [maplibre-migration-status.md](maplibre-migration-status.md) |
