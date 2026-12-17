import '../../../core/extensions/extension.dart';
import '../../../core/notifications/visible_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:modal_progress_hud_nsn/modal_progress_hud_nsn.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../widgets/maps/location_map_preview.dart';

import '../../../di.dart' as di;
import '../../../domain/usecases/blood_request_use_case.dart';

import '../../../domain/entities/blood_request.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_state.dart';
import '../../blocs/blood_request/blood_request_bloc.dart';
import '../../blocs/blood_request/blood_request_scope.dart';
import '../../resources/color_manageer.dart';
import '../../resources/values_manager.dart';
import '../../widgets/blood_request/report_request_sheet.dart';
import '../../widgets/blood_request/urgency_selector.dart';
import '../../widgets/common/error_retry_view.dart';
import '../../widgets/common/loading_widget.dart';
import '../../widgets/forms/my_button.dart';
import '../../widgets/forms/button_styles.dart';

class BloodRequestDetailPage extends StatelessWidget {
  const BloodRequestDetailPage({super.key, required this.requestId});

  final String requestId;

  static const String routeName = '/blood-request/detail';

  @override
  Widget build(BuildContext context) {
    return BloodRequestScope(
      child: _BloodRequestDetailView(requestId: requestId),
    );
  }
}

class _BloodRequestDetailView extends StatefulWidget {
  const _BloodRequestDetailView({required this.requestId});

  final String requestId;

  @override
  State<_BloodRequestDetailView> createState() =>
      _BloodRequestDetailViewState();
}

class _BloodRequestDetailViewState extends State<_BloodRequestDetailView> {
  /// Last loaded request, kept on screen while a status update runs or fails.
  BloodRequest? _request;

  /// The requester's phone; null unless the server allowed it for this user.
  String? _phone;
  bool _contactAsked = false;

  @override
  void initState() {
    super.initState();
    VisibleScreen.enterRequest(widget.requestId);
    _load();
  }

  @override
  void dispose() {
    VisibleScreen.leaveRequest(widget.requestId);
    super.dispose();
  }

  void _load() {
    context.read<BloodRequestBloc>().add(
      BloodRequestDetailLoadRequested(id: widget.requestId),
    );
  }

  Future<void> _loadContact(BloodRequest request) async {
    // Only a signed-in user who is not the requester can be one of the donors.
    final auth = context.read<AuthBloc>().state;
    if (!request.isOpen ||
        auth is! AuthAuthenticated ||
        _isOwner(request, auth)) {
      return;
    }
    final result = await di.gi<BloodRequestUseCase>().contactPhone(request.id);
    if (!mounted) return;
    setState(() => _phone = result.fold((_) => null, (p) => p));
  }

  Future<void> _contact(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);

  Future<void> _confirmStatus(String status, String label) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(label),
        content: const Text('هل أنت متأكد؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('لا'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('نعم'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    context.read<BloodRequestBloc>().add(
      BloodRequestStatusUpdateSubmitted(id: widget.requestId, status: status),
    );
  }

  bool _isOwner(BloodRequest request, AuthState auth) {
    if (auth is! AuthAuthenticated) return false;
    final owner = request.requesterId;
    if (owner == null || owner.isEmpty) return false;
    return owner == auth.session.userId;
  }

  void _report(BloodRequest request) {
    final auth = context.read<AuthBloc>().state;
    if (auth is! AuthAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('سجّل الدخول أولًا للإبلاغ عن هذا الطلب')),
      );
      return;
    }
    showReportBloodRequestSheet(context, requestId: request.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.primaryBg,
      appBar: AppBar(
        title: const Text('تفاصيل طلب الاستغاثة'),
        backgroundColor: ColorManager.primaryBg,
        actions: [
          BlocBuilder<BloodRequestBloc, BloodRequestState>(
            builder: (context, state) {
              if (state is! BloodRequestDetailLoaded) {
                return const SizedBox.shrink();
              }
              final auth = context.watch<AuthBloc>().state;
              if (_isOwner(state.request, auth)) return const SizedBox.shrink();
              return IconButton(
                tooltip: 'إبلاغ',
                icon: const Icon(Icons.flag_outlined),
                onPressed: () => _report(state.request),
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<BloodRequestBloc, BloodRequestState>(
        listener: (context, state) {
          // Without loaded details the error view below shows the message.
          if (state is BloodRequestFailure && _request != null) {
            Fluttertoast.showToast(msg: state.message);
          }
        },
        builder: (context, state) {
          if (state is BloodRequestDetailLoaded) {
            _request = state.request;
            if (!_contactAsked) {
              _contactAsked = true;
              _loadContact(state.request);
            }
          }
          final request = _request;
          if (request == null) {
            if (state is BloodRequestFailure) {
              return ErrorRetryView(message: state.message, onRetry: _load);
            }
            return const Center(child: LoadingWidget());
          }
          final auth = context.watch<AuthBloc>().state;
          final showActions = request.isOpen && _isOwner(request, auth);

          return ModalProgressHUD(
            inAsyncCall: state is BloodRequestLoading,
            progressIndicator: const LoadingWidget(),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!request.isOpen)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: ColorManager.grey1,
                        borderRadius: BorderRadius.circular(AppRadius.r10),
                      ),
                      child: const Text(
                        'تم إغلاق هذا الطلب، شكراً لاهتمامك',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: ColorManager.white,
                      borderRadius: BorderRadius.circular(AppRadius.r10),
                      border: Border.all(color: ColorManager.grey1),
                    ),
                    child: Column(
                      children: [
                        _DetailRow(
                          label: 'الحالة',
                          value: _statusLabel(request.status),
                        ),
                        _DetailRow(
                          label: 'فصيلة الدم',
                          value: request.bloodType.bloodLtr,
                          bold: true,
                        ),
                        _DetailRow(
                          label: 'مكان اللقاء',
                          value: request.hospitalName,
                        ),
                        if (request.patientName != null &&
                            request.patientName!.isNotEmpty)
                          _DetailRow(
                            label: 'المريض',
                            value: request.patientName!,
                          ),
                        _DetailRow(
                          label: 'نوع الطلب',
                          value: urgencyLabel(request.urgency),
                          valueColor: request.urgency == 'CRITICAL'
                              ? ColorManager.error
                              : null,
                          bold: request.urgency != 'NORMAL',
                        ),
                        if (request.expiresAt != null &&
                            request.expiresAt!.isNotEmpty)
                          _DetailRow(
                            label: 'ينتهي في',
                            value: _formatDate(request.expiresAt!),
                          ),
                        if (request.createdAt != null &&
                            request.createdAt!.isNotEmpty)
                          _DetailRow(
                            label: 'تاريخ الإنشاء',
                            value: _formatDate(request.createdAt!),
                            last: true,
                          ),
                      ],
                    ),
                  ),
                  if (request.lat != 0 && request.lon != 0) ...[
                    const SizedBox(height: 16),
                    LocationMapPreview(at: LatLng(request.lat, request.lon)),
                    const SizedBox(height: 8),
                    MyButton(
                      title: 'الاتجاهات',
                      variant: MyButtonVariant.secondary,
                      icon: Icons.directions_outlined,
                      onPressed: () => _contact(
                        Uri.https('www.google.com', '/maps/dir/', {
                          'api': '1',
                          'destination': '${request.lat},${request.lon}',
                        }),
                      ),
                    ),
                  ],
                  if (_phone != null) ...[
                    const SizedBox(height: 16),
                    MyButton(
                      title: 'اتصال بطالب الدم',
                      icon: Icons.call,
                      onPressed: () =>
                          _contact(Uri(scheme: 'tel', path: _phone)),
                    ),
                    const SizedBox(height: 8),
                    MyButton(
                      title: 'واتساب',
                      variant: MyButtonVariant.secondary,
                      icon: Icons.chat_outlined,
                      onPressed: () => _contact(
                        Uri.https(
                          'wa.me',
                          '/${_phone!.replaceAll(RegExp(r'[^0-9]'), '')}',
                        ),
                      ),
                    ),
                  ],
                  if (showActions) ...[
                    const SizedBox(height: 24),
                    MyButton(
                      title: 'تمّت تلبية الطلب',
                      onPressed: () =>
                          _confirmStatus('FULFILLED', 'إتمام الطلب'),
                    ),
                    const SizedBox(height: 12),
                    MyButton(
                      title: 'إلغاء الطلب',
                      destructive: true,
                      onPressed: () =>
                          _confirmStatus('CANCELLED', 'إلغاء الطلب'),
                    ),
                  ],
                  if (!_isOwner(request, auth)) ...[
                    const SizedBox(height: 24),
                    TextButton.icon(
                      style: destructiveTextStyle(context),
                      onPressed: () => _report(request),
                      icon: const Icon(Icons.flag_outlined),
                      label: const Text('إبلاغ عن هذا الطلب'),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// ISO timestamp -> "14/12/2026 18:06" in the device's local time.
  String _formatDate(String iso) {
    final d = DateTime.tryParse(iso)?.toLocal();
    if (d == null) return iso;
    String two(int n) => n.toString().padLeft(2, '0');
    return '\u200E${d.day}/${d.month}/${d.year}  ${two(d.hour)}:${two(d.minute)}';
  }

  String _statusLabel(String status) {
    switch (status.toUpperCase()) {
      case 'FULFILLED':
        return 'مكتمل';
      case 'CANCELLED':
        return 'ملغى';
      case 'OPEN':
        return 'مفتوح';
      default:
        return status;
    }
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.bold = false,
    this.last = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: ColorManager.grey1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: theme.bodyMedium?.copyWith(color: ColorManager.grey),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.bodyMedium?.copyWith(
                color: valueColor ?? ColorManager.darkGrey,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
