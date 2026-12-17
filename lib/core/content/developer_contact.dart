/// Turns the dashboard's contact link into one that opens even without the
/// WhatsApp app: `whatsapp://send?phone=…&text=…` becomes `https://wa.me/…`,
/// and the old opening texts become a natural greeting. A text the dashboard
/// has changed is kept as it is.
Uri developerContactUri(String link) {
  const greeting = 'السلام عليكم، لدي ملاحظة حول تطبيق نبض اليمن:';
  var fixed = link.trim();
  for (final old in const [
    'إبلاغ عن مشكلة في تطبيق نبض اليمن:',
    'تواصل مع مطوّر تطبيق نبض اليمن:',
    'تواصل مع مطور تطبيق نبض اليمن:',
  ]) {
    fixed = fixed.replaceAll(old, greeting);
  }
  // The old texts ended with a line of underscores meant as a separator.
  fixed = fixed.replaceAll(RegExp(r'(\\n|\n)?_{5,}(\\n|\n)?'), '\n');
  final uri = Uri.parse(fixed);
  if (uri.scheme != 'whatsapp') return uri;
  final phone = (uri.queryParameters['phone'] ?? '').replaceAll(
    RegExp(r'[^0-9]'),
    '',
  );
  final text = uri.queryParameters['text'];
  return Uri.https('wa.me', '/$phone', {
    if (text != null && text.isNotEmpty) 'text': text,
  });
}

/// The link behind "create a medical-center account". The dashboard's
/// [centerLink] wins (it may later point to a web dashboard); without it the
/// developer chat opens with a text that says what the center needs.
Uri centerSignupUri({required String centerLink, required String reportLink}) {
  final own = centerLink.trim();
  if (own.isNotEmpty) return developerContactUri(own);
  final base = developerContactUri(reportLink);
  const text =
      'السلام عليكم، أريد إنشاء حساب لمركزنا الطبي في تطبيق نبض اليمن.\nاسم المركز:\nالمحافظة والمديرية:\nرقم التواصل:';
  return base.replace(queryParameters: {...base.queryParameters, 'text': text});
}
