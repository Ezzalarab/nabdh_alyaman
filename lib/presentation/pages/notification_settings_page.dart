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

  List<Widget> _items(NotificationPreferences p) {
    final snoozed = p.sosSnoozedUntil;
    return [
      const NotificationPermissionBanner(),
      // Muting comes first: the quickest way to stop the calls for a while.
      ListTile(
        title: const Text('كتم طلبات الاستغاثة مؤقتاً'),
        subtitle: Text(
          snoozed == null
              ? 'غير مكتومة'
              : 'مكتومة حتى ${formatNotificationDate(snoozed.toIso8601String())}',
        ),
        trailing: snoozed == null
            ? null
            : TextButton(
                onPressed: () => _update({'sosSnoozeHours': 0}),
                child: const Text('إلغاء الكتم'),
              ),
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
              ActionChip(
                label: Text(label),
                onPressed: () => _update({'sosSnoozeHours': hours}),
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
