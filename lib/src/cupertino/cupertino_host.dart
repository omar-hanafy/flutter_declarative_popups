// Copyright (c) 2025-2026. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:cupertino_ui/cupertino_ui.dart';
// SDK apps have distinct route, localization, theme and sheet scope types.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' as sdk;

/// The native dialog route used by apps built with the SDK Cupertino library.
typedef SdkCupertinoDialogRoute<T> = sdk.CupertinoDialogRoute<T>;

/// The native modal popup route used by apps built with the SDK Cupertino library.
typedef SdkCupertinoModalPopupRoute<T> = sdk.CupertinoModalPopupRoute<T>;

/// The native sheet route used by apps built with the SDK Cupertino library.
typedef SdkCupertinoSheetRoute<T> = sdk.CupertinoSheetRoute<T>;

/// The Cupertino library that owns a popup's routes and inherited widgets.
enum CupertinoPopupHost {
  /// The standalone Cupertino design library.
  cupertinoUi,

  /// The Cupertino library bundled with Flutter.
  flutterSdk;

  /// Uses standalone Cupertino when it provides the only Cupertino delegate.
  ///
  /// A compatibility bridge supplies both delegates. It keeps its SDK routes.
  /// A bare [WidgetsApp] can present the SDK's modal popup without installing
  /// a Cupertino delegate.
  static CupertinoPopupHost of(BuildContext context) {
    final sdkLocalizations = Localizations.of<sdk.CupertinoLocalizations>(
      context,
      sdk.CupertinoLocalizations,
    );
    if (sdkLocalizations != null) {
      return flutterSdk;
    }
    final localizations = Localizations.of<CupertinoLocalizations>(
      context,
      CupertinoLocalizations,
    );
    return localizations == null ? flutterSdk : cupertinoUi;
  }

  /// The host's localized label for a dismissible modal barrier.
  String barrierDismissLabel(BuildContext context) => this == cupertinoUi
      ? CupertinoLocalizations.of(context).modalBarrierDismissLabel
      : sdk.CupertinoLocalizations.of(context).modalBarrierDismissLabel;

  /// Reads the local brightness override or the platform brightness.
  Brightness brightnessOf(BuildContext context) =>
      (this == cupertinoUi
          ? CupertinoTheme.maybeBrightnessOf(context)
          : sdk.CupertinoTheme.maybeBrightnessOf(context)) ??
      Brightness.light;

  /// Whether the caller is inside an elevated Cupertino interface.
  bool isElevated(BuildContext context) => this == cupertinoUi
      ? CupertinoUserInterfaceLevel.maybeOf(context) ==
            CupertinoUserInterfaceLevelData.elevated
      : sdk.CupertinoUserInterfaceLevel.maybeOf(context) ==
            sdk.CupertinoUserInterfaceLevelData.elevated;

  /// Resolves the default background under the native sheet's interface level.
  Color sheetBackground(BuildContext context) => this == cupertinoUi
      ? CupertinoColors.systemBackground.resolveFrom(context)
      : sdk.CupertinoColors.systemBackground.resolveFrom(context);

  /// Builds the initial page in a nested sheet navigator.
  PageRoute<void> nestedSheetRoute(WidgetBuilder builder) => this == cupertinoUi
      ? CupertinoPageRoute<void>(builder: builder)
      : sdk.CupertinoPageRoute<void>(builder: builder);
}

/// Reuses the native animations and drag detector with a safe stretch range.
///
/// These page routes use native defaults for other transition options, including
/// platform-view compositing on versions that offer it. An unfamiliar native
/// widget keeps its own layout and viewport.
Widget? withCupertinoSheetTransitionGap(Widget transition, double topGap) {
  if (transition is CupertinoSheetTransition) {
    return CupertinoSheetTransition(
      primaryRouteAnimation: transition.primaryRouteAnimation,
      secondaryRouteAnimation: transition.secondaryRouteAnimation,
      linearTransition: transition.linearTransition,
      topGap: topGap,
      child: transition.child,
    );
  }
  if (transition is sdk.CupertinoSheetTransition) {
    return sdk.CupertinoSheetTransition(
      primaryRouteAnimation: transition.primaryRouteAnimation,
      secondaryRouteAnimation: transition.secondaryRouteAnimation,
      linearTransition: transition.linearTransition,
      topGap: topGap,
      child: transition.child,
    );
  }
  return null;
}
