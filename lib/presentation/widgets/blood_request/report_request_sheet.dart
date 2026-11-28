import 'package:flutter/material.dart';

import '../../../core/error/failures.dart';
import '../../../di.dart' as di;
import '../../../domain/usecases/blood_request_use_case.dart';

/// أسباب البلاغ كما يقبلها الخادم (`POST /blood-requests/:id/report`).
const bloodRequestReportReasons = <String, String>{
  'SPAM': 'إعلان أو رسالة مزعجة',
  'FAKE': 'طلب وهمي',
  'ABUSIVE': 'محتوى مسيء',
  'OTHER': 'سبب آخر',
};

const reportSuccessMessage = 'تم إرسال البلاغ، شكراً لك. سنراجعه خلال 24 ساعة.';

/// يفتح ورقة البلاغ عن طلب استغاثة. يجب أن يكون المستخدم مسجّلاً (يتحقق المستدعي).
Future<void> showReportBloodRequestSheet(
  BuildContext context, {
  required String requestId,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => ReportBloodRequestSheet(requestId: requestId),
  );
  if (sent == true) {
    messenger.showSnackBar(const SnackBar(content: Text(reportSuccessMessage)));
  }
}

class ReportBloodRequestSheet extends StatefulWidget {
  const ReportBloodRequestSheet({
    super.key,
    required this.requestId,
    this.useCase,
  });

  final String requestId;

  /// للاختبارات؛ الافتراضي من حاوية الاعتماديات.
  final BloodRequestUseCase? useCase;

  @override
  State<ReportBloodRequestSheet> createState() =>
      _ReportBloodRequestSheetState();
}

class _ReportBloodRequestSheetState extends State<ReportBloodRequestSheet> {
  String? _reason;
  final _details = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  String _errorMessage(Failure failure) {
    if (failure is ValidationFailure) {
      return arabicServerMessage(failure.message) ??
          'تعذّر إرسال البلاغ، تحقق من البيانات';
    }
    if (failure is UnauthorizedFailure) {
      return 'يجب تسجيل الدخول للإبلاغ عن الطلب';
    }
    if (failure is ThrottledFailure) {
      return 'أرسلت بلاغات كثيرة، حاول لاحقاً';
    }
    if (failure is NotFoundFailure) {
      return 'الطلب غير موجود أو تم حذفه';
    }
    return getFailureMessage(failure);
  }

  Future<void> _submit() async {
    final reason = _reason;
    if (reason == null || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final useCase = widget.useCase ?? di.gi<BloodRequestUseCase>();
    final result = await useCase.report(
      id: widget.requestId,
      reason: reason,
      details: _details.text,
    );
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _sending = false;
        _error = _errorMessage(failure);
      }),
      (_) => Navigator.of(context).pop(true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'الإبلاغ عن الطلب',
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'ما سبب البلاغ؟ سيراجع فريقنا البلاغ خلال 24 ساعة.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            RadioGroup<String>(
              groupValue: _reason,
              onChanged: (v) {
                if (_sending) return;
                setState(() => _reason = v);
              },
              child: Column(
                children: [
                  for (final entry in bloodRequestReportReasons.entries)
                    RadioListTile<String>(
                      value: entry.key,
                      title: Text(entry.value),
                      contentPadding: EdgeInsets.zero,
                    ),
                ],
              ),
            ),
            TextField(
              controller: _details,
              enabled: !_sending,
              maxLength: 500,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'تفاصيل إضافية (اختياري)',
                border: const OutlineInputBorder(),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.grey.shade400),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _reason == null || _sending ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red.shade700,
                minimumSize: const Size.fromHeight(48),
              ),
              child: _sending
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('إرسال البلاغ'),
            ),
          ],
        ),
      ),
    );
  }
}
