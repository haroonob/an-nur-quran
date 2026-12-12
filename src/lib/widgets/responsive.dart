import 'package:flutter/material.dart';

/// Width breakpoints (in logical pixels) for adaptive layouts.
/// Phones (incl. folded foldables) < [tablet]; large foldables/tablets >= it.
class Breakpoints {
  static const double tablet = 600; // Material "medium" window
  static const double large = 905; // large tablet / unfolded book posture
}

bool isWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= Breakpoints.tablet;

bool isLarge(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= Breakpoints.large;

/// Number of columns for a grid of cards, based on available width.
int gridColumns(BuildContext context) {
  final w = MediaQuery.sizeOf(context).width;
  if (w >= 1200) return 4;
  if (w >= Breakpoints.large) return 3;
  if (w >= Breakpoints.tablet) return 2;
  return 1;
}

/// Centers [child] and caps its width on large screens so long text lines and
/// reading content stay comfortable on tablets and unfolded foldables.
class ContentWidth extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  const ContentWidth({super.key, required this.child, this.maxWidth = 720});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
