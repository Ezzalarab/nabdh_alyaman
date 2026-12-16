/// Which blood-request screen is on top, so a push about it shows no banner.
abstract final class VisibleScreen {
  static final List<String> _requests = [];
  static int _creating = 0;

  static void enterRequest(String id) => _requests.add(id);
  static void leaveRequest(String id) => _requests.remove(id);
  static void enterCreate() => _creating++;
  static void leaveCreate() => _creating--;

  static bool hides(String? requestId) =>
      _creating > 0 || (_requests.isNotEmpty && _requests.last == requestId);
}
