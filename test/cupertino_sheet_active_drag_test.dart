import 'dart:async';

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
        var useClampingPhysics = false;
        CupertinoSheetPage<void> sheet(bool canPop) => CupertinoSheetPage<void>(
          key: const ValueKey('sheet'),
          canPop: canPop,
          scrollableBuilder: (_, controller) => ValueListenableBuilder<bool>(
            valueListenable: scopeAllowsPop,
            builder: (_, value, _) => PopScope<void>(
              canPop: value,
              child: Column(
                children: [
                  GestureDetector(
                    key: const ValueKey('stationary button'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () {},
                    child: const SizedBox(
                      height: 50,
                      width: 160,
                      child: Text('Action'),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      key: listKey,
                      controller: controller,
                      physics: useClampingPhysics
                          ? const ClampingScrollPhysics(
                              parent: AlwaysScrollableScrollPhysics(),
                            )
                          : const BouncingScrollPhysics(
                              parent: AlwaysScrollableScrollPhysics(),
                            ),
                      itemCount: 50,
                      itemExtent: 40,
                      itemBuilder: (_, index) => Text('Item $index'),
                    ),
                  ),
                ],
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
          // PopScope refreshes the owning route after the first frame.
          await tester.pump();
          await tester.pump();
        }

        // Neither an old fling nor animateTo admits the next finger, even if
        // another contact is stationary on the sheet.
        final position = tester.widget<ListView>(list).controller!.position;
        position.jumpTo(200);
        await tester.pumpAndSettle();
        final stationary = await tester.startGesture(
          useScope
              ? bounds.bottomCenter - const Offset(0, 40)
              : tester.getCenter(
                  find.byKey(const ValueKey('stationary button')),
                ),
          pointer: 30,
        );
        if (useScope) {
          unawaited(
            position.animateTo(
              100,
              duration: const Duration(seconds: 2),
              curve: Curves.linear,
            ),
          );
        } else {
          await tester.flingFrom(
            start,
            const Offset(0, 105),
            1300,
            pointer: 31,
          );
        }
        await tester.pump(const Duration(milliseconds: 8));
        expect(position.isScrollingNotifier.value, isTrue);
        await allowPop(false);
        expect(route.popDisposition, RoutePopDisposition.doNotPop);
        final second = await tester.startGesture(start, pointer: 32);
        await second.moveBy(const Offset(0, 35));
        await second.moveBy(longDrag);
        await second.moveBy(longDrag);
        await second.up();
        await stationary.up();
        await tester.pumpAndSettle();
        expect(list, findsOneWidget);
        expect(route.animation!.value, 1);
        expect(navigator.userGestureInProgress, isFalse);
        await allowPop(true);
        tester.widget<ListView>(list).controller!.jumpTo(0);
        await tester.pumpAndSettle();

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
        final guardedController = tester.widget<ListView>(list).controller!;
        final originalPosition = guardedController.position;
        expect(originalPosition.isScrollingNotifier.value, isTrue);
        useClampingPhysics = true;
        await allowPop(true);
        expect(
          tester.widget<ListView>(list).controller,
          same(guardedController),
        );
        expect(guardedController.position, isNot(same(originalPosition)));
        expect(guardedController.position.isScrollingNotifier.value, isTrue);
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
