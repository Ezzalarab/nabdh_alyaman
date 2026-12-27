# P13 — إظهار لوحة التحكم على عنوان آمن (الخادم)

> **محسوم:** العنوان المعتمد `nabdh-admin.telqaia.com` (الخيار أ). الخيار ب (`admin.nabdh.telqaia.com`) غير معتمد، والجدول أدناه توثيق تاريخي لفحص 2026-12-17.

**الأولوية:** قبل P9b وقبل الاستفادة من P12b. **لا تعتمد على جلسة أخرى.** تعديل على خادم الإنتاج: يُعرض كل أمر على المالك قبل تنفيذه.

## الوقائع (فحص من الخارج، 2026-12-17)
| العنوان | النتيجة |
|---|---|
| `admin.nabdh.telqaia.com` | سجل A مباشر إلى الخادم (رمادي). HTTPS يقدّم شهادة Cloudflare Origin لا تشمله ويعرض «Telqaia Startup - Coming Soon». HTTP يحوّل 301 |
| `nabdh-admin.telqaia.com` | يصل عبر سجل Cloudflare العام `*.telqaia.com`، ويعرض «Coming Soon» |
| `nabdh.telqaia.com/api/v1/admin/auth/me` | **401** والمفروض 404: مسارات المشرف مكشوفة على النطاق العام (محمية بالمصادقة) |

شهادة Cloudflare المجانية تغطي `*.telqaia.com` فقط، فلا تُفعَّل السحابة البرتقالية لـ`admin.nabdh`. خطة `docs/plans/admin-dashboard/06-operations.md` في الباكإند تفترض ذلك خطأً.

**غير معروف:** حالة إعدادات Nginx على الخادم، وقيمة `ADMIN_PUBLIC_URL`، وهل أُنشئ حساب مشرف.

## قرار المالك
- **أ (موصى به):** `nabdh-admin.telqaia.com`. لا إعداد في Cloudflare، وشهادة الخادم الحالية تشمله، وعنوان الخادم مخفي.
- **ب:** `admin.nabdh.telqaia.com` رمادي مع شهادة Let's Encrypt (certbot). عنوان الخادم ظاهر.

## الخطوات
1. **قراءة فقط:** `sudo nginx -T`، ملفات `sites-enabled`، وجود `admin-dist`، ومتغيرا `ADMIN_PUBLIC_URL` و`ADMIN_ALLOWED_IPS` (دون طباعة أي سر).
2. نسخة احتياطية مؤرخة من ملفات Nginx التي ستتغير.
3. ملف `sites-available/nabdh-admin` كما في `06-operations.md` (رؤوس الحماية، تمرير `/api/v1/admin/` فقط، و`/api/` عداه 404) بالعنوان المختار، وشهادته: أ بشهادة Origin الموجودة، ب عبر certbot.
4. على النطاق العام: `location /api/v1/admin/ { return 404; }` في ملف موقع نبض وحده.
5. `ADMIN_PUBLIC_URL=https://<العنوان>` (روابط دعوة المشرفين، وإلا تشير إلى localhost) ثم إعادة تحميل الخدمة.
6. `sudo nginx -t` ثم `reload`. لا يُمس أي موقع آخر على الخادم.
7. تحديث `06-operations.md` و`admin-dashboard-auth.md` بالعنوان.
8. المالك: `npm run admin:create` إن لم يوجد حساب، ثم أول دخول وإعداد 2FA وحفظ رموز الاسترداد.

## معايير القبول
صفحة الدخول تظهر على العنوان بشهادة صحيحة؛ `http` يحوّل؛ `/api/v1/admin/auth/me` يعطي 401 على عنوان اللوحة و404 على العام؛ `/api/v1/health` العام 200؛ بقية المواقع تعمل؛ `req.ip` في سجل التدقيق هو عنوان الزائر.

## التراجع
استعادة النسخ الاحتياطية ثم `nginx -t && systemctl reload nginx`.
