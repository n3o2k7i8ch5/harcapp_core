import 'package:flutter/widgets.dart';

/// Wykrywa palec przesuwany po strunach [Fretboard] i zgłasza
/// każdą przekroczoną strunę, więc powolne przesunięcie szarpie je po kolei,
/// a szybkie uderza całość. Stuknięcia przechodzą nietknięte. Bez [onStringStrummed]
/// nic nie robi (ale zachowuje miejsce w drzewie, więc to, co pod nim,
/// zachowuje stan).
class StringStrumDetector extends StatefulWidget {
  final int stringCount;
  final double height;
  final void Function(int string, double velocity)? onStringStrummed;
  final Widget child;

  const StringStrumDetector({
    required this.stringCount,
    required this.height,
    required this.onStringStrummed,
    required this.child,
    super.key,
  });

  @override
  State<StringStrumDetector> createState() => _StringStrumDetectorState();
}

class _StringStrumDetectorState extends State<StringStrumDetector> {
  int? _pointer;
  double _lastY = 0;
  Offset _start = Offset.zero;

  /// W którą stronę idzie palec, gdy przesunie się dość, by to stwierdzić: tylko w górę i
  /// w dół uderza.
  bool? _vertical;
  Duration _lastTime = Duration.zero;

  @override
  void didUpdateWidget(StringStrumDetector old) {
    super.didUpdateWidget(old);
    // Palec już położony nigdy nie byłby widziany przy odejściu.
    if (widget.onStringStrummed == null) _pointer = null;
  }

  void _down(PointerDownEvent e) {
    if (widget.onStringStrummed == null || _pointer != null) return;
    _pointer = e.pointer;
    _start = e.localPosition;
    _vertical = null;
    _lastY = e.localPosition.dy;
    _lastTime = e.timeStamp;
  }

  void _move(PointerMoveEvent e) {
    final onStrummed = widget.onStringStrummed;
    if (onStrummed == null || e.pointer != _pointer) return;
    if (_vertical == null) {
      final moved = e.localPosition - _start;
      if (moved.distance < 8) return;
      _vertical = moved.dy.abs() >= moved.dx.abs();
    }
    if (_vertical == false) return;
    final y = e.localPosition.dy;
    final dt = (e.timeStamp - _lastTime).inMicroseconds / 1000.0;
    // Szybsze uderzenie jest głośniejsze: ~0,2 px/ms to łagodne szarpnięcie, ~2 px/ms mocne uderzenie.
    final speed = dt > 0 ? (y - _lastY).abs() / dt : 2.0;
    final velocity = (0.35 + 0.35 * speed).clamp(0.35, 1.0);

    final rowHeight = widget.height / widget.stringCount;
    final rows = List.generate(widget.stringCount, (i) => i);
    for (final row in y > _lastY ? rows : rows.reversed) {
      final c = (row + 0.5) * rowHeight;
      if ((_lastY < c && y >= c) || (_lastY > c && y <= c))
        // Wiersz 0 jest rysowany u góry i jest ostatnią struną akordu.
        onStrummed(widget.stringCount - 1 - row, velocity);
    }
    _lastY = y;
    _lastTime = e.timeStamp;
  }

  void _up(PointerEvent e) {
    if (e.pointer == _pointer) _pointer = null;
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: _down,
    onPointerMove: _move,
    onPointerUp: _up,
    onPointerCancel: _up,
    child: widget.child,
  );
}
