import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
// Both Cupertino libraries have their own native sheet transition.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' as sdk;
import 'package:flutter/widgets.dart';
import 'package:flutter_declarative_popups/flutter_declarative_popups.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final useSdk in [true, false]) {
    final host = useSdk ? 'SDK' : 'standalone';
    testWidgets(
      '$host sheet updates its visible gap without losing scroll or navigation',
      (tester) async {
        final gap = ValueNotifier<double?>(0.1);
        addTearDown(gap.dispose);
        final outerKey = GlobalKey<NavigatorState>();
        final nestedKey = GlobalKey<NavigatorState>();
        const listKey = ValueKey('sheet list');
        const detailKey = ValueKey('nested detail');
        final pages = ValueListenableBuilder<double?>(
          valueListenable: gap,
          builder: (_, value, _) => Navigator(
            key: outerKey,
            pages: [
              if (useSdk)
                const sdk.CupertinoPage<void>(child: SizedBox.expand())
              else
                const cupertino.CupertinoPage<void>(child: SizedBox.expand()),
              if (value != null)
                CupertinoSheetPage<void>(
                  key: const ValueKey('sheet'),
                  topGap: value,
                  useNestedNavigation: true,
                  nestedNavigatorKey: nestedKey,
                  scrollableBuilder: (_, controller) => ListView.builder(
                    key: listKey,
                    controller: controller,
                    itemCount: 100,
                    itemExtent: 40,
                    itemBuilder: (_, index) => Text('Item $index'),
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
        final list = find.byKey(listKey);
        final viewport = tester.getRect(find.byKey(outerKey));
        void expectGap(Finder content, double ratio) {
          final bounds = tester.getRect(content);
          expect(
            bounds.top,
            closeTo(viewport.top + viewport.height * ratio, 0.01),
          );
          expect(bounds.bottom, closeTo(viewport.bottom, 0.01));
        }

        expectGap(list, 0.1);
        await tester.drag(list, const Offset(0, -220));
        await tester.pumpAndSettle();
        final controller = tester.widget<ListView>(list).controller!;
        final position = controller.position;
        final offset = position.pixels;
        expect(offset, greaterThan(0));
        final navigator = nestedKey.currentState!;
        final sheet = ModalRoute.of(nestedKey.currentContext!);
        final initialRoute = ModalRoute.of(tester.element(list));

        gap.value = 0.2;
        await tester.pumpAndSettle();
        expectGap(list, 0.2);
        expect(ModalRoute.of(nestedKey.currentContext!), same(sheet));
        expect(nestedKey.currentState, same(navigator));
        expect(ModalRoute.of(tester.element(list)), same(initialRoute));
        expect(
          tester.widget<ListView>(list).controller!.position,
          same(position),
        );
        expect(position.pixels, closeTo(offset, 0.01));

        final detail = PageRouteBuilder<String>(
          pageBuilder: (_, _, _) => const SizedBox.expand(key: detailKey),
        );
        final result = navigator.push(detail);
        await tester.pumpAndSettle();
        gap.value = 0.15;
        await tester.pumpAndSettle();
        final top = find.byKey(detailKey);
        expectGap(top, 0.15);
        expect(ModalRoute.of(tester.element(top)), same(detail));
        navigator.pop('done');
        await tester.pumpAndSettle();
        expect(await result, 'done');
        expect(ModalRoute.of(tester.element(list)), same(initialRoute));
        expectGap(list, 0.15);

        tester.widget<ListView>(list).controller!.jumpTo(0);
        await tester.pumpAndSettle();
        await tester.timedDragFrom(
          tester.getTopLeft(list) + const Offset(50, 50),
          Offset(0, viewport.height * 0.7),
          const Duration(milliseconds: 600),
        );
        await tester.pumpAndSettle();
        expect(list, findsNothing);
        expect(gap.value, isNull);
      },
    );
  }
}
