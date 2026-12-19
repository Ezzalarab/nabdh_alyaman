import 'package:flutter/material.dart';

import '../../resources/color_manageer.dart';

/// The app's loading states, one for each case:
/// * first load, nothing to show yet: [SkeletonList];
/// * work on a page that already has content: [BusyOverlay];
/// * one control saving itself: [InlineSpinner].

/// Keeps [child] on screen and shows a thin bar above it while [busy].
/// Nothing moves, and the page keeps its scroll position and typed text.
class BusyOverlay extends StatelessWidget {
  const BusyOverlay({
    super.key,
    required this.busy,
    this.blocking = true,
    required this.child,
  });

  final bool busy;

  /// Ignores taps while busy, so that a form is not sent twice. A refresh of
  /// what is already shown does not need it.
  final bool blocking;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // The same tree whether busy or not: the child must not lose its state.
    return Stack(
      fit: StackFit.passthrough,
      children: [
        AbsorbPointer(absorbing: busy && blocking, child: child),
        if (busy)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(minHeight: 3),
          ),
      ],
    );
  }
}

/// A small spinner for a button or a row that is saving.
class InlineSpinner extends StatelessWidget {
  const InlineSpinner({super.key, this.size = 16});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CircularProgressIndicator(strokeWidth: 2),
    );
  }
}

/// A grey block that fades in and out where content is about to appear.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, this.height = 14, this.radius = 8});

  final double? width;
  final double height;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1).animate(_pulse),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: ColorManager.grey1,
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

/// Placeholder rows for a first load. Works both as a whole page body and
/// inside another scroll view.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.items = 6});

  final int items;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'جارٍ التحميل',
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            for (var i = 0; i < items; i++)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Skeleton(width: 44, height: 44, radius: 22),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Skeleton(),
                          SizedBox(height: 8),
                          Skeleton(width: 140, height: 10),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
