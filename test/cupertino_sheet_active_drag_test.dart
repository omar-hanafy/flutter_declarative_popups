import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
// Exercise the SDK's native Cupertino sheet alongside the standalone family.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' as sdk;
import 'package:flutter/widgets.dart';
import 'package:flutter_declarative_popups/flutter_declarative_popups.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final useSdk in [true, false]) {
    for (final useScope in [false, true]) {
      final host = useSdk ? 'SDK' : 'standalone';
      final guard = useScope ? 'PopScope' : 'Page.canPop';
      testWidgets('$host scroll-linked sheet applies $guard to the next drag', (
        tester,
      ) async {
        final scopeAllowsPop = ValueNotifier(true);
        addTearDown(scopeAllowsPop.dispose);
        const listKey = ValueKey('scroll-linked content');
        CupertinoSheetPage<void> sheet(bool canPop) => CupertinoSheetPage<void>(
          key: const ValueKey('sheet'),
          canPop: canPop,
          scrollableBuilder: (_, controller) => ValueListenableBuilder<bool>(
            valueListenable: scopeAllowsPop,
            builder: (_, value, _) => PopScope<void>(
              canPop: value,
              child: ListView.builder(
                key: listKey,
                controller: controller,
                itemCount: 50,
                itemExtent: 40,
                itemBuilder: (_, index) => Text('Item $index'),
              ),
            ),
          ),
        );
        final pages = ValueNotifier<Page<void>?>(sheet(true));
        addTearDown(pages.dispose);
        final home = ValueListenableBuilder<Page<void>?>(
          valueListenable: pages,
          builder: (_, page, _) => Navigator(
            pages: [
              if (useSdk)
                const sdk.CupertinoPage<void>(child: SizedBox.expand())
              else
                const cupertino.CupertinoPage<void>(child: SizedBox.expand()),
              ?page,
            ],
            onDidRemovePage: (page) {
              if (page is CupertinoSheetPage<void>) {
                pages.value = null;
              }
            },
          ),
        );
        await tester.pumpWidget(
          useSdk
              ? sdk.CupertinoApp(home: home)
              : cupertino.CupertinoApp(home: home),
        );
        await tester.pumpAndSettle();
        final list = find.byKey(listKey);
        final route = ModalRoute.of(tester.element(list))!;
        final navigator = Navigator.of(tester.element(list));
        final bounds = tester.getRect(list);
        final start = bounds.topCenter + const Offset(0, 40);
        final longDrag = Offset(0, bounds.height * 0.7);
        Future<void> allowPop(bool allowed) async {
          if (useScope) {
            scopeAllowsPop.value = allowed;
          } else {
            pages.value = sheet(allowed);
          }
          await tester.pumpAndSettle();
        }

        final gesture = await tester.startGesture(start);
        await gesture.moveBy(const Offset(0, 30));
        await gesture.moveBy(const Offset(0, 30));
        await tester.pump();
        expect(navigator.userGestureInProgress, isTrue);
        expect(route.animation!.value, inExclusiveRange(0.5, 1));
        await allowPop(false);
        expect(route.popDisposition, RoutePopDisposition.doNotPop);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(route.animation!.value, 1);
        expect(navigator.userGestureInProgress, isFalse);
        expect(tester.getTopLeft(list), bounds.topLeft);

        await tester.timedDragFrom(
          start,
          longDrag,
          const Duration(milliseconds: 500),
        );
        await tester.pumpAndSettle();
        expect(list, findsOneWidget);
        expect(route.animation!.value, 1);

        final blocked = await tester.startGesture(start);
        await blocked.moveBy(const Offset(0, 40));
        await tester.pump();
        await allowPop(true);
        await blocked.moveBy(longDrag);
        await blocked.up();
        await tester.pumpAndSettle();
        expect(list, findsOneWidget);
        expect(route.animation!.value, 1);

        await tester.timedDragFrom(
          start,
          longDrag,
          const Duration(milliseconds: 500),
        );
        await tester.pumpAndSettle();
        expect(list, findsNothing);
        expect(pages.value, isNull);
        expect(navigator.userGestureInProgress, isFalse);
      });
    }
  }
}
