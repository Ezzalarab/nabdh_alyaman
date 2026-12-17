import 'package:flutter/material.dart';

import '../../../core/constants/storage_keys.dart';
import '../../../data/datasources/local/preferences_local_datasource.dart';
import '../../../di.dart' as di;
import '../../../domain/usecases/notifications_use_case.dart';
import '../../pages/notification_settings_page.dart';

/// Tells the user the distress alerts can be tuned: "want fewer?" when the
/// server saw them piling up unread, otherwise a one-time hint after the first.
class NotificationTips extends StatefulWidget {
  const NotificationTips({super.key, required this.hasSos});

  final bool hasSos;

  @override
  State<NotificationTips> createState() => _NotificationTipsState();
}

class _NotificationTipsState extends State<NotificationTips> {
  bool _suggestReduce = false;
  bool _hint = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!di.gi.isRegistered<NotificationsUseCase>()) return;
    final result = await di.gi<NotificationsUseCase>().preferences();
    final suggest = result.fold((_) => false, (p) => p.suggestReduce);
    final seen = await di.gi<PreferencesLocalDataSource>().isFlagSet(
      StorageKeys.sosHintDismissed,
    );
    if (!mounted) return;
    setState(() {
      _suggestReduce = suggest;
      _hint = !seen;
    });
  }

  Future<void> _change(Map<String, Object?> changes) async {
    final result = await di.gi<NotificationsUseCase>().updatePreferences(
      changes,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.isRight() ? 'تم حفظ اختيارك' : 'تعذر الحفظ، حاول لاحقاً',
        ),
      ),
    );
    if (result.isRight()) setState(() => _suggestReduce = false);
  }

  void _openSettings() => Navigator.push<void>(
    context,
    MaterialPageRoute<void>(builder: (_) => const NotificationSettingsPage()),
  );

  Future<void> _dismissHint() async {
    setState(() => _hint = false);
    await di.gi<PreferencesLocalDataSource>().setFlag(
      StorageKeys.sosHintDismissed,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_suggestReduce) {
      return _Tip(
        text: 'وصلتك عدة استغاثات اليوم. هل تريد تقليل الإشعارات؟',
        actions: {
          'كتم يوم': () => _change({'sosSnoozeHours': 24}),
          'كتم أسبوع': () => _change({'sosSnoozeHours': 168}),
          'الإعدادات': _openSettings,
        },
      );
    }
    if (_hint && widget.hasSos) {
      return _Tip(
        text: 'يمكنك كتم الاستغاثات مؤقتاً أو إيقافها من الإعدادات.',
        actions: {'الإعدادات': _openSettings, 'حسناً': _dismissHint},
      );
    }
    return const SizedBox.shrink();
  }
}

class _Tip extends StatelessWidget {
  const _Tip({required this.text, required this.actions});

  final String text;
  final Map<String, VoidCallback> actions;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(text),
          Wrap(
            children: [
              for (final entry in actions.entries)
                TextButton(onPressed: entry.value, child: Text(entry.key)),
            ],
          ),
        ],
      ),
    ),
  );
}
