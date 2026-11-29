// Copyright (c) 2025-2026. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_declarative_popups/src/cupertino/cupertino_host.dart';
import 'package:flutter_declarative_popups/src/utils/page_route.dart';

/// A declarative [Page] that presents the host’s native `CupertinoSheetRoute`.
///
/// The sheet uses the host's Cupertino library for stacking, nested
/// navigation, transitions and drag dismissal. It can be placed directly in
/// a [Navigator.pages] list.
///
/// Drag dismissal uses the navigator that owns the sheet route. When closing a
/// sheet in a nested navigator programmatically, use that navigator rather than
/// [CupertinoSheetRoute.popSheet], whose helper targets the root navigator.
///
/// ### Example (declarative)
/// ```dart
/// class AppRouterDelegate extends RouterDelegate<void>
///     with ChangeNotifier, PopNavigatorRouterDelegateMixin<void> {
///   bool _showSheet = false;
///   // … navigatorKey etc.
///   @override
///   Widget build(BuildContext context) {
///     return Navigator(
///       pages: [
///         MaterialPage(child: HomeScreen(onOpen: () => _showSheet = true)),
///         if (_showSheet)
///           CupertinoSheetPage(
///             builder: (_) => SheetBody(onClose: () => _showSheet = false),
///           ),
///       ],
///       onDidRemovePage: (page) {
///         if (page is CupertinoSheetPage) _showSheet = false;
///       },
///     );
///   }
/// }
/// ```
class CupertinoSheetPage<T> extends Page<T> {
  /// Creates a sheet with ordinary or scroll-linked content.
  const CupertinoSheetPage({
    this.builder,
    this.scrollableBuilder,
    // Navigation behavior
    this.useNestedNavigation = false,
    this.nestedNavigatorKey,
    // Sheet appearance
    this.backgroundColor,
    this.shape,
    this.showDragHandle = false,
    this.topGap,
    this.constraints,
    this.useSafeArea = false,
    // Sheet behavior
    this.enableDrag = true,
    this.isDismissible = true,
    this.onBarrierTap,
    // Page properties
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
    super.canPop,
    super.onPopInvoked,
  }) : assert(
         builder != null || scrollableBuilder != null,
         'Either builder or scrollableBuilder must not be null.',
       );

  /// Builds the primary content of the sheet.
  ///
  /// The builder should create the main widget tree for the sheet's content.
  /// Provide either this or [scrollableBuilder].
  final WidgetBuilder? builder;

  /// Builds scrollable sheet content using Flutter's native sheet controller.
  ///
  /// If the returned scrollable uses the provided [ScrollController], dragging
  /// downward from the top of the scrollable can dismiss the sheet.
  final ScrollableWidgetBuilder? scrollableBuilder;

  /// Whether to wrap the content in a nested [Navigator].
  ///
  /// When `true`, navigation within the sheet will be isolated from the main
  /// app navigation. This is useful for multi-step flows within a sheet.
  ///
  /// Defaults to `false`.
  final bool useNestedNavigation;

  /// Optional key for the nested navigator when [useNestedNavigation] is true.
  ///
  /// Useful for controlling the nested navigator programmatically. To gate
  /// dismissal of the sheet, use [Page.canPop] and [Page.onPopInvoked] on
  /// the page itself.
  final GlobalKey<NavigatorState>? nestedNavigatorKey;

  /// The background color of the sheet.
  ///
  /// If null, the sheet will use the default background from the current theme.
  /// Consider using [CupertinoColors] for iOS-appropriate colors.
  final Color? backgroundColor;

  /// The shape applied to the sheet when [backgroundColor] or this property
  /// is provided.
  ///
  /// If null but a [backgroundColor] is supplied, defaults to top-rounded
  /// corners (12.0 radius) to match the iOS sheet look. When both this and
  /// [backgroundColor] are null, the SDK's native sheet styling is used and
  /// no extra wrapper is inserted.
  final ShapeBorder? shape;

  /// Whether to show a drag handle at the top of the sheet.
  ///
  /// The handle is a small horizontal bar that provides a visual affordance
  /// for dragging. Common in iOS sheets.
  ///
  /// Defaults to `false`.
  final bool showDragHandle;

  /// The ratio of screen height reserved for the gap at the top.
  ///
  /// If null, defers to [CupertinoSheetRoute]'s default top gap (matching
  /// native iOS behavior). Set to 0.0 for a full-screen sheet.
  ///
  /// Updating between two explicit values preserves the route and content
  /// state. Changing between null and an explicit value replaces the route,
  /// because the native route initializes its transition mode from that distinction.
  final double? topGap;

  /// Additional constraints to apply to the sheet.
  ///
  /// Useful for limiting the sheet's width on large screens or setting
  /// a minimum/maximum height.
  final BoxConstraints? constraints;

  /// Whether to wrap the content in a [SafeArea].
  ///
  /// When true, the sheet content will avoid system UI intrusions.
  /// Default is false as sheets typically handle this themselves.
  final bool useSafeArea;

  /// Whether the sheet can be dismissed by dragging down.
  ///
  /// Defaults to `true`. Set to `false` for sheets that require explicit
  /// dismissal. A drag that has already started finishes using its initial
  /// policy. Guard changes apply to the next gesture.
  final bool enableDrag;

  /// Whether the sheet can be dismissed by dragging or tapping its barrier.
  ///
  /// When false, these user interactions are disabled. Use [Page.canPop] or
  /// [PopScope] to also block back navigation. [Navigator.pop] can still close
  /// the sheet explicitly.
  ///
  /// Defaults to `true`.
  final bool isDismissible;

  /// Callback when the barrier (area outside the sheet) is tapped.
  ///
  /// When provided, this callback replaces the default dismiss behavior; the
  /// sheet will not pop unless the callback itself pops the navigator. Only
  /// invoked when [isDismissible] is true. Without this callback, the native
  /// transparent barrier remains non-dismissible.
  final VoidCallback? onBarrierTap;

  @override
  Route<T> createRoute(BuildContext context) {
    final host = CupertinoPopupHost.of(context);
    final label = host.barrierDismissLabel(context);
    return host == CupertinoPopupHost.cupertinoUi
        ? _CupertinoSheetRoute<T>(this, label)
        : _SdkCupertinoSheetRoute<T>(this, label);
  }

  @override
  bool canUpdate(Page<dynamic> other) {
    if (!super.canUpdate(other)) {
      return false;
    }
    final previous = other as CupertinoSheetPage<T>;
    // The SDK caches whether a top gap was explicitly supplied for transitions.
    return (topGap == null) == (previous.topGap == null);
  }

  Widget _buildContent(
    BuildContext context,
    ScrollController scrollController,
  ) {
    return scrollableBuilder?.call(context, scrollController) ??
        builder!(context);
  }

  Widget _buildNestedNavigator(
    GlobalKey<NavigatorState> navigatorKey,
    CupertinoPopupHost host,
  ) {
    return NavigatorPopHandler(
      onPopWithResult: (T? result) {
        unawaited(navigatorKey.currentState?.maybePop());
      },
      child: Navigator(
        key: navigatorKey,
        initialRoute: '/',
        onGenerateInitialRoutes:
            (NavigatorState navigator, String initialRouteName) {
              return <Route<void>>[
                host.nestedSheetRoute((_) => _NestedSheetContent<T>()),
              ];
            },
      ),
    );
  }

  Widget _applyCustomizations(
    BuildContext context,
    Widget widget,
    CupertinoPopupHost host,
  ) {
    var content = widget;

    if (useSafeArea) {
      content = SafeArea(child: content);
    }

    if (backgroundColor != null || shape != null) {
      final effectiveShape =
          shape ??
          const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
          );
      content = DecoratedBox(
        decoration: ShapeDecoration(
          color: backgroundColor ?? host.sheetBackground(context),
          shape: effectiveShape,
        ),
        child: ClipPath(
          clipper: ShapeBorderClipper(shape: effectiveShape),
          child: content,
        ),
      );
    }

    if (constraints != null) {
      // The native sheet supplies tight screen constraints. Align loosens them
      // so that the requested maximum width and height can take effect.
      content = Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(constraints: constraints!, child: content),
      );
    }

    return content;
  }
}

class _NestedSheetContentScope<T> extends InheritedWidget {
  const _NestedSheetContentScope({
    required this.page,
    required this.scrollController,
    required super.child,
  });

  final CupertinoSheetPage<T> page;
  final ScrollController scrollController;

  @override
  bool updateShouldNotify(_NestedSheetContentScope<T> oldWidget) =>
      page != oldWidget.page || scrollController != oldWidget.scrollController;
}

class _NestedSheetContent<T> extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_NestedSheetContentScope<T>>()!;
    return scope.page._buildContent(context, scope.scrollController);
  }
}

class _CupertinoSheetRoute<T> extends CupertinoSheetRoute<T>
    with
        PopupPageRoute<T, CupertinoSheetPage<T>>,
        PopupDismissalGuard<T>,
        _SheetPageRoute<T> {
  _CupertinoSheetRoute(CupertinoSheetPage<T> page, this._defaultBarrierLabel)
    : super(
        scrollableBuilder: page._buildContent,
        settings: page,
        topGap: page.topGap,
      );

  @override
  final String _defaultBarrierLabel;

  @override
  CupertinoPopupHost get _host => CupertinoPopupHost.cupertinoUi;

  @override
  double get topGap => page.topGap ?? super.topGap;
}

class _SdkCupertinoSheetRoute<T> extends SdkCupertinoSheetRoute<T>
    with
        PopupPageRoute<T, CupertinoSheetPage<T>>,
        PopupDismissalGuard<T>,
        _SheetPageRoute<T> {
  _SdkCupertinoSheetRoute(CupertinoSheetPage<T> page, this._defaultBarrierLabel)
    : super(
        scrollableBuilder: page._buildContent,
        settings: page,
        topGap: page.topGap,
      );

  @override
  final String _defaultBarrierLabel;

  @override
  CupertinoPopupHost get _host => CupertinoPopupHost.flutterSdk;

  @override
  double get topGap => page.topGap ?? super.topGap;
}

mixin _SheetPageRoute<T>
    on PopupPageRoute<T, CupertinoSheetPage<T>>, PopupDismissalGuard<T> {
  String get _defaultBarrierLabel;
  CupertinoPopupHost get _host;

  final GlobalKey<NavigatorState> _nestedNavigatorKey =
      GlobalKey<NavigatorState>();
  final _ordinary = _OrdinarySheetScrollController();
  double? _transitionGap;
  ProxyAnimation? _gapAnimation;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final gap = page.topGap;
    if (gap == null) {
      return super.buildTransitions(
        context,
        animation,
        secondaryAnimation,
        child,
      );
    }

    // The native stretch tween subtracts this distance even when the requested
    // gap is smaller. Scale its local viewport so the visible stretch then
    // spans exactly the available space between the sheet and the screen edge.
    const nativeStretch = 0.08 - 0.072;
    if (gap != _transitionGap || _gapAnimation?.parent != animation) {
      // A new animation identity refreshes the native transition's cached tween.
      _transitionGap = gap;
      _gapAnimation = ProxyAnimation(animation);
    }
    final media = MediaQuery.of(context);
    final transition = super.buildTransitions(
      context,
      _gapAnimation!,
      secondaryAnimation,
      MediaQuery(data: media, child: child),
    );
    final bounded = gap < nativeStretch
        ? withCupertinoSheetTransitionGap(transition, nativeStretch)
        : null;
    return MediaQuery(
      data: bounded == null
          ? media
          : media.copyWith(
              size: Size(
                media.size.width,
                media.size.height * (gap / nativeStretch),
              ),
            ),
      child: bounded ?? transition,
    );
  }

  ScrollableWidgetBuilder get scrollableBuilder => _buildSheetContent;

  Widget _buildSheetContent(BuildContext context, ScrollController controller) {
    if (page.scrollableBuilder == null) {
      return _contentWithController(context, controller);
    }
    final allowed = enableDrag;
    // Let an admitted drag finish on its own position. List momentum and
    // programmatic scrolls must not give a new finger the old dismissal policy.
    return ListenableBuilder(
      listenable: allowed
          ? _ordinary.dragging
          : navigator!.userGestureInProgressNotifier,
      builder: (context, _) {
        // The native sheet reports its drag to its owning Navigator. Other
        // routes and ordinary animations do not own this position and gesture.
        final useNative = allowed
            ? !_ordinary.dragging.value
            : isCurrent &&
                  popGestureInProgress &&
                  controller.positions.any(
                    (position) => position.isScrollingNotifier.value,
                  );
        return _contentWithController(
          context,
          useNative ? controller : _ordinary,
        );
      },
    );
  }

  Widget _contentWithController(
    BuildContext context,
    ScrollController effectiveController,
  ) {
    final content = page.useNestedNavigation
        ? _NestedSheetContentScope<T>(
            page: page,
            scrollController: effectiveController,
            child: page._buildNestedNavigator(
              page.nestedNavigatorKey ?? _nestedNavigatorKey,
              _host,
            ),
          )
        : page._buildContent(context, effectiveController);
    return page._applyCustomizations(context, preserveContent(content), _host);
  }

  bool get enableDrag =>
      page.enableDrag && page.isDismissible && userDismissalAllowed;

  bool get showDragHandle => page.showDragHandle;

  @override
  bool get barrierDismissible =>
      page.isDismissible && page.onBarrierTap != null;

  @override
  String? get barrierLabel => barrierDismissible ? _defaultBarrierLabel : null;

  @override
  Widget buildModalBarrier() {
    final barrier = super.buildModalBarrier();
    if (!barrierDismissible) {
      return barrier;
    }
    return customizeModalBarrier(
      barrier,
      onDismiss: () {
        if (isCurrent) {
          page.onBarrierTap!();
        }
      },
    );
  }

  @override
  bool get popGestureEnabled => enableDrag && super.popGestureEnabled;

  @override
  void dispose() {
    _ordinary.dispose();
    super.dispose();
  }
}

// The fallback uses the standard position and scrolling behavior while
// distinguishing a user's drag from a driven or ballistic activity.
class _OrdinarySheetScrollController extends ScrollController {
  final dragging = ValueNotifier(false);
  bool _updateScheduled = false;
  bool _disposed = false;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _OrdinarySheetScrollPosition(
    physics: physics,
    context: context,
    oldPosition: oldPosition,
    onDragChanged: _scheduleDragUpdate,
  );

  @override
  void attach(ScrollPosition position) {
    super.attach(position);
    _scheduleDragUpdate();
  }

  @override
  void detach(ScrollPosition position) {
    super.detach(position);
    _scheduleDragUpdate();
  }

  void _scheduleDragUpdate() {
    if (_disposed || _updateScheduled) {
      return;
    }
    _updateScheduled = true;
    // A physics update detaches and replaces the position during build. Read
    // the final attached positions and notify listeners after that handoff.
    scheduleMicrotask(() {
      _updateScheduled = false;
      if (!_disposed) {
        dragging.value = positions
            .whereType<_OrdinarySheetScrollPosition>()
            .any((position) => position.isDragging);
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    dragging.dispose();
    super.dispose();
  }
}

class _OrdinarySheetScrollPosition extends ScrollPositionWithSingleContext {
  _OrdinarySheetScrollPosition({
    required super.physics,
    required super.context,
    super.oldPosition,
    required this.onDragChanged,
  });

  final VoidCallback onDragChanged;

  bool get isDragging => activity is DragScrollActivity;

  @override
  void beginActivity(ScrollActivity? newActivity) {
    final wasDragging = isDragging;
    super.beginActivity(newActivity);
    if (isDragging != wasDragging) {
      onDragChanged();
    }
  }
}
