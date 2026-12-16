import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/data/models/app_config_mapper.dart';

void main() {
  final mapper = AppConfigMapper();
  AppUpdatePolicyView p(Map<String, dynamic> m, String v) {
    final r = mapper.parseUpdatePolicy(m, currentVersion: v);
    return AppUpdatePolicyView(r.shouldPrompt, r.isBlocking, r.targetVersion);
  }

  test('forced: min version + enabled blocks older versions', () {
    final r = p({
      'min_app_version': '2.0.0',
      'force_update_enabled': 'true',
    }, '1.9.0');
    expect(r.prompt, isTrue);
    expect(r.blocking, isTrue);
  });
  test('up to date: nothing', () {
    expect(
      p({
        'min_app_version': '2.0.0',
        'force_update_enabled': 'true',
      }, '2.0.0').prompt,
      isFalse,
    );
  });
  test('soft: latest newer than installed, dismissible', () {
    final r = p({
      'min_app_version': '1.0.0',
      'force_update_enabled': 'false',
      'latest_app_version': '1.5.0',
    }, '1.2.0');
    expect(r.prompt, isTrue);
    expect(r.blocking, isFalse);
    expect(r.target, '1.5.0');
  });
  test('min without force flag is not blocking', () {
    final r = p({
      'min_app_version': '2.0.0',
      'force_update_enabled': 'false',
    }, '1.0.0');
    expect(r.blocking, isFalse);
  });
}

class AppUpdatePolicyView {
  AppUpdatePolicyView(this.prompt, this.blocking, this.target);
  final bool prompt;
  final bool blocking;
  final String target;
}
