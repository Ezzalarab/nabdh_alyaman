import '../../../core/extensions/extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils.dart';
import '../../blocs/center/center_bloc.dart';
import '../../resources/color_manageer.dart';
import '../../widgets/common/error_retry_view.dart';
import '../../widgets/common/loading_widget.dart';

class CenterStockHistoryPage extends StatefulWidget {
  const CenterStockHistoryPage({super.key});

  static const String routeName = 'center_stock_history';

  @override
  State<CenterStockHistoryPage> createState() => _CenterStockHistoryPageState();
}

class _CenterStockHistoryPageState extends State<CenterStockHistoryPage> {
  /// Last loaded page of history, kept when a later request fails.
  CenterStockHistoryLoaded? _history;
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _load();
    });
  }

  void _load() {
    context.read<CenterBloc>().add(CenterStockHistoryLoadRequested());
  }

  Future<void> _refresh() async {
    final bloc = context.read<CenterBloc>();
    bloc.add(CenterStockHistoryLoadRequested());
    await bloc.stream
        .firstWhere((s) => s is CenterStockHistoryLoaded || s is CenterFailure)
        .timeout(const Duration(seconds: 30), onTimeout: () => bloc.state);
  }

  void _loadMore(CenterStockHistoryLoaded history) {
    setState(() => _loadingMore = true);
    context.read<CenterBloc>().add(
      CenterStockHistoryLoadRequested(cursor: history.nextCursor, append: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سجل المخزون')),
      body: BlocConsumer<CenterBloc, CenterState>(
        listener: (context, state) {
          if (state is! CenterLoading && _loadingMore) {
            setState(() => _loadingMore = false);
          }
          if (ModalRoute.of(context)?.isCurrent != true) return;
          if (state is CenterFailure && _history != null) {
            Utils.showSnackBar(
              context: context,
              msg: state.message,
              color: ColorManager.error,
            );
          }
        },
        builder: (context, state) {
          if (state is CenterStockHistoryLoaded) _history = state;
          final history = _history;
          if (history == null) {
            if (state is CenterFailure) {
              return ErrorRetryView(message: state.message, onRetry: _load);
            }
            return const Center(child: LoadingWidget());
          }
          if (history.items.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 200),
                  Center(child: Text('لا يوجد سجل حتى الآن')),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              itemCount: history.items.length + (history.hasNextPage ? 1 : 0),
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                if (index >= history.items.length) {
                  if (_loadingMore) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  return TextButton(
                    onPressed: () => _loadMore(history),
                    child: const Text('تحميل المزيد'),
                  );
                }
                final entry = history.items[index];
                final sign = entry.change >= 0 ? '+' : '';
                return ListTile(
                  title: Text(
                    '${entry.bloodType.bloodLtr}  $sign${entry.change}',
                  ),
                  subtitle: Text(
                    entry.reason.isNotEmpty ? entry.reason : entry.createdAt,
                  ),
                  trailing: entry.reason.isNotEmpty
                      ? Text(
                          entry.createdAt,
                          style: Theme.of(context).textTheme.bodySmall,
                        )
                      : null,
                );
              },
            ),
          );
        },
      ),
    );
  }
}
