/// نص عربي يُعرض بدل زر الاتصال حين يُخفي الخادم رقم المتبرع.
///
/// [reason] هو `phoneHiddenReason` من نتائج البحث. قيمة غير معروفة أو غائبة
/// لا تُسقط الشاشة: تعود لرسالة عامة.
String phoneHiddenMessage(String? reason, {required bool signedIn}) {
  switch (reason) {
    case 'DAILY_LIMIT':
      return signedIn
          ? 'وصلت للحد اليومي لعرض الأرقام، حاول غدًا'
          : 'وصلت للحد اليومي لعرض الأرقام، سجّل الدخول أو حاول غدًا';
    case 'RESTRICTED':
      return 'عرض الأرقام مقيَّد مؤقتًا بسبب نشاط غير معتاد، حاول لاحقًا';
    default:
      return 'رقم هاتف هذا المتبرع غير متاح';
  }
}
