import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../di.dart' as di;
import '../../domain/entities/notification_preferences.dart';
import '../../domain/usecases/notifications_use_case.dart';
import '../cubit/notification_settings_cubit.dart';
import '../resources/color_manageer.dart';
import '../widgets/common/error_retry_view.dart';
import '../widgets/common/loading_widget.dart';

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

class _NotificationSettingsViewState extends State<NotificationSettingsView>
    with WidgetsBindingObserver {
  /// Null while unknown; false shows the "blocked by the phone" warning.
  bool? _allowed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The user may come back from the system settings.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkPermission();
  }

  Future<void> _checkPermission() async {
    try {
      final status = await Permission.notification.status;
      if (mounted) setState(() => _allowed = status.isGranted);
    } catch (_) {
      // No platform support (tests, desktop): show no warning.
    }
  }

  void _update(Map<String, Object?> changes) =>
      context.read<NotificationSettingsCubit>().update(changes);

  Future<void> _pickTime(String field, String current) async {
    final parts = current.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(parts.first) ?? 0,
        minute: int.tryParse(parts.last) ?? 0,
      ),
    );
    if (picked == null || !mounted) return;
    String two(int n) => n.toString().padLeft(2, '0');
    _update({field: '${two(picked.hour)}:${two(picked.minute)}'});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إعدادات الإشعارات')),
      backgroundColor: ColorManager.white,
      body: BlocConsumer<NotificationSettingsCubit, NotificationSettingsState>(
        listener: (context, state) {
          if (state.error != null && state.preferences != null) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.error!)));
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
      if (_allowed == false)
        ListTile(
          tileColor: ColorManager.error.withValues(alpha: 0.08),
          leading: const Icon(Icons.notifications_off, color: ColorManager.error),
          title: const Text('الإشعارات موقوفة من إعدادات الهاتف'),
          subtitle: const Text('اضغط لفتح الإعدادات والسماح بها'),
          onTap: openAppSettings,
        ),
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
      if (p.sosEnabled) ...[
        const Divider(),
        SwitchListTile(
          title: const Text('العاجل فقط'),
          subtitle: const Text('لا تنبهني للطلبات العادية'),
          value: p.sosMinUrgency != 'NORMAL',
          onChanged: (v) => _update({'sosMinUrgency': v ? 'HIGH' : 'NORMAL'}),
        ),
        ListTile(
          title: const Text('المسافة القصوى'),
          trailing: DropdownButton<int>(
            // 0 stands for "no limit of my own".
            value: p.sosRadiusKm ?? 0,
            items: [
              for (final km in {0, 5, 10, 25, 50, ?p.sosRadiusKm})
                DropdownMenuItem(
                  value: km,
                  child: Text(km == 0 ? 'الافتراضي' : '$km كم'),
                ),
            ],
            onChanged: (km) =>
                _update({'sosRadiusKm': km == null || km == 0 ? null : km}),
          ),
        ),
        const Divider(),
        SwitchListTile(
          title: const Text('ساعات الهدوء'),
          subtitle: const Text(
            'بتوقيت اليمن. الطلبات العاجلة جداً تصل دائماً بصوت',
          ),
          value: p.quietHoursEnabled,
          onChanged: (v) => _update({'quietHoursEnabled': v}),
        ),
        if (p.quietHoursEnabled) ...[
          ListTile(
            title: const Text('من'),
            trailing: Text(p.quietStart),
            onTap: () => _pickTime('quietStart', p.quietStart),
          ),
          ListTile(
            title: const Text('إلى'),
            trailing: Text(p.quietEnd),
            onTap: () => _pickTime('quietEnd', p.quietEnd),
          ),
        ],
        const Divider(),
        ListTile(
          title: const Text('كتم الاستغاثة مؤقتاً'),
          subtitle: Text(
            snoozed == null
                ? 'غير مكتومة'
                : 'مكتومة حتى ${_formatDateTime(snoozed)}',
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
                (8, '8 ساعات'),
                (24, '24 ساعة'),
                (168, 'أسبوع'),
              ])
                ActionChip(
                  label: Text(label),
                  onPressed: () => _update({'sosSnoozeHours': hours}),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    ];
  }

  static String _formatDateTime(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
  }
}
