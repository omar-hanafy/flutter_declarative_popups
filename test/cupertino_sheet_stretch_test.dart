import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
// Each host supplies its own sheet stretch transition.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' as sdk;
import 'package:flutter/widgets.dart';
import 'package:flutter_declarative_popups/flutter_declarative_popups.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final useSdk in [true, false]) {
    final host = useSdk ? 'SDK' : 'standalone';
    for (final gapDuringDrag in [true, false]) {
      testWidgets(
        '$host small gap remains on screen when updated ${gapDuringDrag ? 'during' : 'before'} upward drag',
        (tester) async {
          const contentKey = ValueKey('sheet');
          final gap = ValueNotifier<double?>(0.1);
          addTearDown(gap.dispose);
          final navKey = GlobalKey<NavigatorState>();
          final pages = ValueListenableBuilder<double?>(
            valueListenable: gap,
            builder: (_, value, _) => Navigator(
              key: navKey,
              pages: [
                if (useSdk)
                  const sdk.CupertinoPage<void>(child: SizedBox.expand())
                else
                  const cupertino.CupertinoPage<void>(child: SizedBox.expand()),
                if (value != null)
                  CupertinoSheetPage<void>(
                    key: contentKey,
                    topGap: value,
                    builder: (_) => FormField<bool>(
                      initialValue: false,
                      builder: (field) => GestureDetector(
                        onTap: () => field.didChange(true),
                        child: SizedBox.expand(
                          key: contentKey,
                          child: Center(
                            child: Text(field.value! ? 'Edited' : 'Edit'),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
              onDidRemovePage: (page) {
                if (page is CupertinoSheetPage<void>) {
                  gap.value = null;
                }
              },
            ),
          );
          await tester.pumpWidget(
            useSdk
                ? sdk.CupertinoApp(home: pages)
                : cupertino.CupertinoApp(home: pages),
          );
          await tester.pumpAndSettle();
          final content = find.byKey(contentKey);
          final view = tester.getRect(find.byKey(navKey));
          final element = tester.element(content);
          final route = ModalRoute.of(element);
          await tester.tap(find.text('Edit'));
          await tester.pump();
          expect(find.text('Edited'), findsOneWidget);

          // An upward drag first wins the arena, then drives the native stretch.
          Future<TestGesture> stretch() async {
            final gesture = await tester.startGesture(
              tester.getCenter(content),
            );
            await gesture.moveBy(const Offset(0, -30));
            await tester.pump();
            await gesture.moveBy(const Offset(0, -55));
            await tester.pump();
            return gesture;
          }

          final smallGap = gapDuringDrag ? 0.0 : 0.004;
          final TestGesture gesture;
          if (gapDuringDrag) {
            gesture = await stretch();
            expect(tester.getTopLeft(content).dy, lessThan(view.height * 0.1));
            gap.value = smallGap;
            await tester.pump();
          } else {
            gap.value = smallGap;
            await tester.pumpAndSettle();
            expect(
              tester.getTopLeft(content).dy,
              closeTo(view.height * smallGap, 0.01),
            );
            gesture = await stretch();
          }
          expect(tester.takeException(), isNull);
          expect(tester.getTopLeft(content).dy, closeTo(view.top, 0.01));
          expect(tester.getBottomRight(content).dy, closeTo(view.bottom, 0.01));
          expect(MediaQuery.sizeOf(element), view.size);
          await gesture.up();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(
            tester.getTopLeft(content).dy,
            closeTo(view.height * smallGap, 0.01),
          );
          expect(tester.element(content), same(element));
          expect(ModalRoute.of(element), same(route));
          expect(find.text('Edited'), findsOneWidget);

          await tester.timedDragFrom(
            tester.getTopLeft(content) + const Offset(80, 80),
            Offset(0, view.height * 0.7),
            const Duration(milliseconds: 600),
          );
          await tester.pumpAndSettle();
          expect(content, findsNothing);
        },
      );
    }
  }
}
