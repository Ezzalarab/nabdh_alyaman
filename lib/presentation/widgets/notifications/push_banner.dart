import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/extensions/extension.dart';
import '../../resources/color_manageer.dart';

class PushBannerData {
  const PushBannerData({
    required this.title,
    required this.body,
    required this.data,
    this.count = 1,
  });

  final String title;
  final String body;
  final Map<String, dynamic> data;

  /// Distress calls gathered into this banner.
  final int count;

  bool get isSos => data['type']?.toString() == 'BLOOD_REQUEST';
}

/// At most one banner over the whole app. Distress calls that arrive while one
/// is showing are summed up instead of stacked.
class PushBannerController {
  OverlayEntry? _entry;
  Timer? _timer;
  PushBannerData? _current;

  void show(
    OverlayState overlay,
    PushBannerData next, {
    required void Function(PushBannerData) onOpen,
  }) {
    final previous = _current;
    // A quiet app message never covers a distress call.
    if (previous != null && previous.isSos && !next.isSos) return;
    // No request id: opening it leads to the list.
    final data = previous != null && previous.isSos && next.isSos
        ? PushBannerData(
            title: '${previous.count + 1} طلبات دم جديدة',
            body: 'اضغط «عرض» لمشاهدتها',
            data: const {'type': 'BLOOD_REQUEST'},
            count: previous.count + 1,
          )
        : next;
    dismiss();
    _current = data;
    final entry = OverlayEntry(
      builder: (_) => PushBanner(
        banner: data,
        onClose: dismiss,
        onOpen: () {
          dismiss();
          onOpen(data);
        },
      ),
    );
    _entry = entry;
    overlay.insert(entry);
    _timer = Timer(Duration(seconds: data.isSos ? 8 : 4), dismiss);
  }

  void dismiss() {
    _timer?.cancel();
    _timer = null;
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
    _current = null;
  }
}

class PushBanner extends StatelessWidget {
  const PushBanner({
    super.key,
    required this.banner,
    required this.onOpen,
    required this.onClose,
  });

  final PushBannerData banner;
  final VoidCallback onOpen;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final urgency = banner.data['urgency']?.toString();
    final color = !banner.isSos
        ? ColorManager.darkGrey
        : urgency == 'CRITICAL'
        ? ColorManager.darkPrimary
        : ColorManager.primary;
    final bloodType = banner.data['bloodType']?.toString();
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 8,
      left: 8,
      right: 8,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Dismissible(
          key: const ValueKey('push-banner'),
          direction: DismissDirection.up,
          onDismissed: (_) => onClose(),
          child: Material(
            color: color,
            elevation: banner.isSos ? 8 : 3,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 4, 8),
                child: Row(
                  children: [
                    if (banner.isSos && bloodType != null && banner.count == 1)
                      Container(
                        width: 44,
                        height: 44,
                        margin: const EdgeInsetsDirectional.only(end: 10),
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: ColorManager.white,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          bloodType.bloodLtr,
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            banner.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: ColorManager.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (banner.body.isNotEmpty)
                            Text(
                              banner.body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: ColorManager.white),
                            ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: onOpen,
                      style: TextButton.styleFrom(
                        foregroundColor: ColorManager.white,
                      ),
                      child: const Text('عرض'),
                    ),
                    IconButton(
                      onPressed: onClose,
                      tooltip: 'إغلاق',
                      icon: const Icon(Icons.close, color: ColorManager.white),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
