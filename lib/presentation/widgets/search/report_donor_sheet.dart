import 'package:flutter/material.dart';

import '../../../core/error/failures.dart';
import '../../../di.dart' as di;
import '../../../domain/usecases/report_donor_uc.dart';

const donorReportSuccessMessage =
    'تم إرسال البلاغ، شكرًا لك. سيراجعه فريقنا.';
const donorReportAlreadyMessage = 'سبق أن أبلغت عن هذا المتبرع، شكرًا لك.';

/// يفتح ورقة البلاغ عن متبرع. يجب أن يكون المستخدم مسجّلًا (يتحقق المستدعي).
Future<void> showReportDonorSheet(
  BuildContext context, {
  required String donorId,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => ReportDonorSheet(donorId: donorId),
  );
  if (result != null) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          result ? donorReportAlreadyMessage : donorReportSuccessMessage,
        ),
      ),
    );
  }
}

/// تُغلق بـ `false` عند النجاح، وبـ `true` إن كان قد أُبلغ عنه سابقًا.
class ReportDonorSheet extends StatefulWidget {
  const ReportDonorSheet({super.key, required this.donorId, this.useCase});

  final String donorId;

  /// للاختبارات؛ الافتراضي من حاوية الاعتماديات.
  final ReportDonorUC? useCase;

  @override
  State<ReportDonorSheet> createState() => _ReportDonorSheetState();
}

class _ReportDonorSheetState extends State<ReportDonorSheet> {
  String? _reason;
  final _details = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  static String errorMessage(Failure failure) {
    if (failure is ValidationFailure) {
      return arabicServerMessage(failure.message) ??
          'لا يمكنك الإبلاغ عن نفسك أو أن البيانات غير صحيحة';
    }
    if (failure is UnauthorizedFailure) {
      return 'يجب تسجيل الدخول للإبلاغ عن متبرع';
    }
    if (failure is ThrottledFailure) {
      return 'أرسلت بلاغات كثيرة، حاول لاحقًا';
    }
    if (failure is NotFoundFailure) {
      return 'المتبرع غير موجود أو تم حذفه';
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
    final useCase = widget.useCase ?? di.gi<ReportDonorUC>();
    final result = await useCase(
      donorId: widget.donorId,
      reason: reason,
      details: _details.text,
    );
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _sending = false;
        _error = errorMessage(failure);
      }),
      (already) => Navigator.of(context).pop(already),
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
              'الإبلاغ عن المتبرع',
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'ما سبب البلاغ؟ سيراجع فريقنا البلاغ.',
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
                  for (final entry in donorReportReasons.entries)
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
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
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
