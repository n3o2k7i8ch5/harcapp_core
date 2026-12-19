import 'package:flutter/widgets.dart';

/// Fades out the edges of a scroll view, on the sides where there is more to
/// scroll to, so it is plain that the content moves. Nothing is shown when
/// everything fits.
///
/// It fades either into the colour of what lies behind it, painted over the
/// edges ([ScrollEdgeFade.new]), or by fading the content itself
/// ([ScrollEdgeFade.content]) — which needs no colour and paints nothing over
/// what is around it (e.g. the splash of a button next to it).
///
/// The scroll view is found by its notifications, so any scrollable inside
/// [child] works and no controller is needed. Only the outermost scrollable of
/// [child] counts, and only one that scrolls along [axis]; a reversed one
/// (also a horizontal one in a right-to-left language) is handled.
class ScrollEdgeFade extends StatefulWidget {
  /// The colour to fade into; null when the content itself fades.
  final Color? _color;

  /// The direction of the scroll view: a horizontal one fades at its left and
  /// right, a vertical one at its top and bottom.
  final Axis axis;

  /// How far the fade reaches into the content.
  final double extent;

  /// How the fades painted over the edges are clipped.
  final Clip clipBehavior;
  final Widget child;

  /// Fades into [color], the colour the scroll view sits on, painted over
  /// the edges.
  const ScrollEdgeFade({
    required Color color,
    required this.child,
    this.axis = Axis.horizontal,
    this.extent = 28,
    this.clipBehavior = Clip.hardEdge,
    super.key,
  }) : _color = color;

  /// Fades the content itself out at the edges, whatever it sits on.
  const ScrollEdgeFade.content({
    required this.child,
    this.axis = Axis.horizontal,
    this.extent = 28,
    super.key,
  }) : _color = null,
       clipBehavior = Clip.none;

  @override
  State<ScrollEdgeFade> createState() => _ScrollEdgeFadeState();
}

class _ScrollEdgeFadeState extends State<ScrollEdgeFade> {
  static const Duration _fade = Duration(milliseconds: 150);

  /// Whether there is more to scroll to beyond the left/top edge, and beyond
  /// the right/bottom one.
  bool _beyondStart = false;
  bool _beyondEnd = false;

  bool _update(ScrollMetrics m, int depth) {
    if (depth != 0 || m.axis != widget.axis) return false;
    // The content before the viewport lies beyond the start of a normal
    // scroll view, beyond its end when reversed.
    final before = m.extentBefore > 1;
    final after = m.extentAfter > 1;
    final reversed = axisDirectionIsReversed(m.axisDirection);
    final beyondStart = reversed ? after : before;
    final beyondEnd = reversed ? before : after;
    if (beyondStart == _beyondStart && beyondEnd == _beyondEnd) return false;
    // Notifications may arrive while the tree is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _beyondStart = beyondStart;
        _beyondEnd = beyondEnd;
      });
    });
    return false;
  }

  bool get _horizontal => widget.axis == Axis.horizontal;

  // ---------------------------------------------------------------------
  // Painted over the edges

  Widget _paintedOver(Color color) => Stack(
    clipBehavior: widget.clipBehavior,
    children: [
      widget.child,
      _edge(color, start: true, shown: _beyondStart),
      _edge(color, start: false, shown: _beyondEnd),
    ],
  );

  Widget _edge(Color color, {required bool start, required bool shown}) {
    final horizontal = _horizontal;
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
          opacity: shown ? 1 : 0,
          duration: _fade,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: from,
                end: to,
                colors: [color, color.withValues(alpha: 0)],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // The content fading

  /// Keeps the scroll view's state (its scroll offset) when the mask comes and
  /// goes around it.
  final GlobalKey _contentKey = GlobalKey();

  Widget _contentFading() => TweenAnimationBuilder<double>(
    tween: Tween(end: _beyondStart ? 1 : 0),
    duration: _fade,
    builder:
        (context, start, child) => TweenAnimationBuilder<double>(
          tween: Tween(end: _beyondEnd ? 1 : 0),
          duration: _fade,
          builder:
              (context, end, child) =>
                  start == 0 && end == 0
                      ? child!
                      : ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (bounds) => _mask(bounds, start, end),
                        child: child,
                      ),
          child: child,
        ),
    child: KeyedSubtree(key: _contentKey, child: widget.child),
  );

  /// Opaque in the middle, fading out over [ScrollEdgeFade.extent] at the
  /// start and the end, as much as [start] and [end] (0..1) say.
  Shader _mask(Rect bounds, double start, double end) {
    final length = _horizontal ? bounds.width : bounds.height;
    final reach = length == 0 ? 0.0 : (widget.extent / length).clamp(0.0, .5);
    const opaque = Color(0xFF000000);
    return LinearGradient(
      begin: _horizontal ? Alignment.centerLeft : Alignment.topCenter,
      end: _horizontal ? Alignment.centerRight : Alignment.bottomCenter,
      colors: [
        opaque.withValues(alpha: 1 - start),
        opaque,
        opaque,
        opaque.withValues(alpha: 1 - end),
      ],
      stops: [0, reach, 1 - reach, 1],
    ).createShader(bounds);
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) => _update(n.metrics, n.depth),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) => _update(n.metrics, n.depth),
          child: switch (widget._color) {
            final color? => _paintedOver(color),
            null => _contentFading(),
          },
        ),
      );
}
