/// نص عربي يُعرض بدل زر الاتصال حين يُخفي الخادم رقم المتبرع.
///
/// [reason] هو `phoneHiddenReason` من نتائج البحث. قيمة غير معروفة أو غائبة
/// لا تُسقط الشاشة: تعود لرسالة عامة.
String phoneHiddenMessage(String? reason, {required bool signedIn}) {
  switch (reason) {
    case 'DAILY_LIMIT':
      return signedIn
          ? 'وصلت للحد اليومي لعرض الأرقام، حاول غدًا'
          : 'وصلت للحد المسموح للزوار، سجّل الدخول لمتابعة عرض الأرقام';
    case 'VERIFY_REQUIRED':
      return 'أكّد بريدك الإلكتروني لعرض الأرقام';
    case 'ACCOUNT_TOO_NEW':
      return 'حسابك جديد، حاول عرض الأرقام بعد ساعة';
    case 'RESTRICTED':
      return 'عرض الأرقام مقيَّد مؤقتًا بسبب نشاط غير معتاد، حاول لاحقًا';
    default:
      return 'رقم هاتف هذا المتبرع غير متاح';
  }
}
