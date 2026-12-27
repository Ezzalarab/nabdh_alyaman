# خطة مراجعة شاملة: تطبيق نبض اليمن + الخادم

> تاريخ المراجعة: 2026-11-28. مراجعة قراءة فقط لشجرة العمل الحالية (Flutter: فرع `claude/maplibre-maps`، الخادم: `nabdh_alyaman_backend`).
> مستثنى من الخطة: بنود خطة الربط (docs/archive/restructure)، إصلاحات فحص العقد (contract check)، ترحيل الخرائط إلى MapLibre.
>
> الاختصارات: **الجهد** ص = صغير (أقل من ساعة)، م = متوسط (ساعات)، ك = كبير (يوم فأكثر). **الخطر** = احتمال كسر شيء قائم.
> مسارات Flutter نسبية إلى `nabdh_alyaman/`، ومسارات الخادم نسبية إلى `nabdh_alyaman_backend/` ومعلَّمة بـ **[خادم]**.
> كل بند موسوم برقم جلسة التنفيذ المقترحة (ج1، ج2 ...) المشروحة في آخر الملف.

---

## 1. أخطاء حرجة (أمن وفقدان جلسة)

| # | الموقع | المشكلة | الإصلاح المقترح | الجهد | الخطر | الجلسة |
|---|---|---|---|---|---|---|
| C1 | [خادم] `src/app.controller.ts:160-204` (+ `:98`، `test/admin.e2e-spec.ts:74-100`) | نقطة `GET /admin/users/credentials` تفك تشفير كلمات المرور وتعيدها نصًا صريحًا (حتى 100 مستخدم). تسرّب توكن مشرف واحد (صالح 30 يومًا) يكشف كل كلمات المرور. | حذف النقطة واختبارها، واستبدالها بإجراء "فرض إعادة تعيين كلمة المرور". | ص | منخفض | ج1 |
| C2 | [خادم] `src/common/crypto/password-crypto.ts:20-68` | كلمات المرور مخزّنة بتشفير AES-GCM قابل للعكس وليس تجزئة (hash). المفتاح + نسخة قاعدة البيانات = كل كلمات المرور. | الانتقال إلى argon2id أو bcrypt، وعند نجاح التحقق بقيمة `v1:` قديمة يُعاد تجزيئها بالصيغة الجديدة. حذف `decryptPassword`. | م | متوسط (مسار المستخدمين المرحّلين) | ج1 |
| C3 | [خادم] `src/app.module.ts:45-58` + `src/main.ts` | لا يوجد `trust proxy` خلف nginx، فـ `req.ip` دائمًا 127.0.0.1 ومفتاح حد الطلبات يعتمد على ترويسة `x-device-id` التي يتحكم بها العميل. يمكن تجاوز حدود تسجيل الدخول وOTP بسهولة، وكل عميل بلا ترويسة يشارك دلوًا واحدًا (قفل جماعي محتمل). | `app.set('trust proxy', 1)`، ومفتاح مسارات المصادقة = IP (أو IP + المعرّف)، لا ترويسة من العميل. | ص | منخفض | ج1 |
| C4 | `lib/core/network/auth_refresh_interceptor.dart:64-71` | بعد تحديث التوكن بنجاح، إذا فشلت إعادة الطلب لأي سبب (مهلة، 500، 404) يُمسح الجلسة ويُسجَّل خروج المستخدم. انقطاع شبكة لحظي = خروج. | التقاط 401 فقط في إعادة المحاولة، وتمرير بقية الأخطاء بـ `handler.reject(e)`. | ص | منخفض | ج2 |
| C5 | `lib/core/network/auth_refresh_interceptor.dart:87-121` | `_performRefresh` يحوّل أي استثناء (بما فيه انقطاع الشبكة) إلى `null` الذي يعني مسح الجلسة. | إعادة رمي أخطاء النقل مع إبقاء الجلسة، والمسح فقط عند رد 401/403 من `/auth/refresh`. | ص | منخفض | ج2 |
| C6 | `lib/main.dart:85-93` | مستمع انتهاء الجلسة يستدعي `Navigator.of(context)` بسياق فوق `MaterialApp` فيرمي استثناءً؛ أي أن التوجيه بعد انتهاء الجلسة ينهار دائمًا. ولا يغطي حالة `AuthNeedsEmailCompletion`. | `navigatorKey` عام في `MaterialApp` واستخدام `navigatorKey.currentState`، وتوسيع `listenWhen`. | ص | منخفض | ج2 |

## 2. أخطاء منطقية مهمة

### 2.1 الخادم

| # | الموقع | المشكلة | الإصلاح | الجهد | الخطر | الجلسة |
|---|---|---|---|---|---|---|
| B1 | `src/auth/auth.service.ts:120-152` | `consumeOtp` يقرأ ثم يزيد المحاولات في خطوات منفصلة: الطلبات المتوازية تتجاوز 5 محاولات وقد يُستخدم الرمز مرتين. لا يوجد throttle خاص بـ `verify-otp`. | `updateMany` ذري بشرط `isUsed:false, attempts<5` ثم المقارنة، و`@Throttle` على verify-otp وreset-password وrefresh. | ص | منخفض | ج1 |
| B2 | `src/auth/auth.service.ts:99-101,112` | OTP من `Math.random()` (غير آمن) ومخزّن نصًا صريحًا. | `crypto.randomInt(100000,1000000)` وتخزين HMAC للرمز. | ص | منخفض | ج1 |
| B3 | `src/auth/auth.service.ts:459` + `jwt.strategy.ts:22` | توكن إعادة التعيين موقّع بنفس السر والاستراتيجية لا تفحص `type`، فيعمل كتوكن وصول، ويُعاد استخدامه 15 دقيقة. | سر/جمهور منفصل، رفض أي `type` في الاستراتيجية، و`jti` للاستخدام مرة واحدة. | ص | منخفض | ج1 |
| B4 | `src/auth/strategies/jwt.strategy.ts:31-41`، `auth.module.ts:17`، `auth.service.ts:496-523` | توكن الوصول غير مربوط بجلسة؛ بعد الخروج من جهاز يبقى صالحًا 30 يومًا طالما للمستخدم جلسة أخرى. لا تدوير لتوكن التحديث. | إضافة `sid` في JWT والتحقق من جلسته، تقصير العمر إلى ~15 دقيقة، وتدوير refresh token (يتطلب تعديلًا في التطبيق لحفظ التوكن الجديد). | م | متوسط | ج3 (مع التطبيق) |
| B5 | `src/auth/auth.service.ts:531-564` | `completeMigration` لا يفحص `status`، فالمستخدم المحظور أو المحذوف يحصل على جلسة. | نفس فحوص `login`. | ص | منخفض | ج1 |
| B6 | `src/auth/auth.module.ts:15`، `jwt.strategy.ts:18` | غياب `JWT_SECRET` يرجع بصمت إلى `'development-only-change-me'`. | الفشل عند الإقلاع إن غاب أو قلّ عن 32 حرفًا. | ص | منخفض | ج1 |
| B7 | `src/donor-search/donor-search.service.ts:73,143-151` | البحث (وإشعارات الطلبات) لا يستبعد المستخدمين المحظورين/المحذوفين/المعلّقين؛ تظهر أسماؤهم وأرقامهم. | `u.status='ACTIVE'` في SQL و`user:{status:'ACTIVE'}` في البحث اليدوي. | ص | منخفض | ج1 |
| B8 | `src/donor-search/donor-search.controller.ts:79,105` | **قرار: يبقى البحث متاحًا لكل زائر (حالات طوارئ).** المطلوب فقط تقليل إساءة الاستخدام: throttle لكل IP (بعد C3)، وحد أقصى للنتائج، واحترام `isPhoneShown` كما هو (قرار المتبرع نفسه). لا تغيير على تجربة الزائر. | throttle + سقف للنتائج؛ ولا يُخفى الهاتف عمّن اختار إظهاره. | ص | منخفض | ج1 |
| B9 | `src/blood-requests/blood-requests.service.ts:116-131` | كل طلب دم يُرسل إشعارًا لـ 5 أجهزة فقط (`slice(0,5)`) دون ترتيب، وقد يشمل صاحب الطلب. | الترتيب حسب المسافة، استبعاد صاحب الطلب، الإرسال لكل المطابقين بدفعات 500، ونقلها إلى طابور لاحقًا. | م | متوسط (حجم إشعارات أعلى) | ج4 |
| B10 | `src/centers/centers.service.ts:203-229` | فحص المخزون والزيادة منفصلان، فالتعديلات المتزامنة تجعل المخزون سالبًا. | `updateMany` بشرط `quantity >= -change` أو قيد CHECK في القاعدة. | ص | منخفض | ج4 |
| B11 | `src/centers/centers.service.ts:244-288` | `createDonation` لا يفحص فترة الانتظار (`eligibleUntil`) ولا حالة المتبرع. **قرار: تسجيل التبرع لا علاقة له بمخزون المركز** (المخزون = وحدات الدم الموجودة فعلًا في مخازن المركز، مستقل عن المتبرعين). | 409 إن لم يكن المتبرع مؤهلًا (مع خيار تجاوز)، دون أي تعديل على المخزون. | ص | منخفض | ج4 |
| B12 | `src/common/filters/global-exception.filter.ts:72-80` | كل أخطاء Prisma تصبح 400 مع رسالة خام تكشف أسماء الجداول حتى في الإنتاج. | P2002→409، P2025→404، P2003→400، ورسائل عامة في الإنتاج. | ص | منخفض | ج4 |
| B13 | `src/blood-requests/blood-requests.controller.ts:72-81` | `/my` يأخذ `cursor/limit` كنص بلا حد: `limit=abc` → 500، و`limit=1e6` يحمّل الكل. | استخدام DTO مثل `ListBloodRequestsDto` مع `@Max(100)`. | ص | منخفض | ج4 |
| B14 | `src/blood-requests/blood-requests.service.ts:147-151,169` | الطلبات المنتهية تظهر حتى يعمل cron كل ساعة. | `expiresAt: { gt: new Date() }`. | ص | منخفض | ج4 |
| B15 | `src/blood-requests/blood-requests.service.ts:153-156` | فلتر المحافظة يطابق المحافظة وأبناءها المباشرين فقط؛ الطلبات على مستوى المدينة تُفقد. | الفلترة بشجرة المواقع أو تخزين `stateId` في الطلب. | م | منخفض | ج4 |
| B16 | `src/files/files.service.ts:48-51` | الاعتماد على mimetype من العميل؛ فشل sharp يعطي 500؛ صور بأبعاد ضخمة تستهلك الذاكرة؛ الحجم المخزّن هو الأصلي. | `sharp(buf,{limitInputPixels:25e6, failOn:'error'})` وتحويل الخطأ إلى 400 وفحص `metadata()`. | ص | منخفض | ج4 |
| B17 | `src/centers/centers.service.ts:58-69,111` | المراكز المحظورة/المحذوفة تظهر، ولا ترقيم، وفلتر المسافة يحمّل كل المراكز في الذاكرة. | فلتر `ACTIVE` + cursor. | ص | منخفض | ج4 |
| B18 | DTOs: `register.dto.ts:29-33`، `update-me.dto.ts:11-14`، `create-blood-request.dto.ts:14-17`، `update-stock.dto.ts:5-9` | فصيلة الدم غير محققة (تُقبل `"XX"`)، ولا حدود لـ lat/lon و`unitsNeeded`. `isKnownBloodType` موجودة وغير مستخدمة. | `@IsIn(BLOOD_TYPES)`، `@IsLatitude/@IsLongitude`، `@Max(50)`، وتفعيل `forbidNonWhitelisted` في `src/setup-app.ts:15`. | ص | متوسط (قيم قديمة قد تُرفض) | ج4 |
| B19 | `src/auth/auth.service.ts:631-662` | حذف الحساب يكتب ملف JSON نصي ببيانات المستخدم قبل المعاملة (يبقى إن فشلت)، ويحذف سجلات التدقيق. | الأرشفة بعد الالتزام (مشفّرة أو صف في القاعدة)، وإبقاء السجلات مع `userId=null`. | م | منخفض | ج4 |
| B20 | `src/auth/auth.service.ts:588-610` | `POST /auth/device` بلا مصادقة يمكنه نقل أي توكن FCM أو فصله عن صاحبه. | JWT للربط، والفصل للمالك فقط (يتطلب مواءمة مع A8 في التطبيق). | ص | منخفض | ج3 |
| B21 | `src/auth/auth.service.ts:330-358` | `addProfileEmail` يحجز بريدًا دون إثبات ملكيته، فيمكن حجز بريد شخص آخر. | حالة "معلّق" حتى التحقق أو تحرير بعد مهلة. | م | منخفض | ج4 |
| B22 | `blood-requests.service.ts:187-200` | `updateStatus` فحص ثم تحديث منفصلان، ويرجع 403 لطلب مغلق. | `updateMany` بشرط `OPEN` و409. | ص | منخفض | ج4 |
| B23 | `blood-requests.service.ts:134` | عنوان الإشعار دائمًا "عاجل" حتى للطلب العادي. | النص حسب `urgency`. | ص | منخفض | ج4 |
| B24 | `auth.service.ts:188` | حد التسجيل اليومي يُصفَّر بتوقيت UTC (الساعة 3 فجرًا في اليمن). | حساب بداية اليوم بتوقيت `Asia/Aden`. | ص | منخفض | ج4 |
| B25 | `src/notifications/fcm.service.ts:51` | لا يُعلَّم التوكن كفاشل إلا لرمز خطأ واحد. | إضافة `invalid-registration-token` و`invalid-argument`. | ص | منخفض | ج4 |
| B26 | `blood-requests.service.ts:53`، `centers.service.ts:286`، `audit-logs/system-event.service.ts:18` | `.catch(() => undefined)` يبتلع أخطاء الإشعارات والتدقيق بصمت. | تسجيلها عبر Logger. | ص | منخفض | ج4 |

### 2.2 التطبيق

| # | الموقع | المشكلة | الإصلاح | الجهد | الخطر | الجلسة |
|---|---|---|---|---|---|---|
| A1 | `lib/core/network/auth_refresh_interceptor.dart:56-67` | إعادة المحاولة تمر بنفس المعترض بلا علامة، فـ 401 متكرر = حلقة تحديث لا نهائية. | `extra['retried']=true` وتمرير الخطأ إن وُجدت. | ص | منخفض | ج2 |
| A2 | `lib/data/datasources/remote/files_remote_datasource.dart:22-33` + المعترض:66 | رفع صورة بعد انتهاء التوكن: إعادة المحاولة ترسل `FormData` مُنهى فيرمي Dio، ثم C4 يُخرج المستخدم. | `FormData.clone()` قبل الإعادة، أو عدم إعادة الطلبات متعددة الأجزاء تلقائيًا. | ص | منخفض | ج2 |
| A3 | `lib/core/network/auth_refresh_interceptor.dart:49-53` | 401 من تسجيل الدخول (كلمة مرور خاطئة) يمسح الجلسة ويطلق انتهاء الجلسة؛ وقد يمسح `logout()` المتأخر توكنات تسجيل دخول ناجح سريع. | للمسارات المستثناة: `handler.next(err)` فقط. | ص | منخفض | ج2 |
| A4 | `lib/core/network/auth_token_interceptor.dart:16-21`، `device_id_interceptor.dart:16-19` | `.then(...)` بلا مسار خطأ؛ إن رمى التخزين الآمن (مشكلة معروفة في Android keystore) يعلّق الطلب للأبد. | `onRequest` غير متزامن مع try/catch واستدعاء `handler.next` دائمًا. | ص | منخفض | ج2 |
| A5 | `lib/core/auth/auth_response_parser.dart:48-54` (**غير مؤكد**) | تحليل رد refresh يرمي إن غاب `user/role`، وهذا يصبح خروجًا عبر C5. الوثائق متضاربة حول شكل الرد. | التحقق من رد الخادم الفعلي؛ إن أمكن غياب `user` تُستخدم البيانات المحفوظة بدل الرمي. | ص | منخفض | ج2 |
| A6 | `lib/data/repositories/center_repository_impl.dart:157-172` + `center_bloc.dart:79-82` + `profile_center.dart:74,153` | تعديلات المخزون تُطبَّق فصيلةً فصيلة؛ عند فشل في المنتصف لا يُعاد التحميل، والضغط على "حفظ" مرة أخرى يكرر ما نجح، فيُحسب المخزون مرتين. | إعادة تحميل الملف أو تحديث الخط الأساسي بعد أي فشل؛ والأفضل نقطة خادم تطبّق كل التعديلات في معاملة واحدة (مع B10). | ص/م | متوسط | ج5 |
| A7 | `lib/presentation/blocs/auth/auth_bloc.dart:48` + `lib/main.dart:57` + `lib/core/notifications/fcm_service.dart:16` | الإقلاع ينتظر طلب الإذن و`registerDeviceIfPossible` (فحص اتصال 15ث + طلب 30ث) مرتين، فشاشة البداية تعلق عشرات الثواني دون إنترنت. وبدون جلسة يعود 401 فيطلق انتهاء الجلسة. | `unawaited(...)` في الموضعين، والاستدعاء فقط عند وجود جلسة. | ص | منخفض | ج2 |
| A8 | `lib/presentation/pages/home_page.dart:61-81` + `fcm_service.dart:22-28` | اشتراكات `onMessage/onMessageOpenedApp` لا تُلغى، وكل `HomePage` جديدة تضيف اشتراكًا؛ وكل إشعار في المقدمة يفتح صفحة التفاصيل ويقاطع المستخدم. | الاشتراك مرة واحدة على مستوى التطبيق مع إلغاء عند التخلص، وعرض شريط/SnackBar للإشعار في المقدمة بدل التنقل. | ص | منخفض | ج5 |
| A9 | `lib/core/locations/locations_loader.dart:17-37` | عند تقادم الذاكرة المؤقتة أو انقطاع الشبكة لا رجوع للبيانات المخزّنة فيظهر خطأ في منتقي المواقع. والطابع الزمني `'districts'` مشترك بين كل المحافظات. | try/catch مع إرجاع المخزّن، ومفتاح لكل محافظة `districts_$stateId`. | ص | منخفض | ج5 |
| A10 | `lib/presentation/widgets/locations/state_district_picker.dart:81-91`، `lib/presentation/pages/sign_up_page.dart:86-99` | سباق عند تغيير المحافظة بسرعة: رد متأخر للمحافظة السابقة يستبدل قائمة المديريات، فقد تُرسل مديرية من محافظة خاطئة. | تجاهل النتيجة إن تغيّر `_stateId` بعد الانتظار. | ص | منخفض | ج5 |
| A11 | `lib/presentation/blocs/search/search_bloc.dart:28-35,45` + `search_page.dart:99` | تغيير الفلاتر يبقي النتائج القديمة؛ `?? current.districtId` يمنع مسح المديرية؛ الخريطة تفتح بنتائج قديمة؛ والطلبات المتزامنة قد تنتهي بترتيب خاطئ. | العودة إلى `SearchInitial(filters)` وتعيين الحقول مباشرة، و`restartable()` لـ `SearchRequested`. | ص | منخفض | ج5 |
| A12 | `notifications_bloc.dart:34-36,64-65`، `center_bloc.dart:120-121` | فشل تحميل المزيد أو تعليم المقروء يستبدل القائمة بحالة خطأ فتختفي، و`loadingMore` لا يُعاد ضبطه. | إبقاء الحالة (`copyWith(loadingMore:false)`) وإظهار الخطأ كتأثير لمرة واحدة. | ص | منخفض | ج6 |
| A13 | `lib/main.dart:68-73`، `lib/core/check_active.dart` | `ProfileBloc/CenterBloc/NotificationsBloc/SearchBloc` مفردة لا تُصفَّر عند الخروج؛ الحساب التالي يرى بيانات السابق لحظيًا. `CheckActive` تُكتب ولا تُقرأ. | حدث Reset يُطلق من مستمع AuthBloc عند Unauthenticated، وحذف `CheckActive`. | م | منخفض | ج5 |
| A14 | `lib/core/network/api_exception_mapper.dart:42-46` | 404 و409 و422 تصبح `UnknownFailure` وتضيع رسالة الخادم ("خطأ غير معروف" عند متبرع غير موجود مثلًا). | `ApiFailure(status, message)` عام أو `NotFound/Conflict`. | ص | منخفض | ج2 |
| A15 | `lib/presentation/pages/edit_main_data_page.dart:66-77,129` | `profileLocalData` و`bloodType` يُعاد بناؤهما من `donor` في كل build؛ `setState` عند اختيار الفصيلة يعيد القيمة القديمة فورًا، أي **لا يمكن تغيير فصيلة الدم**، وتضيع تعديلات المحافظة/المديرية. | تهيئتها مرة واحدة (حارس `if (profileLocalData == null)` أو حقل في State). | م | منخفض | ج6 |
| A16 | `lib/presentation/widgets/setting/profile_body.dart:35,119-131` | `lastDate: initDateTime` يمنع اختيار تاريخ ميلاد لاحق للحالي؛ والحقل يستخدم `initialValue` بلا متحكم فالتاريخ المختار لا يظهر. | `lastDate: DateTime.now()` و`TextEditingController`. | ص | منخفض | ج6 |
| A17 | `lib/presentation/pages/sign_up_page.dart:213-228,518-523` | حقل "المنطقة" إلزامي ومُتحقَّق منه لكن قيمته لا تُرسل في `DonorRegistrationParams`. | إرسالها أو حذف الحقل. | ص | منخفض | ج6 |
| A18 | `lib/presentation/widgets/search/search_result.dart:134-137` | `expansionCallback` يفهرس `state.donors` بينما العناصر من `compatibleDonors` المفلترة، فيُفتح متبرع خاطئ. | فهرسة `compatibleDonors` أو حذف الاستدعاء. | ص | منخفض | ج6 |
| A19 | `lib/presentation/widgets/search/doner_card_body.dart:41,79`، `search_result.dart:407` | `universalLinksOnly: true` مع `tel:/sms:` يُفشل الاتصال والرسالة على iOS. | `launchUrl(uri)` العادي. | ص | منخفض | ج6 |
| A20 | `lib/presentation/widgets/setting/email_verification_section.dart:121-160` | AwesomeDialog يغلق نفسه قبل `btnOkOnPress`، فرمز OTP خاطئ يغلق الحوار دون أي رسالة. | `autoDismiss:false` والإغلاق يدويًا، أو AlertDialog. | ص | منخفض | ج6 |
| A21 | `lib/presentation/widgets/home/home_drawer/home_drawer_donor_body.dart:81-85` (و`center_body:121`) + `main.dart:86-92` | الخروج يدفع SignInPage بينما مستمع main يدفع HomePage: تنقلان متسابقان، ولا تأكيد للخروج. | التنقل من مكان واحد (مستمع AuthBloc) وحوار تأكيد. | ص | منخفض | ج5 |
| A22 | `lib/presentation/pages/sign_up_page.dart:126-130` | `checkGps()` غير منتظَر فالـ try/catch لا يلتقط شيئًا، وإن التقط يعرض `e.toString()` خامًا. | `await` ورسالة عربية ثابتة. | ص | منخفض | ج6 |
| A23 | الأرقام: `hospital_form.dart:36`، `sign_up_page.dart:532`، `center_donation_page.dart:74` | الأرقام العربية-الهندية (٠١٢) من لوحة المفاتيح العربية تُفشل `int.tryParse` وتحقق الهاتف. | تحويل الأرقام إلى ASCII قبل التحقق (دالة مساعدة واحدة). | ص | منخفض | ج6 |
| A24 | `lib/data/repositories/*`، `profile_repository_impl.dart:149-160` | `DoesnotSaveData` ("لم يتم تحديث البيانات") يُرجع لأخطاء القراءة أيضًا؛ ملف الصورة المضغوط المؤقت لا يُحذف. | فشل تحليل/غير معروف للقراءة، وحذف الملف بعد الرفع. | ص | منخفض | ج7 |
| A25 | `lib/data/datasources/remote/auth_remote_datasource.dart:78,86-88` | `email` غير قابل للـ null ويُرسل دائمًا، وكتلة `p.email != null` ميتة. | حذف الكتلة أو جعل البريد اختياريًا ويُرسل إن لم يكن فارغًا. | ص | منخفض | ج7 |

## 3. البنية والمعمارية

| # | الموقع | المشكلة | الإصلاح | الجهد | الخطر | الجلسة |
|---|---|---|---|---|---|---|
| S1 | `domain/repositories/profile_repository.dart:6`، `usecases/profile_use_case.dart:9`، `data/repositories/profile_repository_impl.dart:15`، `blocs/profile/profile_bloc.dart:9`، `domain/repositories/center_repository.dart:4`، `usecases/center/center_use_case.dart:4` | طبقتا domain وdata تستوردان `ProfileLocalData` من ملف واجهة (`widgets/setting/profile_body.dart:192`)، والـ domain يستورد DTO من data. اتجاه التبعية معكوس. | نقل `ProfileLocalData` إلى `domain/models`، وكشف أنواع domain بدل `CenterProfileDto`. | م | منخفض | ج7 |
| S2 | `lib/core/network/network_info.dart` + كل المستودعات | كل طلب يسبقه فحص اتصال بخوادم خارجية (مهلة 15ث): تأخير، و"غير متصل" كاذب إن حُجبت تلك الخوادم. كتلة الفحص + try/catch منسوخة ~25 مرة. | إزالة الفحص المسبق والاعتماد على أخطاء Dio (مُحوَّلة أصلًا إلى `NetworkFailure`)، واستخراج `_guard` مشترك. | م | متوسط | ج7 |
| S3 | `lib/data/datasources` مقابل `lib/data/data_sources`، `domain/models` مقابل `domain/entities`، مجلدات فارغة: `presentation/cubit/{send_notfication,global_cubit,profile_cubit,maps_cubit,search_cubit}`، `core/methode`، `data/local/database` | مجلدات مكررة وفارغة وأسماء بأخطاء إملائية. | نقل `local_data.dart` إلى `core/content/default_app_data.dart`، حذف الفارغة، توحيد models/entities. | ص | منخفض | ج7 |
| S4 | ملفات ميتة: `core/encryption.dart`، `core/error/exceptions.dart`، `data/models/dialod_reset_password.dart`، `domain/entities/{get_notfication,location_point,search_log,models}.dart`، `widgets/common/dropdown_with_search{,1}.dart`، `widgets/forms/my_checkbox_form_field.dart`، `my_outlined_icon_button.dart`، `home_statistics_charts/home_charts.dart`، `home_carousel/carousel_arrow.dart` | لا يستوردها أحد. | حذفها. | ص | منخفض | ج7 |
| S5 | `pubspec.yaml` (السطر 60 وغيره) | تبعيات غير مستخدمة: `flutter_datetime_picker` (متوقفة)، `flutter_datetime_picker_plus`، `flutter_localization`، `animated_splash_screen`؛ تداخل `geolocator` و`location`؛ خطأ `ios: ture`. | حذفها، توحيد حزمة الموقع، تصحيح الخطأ. | ص | منخفض | ج7 |
| S6 | تسميات ملفات بأخطاء: `notfication_page.dart`، `doner_card_*.dart`، `home_drower_body.dart`، `sing_up_center*.dart`، `dialod_*` | أخطاء إملائية إنجليزية في أسماء الملفات تُصعّب البحث. | إعادة تسمية مع تحديث الاستيرادات (جلسة منفردة لأنها تمس ملفات كثيرة). | ص/م | منخفض | ج7 |
| S7 | الاختبارات (`test/`) | لا اختبارات لـ `AuthRefreshInterceptor` ومحوّل الأخطاء والمستودعات و`LocationsLoader` والتنقل عند انتهاء الجلسة (حيث تقع C4-C6 وA1-A9). لا تقارير أعطال في الإصدار. | اختبارات المعترض عبر `http_mock_adapter` (نجاح، شبكة، 401 متكرر، FormData)، اختبارات LocationsLoader دون اتصال، والنظر في Crashlytics. | م | منخفض | ج2 (للمعترض) + ج7 |
| S8 | [خادم] `src/app.controller.ts` | كل نقاط المشرف في المتحكم الرئيسي مع DTOs داخلية واستدعاءات Prisma مباشرة. وكذلك DTOs داخلية في `donors.controller.ts:15` و`donor-search.controller.ts:12-72`. | `AdminModule` مع خدمة، ونقل DTOs إلى ملفاتها. | م | منخفض | ج8 |
| S9 | [خادم] ترقيم cursor مكرر ~7 مرات (`donors.service.ts:84`، `centers.service.ts:177`، `blood-requests.service.ts:147,175`، `notifications.service.ts:13`، `app.controller.ts:135,224`) | تكرار. | `paginateById()` و`CursorQueryDto` مشترك. | ص | منخفض | ج8 |
| S10 | [خادم] `prisma/schema.prisma` | فهارس مفقودة: `UserSession(userId,isRevoked,expiresAt)` (يُستعلم في كل طلب)، `Notification(userId,id)`، `BloodRequest(status,id)` و`(requesterId,status)`، `Donation(donorId)`، `StockTransaction(centerId,id)`، `DeviceToken(userId)`، `StoredFile(ownerId)`، `AuditLog(userId)`، `OtpCode(expiresAt)`. و`Donation.centerId` بلا مفتاح أجنبي. | ترحيل واحد يضيف الفهارس والمفتاح. | ص | منخفض | ج4 |
| S11 | [خادم] لغة رسائل الخطأ | معظمها إنجليزي و4 عربية. | رموز أخطاء ثابتة يترجمها التطبيق، أو لغة واحدة. | م | منخفض | ج8 |
| S12 | [خادم] اختبارات ناقصة | OTP متوازي، مفتاح حد الطلبات، عدد المُشعَرين، استبعاد المحظورين، سباق المخزون، إنهاء الجلسة، رفض توكن إعادة التعيين كتوكن وصول. | تُضاف مع جلسات الإصلاح المعنية (ج1، ج4). | م | منخفض | ج1/ج4 |
| S13 | [خادم] `helmet` وCORS | غير موجودين (مقبول لتطبيق جوال فقط). | إضافتهما إن خُطط للوحة مشرف ويب. | ص | منخفض | ج8 |

## 4. الواجهات (UI)

| # | الموقع | المشكلة | الإصلاح | الجهد | الجلسة |
|---|---|---|---|---|---|
| U1 | `lib/presentation/resources/theme_manager.dart:19-20` | `ColorScheme.fromSwatch()` افتراضيه أزرق، فأزرار TextButton وFilledButton (`search_page:139`) وSegmentedButton (`urgency_selector:32`) ومؤشرات التحميل ومنتقي التاريخ تظهر **زرقاء** بدل أحمر الهوية. | `ColorScheme.fromSeed(seedColor: ColorManager.primary).copyWith(primary:…, secondary:…)`. | ص | ج6 |
| U2 | `lib/presentation/pages/complete_email_page.dart:99` + `theme_manager.dart:81` | عنوان "أضف بريداً…" بنمط `titleLarge` الأبيض على خلفية #FAFAFA: **غير مرئي**. | نمط آخر، وعدم تعريف titleLarge أبيض عامًا. | ص | ج6 |
| U3 | `lib/presentation/pages/sign_up_page.dart:292-298` | زر "السابق" بلون رمادي فاتح ونص أبيض: النص **غير مرئي**. | `titleStyle` بلون `ColorManager.primary`. | ص | ج6 |
| U4 | `lib/presentation/pages/profile_center.dart:99-101,165-166` | حفظ المخزون يعرض "خطأ غير معروف" لحظيًا حتى إعادة التحميل؛ وعند الفشل يُستبدل النموذج كله بنص بلا إعادة محاولة وتضيع التعديلات. | `buildWhen` يتجاوز Success/Failure، إبقاء آخر بيانات، زر إعادة المحاولة. | م | ج6 |
| U5 | `lib/presentation/pages/edit_main_center_data.dart:176` | كل حالة غير معالجة (منها الفشل) تعرض مؤشر تحميل **لا يتوقف**. | واجهة خطأ مع إعادة محاولة. | ص | ج6 |
| U6 | `lib/presentation/pages/setting_page.dart:143-144` | فشل الحفظ يزيل النموذج ويعرض "خطأ غير معروف" بلا إعادة محاولة. | إبقاء البيانات وزر إعادة المحاولة. | ص | ج6 |
| U7 | `lib/presentation/pages/notfication_page.dart:72-74` | أي فشل يستبدل القائمة بنص خطأ، لا إعادة محاولة ولا سحب للتحديث. | SnackBar مع إبقاء القائمة، زر إعادة، `RefreshIndicator` (مع A12). | م | ج6 |
| U8 | `lib/presentation/pages/blood_request/blood_request_detail_page.dart:92-102` | فشل تحديث الحالة يستبدل التفاصيل برسالة خطأ مع Toast في الوقت نفسه، ومؤشر تحميل يملأ الشاشة. | إبقاء التفاصيل والاكتفاء بالـ Toast، وإعادة محاولة عند فشل التحميل. | م | ج6 |
| U9 | `lib/presentation/pages/center/center_stock_history_page.dart:87` | عند الفشل تظهر "لا توجد بيانات" بلا إعادة محاولة، ولا مؤشر لتحميل المزيد، ولا سحب للتحديث. | واجهة خطأ + `RefreshIndicator` + مؤشر أسفل القائمة. | ص | ج6 |
| U10 | `lib/presentation/widgets/search/search_result.dart:51,92,203-206` | TabBarView داخل صندوق بارتفاع ثابت (0.57 من الشاشة) داخل SingleChildScrollView، وقائمة المراكز `SizedBox(400)`: تمرير متداخل وقص على الشاشات القصيرة. | `Expanded` مع قابل تمرير واحد لكل تبويب، وإزالة الارتفاعات الثابتة. | م | ج9 |
| U11 | `search_result.dart:452-470` | زر الرسالة الكهرماني في بطاقة المركز بلا `onTap`. | ربطه بـ `sms:` أو حذفه. | ص | ج9 |
| U12 | `search_result.dart:113` | فرض `TextScaler.linear(1.0)` يتجاهل حجم خط المستخدم. | `clamp` بدلًا منه. | ص | ج9 |
| U13 | `lib/presentation/pages/sign_up_page.dart:372,435,485` (`signUpStepHight`=280) | ارتفاع ثابت 280 لخطوات التسجيل يفيض (overflow) مع ثلاث رسائل تحقق وخط التلميح الكبير. | إزالة الارتفاع الثابت. | ص | ج9 |
| U14 | `sign_up_page.dart:465-517` | قوائم الجنس والمحافظة والمديرية بلا تزيين بجانب حقول مؤطرة؛ ومنطق التحميل يكرر `StateDistrictPicker`. | إعادة استخدام `StateDistrictPicker` والتزيين المشترك (مع A10). | م | ج9 |
| U15 | `lib/presentation/widgets/blood_request/hospital_form.dart:22-41` + `my_text_form_field.dart:73,82` | `MyTextFormField` بلا ألوان يرجع إلى حدود زرقاء/خضراء، والحقول بلا `labelText` فيختفي الوصف عند الكتابة. | ألوان افتراضية من الهوية و`labelText`. | ص | ج9 |
| U16 | `lib/presentation/widgets/setting/email_verification_section.dart:83` | نص رمادي داكن على زر أزرق داكن: تباين ضعيف. | نص أبيض. | ص | ج9 |
| U17 | `lib/presentation/pages/center/center_donation_page.dart:66` | التلميح يطلب رقم المتبرع "كما يظهر في نتائج البحث" والبطاقات لا تعرضه. | عرض المعرّف في البطاقات أو تعديل التلميح. | ص | ج9 |
| U18 | التواريخ: `notfication_page.dart:145`، `center_stock_history_page.dart:75,79`، `blood_request_detail_page.dart:134,136,131`، `lib/core/utils.dart:65` | تواريخ ISO خام، والموقع إحداثيات خام، و`formatDateTime` لا يملأ الدقائق ويصنّف 12:xx "ص". | `DateFormat('d MMMM y، h:mm a','ar')` في دالة مشتركة، وعرض اسم المنطقة بدل الإحداثيات. | ص | ج9 |
| U19 | `pubspec.yaml:85-87`، `lib/presentation/resources/font_manager.dart:4` | عائلة الخط مسماة "Montserrat" وتحوي Almarai-Regular فقط، فكل الأوزان العريضة مزيفة (faux-bold). | إضافة Almarai Bold/ExtraBold وتسمية العائلة باسمها. | ص | ج9 |
| U20 | `lib/presentation/pages/profile_center.dart:272-396,426` | `Icons.minimize` يرسم شرطة سفلية (مع حيلة `topCenter`)، أزرار +/- بلا وصف، و`Wrap` بعروض ثابتة (~380dp) ينكسر على الهواتف الأصغر؛ هوامش `left/right` ثابتة. | `Icons.remove` مع tooltip، `Row` بعناصر مرنة، `EdgeInsetsDirectional`. | ص | ج9 |
| U21 | `lib/presentation/widgets/setting/profile_body.dart:171-173` | IconButton بـ `onPressed: () {}` يبتلع اللمس، والسهم `keyboard_arrow_left` ثابت الاتجاه. | `Icon(Icons.arrow_forward_ios)` عادي ينعكس تلقائيًا في RTL. | ص | ج9 |
| U22 | `lib/presentation/widgets/home/home_carousel/carousel_item.dart:38,45` | `BoxFit.fill` مع `width: 900` يشوّه صور الشرائح؛ نقاط المؤشر 8px. | `BoxFit.cover`. | ص | ج9 |
| U23 | `lib/presentation/widgets/home/event_card.dart:64-85` | "لمعرفة المزيد" تظهر حتى بلا رابط، العنوان الطويل يصغر داخل FittedBox حتى يتعذر قراءته، والتدرج 230px فوق صورة 200px؛ `Positioned(left: 7)`. | إظهار التسمية عند وجود رابط فقط، `maxLines: 2` مع اختصار، توحيد الارتفاعات، `PositionedDirectional`. | ص | ج9 |
| U24 | RTL ثابت: `Alignment.centerRight` في `sign_in_page:302`، `sign_up_page:345`، `about:68,79`، `home_info:62`، `search_result:104,348,361,371`، `doner_card_details:23,39`، `my_switchlist_tile:26` | يعمل حاليًا لأن التطبيق عربي فقط، لكنه هش. | `AlignmentDirectional.centerStart` و`EdgeInsetsDirectional`. | ص | ج9 |
| U25 | الوصولية: `home_page.dart:110-131,160`، `display_image.dart:37-48`، `sign_in_page.dart:303-311` | أيقونات الإشعارات والمشاركة والزر العائم بلا tooltip ولا شارة غير مقروء؛ زر تعديل الصورة ~36px بلا وصف وبلون `Colors.red`؛ "نسيت كلمة المرور؟" نص بـ GestureDetector. | tooltips، IconButton، TextButton، شارة عدد غير المقروء. | ص | ج9 |
| U26 | `lib/presentation/pages/forgot_password_page.dart:205-235` | خطوة OTP بلا "إعادة إرسال الرمز" ولا "تغيير البريد/الرقم" ولا حد طول. | إعادة إرسال مع عدّاد انتظار و`maxLength: 6`. | ص | ج9 |
| U27 | تشتت الأنماط | ثلاث لوحات ألوان (ColorManager، `style.dart` مع `eSecondColor` الفيروزي في `profile_body:125` و`my_switchlist_tile:38`، و`Colors.green/amber/red.shade700` خام)؛ تنبيهات مختلطة (Fluttertoast، `Utils.showSnackBar`، ScaffoldMessenger)؛ أنصاف أقطار 8 و10؛ الحد عند التركيز (رمادي) أضعف من العادي (أحمر) في `theme_manager.dart:123-133`. | توحيد اللوحة في ColorManager، مساعد تنبيه واحد، نصف قطر واحد، وعكس ألوان الحدود. | م | ج10 |
| U28 | لا يوجد وضع ليلي | التطبيق فاتح فقط. | اختياري لاحقًا بعد U1 وU27. | ك | لاحقًا |

## 5. النصوص والإملاء

ملفات النصوص الرئيسية: `lib/presentation/resources/strings_manager.dart`، `lib/core/error/failures.dart`، `lib/data/data_sources/local_data.dart`. كلها في **ج11** (تعديل نصوص فقط، خطر منخفض جدًا، جهد صغير).

| الموقع | الحالي | المقترح | السبب |
|---|---|---|---|
| `strings_manager.dart:10,22,75` | تسجيل دخول | تسجيل الدخول | التعريف، ويوافق `search_page:141` |
| `strings_manager.dart:17` | تسجيل خروج | تسجيل الخروج | التعريف |
| `strings_manager.dart:12` | إعدادات | الإعدادات | التعريف |
| `strings_manager.dart:79` | الاعدادات | الإعدادات | همزة القطع |
| `strings_manager.dart:15` | "تعديل بيانات المركز " | "تعديل بيانات المركز" | مسافة زائدة |
| `strings_manager.dart:22` | جاري التحقق | جارٍ التحقق | الصيغة الفصحى |
| `strings_manager.dart:24` | راجع الرسائل الواردة في بريدك الالكتروني يمكن ان تكون في قائمة المهملات او spam ومن ثم قم بتغير كلمة السر… | راجع بريدك الإلكتروني، وقد تجد الرسالة في مجلد الرسائل غير المرغوب فيها، ثم غيّر كلمة المرور وسجّل الدخول من جديد. | همزات، "تغير"←"تغيير"، كلمة إنجليزية، توحيد "كلمة المرور"، ترقيم |
| `strings_manager.dart:28` | اكتب بريد إيميل صحيح أو رقم هاتف صحيح | أدخل بريدًا إلكترونيًا أو رقم هاتف صحيحًا | "بريد إيميل" تكرار عامي |
| `strings_manager.dart:31` | يجب أن يكون طول كلمة المرور ستة أو أكثر | يجب ألّا تقل كلمة المرور عن ستة أحرف | المعدود محذوف |
| `strings_manager.dart:44` | اكتب بريد إيميل | أدخل بريدًا إلكترونيًا صحيحًا | رسالة خطأ غير واضحة |
| `strings_manager.dart:66` | سياسات الخصوصية | سياسة الخصوصية | المصطلح المعتاد |
| `strings_manager.dart:68` | تم إنشاء حساب بنجاح | تم إنشاء حسابك بنجاح | التعريف |
| `strings_manager.dart:80` | تم تحديث الاعدادات بشكل صحيح | تم حفظ الإعدادات بنجاح | همزة وصياغة |
| `strings_manager.dart:84` | اضهار رقمي | إظهار رقمي | ض←ظ، همزة |
| `strings_manager.dart:87` | " تشغيل الموقع     (GPS) " | تفعيل الموقع (GPS) | مسافات زائدة |
| `strings_manager.dart:90` | تعديل البيانات الاساسية | تعديل البيانات الأساسية | همزة |
| `strings_manager.dart:95` | تاكد من ضبط… | تأكّد من ضبط… | همزة |
| `strings_manager.dart:42` | بخطواتـك هذه قد تـنـقـذ حيـاة إنــسان | بخطواتك هذه قد تنقذ حياة إنسان | التطويل يربك قارئ الشاشة |
| `widgets/home/home_welcome.dart:79` | تسجيل كمــتبـرع | سجّل كمتبرع | تطويل |
| `pages/introduction_page.dart:49` | كن سبب في حياة انسان␠ | كن سببًا في إنقاذ حياة إنسان | خبر "كان" منصوب، همزة، مسافة |
| `pages/introduction_page.dart:71` | انهاء | إنهاء | همزة |
| `home_page.dart:138`، `home_drawer_donor_body.dart:62`، `home_drawer_center_body.dart:102` | تطبيق (نبض اليمن) قد تكون سببًا في إنقاذ حياة | مع تطبيق «نبض اليمن» قد تكون سببًا في إنقاذ حياة | عدم توافق المبتدأ والفعل؛ علامات تنصيص عربية. وتوحيده مع نص `home_drower_body.dart:54` |
| `search_result.dart:85-86` | متبرعين / مراكز طبية | المتبرعون / المراكز الطبية | عناوين معرّفة مرفوعة |
| `search_result.dart:125` | لا يوجد متبرعين بهذه الفصيلة | لا يوجد متبرعون من هذه الفصيلة | الفاعل مرفوع |
| `search_result.dart:200` | لا يوجد مراكز طبية بهذه المنطقة تمتلك زمر دم مناسبة | لا توجد مراكز طبية في هذه المنطقة لديها فصائل دم مناسبة | التأنيث وتوحيد "فصيلة" |
| `search_result.dart:255` | …وزمرة الدم… | …وفصيلة الدم… | توحيد المصطلح |
| `search_result.dart:280` | تحقق من اتصال الانترنت ثم حاول مرة أخرى | تحقّق من اتصالك بالإنترنت ثم حاول مرة أخرى | همزة |
| `search_result.dart:108` | الفصائل المناسبة للتبرع للفصيلة المختارة | الفصائل التي يمكنها التبرع للفصيلة المختارة | تكرار "لـ" |
| `search_result.dart:351,364`، `doner_card_details.dart:27,43` | "الاسم  : " / "المنطقة  : " | "الاسم: " / "المنطقة: " | لا مسافة قبل النقطتين |
| `select_photo_options_screen.dart:41` | استديو | معرض الصور | دخيل وخطأ إملائي |
| `select_photo_options_screen.dart:48` | او | أو | همزة |
| `notfication_page.dart:62` | قراءة الكل | تحديد الكل كمقروء | المعنى المقصود |
| `blood_request_detail_page.dart:140` | تم تلبية الطلب | تمّت تلبية الطلب | "تلبية" مؤنثة |
| `blood_request_detail_page.dart:121,125` | الوحدات / الإلحاح | عدد الوحدات / درجة الإلحاح | وضوح وتوافق مع النموذج |
| `create_blood_request_page.dart:99` | حدّد موقعك على الخريطة أولاً | حدّد موقعك الحالي أولاً | لا توجد خريطة في الصفحة |
| `forgot_password_page.dart:122` | إذا وُجد حساب مرتبط، سيُرسل رمز… | إذا وُجد حساب مرتبط فسيُرسَل رمز… | جواب الشرط بالفاء |
| `forgot_password_page.dart:216` | أدخل رمز التحقق من بريدك المسجّل | أدخل رمز التحقق المرسل إلى بريدك المسجّل | لبس في المعنى |
| `forgot_password_page.dart:282` | غير متطابقة | كلمتا المرور غير متطابقتين | جملة ناقصة |
| `sign_in_page.dart:138`، `auth_bloc.dart:92` | تعيين كلمة مرور محلية | تعيين كلمة مرور جديدة | "محلية" مصطلح تقني |
| `email_verification_section.dart:42` | بريدك الإلكتروني مُتحقّق | تم التحقق من بريدك الإلكتروني | صياغة صحيحة |
| `email_verification_section.dart:32` | …يمكنك إضافته لاحقاً من تسجيل الدخول أو التواصل مع الدعم. | …يمكنك إضافته عند تسجيل الدخول القادم أو بالتواصل مع الدعم. | وضوح وتوازي |
| `complete_email_page.dart:98` | أضف بريداً للربط بحسابك | أضف بريدًا إلكترونيًا لربطه بحسابك | صياغة |
| `sign_up_page.dart:113` | يُستحسن السماح بالموقع لعرض المتبرعين القريبين منك تقريبيًا. | يُستحسن السماح بالوصول إلى موقعك التقريبي ليتمكّن المحتاجون القريبون من الوصول إليك. | الغرض معكوس بالنسبة للمتبرع |
| `core/error/failures.dart:74` | خطأ في السرفر حاول مرة أخرى لاحقاً | خطأ في الخادم، حاول مرة أخرى لاحقاً | عامية؛ `auth_bloc:260` يقول "الخادم" |
| `failures.dart:76` | لا يوجد بيانات محلية | لا توجد بيانات محلية | التأنيث |
| `failures.dart:80` | …الالكتروني | …الإلكتروني | همزة |
| `data/data_sources/local_data.dart:7` | ".هو تطبيق… سهلة وذو فائدة أكبر… البكلوريوس…" | "هو تطبيق… سهلة وذات فائدة أكبر… البكالوريوس…" | نقطة زائدة، "ذات" تعود على "عملية"، إملاء، تكرار "بحيث" |
| `local_data.dart:16` | …في الدم لأنه يعتبر أحد أسباب… | …في الدم، إذ يُعدّ ارتفاعه أحد أسباب… | مرجع الضمير |

**توحيد المصطلحات في كل التطبيق:**
- فصيلة (لا زمرة)
- كلمة المرور (لا كلمة السر)
- بريد إلكتروني (لا إيميل)
- مصطلح واحد للمركز (مركز طبي / مركز الدم / بنك الدم في `sing_up_center:15,22`): **قرار من صاحب التطبيق**.
- يُرجى (لا يرجى/الرجاء).
- التنوين على الحرف قبل الألف: بريدًا، سببًا (توحيد مع بريداً/عدداً).

الخادم: لا توجد أخطاء إملائية في رسائله العربية الأربع (`centers.service.ts:105,106,216`، `blood-requests.service.ts:33,134-135`، `auth.service.ts:194`).

## 6. تحسينات وتلميع (أولوية منخفضة)

- U28 الوضع الليلي بعد توحيد الألوان.
- شارة عدد الإشعارات غير المقروءة في أيقونة الصفحة الرئيسية (ضمن U25).
- تأكيد قبل تسجيل الخروج (ضمن A21).
- Crashlytics أو أداة مشابهة لتقارير الأعطال في الإصدار (ضمن S7).
- [خادم] نقل إرسال الإشعارات إلى طابور (BullMQ) بعد B9.
- [خادم] أرشفة حذف الحساب كصف مشفّر في القاعدة (B19).

---

## 7. جلسات التنفيذ المقترحة

كل جلسة مستقلة يمكن تنفيذها في جلسة عمل واحدة، مرتبة حسب الأولوية. جلسات الخادم (ج1، ج4، ج8) في مستودع الخادم ويمكن تشغيلها بالتوازي مع جلسات التطبيق لأنها لا تمس الملفات نفسها.

| الجلسة | المستودع | المحتوى | الجهد الإجمالي | ملاحظة |
|---|---|---|---|---|
| **ج1** أمن المصادقة | خادم | C1، C2، C3، B1، B2، B3، B5، B6، B7، (B8 بعد القرار)، اختبارات S12 المتعلقة | يوم | **الأعلى أولوية**: يجعل الاستيلاء على الحسابات صعبًا. C2 يحتاج مسار ترحيل. |
| **ج2** متانة الشبكة والجلسة | تطبيق | C4، C5، C6، A1، A2، A3، A4، A5، A7، A14 + اختبارات المعترض (S7) | نصف يوم | **يوقف الخروج العشوائي للمستخدم**. كل الملفات في `lib/core/network` و`main.dart`. |
| **ج3** ربط الجلسة بالتوكن | خادم + تطبيق | B4، B20 + تعديل التطبيق لحفظ refresh token المدوَّر وربط الجهاز بعد الدخول | يوم | بعد ج1 وج2. يتطلب نشرًا متزامنًا للخادم والتطبيق. |
| **ج4** منطق الخادم والبيانات | خادم | B9-B19، B21-B26، S10 | يوم | B11 يحتاج قرار "هل التبرع يزيد المخزون". |
| **ج5** منطق التطبيق والحالة | تطبيق | A6، A8، A9، A10، A11، A13، A21 | نصف يوم | بعد ج2 (يمس `main.dart`). |
| **ج6** شاشات مكسورة وحالات الخطأ | تطبيق | U1، U2، U3، A15، A16، A17، A18، A19، A20، A22، A23، A12، U4-U9 | يوم | أكثر ما يلاحظه المستخدم مباشرة. |
| **ج7** تنظيف البنية | تطبيق | S1-S6، A24، A25، باقي S7 | نصف يوم إلى يوم | يُفضَّل بعد دمج فرع الخرائط/Android لتجنب تعارضات إعادة التسمية. |
| **ج8** بنية الخادم | خادم | S8، S9، S11، S13 | نصف يوم | S11 يؤثر على عرض الأخطاء في التطبيق. |
| **ج9** تخطيط الواجهات وRTL | تطبيق | U10-U26 | يوم | بعد ج6. يُفضَّل التحقق على محاكي بشاشتين (صغيرة وكبيرة). |
| **ج10** توحيد الأنماط | تطبيق | U27 | نصف يوم | بعد ج9. |
| **ج11** النصوص والإملاء | تطبيق | كل القسم 5 + توحيد المصطلحات | ساعة أو ساعتان | يمكن تنفيذها في أي وقت، خطرها شبه معدوم. |

### قرارات صاحب التطبيق (محسومة)
1. **البحث عن متبرع يبقى متاحًا لكل زائر** بلا تسجيل دخول، لأنه غالبًا حالة طوارئ لإنقاذ حياة. (B8: تخفيف إساءة الاستخدام فقط.)
2. **تسجيل التبرع لا يؤثر على مخزون المركز/بنك الدم** إطلاقًا؛ المخزون هو الدم الموجود فعلًا في مخازن المركز. (B11: فحص الأهلية فقط، وأي ربط بين التبرع والمخزون ملغى من الخطة.)
3. المصطلح الموحد للمركز: يُترك لتقدير المنفّذ، والمقترح "مركز طبي" مع "بنك الدم" عند الحاجة.
4. رسائل أخطاء الخادم (S11): رموز ثابتة يترجمها التطبيق (المقترح، بقرار "ما تراه مناسبًا").

### ترتيب التنفيذ الموصى به
1. **ج2** متانة الشبكة والجلسة (تطبيق) و**ج1** أمن المصادقة (خادم) بالتوازي
2. **ج11** النصوص والإملاء (سريعة، أي وقت)
3. **ج6** شاشات مكسورة وحالات الخطأ (تطبيق)
4. **ج4** منطق الخادم والبيانات
5. **ج5** منطق التطبيق والحالة
6. **ج3** ربط الجلسة بالتوكن (بعد ج1 وج2)
7. **ج9** تخطيط الواجهات وRTL، ثم **ج10** توحيد الأنماط
8. **ج7** تنظيف البنية (بعد دمج فرع Android/الخرائط)، ثم **ج8** بنية الخادم
