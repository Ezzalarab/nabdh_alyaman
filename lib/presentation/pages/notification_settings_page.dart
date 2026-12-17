import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../di.dart' as di;
import '../../domain/entities/notification_preferences.dart';
import '../../domain/usecases/notifications_use_case.dart';
import '../cubit/notification_settings_cubit.dart';
import '../resources/color_manageer.dart';
import '../widgets/common/error_retry_view.dart';
import '../widgets/common/loading_widget.dart';
import '../widgets/notifications/notification_date.dart';
import '../widgets/notifications/notification_permission_banner.dart';

class NotificationSettingsPage extends StatelessWidget {
  const NotificationSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          NotificationSettingsCubit(useCase: di.gi<NotificationsUseCase>())
            ..load(),
      child: const NotificationSettingsView(),
    );
  }
}

class NotificationSettingsView extends StatefulWidget {
  const NotificationSettingsView({super.key});

  @override
  State<NotificationSettingsView> createState() =>
      _NotificationSettingsViewState();
}

class _NotificationSettingsViewState extends State<NotificationSettingsView> {
  void _update(Map<String, Object?> changes) =>
      context.read<NotificationSettingsCubit>().update(changes);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إعدادات الإشعارات')),
      backgroundColor: ColorManager.white,
      body: BlocConsumer<NotificationSettingsCubit, NotificationSettingsState>(
        listener: (context, state) {
          if (state.error != null && state.preferences != null) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(state.error!)));
          }
        },
        builder: (context, state) {
          final p = state.preferences;
          if (p == null) {
            if (state.error != null) {
              return ErrorRetryView(
                message: state.error!,
                onRetry: context.read<NotificationSettingsCubit>().load,
              );
            }
            return const Center(child: LoadingWidget());
          }
          return Column(
            children: [
              if (state.saving) const LinearProgressIndicator(),
              Expanded(
                child: AbsorbPointer(
                  absorbing: state.saving,
                  child: ListView(children: _items(p)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Which preset the remaining mute time is closest to (day, week, month).
  int _bucket(DateTime until) {
    final hours = until.difference(DateTime.now()).inHours;
    if (hours <= 36) return 24;
    if (hours <= 24 * 10) return 168;
    return 720;
  }

  List<Widget> _items(NotificationPreferences p) {
    final snoozed = p.sosSnoozedUntil;
    final muted = snoozed != null && snoozed.isAfter(DateTime.now());
    return [
      const NotificationPermissionBanner(),
      // Muting comes first: the quickest way to stop the calls for a while.
      const Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(
          'كتم طلبات الاستغاثة مؤقتاً',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      if (muted)
        Container(
          key: const Key('sos_muted_banner'),
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Theme.of(context).primaryColor.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.notifications_off_outlined,
                color: Theme.of(context).primaryColor,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'مكتومة حتى ${formatNotificationDate(snoozed.toIso8601String())}',
                ),
              ),
              TextButton(
                key: const Key('sos_unmute_button'),
                onPressed: () => _update({'sosSnoozeHours': 0}),
                child: const Text('إلغاء الكتم'),
              ),
            ],
          ),
        )
      else
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text('غير مكتومة'),
        ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Wrap(
          spacing: 8,
          children: [
            for (final (hours, label) in const [
              (24, 'يوم'),
              (168, 'أسبوع'),
              (720, 'شهر'),
            ])
              ChoiceChip(
                label: Text(label),
                selected: muted && _bucket(snoozed) == hours,
                onSelected: (_) => _update({'sosSnoozeHours': hours}),
              ),
          ],
        ),
      ),
      const Divider(),
      SwitchListTile(
        title: const Text('طلبات الاستغاثة'),
        subtitle: const Text('مريض قريب يحتاج إلى فصيلتك'),
        value: p.sosEnabled,
        onChanged: (v) => _update({'sosEnabled': v}),
      ),
      SwitchListTile(
        title: const Text('إشعارات التطبيق'),
        subtitle: const Text('أخبار وتحديثات من إدارة التطبيق'),
        value: p.systemEnabled,
        onChanged: (v) => _update({'systemEnabled': v}),
      ),
      const SizedBox(height: 24),
    ];
  }
}
