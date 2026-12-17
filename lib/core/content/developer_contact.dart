/// Turns the dashboard's contact link into one that opens even without the
/// WhatsApp app: `whatsapp://send?phone=…&text=…` becomes `https://wa.me/…`,
/// and the old "report a problem" opening text becomes the developer one.
Uri developerContactUri(String link) {
  const oldText = 'إبلاغ عن مشكلة في تطبيق نبض اليمن';
  const newText = 'تواصل مع مطوّر تطبيق نبض اليمن';
  final uri = Uri.parse(link.trim().replaceAll(oldText, newText));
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
