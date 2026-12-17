import 'dart:typed_data';

import 'package:flutter/material.dart' hide DialogRoute;
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:harcapp_core/comm_classes/app_navigator.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_bar.dart';
import 'package:harcapp_core/comm_widgets/app_toast.dart';
import 'package:harcapp_core/comm_widgets/dialog/base.dart';
import 'package:harcapp_core/comm_widgets/save_pdf.dart';
import 'package:harcapp_core/comm_widgets/simple_button.dart';
import 'package:harcapp_core/values/dimen.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';

typedef SavePdfDataBuilder = Future<({Uint8List bytes, String filename})> Function();

/// Błąd z [SavePdfDialogContent.generatePdf] z komunikatem dla użytkownika —
/// pokazywanym zamiast ogólnego „Wystąpił błąd”.
class SavePdfError implements Exception{

  final String message;

  const SavePdfError(this.message);

  @override
  String toString() => 'SavePdfError: $message';

}

class SavePdfDialogContent extends StatefulWidget {

  final SavePdfDataBuilder generatePdf;
  final Widget? topWidget;
  final bool buttonEnabled;
  final bool Function()? isStillMounted;
  final bool topWidgetExpands;
  final IconData? icon;
  final VoidCallback? onPdfSaved;

  const SavePdfDialogContent({
    super.key,
    required this.generatePdf,
    this.topWidget,
    this.buttonEnabled = true,
    this.isStillMounted,
    this.topWidgetExpands = false,
    this.icon,
    this.onPdfSaved,
  });

  @override
  State<SavePdfDialogContent> createState() => _SavePdfDialogContentState();
}

class _SavePdfDialogContentState extends State<SavePdfDialogContent> {

  bool _busy = false;

  bool get _stillMounted => widget.isStillMounted?.call() ?? mounted;

  Future<void> _onTap() async {
    setState(() => _busy = true);

    ({Uint8List bytes, String filename}) data;
    try {
      data = await widget.generatePdf();
    } catch (e) {
      if(!_stillMounted) return;
      setState(() => _busy = false);
      showAppToast(context, text: e is SavePdfError? e.message: 'Wystąpił błąd');
      await popPage(context);
      return;
    }

    if(!_stillMounted) return;

    bool ok;
    try {
      ok = await savePdf(bytes: data.bytes, filename: data.filename);
    } catch (_) {
      ok = false;
    }

    if(!_stillMounted) return;
    if(!ok)
      showAppToast(context, text: 'Nie udało się zapisać pliku');
    await popPage(context);
    if (ok) widget.onPdfSaved?.call();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.buttonEnabled && !_busy;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [

        if(widget.topWidget != null && widget.topWidgetExpands)
          Flexible(child: Padding(
            padding: const EdgeInsets.all(Dimen.sideMarg),
            child: widget.topWidget!,
          )),

        if(widget.topWidget != null && !widget.topWidgetExpands)
          Flexible(child: SingleChildScrollView(
            padding: const EdgeInsets.all(Dimen.sideMarg),
            child: widget.topWidget!,
          )),

        SimpleButton.from(
          context: context,
          iconWidget: _busy
              ? SpinKitChasingDots(color: textDisab_(context), size: Dimen.iconSize)
              : null,
          icon: _busy ? null : (widget.icon ?? MdiIcons.printer),
          text: _busy ? 'Przygotowywanie pliku PDF...' : 'Pobierz PDF',
          color: cardEnab_(context),
          textColor: enabled ? iconEnab_(context) : iconDisab_(context),
          margin: EdgeInsets.zero,
          radius: 0,
          onTap: enabled ? _onTap : null,
        ),
      ],
    );
  }
}

Future<void> showSavePdfDialog({
  required BuildContext context,
  String title = 'Właściwości pliku PDF',
  required Widget child,
  double maxWidth = 500,
}) => openBaseDialog(
    context: context,
    maxWidth: maxWidth,
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppBarX(title: title, primary: false),
        Flexible(child: child),
      ],
    ),
);
