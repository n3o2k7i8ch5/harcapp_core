import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/comm_widgets/app_card.dart';
import 'package:harcapp_core/comm_widgets/separated_column.dart';
import 'package:harcapp_core/comm_widgets/simple_button.dart';
import 'package:harcapp_core/values/dimen.dart';

/// Kolumna, która przy więcej niż [collapsedCount] elementach pokazuje tylko pierwsze
/// [collapsedCount], wygasza ostatni z nich w dół i pod nim daje przycisk „Pokaż więcej”.
/// Po rozwinięciu przycisk zmienia się w „Pokaż mniej”.
class ShowMoreColumn extends StatefulWidget{

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final int collapsedCount;
  final Widget separator;

  const ShowMoreColumn({
    required this.itemCount,
    required this.itemBuilder,
    required this.collapsedCount,
    this.separator = const SizedBox(height: Dimen.defMarg),
    super.key,
  });

  @override
  State<ShowMoreColumn> createState() => _ShowMoreColumnState();

}

class _ShowMoreColumnState extends State<ShowMoreColumn>{

  bool expanded = false;

  bool get collapsible => widget.itemCount > widget.collapsedCount;

  bool get collapsed => collapsible && !expanded;

  @override
  Widget build(BuildContext context){
    final int visibleCount = collapsed ? widget.collapsedCount : widget.itemCount;

    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      alignment: Alignment.topCenter,
      child: SeparatedColumn(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        separator: widget.separator,
        children: [
          for(int i = 0; i < visibleCount; i++)
            if(collapsed && i == visibleCount - 1)
              _FadeOutDown(child: widget.itemBuilder(context, i))
            else
              widget.itemBuilder(context, i),

          if(collapsible)
            SimpleButton.from(
              context: context,
              radius: AppCard.defRadius,
              margin: EdgeInsets.zero,
              icon: expanded ? MdiIcons.chevronUp : MdiIcons.chevronDown,
              text: expanded
                  ? 'Pokaż mniej'
                  : 'Pokaż więcej (${widget.itemCount - visibleCount})',
              onTap: () => setState(() => expanded = !expanded),
            ),
        ],
      ),
    );
  }

}

/// Wygasza [child] w dół do przezroczystości, więc przechodzi w tło, jakiekolwiek ono jest.
class _FadeOutDown extends StatelessWidget{

  final Widget child;

  const _FadeOutDown({required this.child});

  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.dstIn,
    shaderCallback: (bounds) => const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Colors.black, Colors.transparent],
    ).createShader(bounds),
    child: child,
  );

}
