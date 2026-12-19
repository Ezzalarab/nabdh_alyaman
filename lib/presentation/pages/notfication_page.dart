import 'email_change/pending_email_change_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/storage_keys.dart';
import '../../core/notifications/fcm_service.dart';
import '../../data/datasources/local/preferences_local_datasource.dart';
import '../../di.dart' as di;
import '../../domain/entities/app_notification.dart';
import '../blocs/notifications/notifications_bloc.dart';
import 'blood_request/blood_request_detail_page.dart';
import '../../core/utils.dart';
import '../resources/color_manageer.dart';
import '../widgets/common/error_retry_view.dart';
import '../widgets/common/loading_widget.dart';
import '../widgets/notifications/notification_date.dart';
import '../widgets/notifications/notification_permission_banner.dart';
import '../widgets/notifications/notification_tips.dart';
import 'notification_settings_page.dart';
import '../widgets/common/app_list_tile.dart';
import '../resources/values_manager.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  static const String routeName = 'notification_page';

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    context.read<NotificationsBloc>().add(NotificationsLoadRequested());
    _scrollController.addListener(_onScroll);
    _askPermissionOnce();
  }

  /// The user came here to read notifications: if the phone has never been
  /// asked, ask now (once, shared with the sign-in explanation).
  Future<void> _askPermissionOnce() async {
    if (!di.gi.isRegistered<FcmService>()) return;
    final prefs = di.gi<PreferencesLocalDataSource>();
    final fcm = di.gi<FcmService>();
    if (await prefs.isFlagSet(StorageKeys.pushRequested)) return;
    if (!await fcm.needsPermission()) return;
    await prefs.setFlag(StorageKeys.pushRequested);
    await fcm.requestPermission();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final state = context.read<NotificationsBloc>().state;
    if (state is! NotificationsLoaded) return;
    if (state.loadingMore || state.nextCursor == null) return;
    if (_scrollController.position.pixels <
        _scrollController.position.maxScrollExtent - 200) {
      return;
    }
    context.read<NotificationsBloc>().add(
      NotificationsLoadRequested(append: true, cursor: state.nextCursor),
    );
  }

  Future<void> _refresh() async {
    final bloc = context.read<NotificationsBloc>();
    bloc.add(NotificationsLoadRequested());
    await bloc.stream
        .firstWhere(
          (s) =>
              s is NotificationsFailure ||
              (s is NotificationsLoaded && !s.loadingMore),
        )
        .timeout(const Duration(seconds: 30), onTimeout: () => bloc.state);
  }

  /// null = all, true = distress calls, false = app messages.
  bool? _sosOnly;

  void _openSettings() => Navigator.push<void>(
    context,
    MaterialPageRoute<void>(builder: (_) => const NotificationSettingsPage()),
  );

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإشعارات'),
        actions: [
          IconButton(
            tooltip: 'تحديد الكل كمقروء',
            onPressed: () => context.read<NotificationsBloc>().add(
              NotificationsMarkAllReadRequested(),
            ),
            icon: const Icon(Icons.done_all),
          ),
          IconButton(
            tooltip: 'إعدادات الإشعارات',
            onPressed: _openSettings,
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      backgroundColor: ColorManager.white,
      body: Column(
        children: [
          const NotificationPermissionBanner(),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    return BlocConsumer<NotificationsBloc, NotificationsState>(
      listener: (context, state) {
        if (state is NotificationsLoaded && state.actionError != null) {
          Utils.showSnackBar(
            context: context,
            msg: state.actionError!,
            color: ColorManager.error,
          );
        }
      },
      builder: (context, state) {
        if (state is NotificationsLoading) {
          return const Center(child: LoadingWidget());
        }
        if (state is NotificationsFailure) {
          return ErrorRetryView(
            message: state.message,
            onRetry: () => context.read<NotificationsBloc>().add(
              NotificationsLoadRequested(),
            ),
          );
        }
        if (state is NotificationsLoaded) {
          if (state.items.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 200),
                  Center(child: Text('لا توجد إشعارات')),
                ],
              ),
            );
          }
          final items = [
            for (final n in state.items)
              if (_sosOnly == null || (n.type == 'BLOOD_REQUEST') == _sosOnly)
                n,
          ];
          return Column(
            children: [
              NotificationTips(
                hasSos: state.items.any((n) => n.type == 'BLOOD_REQUEST'),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final (value, label) in const [
                      (null, 'الكل'),
                      (true, 'الاستغاثة'),
                      (false, 'التطبيق'),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selected: _sosOnly == value,
                        onSelected: (_) => setState(() => _sosOnly = value),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    controller: _scrollController,
                    itemCount: items.length + (state.loadingMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= items.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: LoadingWidget()),
                        );
                      }
                      final item = items[index];
                      return _NotificationTile(
                        item: item,
                        onMute: _openSettings,
                        onTap: () {
                          if (item.id > 0 && !item.isRead) {
                            context.read<NotificationsBloc>().add(
                              NotificationMarkReadRequested(item.id),
                            );
                          }
                          if (item.type == 'EMAIL_CHANGE_REQUEST') {
                            Navigator.push<void>(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => const PendingEmailChangePage(),
                              ),
                            );
                            return;
                          }
                          final requestId = item.requestId;
                          if (item.type == 'BLOOD_REQUEST' &&
                              requestId != null &&
                              requestId.isNotEmpty) {
                            Navigator.push<void>(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => BloodRequestDetailPage(
                                  requestId: requestId,
                                ),
                              ),
                            );
                          }
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.item,
    required this.onTap,
    required this.onMute,
  });

  final AppNotification item;
  final VoidCallback onTap;
  final VoidCallback onMute;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppPadding.p12,
        vertical: AppSize.s4,
      ),
      elevation: AppSize.s0,
      clipBehavior: Clip.antiAlias,
      child: AppListTile(
        onTap: onTap,
        trailing: PopupMenuButton<void>(
          itemBuilder: (_) => [
            PopupMenuItem<void>(
              onTap: onMute,
              child: const Text('لا أريد هذا النوع'),
            ),
          ],
        ),
        tileColor: item.isRead
            ? null
            : ColorManager.primary.withValues(alpha: 0.05),
        title: item.title.isNotEmpty ? item.title : 'إشعار',
        emphasized: !item.isRead,
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (item.body.isNotEmpty) Text(item.body),
            if (item.closedLabel case final label?)
              Text(
                label,
                style: const TextStyle(
                  color: ColorManager.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            if (item.createdAt.isNotEmpty)
              Text(
                formatNotificationDate(item.createdAt),
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
        icon: item.isRead
            ? Icons.notifications_none
            : Icons.notifications_active,
      ),
    );
  }
}
