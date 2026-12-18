import 'package:flutter/widgets.dart';

import '../settings.dart';

/// Ikonka widoku chwytów [view] w stylu ikon Material Design Icons (siatka
/// 24×24, pełne kształty, kreski grubości 2, margines 3): kreski tekstu
/// i kropki chwytów — nad tekstem albo w kolumnie obok. Kolor i rozmiar jak
/// [Icon] — z [IconTheme], o ile nie podane.
class ChordsViewIcon extends StatelessWidget{

  final ChordsView view;
  final double? size;
  final Color? color;

  const ChordsViewIcon(this.view, {this.size, this.color, super.key});

  @override
  Widget build(BuildContext context){
    final IconThemeData theme = IconTheme.of(context);
    final double size = this.size ?? theme.size ?? 24;
    final Color color = (this.color ?? theme.color ?? const Color(0xFF000000));
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _ChordsViewIconPainter(view, color.withValues(alpha: color.a*(theme.opacity ?? 1)))),
    );
  }

}

class _ChordsViewIconPainter extends CustomPainter{

  /// Promień kropki chwytu — jak kropki w `dots-vertical`.
  static const double _dot = 2;

  final ChordsView view;
  final Color color;

  const _ChordsViewIconPainter(this.view, this.color);

  static Path _path(ChordsView view){
    final Path path = Path();
    void line(double left, double right, double top) => path.addRect(Rect.fromLTRB(left, top, right, top + 2));
    void chord(double x, double y) => path.addOval(Rect.fromCircle(center: Offset(x, y), radius: _dot));
    switch(view){
      case ChordsView.inline:
        // Dwie linie tekstu, nad każdą chwyty przy sylabach.
        chord(5, 5); chord(13, 5);
        line(3, 21, 9);
        chord(11, 15); chord(19, 15);
        line(3, 21, 19);
      case ChordsView.column:
        // Trzy linie tekstu, chwyty w kolumnie po prawej (jak `dots-vertical`).
        line(3, 14, 5); chord(19, 6);
        line(3, 11, 11); chord(19, 12);
        line(3, 14, 17); chord(19, 18);
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size){
    canvas.scale(size.width/24, size.height/24);
    canvas.drawPath(_path(view), Paint()..color = color..isAntiAlias = true);
  }

  @override
  bool shouldRepaint(_ChordsViewIconPainter old) => old.view != view || old.color != color;

}
