import 'package:flutter/widgets.dart';

/// Fades out the edges of a scroll view into [color] (the colour of what lies
/// behind it), on the sides where there is more to scroll to, so it is plain
/// that the content moves. Nothing is shown when everything fits.
///
/// The scroll view is found by its notifications, so any scrollable inside
/// [child] works and no controller is needed. Only the outermost scrollable of
/// [child] counts, and only one that scrolls along [axis]; a reversed one
/// (also a horizontal one in a right-to-left language) is handled.
class ScrollEdgeFade extends StatefulWidget {
  /// The colour to fade into: the one the scroll view sits on.
  final Color color;

  /// The direction of the scroll view: a horizontal one fades at its left and
  /// right, a vertical one at its top and bottom.
  final Axis axis;

  /// How far the fade reaches into the content.
  final double extent;

  final Clip clipBehavior;
  final Widget child;

  const ScrollEdgeFade({
    required this.color,
    required this.child,
    this.axis = Axis.horizontal,
    this.extent = 28,
    this.clipBehavior = Clip.hardEdge,
    super.key,
  });

  @override
  State<ScrollEdgeFade> createState() => _ScrollEdgeFadeState();
}

class _ScrollEdgeFadeState extends State<ScrollEdgeFade> {
  bool _more = false;

  /// Whether there is more to scroll to beyond the left/top edge, and beyond
  /// the right/bottom one.
  bool _beyondStart = false;
  bool _beyondEnd = false;

  bool _update(ScrollMetrics m, int depth) {
    if (depth != 0 || m.axis != widget.axis) return false;
    final more = m.maxScrollExtent > m.minScrollExtent;
    // The content before the viewport lies beyond the start of a normal
    // scroll view, beyond its end when reversed.
    final before = m.extentBefore > 1;
    final after = m.extentAfter > 1;
    final reversed = axisDirectionIsReversed(m.axisDirection);
    final beyondStart = reversed ? after : before;
    final beyondEnd = reversed ? before : after;
    if (more == _more && beyondStart == _beyondStart && beyondEnd == _beyondEnd)
      return false;
    // Notifications may arrive while the tree is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _more = more;
        _beyondStart = beyondStart;
        _beyondEnd = beyondEnd;
      });
    });
    return false;
  }

  Widget _edge({required bool start, required bool shown}) {
    final horizontal = widget.axis == Axis.horizontal;
    final from =
        horizontal
            ? (start ? Alignment.centerLeft : Alignment.centerRight)
            : (start ? Alignment.topCenter : Alignment.bottomCenter);
    final to =
        horizontal
            ? (start ? Alignment.centerRight : Alignment.centerLeft)
            : (start ? Alignment.bottomCenter : Alignment.topCenter);
    return Positioned(
      top: horizontal || start ? 0 : null,
      bottom: horizontal || !start ? 0 : null,
      left: !horizontal || start ? 0 : null,
      right: !horizontal || !start ? 0 : null,
      width: horizontal ? widget.extent : null,
      height: horizontal ? null : widget.extent,
      child: IgnorePointer(
        child: AnimatedOpacity(
          opacity: _more && shown ? 1 : 0,
          duration: const Duration(milliseconds: 150),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: from,
                end: to,
                colors: [widget.color, widget.color.withValues(alpha: 0)],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) => _update(n.metrics, n.depth),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) => _update(n.metrics, n.depth),
          child: Stack(
            clipBehavior: widget.clipBehavior,
            children: [
              widget.child,
              _edge(start: true, shown: _beyondStart),
              _edge(start: false, shown: _beyondEnd),
            ],
          ),
        ),
      );
}
