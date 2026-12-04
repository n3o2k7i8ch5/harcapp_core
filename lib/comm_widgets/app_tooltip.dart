import 'dart:async';

import 'package:flutter/material.dart';
import 'package:harcapp_core/values/dimen.dart';

/// The look and timing shared by every tooltip of the apps: by [AppTooltip],
/// [PassThroughTooltip] and, through [theme] in the apps' theme, the
/// tooltips built into Flutter's widgets (like [IconButton.tooltip]).
class AppTooltipStyle{

  /// How long the mouse has to rest on something before its tooltip shows.
  static const Duration waitDuration = Duration(milliseconds: 700);

  static const EdgeInsets padding = EdgeInsets.symmetric(horizontal: Dimen.defMarg*1.5, vertical: Dimen.defMarg);
  static const BoxConstraints constraints = BoxConstraints(maxWidth: 320);

  static BoxDecoration decoration(Brightness brightness) => BoxDecoration(
    color: brightness == Brightness.dark?
    Colors.grey.shade200.withValues(alpha: .95):
    Colors.grey.shade800.withValues(alpha: .95),
    borderRadius: BorderRadius.circular(8),
  );

  static TextStyle textStyle(Brightness brightness) => TextStyle(
    fontSize: Dimen.textSizeSmall,
    color: brightness == Brightness.dark?Colors.black:Colors.white,
  );

  static TooltipThemeData theme(Brightness brightness) => TooltipThemeData(
    waitDuration: waitDuration,
    decoration: decoration(brightness),
    textStyle: textStyle(brightness),
    padding: padding,
    constraints: constraints,
  );

}

/// The tooltip of the apps: use it instead of [Tooltip], so that all of them
/// look and behave the same.
class AppTooltip extends StatelessWidget{

  /// Without it, just [child].
  final String? message;
  final Widget child;

  const AppTooltip({required this.message, required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    if(message == null) return child;

    // Set here too, for an app whose theme does not carry [AppTooltipStyle.theme].
    TooltipThemeData style = AppTooltipStyle.theme(Theme.of(context).brightness);
    return Tooltip(
      message: message,
      waitDuration: style.waitDuration,
      decoration: style.decoration,
      textStyle: style.textStyle,
      padding: style.padding,
      constraints: style.constraints,
      child: child,
    );
  }

}

/// An [AppTooltip] that takes no part in hit testing: for a hint over
/// something that must still get the taps, like a highlight laid over a text
/// field ([Tooltip] would catch them). Shows on mouse hover only, under
/// [child], lined up with its start or, if [alignEnd], its end.
class PassThroughTooltip extends StatefulWidget{

  final String message;
  final bool alignEnd;
  final Widget child;

  const PassThroughTooltip({required this.message, this.alignEnd = false, required this.child, super.key});

  @override
  State<PassThroughTooltip> createState() => _PassThroughTooltipState();

}

class _PassThroughTooltipState extends State<PassThroughTooltip>{

  final LayerLink link = LayerLink();
  final OverlayPortalController portal = OverlayPortalController();
  Timer? showTimer;

  void onEnter(){
    showTimer?.cancel();
    showTimer = Timer(AppTooltipStyle.waitDuration, portal.show);
  }

  void onExit(){
    showTimer?.cancel();
    portal.hide();
  }

  @override
  void dispose() {
    showTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Alignment anchor = widget.alignEnd?Alignment.bottomRight:Alignment.bottomLeft;
    Alignment follower = widget.alignEnd?Alignment.topRight:Alignment.topLeft;

    return MouseRegion(
      hitTestBehavior: HitTestBehavior.translucent,
      opaque: false,
      onEnter: (_) => onEnter(),
      onExit: (_) => onExit(),
      child: CompositedTransformTarget(
        link: link,
        child: OverlayPortal(
          controller: portal,
          overlayChildBuilder: (context) => CompositedTransformFollower(
            link: link,
            targetAnchor: anchor,
            followerAnchor: follower,
            offset: const Offset(0, Dimen.defMarg/2),
            child: Align(
              alignment: follower,
              child: IgnorePointer(child: ConstrainedBox(
                constraints: AppTooltipStyle.constraints,
                child: Container(
                  decoration: AppTooltipStyle.decoration(Theme.of(context).brightness),
                  padding: AppTooltipStyle.padding,
                  child: Text(widget.message, style: AppTooltipStyle.textStyle(Theme.of(context).brightness)),
                ),
              )),
            ),
          ),
          child: widget.child,
        ),
      ),
    );
  }

}
