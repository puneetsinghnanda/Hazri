import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/features/competition/ui/comp_style.dart';

/// Owner, 2026-12-13: on a competition question the first answer sits half
/// on the navy stage, and a tap on that half did nothing. A ListView decides
/// which child a tap belongs to by layout position, so the half drawn over
/// the stage went to the stage. [StageOverlap] keeps both in one child.
void main() {
  Future<int> tapsOnFirstAnswerTop(WidgetTester tester, Widget Function(Widget stage, Widget answers) build) async {
    var taps = 0;
    final stage = Container(key: const ValueKey('stage'), height: 200, color: Colors.indigo);
    final answers = Column(children: [
      SizedBox(
        height: 60,
        child: InkWell(key: const ValueKey('a'), onTap: () => taps++, child: const Text('A')),
      ),
    ]);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: build(stage, answers))));
    final a = tester.getRect(find.byKey(const ValueKey('a')));
    await tester.tapAt(Offset(a.center.dx, a.top + 8)); // the half over the stage
    await tester.pump();
    return taps;
  }

  testWidgets('the old layout: a tap on the half over the stage is lost', (tester) async {
    final taps = await tapsOnFirstAnswerTop(
      tester,
      (stage, answers) => ListView(children: [
        stage,
        Transform.translate(offset: const Offset(0, -30), child: answers),
      ]),
    );
    expect(taps, 0, reason: 'this is the bug the owner saw');
  });

  testWidgets('StageOverlap: the whole first answer takes the tap', (tester) async {
    final taps = await tapsOnFirstAnswerTop(
      tester,
      (stage, answers) => ListView(children: [StageOverlap(overlap: 30, stage: stage, child: answers)]),
    );
    expect(taps, 1);
  });

  testWidgets('StageOverlap: the answers are drawn 30 px up over the stage', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(children: [
          StageOverlap(
            overlap: 30,
            stage: Container(key: const ValueKey('stage'), height: 200),
            child: const SizedBox(key: ValueKey('a'), height: 60),
          ),
        ]),
      ),
    ));
    final stage = tester.getRect(find.byKey(const ValueKey('stage')));
    final a = tester.getRect(find.byKey(const ValueKey('a')));
    expect(a.top, stage.bottom - 30);
  });
}
