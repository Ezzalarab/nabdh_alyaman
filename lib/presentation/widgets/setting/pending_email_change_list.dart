import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../data/datasources/remote/email_change_remote.dart';
import '../../../di.dart' as di;

/// Requests to change this account's email, each with «لست أنا».
/// Shows nothing while there are none (or when the server is older).
class PendingEmailChangeList extends StatefulWidget {
  const PendingEmailChangeList({super.key});

  @override
  State<PendingEmailChangeList> createState() => _PendingEmailChangeListState();
}

class _PendingEmailChangeListState extends State<PendingEmailChangeList> {
  late final EmailChangeRemote _remote = EmailChangeRemote(di.gi<ApiClient>());
  List<PendingEmailChange> _items = const [];
  String? _busyId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await _remote.pending();
      if (mounted) setState(() => _items = list);
    } catch (_) {
      // Older server or offline: no banner.
    }
  }

  Future<void> _reject(PendingEmailChange c) async {
    setState(() => _busyId = c.id);
    try {
      await _remote.reject(c.id);
      if (!mounted) return;
      setState(() => _items = _items.where((e) => e.id != c.id).toList());
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('رُفض الطلب، بريدك كما هو')));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(emailChangeFailureText(e))));
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        for (final c in _items)
          Container(
            key: Key('email_change_${c.id}'),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.shade300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'طُلب تغيير بريد حسابك إلى ${c.newEmailMasked}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                const Text(
                  'إن لم تكن أنت صاحب الطلب فارفضه الآن، ولن يتغير بريدك.',
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    key: Key('email_change_reject_${c.id}'),
                    onPressed: _busyId == c.id ? null : () => _reject(c),
                    child: const Text('لست أنا، ارفض الطلب'),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
