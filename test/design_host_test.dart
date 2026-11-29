import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
// Verify the Cupertino types used by existing SDK consumers.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' as sdk_cupertino;
// Verify the Material types used by existing SDK consumers.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as sdk_material;
import 'package:flutter/widgets.dart';
import 'package:flutter_declarative_popups/flutter_declarative_popups.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as material;

enum _Host { sdk, standalone }

const _homeKey = ValueKey('home');
const _popupKey = ValueKey('popup');
const _dialogBarrier = Color(0x77334455);
const _sheetBarrier = Color(0x88556677);
const _home = SizedBox(key: _homeKey);
Widget _body(BuildContext context) =>
    const SizedBox(key: _popupKey, height: 80);
Widget _rawBody(
  BuildContext context,
  Animation<double> _,
  Animation<double> _,
) => _body(context);

void main() {
  for (final host in _Host.values) {
    for (final usePageFactory in [true, false]) {
      final entry = usePageFactory
          ? 'context page factory'
          : 'navigator builder';
      testWidgets(
        '${host.name} Material dialog uses its local theme and label via $entry',
        (tester) async {
          await tester.pumpWidget(_materialApp(host, _home));
          await tester.pumpAndSettle();
          final context = tester.element(find.byKey(_homeKey));
          final label = host == _Host.sdk
              ? sdk_material.MaterialLocalizations.of(context)
                    .modalBarrierDismissLabel
              : material.MaterialLocalizations.of(context)
                    .modalBarrierDismissLabel;
          final navigator = Navigator.of(context);
          final result = usePageFactory
              ? navigator.pushDialogPage(
                  context.createDialogPage<int>(builder: _body),
                )
              : navigator.showDeclarativeDialog<int>(builder: _body);

          await tester.pumpAndSettle();
          final route = _popupRoute(tester);
          expect(
            route,
            host == _Host.sdk
                ? isA<sdk_material.DialogRoute<int>>()
                : isA<material.DialogRoute<int>>(),
          );
          expect(route.barrierColor, _dialogBarrier);
          expect(route.barrierLabel, label);
          await _popWithResult(tester, result);
        },
      );

      testWidgets(
        '${host.name} Material sheet uses localized barrier semantics via $entry',
        (tester) async {
          await tester.pumpWidget(_materialApp(host, _home));
          await tester.pumpAndSettle();
          final context = tester.element(find.byKey(_homeKey));
          final (label, hint) = host == _Host.sdk
              ? _sdkSheetLabels(sdk_material.MaterialLocalizations.of(context))
              : _standaloneSheetLabels(
                  material.MaterialLocalizations.of(context),
                );
          final navigator = Navigator.of(context);
          final result = usePageFactory
              ? navigator.pushModalBottomSheetPage(
                  context.createModalBottomSheetPage<int>(builder: _body),
                )
              : navigator.showDeclarativeModalBottomSheet<int>(builder: _body);

          await tester.pumpAndSettle();
          final route = _popupRoute(tester);
          expect(
            route,
            host == _Host.sdk
                ? isA<sdk_material.ModalBottomSheetRoute<int>>()
                : isA<material.ModalBottomSheetRoute<int>>(),
          );
          expect(route.barrierColor, _sheetBarrier);
          expect(route.barrierLabel, label);
          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is ModalBarrier &&
                  widget.semanticsLabel == label &&
                  widget.semanticsOnTapHint == hint,
            ),
            findsOneWidget,
          );
          await _popWithResult(tester, result);
        },
      );
    }

    testWidgets('${host.name} Material app can present a raw dialog', (
      tester,
    ) async {
      await tester.pumpWidget(_materialApp(host, _home));
      await tester.pumpAndSettle();
      final context = tester.element(find.byKey(_homeKey));
      final result = Navigator.of(context).pushRawDialogPage(
        context.createRawDialogPage<int>(
          pageBuilder: _rawBody,
          barrierLabel: 'Close',
        ),
      );
      await tester.pumpAndSettle();
      expect(_popupRoute(tester), isA<RawDialogRoute<int>>());
      await _popWithResult(tester, result);
    });

    for (final isDialog in [true, false]) {
      final kind = isDialog ? 'dialog' : 'modal popup';
      testWidgets(
        '${host.name} Cupertino $kind uses its native route and dark barrier',
        (tester) async {
          await tester.pumpWidget(_cupertinoApp(host, _home));
          await tester.pumpAndSettle();
          final context = tester.element(find.byKey(_homeKey));
          final dismiss = host == _Host.sdk
              ? sdk_cupertino.CupertinoLocalizations.of(context)
                    .modalBarrierDismissLabel
              : cupertino.CupertinoLocalizations.of(context)
                    .modalBarrierDismissLabel;
          final darkBarrier = host == _Host.sdk
              ? sdk_cupertino.CupertinoDynamicColor.resolve(
                  sdk_cupertino.kCupertinoModalBarrierColor,
                  context,
                )
              : cupertino.CupertinoDynamicColor.resolve(
                  cupertino.kCupertinoModalBarrierColor,
                  context,
                );
          final navigator = Navigator.of(context);
          final result = isDialog
              ? navigator.showDeclarativeCupertinoDialog<int>(builder: _body)
              : navigator.pushCupertinoModalPopup<int>(builder: _body);
          await tester.pumpAndSettle();

          final route = _popupRoute(tester);
          if (isDialog) {
            expect(
              route,
              host == _Host.sdk
                  ? isA<sdk_cupertino.CupertinoDialogRoute<int>>()
                  : isA<cupertino.CupertinoDialogRoute<int>>(),
            );
            expect(route.barrierLabel, dismiss);
          } else {
            expect(
              route,
              host == _Host.sdk
                  ? isA<sdk_cupertino.CupertinoModalPopupRoute<int>>()
                  : isA<cupertino.CupertinoModalPopupRoute<int>>(),
            );
            expect(route.barrierLabel, 'Dismiss');
          }
          expect(route.barrierColor!.toARGB32(), darkBarrier.toARGB32());
          await _popWithResult(tester, result);
        },
      );
    }

    testWidgets(
      '${host.name} Cupertino recognizes a sheet around its nested navigator',
      (tester) async {
        await tester.pumpWidget(_cupertinoApp(host, _home));
        await tester.pumpAndSettle();
        final context = tester.element(find.byKey(_homeKey));
        final nestedKey = GlobalKey<NavigatorState>();
        final result = Navigator.of(context).pushCupertinoSheetPage(
          context.createCupertinoSheetPage<int>(
            builder: _body,
            useNestedNavigation: true,
            nestedNavigatorKey: nestedKey,
          ),
        );
        await tester.pumpAndSettle();

        final sheet = ModalRoute.of<int>(nestedKey.currentContext!);
        final content = tester.element(find.byKey(_popupKey));
        final inner = ModalRoute.of<void>(content);
        if (host == _Host.sdk) {
          expect(sheet, isA<sdk_cupertino.CupertinoSheetRoute<int>>());
          expect(inner, isA<sdk_cupertino.CupertinoPageRoute<void>>());
          expect(
            sdk_cupertino.CupertinoSheetRoute.hasParentSheet(content),
            isTrue,
          );
        } else {
          expect(sheet, isA<cupertino.CupertinoSheetRoute<int>>());
          expect(inner, isA<cupertino.CupertinoPageRoute<void>>());
          expect(cupertino.CupertinoSheetRoute.hasParentSheet(content), isTrue);
        }
        await _popWithResult(tester, result);
      },
    );

    testWidgets(
      '${host.name} resolves both color types after switching to dark mode',
      (tester) async {
        const light = Color(0xff112233);
        const dark = Color(0xff667788);
        const sdkColor = sdk_cupertino.CupertinoDynamicColor.withBrightness(
          color: light,
          darkColor: dark,
        );
        const standaloneColor = cupertino.CupertinoDynamicColor.withBrightness(
          color: light,
          darkColor: dark,
        );
        Future<int?> open(Color color) {
          final context = tester.element(find.byKey(_homeKey));
          final page = context.createCupertinoModalPopupPage<int>(
            builder: _body,
            barrierColor: color,
          );
          return Navigator.of(context).pushCupertinoModalPopupPage(page);
        }

        await tester.pumpWidget(
          _cupertinoApp(host, _home, brightness: Brightness.light),
        );
        await tester.pumpAndSettle();
        final initial = open(standaloneColor);
        await tester.pumpAndSettle();
        final original = _popupRoute(tester);
        expect(original.barrierColor!.toARGB32(), light.toARGB32());

        await tester.pumpWidget(
          _cupertinoApp(host, _home, brightness: Brightness.dark),
        );
        await tester.pumpAndSettle();
        expect(_popupRoute(tester), same(original));
        expect(original.barrierColor!.toARGB32(), light.toARGB32());
        await _popWithResult(tester, initial);

        for (final color in const <Color>[sdkColor, standaloneColor]) {
          final result = open(color);
          await tester.pumpAndSettle();
          expect(_popupRoute(tester).barrierColor!.toARGB32(), dark.toARGB32());
          await _popWithResult(tester, result);
        }
      },
    );
  }

  testWidgets(
    'installing both delegate families preserves the existing SDK routes',
    (tester) async {
      await tester.pumpWidget(
        sdk_material.MaterialApp(
          localizationsDelegates: const [
            material.DefaultMaterialLocalizations.delegate,
            cupertino.DefaultCupertinoLocalizations.delegate,
            sdk_material.DefaultMaterialLocalizations.delegate,
            sdk_cupertino.DefaultCupertinoLocalizations.delegate,
          ],
          theme: sdk_material.ThemeData(
            dialogTheme: const sdk_material.DialogThemeData(
              barrierColor: _dialogBarrier,
            ),
          ),
          home: _home,
        ),
      );
      final context = tester.element(find.byKey(_homeKey));
      final navigator = Navigator.of(context);
      final dismiss = sdk_cupertino.CupertinoLocalizations.of(context)
          .modalBarrierDismissLabel;
      final dialog = navigator.showDeclarativeDialog<int>(builder: _body);
      await tester.pumpAndSettle();
      final route = _popupRoute(tester);
      expect(route, isA<sdk_material.DialogRoute<int>>());
      expect(route.barrierColor, _dialogBarrier);
      await _popWithResult(tester, dialog);

      final sheet = navigator.showCupertinoSheet<int>(
        builder: _body,
        onBarrierTap: () {},
      );
      await tester.pumpAndSettle();
      final sheetContext = tester.element(find.byKey(_popupKey));
      expect(
        _popupRoute(tester),
        isA<sdk_cupertino.CupertinoSheetRoute<int>>(),
      );
      expect(_popupRoute(tester).barrierLabel, dismiss);
      expect(
        sdk_cupertino.CupertinoSheetRoute.hasParentSheet(sheetContext),
        isTrue,
      );
      await _popWithResult(tester, sheet);
    },
  );

  testWidgets(
    'a bare WidgetsApp can still present an SDK Cupertino modal popup',
    (tester) async {
      await tester.pumpWidget(
        WidgetsApp(
          color: const Color(0xff000000),
          pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
            settings: settings,
            pageBuilder: (context, _, _) => builder(context),
          ),
          home: _home,
        ),
      );
      final context = tester.element(find.byKey(_homeKey));
      final result = Navigator.of(context)
          .pushCupertinoModalPopup<int>(builder: _body, barrierColor: null);
      await tester.pumpAndSettle();
      final route = _popupRoute(tester);
      expect(route, isA<sdk_cupertino.CupertinoModalPopupRoute<int>>());
      expect(route.barrierColor, isNull);
      await _popWithResult(tester, result);
    },
  );

  test('Cupertino popup page keeps the SDK barrier color as its default', () {
    const page = CupertinoModalPopupPage<int>(builder: _body);
    expect(page.barrierColor, same(sdk_cupertino.kCupertinoModalBarrierColor));
  });

  for (final usePopScope in [false, true]) {
    final guard = usePopScope ? 'PopScope' : 'Page.canPop';
    testWidgets(
      'standalone Material sheet respects $guard near minimum extent',
      (tester) async {
        await tester.pumpWidget(_materialApp(_Host.standalone, _home));
        await tester.pumpAndSettle();
        final navigator = Navigator.of(tester.element(find.byKey(_homeKey)));
        final controller = DraggableScrollableController();
        addTearDown(controller.dispose);
        final result = navigator.showDeclarativeModalBottomSheet<int>(
          canPop: usePopScope,
          isScrollControlled: true,
          builder: (_) => PopScope<int>(
            canPop: !usePopScope,
            child: DraggableScrollableSheet(
              controller: controller,
              minChildSize: 0.2,
              builder: (_, scrollController) => ListView(
                controller: scrollController,
                children: const [material.TextField(key: _popupKey)],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(_popupKey), 'Unsaved draft');
        controller.jumpTo(0.20000000001);
        await tester.pumpAndSettle();
        expect(find.text('Unsaved draft'), findsOneWidget);
        controller.jumpTo(0.2);
        await tester.pumpAndSettle();
        expect(find.text('Unsaved draft'), findsOneWidget);
        navigator.pop(42);
        await tester.pumpAndSettle();
        expect(await result, 42);
      },
    );
  }

  for (final isCupertino in [true, false]) {
    final style = isCupertino ? 'Cupertino' : 'Material';
    testWidgets(
      'standalone $style sheet updates its pop guard and retains content state',
      (tester) async {
        final pops = <(bool, int?)>[];
        Page<int> sheet({required bool canPop}) {
          Widget body(BuildContext context) => StatefulBuilder(
            key: _popupKey,
            builder: (_, _) => Text(canPop ? 'Ready' : 'Editing'),
          );
          void onPop(bool didPop, int? result) => pops.add((didPop, result));
          return isCupertino
              ? CupertinoSheetPage<int>(
                  key: const ValueKey('sheet'),
                  builder: body,
                  canPop: canPop,
                  onPopInvoked: onPop,
                )
              : ModalBottomSheetPage<int>(
                  key: const ValueKey('sheet'),
                  builder: body,
                  canPop: canPop,
                  onPopInvoked: onPop,
                );
        }

        final page = ValueNotifier<Page<int>?>(sheet(canPop: false));
        addTearDown(page.dispose);
        final home = ValueListenableBuilder<Page<int>?>(
          valueListenable: page,
          builder: (_, current, _) => Navigator(
            pages: [
              if (isCupertino)
                const cupertino.CupertinoPage<void>(child: _home)
              else
                const material.MaterialPage<void>(child: _home),
              ?current,
            ],
            onDidRemovePage: (removed) {
              if (removed == page.value) {
                page.value = null;
              }
            },
          ),
        );
        await tester.pumpWidget(
          isCupertino
              ? _cupertinoApp(_Host.standalone, home)
              : _materialApp(_Host.standalone, home),
        );
        await tester.pumpAndSettle();

        final route = _popupRoute(tester);
        final state = tester.state(find.byKey(_popupKey));
        bool dragEnabled() => isCupertino
            ? (route as cupertino.CupertinoSheetRoute<int>).enableDrag
            : (route as material.ModalBottomSheetRoute<int>).enableDrag;
        expect(find.text('Editing'), findsOneWidget);
        expect(dragEnabled(), isFalse);
        await route.navigator!.maybePop<int>(1);
        await tester.pumpAndSettle();
        expect(pops, [(false, 1)]);

        page.value = sheet(canPop: true);
        await tester.pumpAndSettle();
        expect(find.text('Ready'), findsOneWidget);
        expect(_popupRoute(tester), same(route));
        expect(tester.state(find.byKey(_popupKey)), same(state));
        expect(dragEnabled(), isTrue);
        await route.navigator!.maybePop<int>(2);
        await tester.pumpAndSettle();
        expect(await route.popped, 2);
        expect(pops, [(false, 1), (true, 2)]);
        expect(find.byKey(_popupKey), findsNothing);
      },
    );
  }

  testWidgets(
    'a page subclass can override createRoute with a different Route<int>',
    (tester) async {
      await tester.pumpWidget(_materialApp(_Host.standalone, _home));
      await tester.pumpAndSettle();
      final context = tester.element(find.byKey(_homeKey));
      final result = Navigator.of(context)
          .pushDialogPage(const _CustomDialogPage());
      await tester.pumpAndSettle();
      expect(_popupRoute(tester), isA<PageRouteBuilder<int>>());
      await _popWithResult(tester, result);
    },
  );
}

class _CustomDialogPage extends DialogPage<int> {
  const _CustomDialogPage() : super(builder: _body);

  @override
  Route<int> createRoute(BuildContext context) =>
      PageRouteBuilder<int>(settings: this, pageBuilder: _rawBody);
}

(String, String) _sdkSheetLabels(sdk_material.MaterialLocalizations labels) =>
    (labels.scrimLabel, labels.scrimOnTapHint(labels.bottomSheetLabel));

(String, String) _standaloneSheetLabels(
  material.MaterialLocalizations labels,
) => (labels.scrimLabel, labels.scrimOnTapHint(labels.bottomSheetLabel));

ModalRoute<int> _popupRoute(WidgetTester tester) =>
    ModalRoute.of<int>(tester.element(find.byKey(_popupKey)))!;

Future<void> _popWithResult(WidgetTester tester, Future<int?> result) async {
  final context = tester.element(find.byKey(_popupKey));
  Navigator.of(context, rootNavigator: true).pop<int>(42);
  await tester.pumpAndSettle();
  expect(await result, 42);
  expect(find.byKey(_popupKey), findsNothing);
}

Widget _materialApp(_Host host, Widget home) {
  if (host == _Host.sdk) {
    return sdk_material.MaterialApp(
      theme: sdk_material.ThemeData(
        bottomSheetTheme: const sdk_material.BottomSheetThemeData(
          modalBarrierColor: _sheetBarrier,
        ),
      ),
      builder: (_, child) => sdk_material.DialogTheme(
        data: const sdk_material.DialogThemeData(barrierColor: _dialogBarrier),
        child: child,
      ),
      home: home,
    );
  }
  return material.MaterialApp(
    locale: const Locale('fr'),
    supportedLocales: const [Locale('fr')],
    localizationsDelegates: material.GlobalMaterialLocalizations.delegates,
    theme: material.ThemeData(
      bottomSheetTheme: const material.BottomSheetThemeData(
        modalBarrierColor: _sheetBarrier,
      ),
    ),
    builder: (_, child) => material.DialogTheme(
      data: const material.DialogThemeData(barrierColor: _dialogBarrier),
      child: child,
    ),
    home: home,
  );
}

Widget _cupertinoApp(
  _Host host,
  Widget home, {
  Brightness brightness = Brightness.dark,
}) => host == _Host.sdk
    ? sdk_cupertino.CupertinoApp(
        theme: sdk_cupertino.CupertinoThemeData(brightness: brightness),
        home: home,
      )
    : cupertino.CupertinoApp(
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr')],
        localizationsDelegates:
            cupertino.GlobalCupertinoLocalizations.delegates,
        theme: cupertino.CupertinoThemeData(brightness: brightness),
        home: home,
      );
