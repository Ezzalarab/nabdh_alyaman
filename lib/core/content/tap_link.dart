/// A link set from the dashboard that a tap may open: web pages only
/// (WhatsApp and Facebook links are web pages too). Anything else is ignored.
Uri? tapLink(String? raw) {
  final uri = Uri.tryParse(raw?.trim() ?? '');
  if (uri == null || uri.host.isEmpty) return null;
  return uri.scheme == 'https' || uri.scheme == 'http' ? uri : null;
}
