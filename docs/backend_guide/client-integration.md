# دمج العميل (موبايل / ويب)

دليل محايد الإطار (Flutter، React، Vue، Angular، Kotlin، Swift، …).

## 1. Headers ثابتة

- **`x-device-id`**: UUID أو معرف ثابت لكل تثبيت — **إلزامي في كل طلب** (ضيف ومسجّل)؛ يُستخدم في Throttling وربط FCM. أنشئه عند أول تشغيل وخزّنه محلياً (مثلاً `SharedPreferences` / `localStorage`).
- **`Authorization: Bearer <accessToken>`** — فقط للمسارات المحمية (انظر §2). **لا تُرسله** لبحث المتبرعين أو قوائم المواقع.

## 2. مسار الضيف (بحث طارئ بدون تسجيل دخول)

السيناريو: مستخدم يحتاج دم بسرعة دون إنشاء حساب. الباكإند يدعم ذلك؛ لا تُجبِر شاشة البحث على `login` مسبقاً.

### تدفق مقترح

1. فتح التطبيق → شاشة بحث مباشرة (بدون حاجز تسجيل دخول).
2. `POST /auth/device` مع FCM token (اختياري لكن مُوصى به) — **بدون** `Authorization`.
3. `GET /locations` ثم `GET /locations/:stateId/districts` — **بدون** `Authorization`.
4. بحث المتبرعين:
   - مع GPS: `GET /donor-search?bloodType=...&lat=...&lon=...&radiusKm?&stateId?&includeCompatible?`
   - بدون GPS: `GET /donor-search/manual?bloodType=...&stateId?&districtId?&cursor?&limit?`
   - في كلتا الحالتين: **لا** تضمّن رأس `Authorization` (حتى لو كان token مخزّناً من جلسة سابقة — أو احذفه صراحةً لطلبات البحث).
5. عرض النتائج؛ `phone` قد يكون `null` حسب إعدادات المتبرع.

### متى يُطلب تسجيل الدخول أو التسجيل

| الإجراء | Endpoint | مصادقة |
|---------|----------|--------|
| إنشاء حساب متبرع | `POST /auth/register` | لا — **`email` إلزامي** |
| إكمال بريد (حساب قديم) | `POST /auth/profile/email` | JWT |
| تحقق البريد (اختياري) | `POST /auth/email/send-verification` ثم `verify` | JWT |
| نسيان كلمة المرور | `POST /auth/forgot-password` → `verify-otp` → `reset-password` | لا (OTP يُرسل للبريد المسجّل) |
| تعديل الملف الشخصي | `GET/PATCH /donors/me` | JWT — `DONOR` |
| رفع صورة | `POST /files/upload` | JWT |
| إنشاء استغاثة | `POST /blood-requests` | JWT |
| بحث عن متبرعين | `GET /donor-search` / `manual` | **لا** |
| قوائم المواقع | `GET /locations` | **لا** |
| عرض طلبات مفتوحة | `GET /blood-requests` | **لا** |

### تحقق من العميل (قائمة مراجعة)

- [ ] شاشة البحث تستدعي `GET /donor-search` أو `/donor-search/manual` **بدون** `Authorization`.
- [ ] كل طلب HTTP يتضمن `x-device-id` ثابتاً لنفس التثبيت.
- [ ] لا فلترة `district` محلياً بعد جلب كل محافظة — مرّر `districtId` إلى `/donor-search/manual`.
- [ ] زر «كن متبرعاً» / التسجيل يوجّه إلى `POST /auth/register` فقط عند الحاجة — **`email` إلزامي** في body التسجيل.

تفاصيل الـ API: [donors-and-search.md](api/donors-and-search.md).

## 3. الجلسة (Tokens)

| Token | العمر التقريبي | الاستخدام |
|-------|----------------|-----------|
| `accessToken` | 30 يوم (`JWT_EXPIRES_IN`) | كل طلب محمي |
| `refreshToken` | 365 يوم | `POST /auth/refresh` فقط |

**لا يتم تدوير refresh** — نفس refresh حتى انتهاء الصلاحية أو logout.

عند **401** على طلب محمي: جرّب `POST /auth/refresh` مرة، ثم أعد الطلب. إن فشل → شاشة تسجيل دخول.

```json
POST /auth/refresh
{ "refreshToken": "..." }

→ {
  "accessToken": "eyJ...",
  "user": {
    "id": 1,
    "phone": "967771234567",
    "role": "DONOR",
    "email": "user@example.com",
    "emailMissing": false,
    "emailVerified": false
  }
}
```

**استخدم `user` من refresh** لتحديث حالة البريد في الواجهة دون إعادة login (مثلاً بعد `email/verify`).

---

## 3.1 البريد، التحقق، واستعادة كلمة المرور

> ملخص التغييرات: [auth-email-api-changes.md](auth-email-api-changes.md) — تفاصيل كل مسار: [authentication.md](api/authentication.md).

### حقول `user` بعد login / register / refresh

| الحقل | متى `true` | ماذا تفعل في الواجهة |
|--------|-----------|----------------------|
| `emailMissing` | الحساب بلا بريد (هجرة قديمة) | شاشة «أكمل بريدك» → `POST /auth/profile/email` |
| `emailVerified` | بعد `POST /auth/email/verify` | شارة «بريد مُتحقَّق» — **لا تمنع** الدخول إن كانت `false` |

### تسجيل متبرع جديد

```json
POST /auth/register
{
  "fullName": "...",
  "phone": "967771234567",
  "email": "user@example.com",
  "password": "...",
  "bloodType": "O+",
  "gender": "MALE"
}
```

- `email` **إلزامي** — **400** إن نقص أو كان مكرراً.
- بعد النجاح: `emailMissing: false`, `emailVerified: false` (التحقق اختياري لاحقاً).

### حساب قديم بلا بريد

1. `POST /auth/login` → `user.emailMissing === true`
2. وجّه لشاشة إدخال بريد (مرة واحدة):

```json
POST /auth/profile/email
Authorization: Bearer <accessToken>
{ "email": "user@example.com" }
```

3. بعد النجاح: أعد login أو `refresh` — `emailMissing` تصبح `false`.

### تحقق البريد (اختياري — من إعدادات أو شاشة مخصصة)

**لا تُجبر المستخدم عند التسجيل.** فعّلها فقط عندما يختار التحقق:

```
1. POST /auth/email/send-verification   (JWT، بدون body)
      → OTP يُرسل إلى user.email
      → Throttle: 3 / ساعة
      → 503 إذا MAIL_* غير مضبوط على السيرفر

2. المستخدم يدخل الرمز من البريد

3. POST /auth/email/verify   { "code": "123456" }   (JWT)
      → emailVerified: true في login/refresh/GET /donors/me
```

### نسيان كلمة المرور (3 خطوات)

**حقل واحد في الواجهة:** `identifier` — نفس منطق login (هاتف يمني **أو** بريد). **لا** تضع الإيميل داخل حقل `phone`.

```
الخطوة 1 — طلب OTP
POST /auth/forgot-password
{ "identifier": "967771234567" }
أو { "identifier": "user@example.com" }
(توافق: { "phone": "9677..." } ما زال مقبولاً)

→ { "success": true }   (حتى لو المستخدم غير موجود — منع الاستكشاف)
→ OTP يُرسل إلى البريد المسجّل على الحساب (ليس SMS)
→ Throttle: 3 / ساعة

الخطوة 2 — التحقق من الرمز
POST /auth/verify-otp
{ "identifier": "<نفس القيمة>", "code": "123456" }

→ { "resetToken": "..." }   (صالح 15 دقيقة)

الخطوة 3 — كلمة مرور جديدة
POST /auth/reset-password
{ "resetToken": "...", "newPassword": "..." }

→ { "success": true }
→ كل الجلسات السابقة تُلغى؛ المستخدم يسجّل دخولاً جديداً
```

**400** على `verify-otp` بعد 5 محاولات خاطئة: `OTP attempts exceeded`.

### تسجيل الدخول

```json
POST /auth/login
{ "identifier": "967771234567 أو user@example.com", "password": "..." }
```

لم يتغيّر شكل الطلب — فقط اقرأ الحقول الجديدة في `user`.

---

**أمان:** لا تضمّن FCM Legacy Server Key في التطبيق ولا تستدعِ `fcm.googleapis.com/fcm/send`. الإرسال من السيرفر فقط؛ العميل يستقبل ويُحدّث التوكن عبر `POST /auth/device`.

عند فتح التطبيق (حتى بدون login):

```json
POST /auth/device
{
  "token": "<fcm_token>",
  "platform": "android" | "ios" | "web"
}
```

- مع JWT: يُربط التوكن بالمستخدم ويُفك ربطه من مستخدم سابق.
- بدون JWT: يُحفظ للإشعارات العامة (استغاثات قريبة).

**حدّث FCM token عند كل تسجيل دخول ناجح.**

عند logout أرسل `refreshToken` و`deviceToken`:

```json
POST /auth/logout
{ "refreshToken": "...", "deviceToken": "..." }
```

## 5. مسار المهاجرين من Firebase

> **تحديث (الجلسة 3):** الدخول بحساب قديم بلا كلمة مرور يرجع الآن `403 ACCOUNT_CLAIMABLE` بدل `NEEDS_FIREBASE_PASSWORD`، والحل مسار المطالبة أدناه («مطالبة المتبرع بحسابه»).

1. `POST /auth/login` → إن كان `encryptedPassword` فارغاً:

```json
{ "statusCode": 403, "code": "NEEDS_FIREBASE_PASSWORD" }
```

2. العميل: Firebase Auth → `idToken`
3. `POST /auth/migration/complete`:

```json
{
  "phone": "9677XXXXXXXX",
  "idToken": "<firebase_id_token>",
  "newPassword": "StrongPass123!"
}
```

→ نفس استجابة login (`accessToken`, `refreshToken`, `role`, `user` مع `emailMissing` / `emailVerified` إن وُجد بريد).

## 6. التوجيه حسب الدور

بعد login اقرأ `role`:

| role | الواجهة |
|------|---------|
| `DONOR` | تطبيق المتبرع |
| `CENTER` | لوحة المركز |
| `ADMIN` | أدوات إدارية (أو تطبيق منفصل) |

لا تعتمد على إخفاء أزرار في الواجهة فقط — السيرفر يرفض 403.

## 7. Cache محلي للمواقع

`GET /locations` و `GET /locations/:stateId/districts` بيانات شبه ثابتة — خزّنها محلياً (SQLite / SharedPreferences / localStorage) لدعم ضعف الشبكة.

## 8. التوقيت

اعرض `createdAt` / `expiresAt` بتوقيت المستخدم؛ أرسل للسيرفر ISO 8601 UTC عند الحاجة.

## 9. الصور

1. اضغط في العميل قبل الرفع.
2. `POST /files/upload` — `multipart/form-data`: `file`, `isPublic` (string `"true"`/`"false"`).
3. للصورة الشخصية الظاهرة في البحث: `isPublic=true`.
4. استخدم `fileId` المُرجع في `imageUrl` للملف الشخصي.

## 10. طلب استغاثة

- مستخدم واحد = **طلب OPEN واحد** فقط — وإلا **429**.
- الرد فوري؛ الإشعارات تُرسل في الخلفية (حد 5 أجهزة).
- يستهدف السيرفر المتبرعين **بفصائل متوافقة** مع فصيلة المريض الطالبة (ليست المطابقة الحرفية فقط) عند اختيار المستلمين.

## 11. ملاحظة Flutter (اختيارية)

- Router حسب `role` (GetX / AutoRoute / go_router).
- `intl` لتحويل UTC.
- Cache للمواقع كما في §7.
- مسار الضيف: §2 — لا تربط البحث بـ `AuthGuard` على مستوى التطبيق.

## مراجع

- [README دليل API](api/README.md)
- [authentication.md](api/authentication.md)
- [auth-email-api-changes.md](auth-email-api-changes.md) — ملخص تغييرات البريد للواجهات
- التجريب اليدوي: [testing.md](../2-operations/testing.md)

## مطالبة المتبرع بحسابه (الجلسة 3 — مستوردون والتطبيق القديم)

**من هو؟** متبرع بياناته عندنا بلا كلمة مرور (`source=IMPORT` من قائمة مستشفى مثلاً، أو الخمسون القدامى `FIREBASE`). يستعيد حسابه بنفسه: يكتب رقمه، يراجع بياناته المحفوظة، يعدّلها ويكمل (بريد، كلمة مرور)، فيدخل مباشرة.

### المسارات (كلها بلا توكن)

| المسار | الجسم | الرد |
|---|---|---|
| `POST auth/claim/lookup` | `{identifier}` (هاتف بأي صيغة، أو بريد) | قابل: `{claimable:true, verification:'none'\|'email'\|'phone', masked?, maskedEmail?, prefill:{fullName, bloodType, gender, birthDate, locationId, stateId, districtId, localityText, lastDonationAt}}`. غير ذلك (غير موجود/مسجّل ذاتياً/محجوب بلا تمييز): `{claimable:false}` فقط. لا يُعاد الهاتف ولا البريد كاملاً. حين `verification != 'none'` يُرسَل الرمز تلقائياً إلى القناة. |
| `POST auth/claim/send-code` | `{identifier}` | `{success:true}` دائماً (إعادة إرسال؛ 3 كل 30 دقيقة) |
| `POST auth/claim/complete` | `{identifier, code?, password, email?, fullName, bloodType, gender, stateId?, districtId?, locationId?, localityText?, birthDate?, lat?, lon?}` | `AuthResponse` كالتسجيل (201). `code` إلزامي إن كان `verification != 'none'` وإلا 400؛ `email` إلزامي إن لم يكن للسجل بريد. ما أرسله المتبرع يحل محل المحفوظ؛ تبرعاته السابقة تبقى. |

حدود الطلبات: `lookup` و`complete` 10 كل ساعة (لكل IP+جهاز)، و3 مطالبات بلا رمز كحد أقصى يومياً لكل جهاز (429). أرسل ترويسة `x-device-id` دائماً.

### أكواد الأخطاء الجديدة

- `403 ACCOUNT_CLAIMABLE` من `auth/login` (بدل `NEEDS_FIREBASE_PASSWORD` للقدامى) + حقل `claim`: `'register'` (السجل بلا بريد) أو `'forgot_password'` (له بريد) + `message` عربية جاهزة للعرض. **الإصدار الجديد:** عند هذا الكود استدعِ `claim/lookup` وافتح شاشة «لدينا بياناتك كمتبرع — راجعها وأكملها».
- `409 ACCOUNT_CLAIMABLE` من `auth/register` للرقم الذي له سجل ببريد (يُرسل الرمز لبريد السجل؛ `claim: 'forgot_password'`).
- `409 ACCOUNT_CONFLICT` (الرقم لسجل والبريد لحساب آخر، أو تعارض فريد) → رسالة «تواصل مع الدعم».
- `409 ACCOUNT_ALREADY_CLAIMED` (مطالبتان متزامنتان).

### توافق الإصدار الحالي (بلا تحديث للتطبيق)

- `auth/register` برقم سجل **بلا بريد** يُكمل السجل نفسه (201، نفس `userId`، لا يُحتسب في `max_registrations_per_day`).
- «نسيت كلمة المرور» لسجل له بريد: `forgot-password` → `verify-otp` → `reset-password` يُكمل المطالبة بالبيانات الحالية.
- مستورد لم يُطالَب به: `PENDING` ولا يظهر في `donor-search` ولا تصله إشعارات الطلبات.

### طبقة التحقق جاهزة للهاتف

`verification` و`masked` في ردّ `lookup` تحدّدهما إعدادات الخادم (`verification_channels`). حين يُفعَّل SMS/WhatsApp يصبح `verification:'phone'` ويُعرض نص عام «أرسلنا رمزاً إلى {masked}» بلا تغيير في المسارات.

## بلاغ عن متبرع وحماية الأرقام (الجلسة 4)

### `POST /api/v1/donors/:id/report` (يتطلب توكن)
الجسم: `{ "reason": "SPAM|FAKE|ABUSIVE|WRONG_NUMBER|WRONG_BLOOD_TYPE|PRICE_SELLING|OTHER", "details"?: string }`.
الرد 200: `{ "success": true, "alreadyReported": boolean }`. 400 عند الإبلاغ عن النفس، 404 إن لم يوجد المتبرع.
ثلاثة مبلّغين مختلفين خلال 7 أيام يخفون المتبرع من البحث تلقائياً حتى يراجعه مشرف (لا يظهر ذلك للتطبيق).

### `phoneHiddenReason` في نتائج البحث
`GET donor-search` و`GET donor-search/manual`: كل عنصر قد يحمل `phoneHiddenReason` (فقط حين `phone == null` بسبب الحماية):
- `DAILY_LIMIT`: وصل الجهاز/الحساب للحد اليومي لعرض الأرقام (الافتراضي 300 ضيف، 1000 مسجّل؛ يتغير من اللوحة). اعرض «وصلت للحد اليومي لعرض الأرقام، سجّل الدخول أو حاول غداً» بدل زر الاتصال.
- `RESTRICTED`: قيد مؤقت على الجهاز/الحساب بسبب نمط غير طبيعي.
البحث نفسه يستمر والنتائج تبقى. الأرقام التي ظهرت اليوم تبقى ظاهرة. حد المسجّل يُحسب بالحساب لا بالجهاز.

### حدود جديدة
- البحث: 20 طلباً/دقيقة و200/ساعة لكل جهاز (429 عند التجاوز).
- `donor-search/manual`: `limit` الأقصى 50 (كان 100).
- كل ردود الخادم تحمل `X-Request-Id`؛ اذكره في تقارير الأخطاء.
