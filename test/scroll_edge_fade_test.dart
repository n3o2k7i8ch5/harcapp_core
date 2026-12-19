import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_widgets/scroll_edge_fade.dart';

Widget row(double content) => MaterialApp(
  home: Center(
    child: SizedBox(
      width: 100,
      height: 40,
      child: ScrollEdgeFade(
        color: Colors.white,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(width: content, height: 40),
        ),
      ),
    ),
  ),
);

/// The fades, left then right, by how visible they are.
List<double> fades(WidgetTester tester) => [
  for (final o in tester.widgetList<AnimatedOpacity>(
    find.byType(AnimatedOpacity),
  ))
    o.opacity,
];

void main() {
  testWidgets('only the side with more to scroll to fades', (tester) async {
    await tester.pumpWidget(row(300));
    await tester.pumpAndSettle();
    expect(fades(tester), [0, 1]);

    await tester.drag(find.byType(SingleChildScrollView), const Offset(-60, 0));
    await tester.pumpAndSettle();
    expect(fades(tester), [1, 1]);

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();
    expect(fades(tester), [1, 0]);
  });

  testWidgets('nothing fades when everything fits', (tester) async {
    await tester.pumpWidget(row(60));
    await tester.pumpAndSettle();
    expect(fades(tester), [0, 0]);
  });

  Widget wrapped(Widget scrollable) => MaterialApp(
    home: Center(
      child: SizedBox(
        width: 100,
        height: 100,
        child: ScrollEdgeFade(
          color: Colors.white,
          axis: Axis.vertical,
          child: scrollable,
        ),
      ),
    ),
  );

  testWidgets('a vertical view fades at the top and bottom', (tester) async {
    await tester.pumpWidget(
      wrapped(SingleChildScrollView(child: SizedBox(width: 100, height: 300))),
    );
    await tester.pumpAndSettle();
    expect(fades(tester), [0, 1]);

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();
    expect(fades(tester), [1, 0]);
  });

  testWidgets('a reversed view fades on the side its content lies', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapped(
        SingleChildScrollView(
          reverse: true,
          child: SizedBox(width: 100, height: 300),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // It starts at the bottom: the rest is above.
    expect(fades(tester), [1, 0]);
  });

  testWidgets('content that grows later starts to fade', (tester) async {
    Widget grown(double h) =>
        wrapped(SingleChildScrollView(child: SizedBox(width: 100, height: h)));
    await tester.pumpWidget(grown(60));
    await tester.pumpAndSettle();
    expect(fades(tester), [0, 0]);

    await tester.pumpWidget(grown(400));
    await tester.pumpAndSettle();
    expect(fades(tester), [0, 1]);
  });

  testWidgets('a scrollable inside the scrollable does not count', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapped(
        SingleChildScrollView(
          child: SizedBox(
            height: 60,
            child: SingleChildScrollView(
              child: SizedBox(width: 100, height: 500),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // The outer one fits; only the inner one has more.
    expect(fades(tester), [0, 0]);
  });

  testWidgets('without a colour the content itself fades, nothing over it', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 100,
            height: 40,
            child: ScrollEdgeFade.content(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(width: 300, height: 40),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ShaderMask), findsOneWidget);
    expect(find.byType(DecoratedBox), findsNothing);

    // Everything fits: no mask.
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 100,
            height: 40,
            child: ScrollEdgeFade.content(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(width: 60, height: 40),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ShaderMask), findsNothing);
  });

  testWidgets('the content keeps its scroll offset when the mask comes', (
    tester,
  ) async {
    final ScrollController controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 100,
            height: 40,
            child: ScrollEdgeFade.content(
              child: SingleChildScrollView(
                controller: controller,
                scrollDirection: Axis.horizontal,
                child: SizedBox(width: 300, height: 40),
              ),
            ),
          ),
        ),
      ),
    );
    // Scrolled before the mask comes, a frame after the first one.
    expect(find.byType(ShaderMask), findsNothing);
    controller.jumpTo(50);
    await tester.pumpAndSettle();
    expect(find.byType(ShaderMask), findsOneWidget);
    expect(controller.offset, 50);
  });
}
