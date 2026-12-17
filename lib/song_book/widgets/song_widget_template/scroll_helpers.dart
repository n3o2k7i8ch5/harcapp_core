part of '../song_widget_template.dart';

class _SliverPersistentHeaderDelegate extends SliverPersistentHeaderDelegate{

  final Widget? child;
  final height;

  const _SliverPersistentHeaderDelegate({this.child, this.height});

  @override
  double get maxExtent => height;// + Dimen.defMarg.toInt();

  @override
  double get minExtent => height;// + Dimen.defMarg.toInt();

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) => true;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {

    bool overlaps = shrinkOffset!=0 || overlapsContent;

    return Material(
      animationDuration: Duration.zero,
      color: overlaps?background_(context):Colors.transparent,
      child: child,
      elevation: overlaps?AppCard.bigElevation:0,
    );
  }

}

class _AlwaysAliveNode extends StatefulWidget{

  final Widget child;
  const _AlwaysAliveNode({required this.child});

  @override
  State<StatefulWidget> createState() => _AlwaysAliveNodeState();

}

class _AlwaysAliveNodeState extends State<_AlwaysAliveNode> with AutomaticKeepAliveClientMixin{

  @override
  Widget build(BuildContext context){
    super.build(context);
    return widget.child;
  }

  @override
  bool get wantKeepAlive => true;

}
