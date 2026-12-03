import 'package:flutter/material.dart';

/// Another instrument has other diagram heights: what shows them changes its
/// size smoothly instead of jumping. [alignment] is the edge that stays put.
class SmoothSize extends StatelessWidget {
  final AlignmentGeometry alignment;
  final Widget child;

  const SmoothSize({
    required this.child,
    this.alignment = Alignment.center,
    super.key,
  });

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeOutCubic,
    alignment: alignment,
    child: child,
  );
}
