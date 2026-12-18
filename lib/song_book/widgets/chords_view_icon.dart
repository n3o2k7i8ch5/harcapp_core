import 'package:flutter/widgets.dart';

import '../settings.dart';

/// Ikonka widoku chwytów [view]: kreski tekstu z chwytami nad nimi albo
/// w kolumnie obok. Kolor i rozmiar jak [Icon] — z [IconTheme], o ile nie
/// podane.
class ChordsViewIcon extends StatelessWidget{

  final ChordsView view;
  final double? size;
  final Color? color;

  const ChordsViewIcon(this.view, {this.size, this.color, super.key});

  @override
  Widget build(BuildContext context){
    final IconThemeData theme = IconTheme.of(context);
    final double size = this.size ?? theme.size ?? 24;
    final Color color = this.color ?? theme.color ?? const Color(0xFF000000);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _ChordsViewIconPainter(view, color)),
    );
  }

}

class _ChordsViewIconPainter extends CustomPainter{

  final ChordsView view;
  final Color color;

  const _ChordsViewIconPainter(this.view, this.color);

  @override
  void paint(Canvas canvas, Size size){
    final double w = size.width;
    final double h = size.height;
    final Paint text = Paint()
      ..color = color.withValues(alpha: color.a*.45)
      ..strokeWidth = h*.09
      ..strokeCap = StrokeCap.round;
    final Paint chord = Paint()
      ..color = color
      ..strokeWidth = h*.11
      ..strokeCap = StrokeCap.round;

    if(view == ChordsView.inline){
      // Dwie linie tekstu, nad każdą dwa chwyty.
      for(final double y in const [.40, .82]){
        canvas.drawLine(Offset(w*.12, h*y), Offset(w*.88, h*y), text);
        canvas.drawLine(Offset(w*.18, h*(y - .2)), Offset(w*.30, h*(y - .2)), chord);
        canvas.drawLine(Offset(w*.58, h*(y - .2)), Offset(w*.70, h*(y - .2)), chord);
      }
    }else{
      // Cztery linie tekstu, chwyty w kolumnie po prawej.
      for(final double y in const [.2, .4, .6, .8]){
        canvas.drawLine(Offset(w*.1, h*y), Offset(w*.6, h*y), text);
        canvas.drawLine(Offset(w*.74, h*y), Offset(w*.9, h*y), chord);
      }
    }
  }

  @override
  bool shouldRepaint(_ChordsViewIconPainter old) => old.view != view || old.color != color;

}
