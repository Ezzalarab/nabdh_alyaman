import 'package:flutter/material.dart';

import '../../../core/error/failures.dart';
import '../../../core/extensions/extension.dart';
import '../../../di.dart' as di;
import '../../../domain/entities/blood_request.dart';
import '../../../domain/usecases/blood_request_use_case.dart';
import '../../blocs/blood_request/blood_request_scope.dart';
import '../../resources/color_manageer.dart';
import '../../widgets/blood_request/urgency_selector.dart';
import '../../widgets/common/error_retry_view.dart';
import '../../widgets/common/loading_widget.dart';
import 'blood_request_detail_page.dart';
import 'distress_intro_page.dart';

/// The user's own distress calls: what happened to each, how many donors were
/// notified, and the two ways to close an open one.
class MyDistressRequestsPage extends StatefulWidget {
  const MyDistressRequestsPage({super.key});

  @override
  State<MyDistressRequestsPage> createState() => _MyDistressRequestsPageState();
}

class _MyDistressRequestsPageState extends State<MyDistressRequestsPage> {
  List<BloodRequest>? _items;
  String? _error;
  String? _busyId;

  BloodRequestUseCase get _uc => di.gi<BloodRequestUseCase>();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await _uc.loadMine();
    if (!mounted) return;
    setState(
      () => res.fold(
        (f) {
          _error = getFailureMessage(f);
          _items ??= null;
        },
        (list) {
          _error = null;
          _items = list;
        },
      ),
    );
  }

  Future<void> _close(BloodRequest r, String status, String label) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(label),
        content: Text(
          status == 'FULFILLED'
              ? 'سيُغلق الطلب ويتوقف الإشعار للمتبرعين.'
              : 'سيُلغى الطلب ويتوقف الإشعار للمتبرعين.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('رجوع'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(label),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busyId = r.id);
    final res = await _uc.updateStatus(id: r.id, status: status);
    if (!mounted) return;
    setState(() => _busyId = null);
    res.fold(
      (f) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(getFailureMessage(f)))),
      (_) => _load(),
    );
  }

  String _status(String s) => switch (s.toUpperCase()) {
    'FULFILLED' => 'مكتمل',
    'CANCELLED' => 'ملغى',
    'OPEN' => 'مفتوح',
    _ => s,
  };

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final hasOpen = items?.any((r) => r.isOpen) ?? false;
    return Scaffold(
      appBar: AppBar(title: const Text('طلبات الاستغاثة')),
      backgroundColor: ColorManager.primaryBg,
      body: items == null
          ? (_error != null
                ? ErrorRetryView(message: _error!, onRetry: _load)
                : const Center(child: LoadingWidget()))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (hasOpen)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text(
                        'لديك طلب مفتوح. أغلقه (تم الحصول على الدم أو إلغاء) '
                        'قبل نشر طلب جديد.',
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: FilledButton.icon(
                        key: const Key('new_distress_button'),
                        onPressed: () => startNewDistressRequest(context),
                        icon: const Icon(Icons.add),
                        label: const Text('نداء استغاثة جديد'),
                      ),
                    ),
                  for (final r in items) _card(r),
                ],
              ),
            ),
    );
  }

  Widget _card(BloodRequest r) {
    final busy = _busyId == r.id;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: r.isOpen ? ColorManager.primary : ColorManager.grey1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.push<void>(
          context,
          bloodRequestRoute(BloodRequestDetailPage(requestId: r.id)),
        ).then((_) => _load()),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 19,
                    backgroundColor: ColorManager.primary,
                    child: Text(
                      r.bloodType.bloodLtr,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      r.hospitalName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  Chip(
                    label: Text(_status(r.status)),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${urgencyLabel(r.urgency)}'
                '${r.notifiedCount == null ? '' : ' · وصل الإشعار إلى ${r.notifiedCount} متبرع'}',
              ),
              if (r.isOpen) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        key: Key('fulfil_${r.id}'),
                        onPressed: busy
                            ? null
                            : () =>
                                  _close(r, 'FULFILLED', 'تم الحصول على الدم'),
                        child: const Text('تم الحصول على الدم'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      key: Key('cancel_${r.id}'),
                      onPressed: busy
                          ? null
                          : () => _close(r, 'CANCELLED', 'إلغاء الطلب'),
                      child: const Text('إلغاء'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
