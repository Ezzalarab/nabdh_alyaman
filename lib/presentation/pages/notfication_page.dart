import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/app_notification.dart';
import '../blocs/notifications/notifications_bloc.dart';
import 'blood_request/blood_request_detail_page.dart';
import '../../core/utils.dart';
import '../resources/color_manageer.dart';
import '../widgets/common/error_retry_view.dart';
import '../widgets/common/loading_widget.dart';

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
          TextButton(
            onPressed: () => context.read<NotificationsBloc>().add(
              NotificationsMarkAllReadRequested(),
            ),
            child: const Text('تحديد الكل كمقروء'),
          ),
        ],
      ),
      backgroundColor: ColorManager.white,
      body: BlocConsumer<NotificationsBloc, NotificationsState>(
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
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                controller: _scrollController,
                itemCount: state.items.length + (state.loadingMore ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index >= state.items.length) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: LoadingWidget()),
                    );
                  }
                  final item = state.items[index];
                  return _NotificationTile(
                    item: item,
                    onTap: () {
                      if (item.id > 0) {
                        context.read<NotificationsBloc>().add(
                          NotificationMarkReadRequested(item.id),
                        );
                      }
                      final requestId = item.requestId;
                      if (item.type == 'BLOOD_REQUEST' &&
                          requestId != null &&
                          requestId.isNotEmpty) {
                        Navigator.push<void>(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                BloodRequestDetailPage(requestId: requestId),
                          ),
                        );
                      }
                    },
                  );
                },
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});

  final AppNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      tileColor: item.isRead ? null : ColorManager.primary.withValues(alpha: 0.05),
      title: Text(
        item.title.isNotEmpty ? item.title : 'إشعار',
        style: TextStyle(
          fontWeight: item.isRead ? FontWeight.normal : FontWeight.bold,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.body.isNotEmpty) Text(item.body),
          if (item.createdAt.isNotEmpty)
            Text(item.createdAt, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
      leading: Icon(
        item.isRead ? Icons.notifications_none : Icons.notifications_active,
        color: ColorManager.primary,
      ),
    );
  }
}
