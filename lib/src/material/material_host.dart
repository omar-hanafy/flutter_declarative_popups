// Copyright (c) 2025-2026. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

// Apps using the SDK Material library have distinct route and localization types.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as sdk;
import 'package:material_ui/material_ui.dart';

/// The native dialog route used by apps built with the SDK Material library.
typedef SdkDialogRoute<T> = sdk.DialogRoute<T>;

/// The native bottom sheet route used by apps built with the SDK Material library.
typedef SdkModalBottomSheetRoute<T> = sdk.ModalBottomSheetRoute<T>;

/// Reads popup defaults from the Material library that supplied the localizations.
class MaterialPopupContext {
  /// Looks up popup defaults at the given context when first requested.
  MaterialPopupContext(this._context);

  final BuildContext _context;
  late final sdk.MaterialLocalizations? _sdkLocalizations =
      Localizations.of<sdk.MaterialLocalizations>(
        _context,
        sdk.MaterialLocalizations,
      );
  // Apps that already registered both delegates rely on SDK route identity.
  late final MaterialLocalizations? _standaloneLocalizations =
      _sdkLocalizations == null
      ? Localizations.of<MaterialLocalizations>(_context, MaterialLocalizations)
      : null;

  sdk.MaterialLocalizations get _requiredSdkLocalizations =>
      _sdkLocalizations ?? sdk.MaterialLocalizations.of(_context);

  /// Whether only the standalone Material library supplied localizations.
  bool get usesMaterialUi => _standaloneLocalizations != null;

  /// The host's localized dialog barrier label.
  String get dialogBarrierLabel =>
      _standaloneLocalizations?.modalBarrierDismissLabel ??
      _requiredSdkLocalizations.modalBarrierDismissLabel;

  /// The host's dialog barrier color, including its Material default.
  Color get dialogBarrierColor {
    final themeColor = usesMaterialUi
        ? DialogTheme.of(_context).barrierColor ??
              Theme.of(_context).dialogTheme.barrierColor
        : sdk.DialogTheme.of(_context).barrierColor ??
              sdk.Theme.of(_context).dialogTheme.barrierColor;
    return themeColor ?? Colors.black54;
  }

  /// The host's localized bottom sheet barrier label.
  String get bottomSheetBarrierLabel =>
      _standaloneLocalizations?.scrimLabel ??
      _requiredSdkLocalizations.scrimLabel;

  /// The host's localized accessibility hint for dismissing a bottom sheet.
  String get bottomSheetBarrierOnTapHint {
    final localizations = _standaloneLocalizations;
    if (localizations != null) {
      return localizations.scrimOnTapHint(localizations.bottomSheetLabel);
    }
    final sdkLocalizations = _requiredSdkLocalizations;
    return sdkLocalizations.scrimOnTapHint(sdkLocalizations.bottomSheetLabel);
  }

  /// The bottom sheet barrier color specified by the host's theme.
  Color? get bottomSheetBarrierColor => usesMaterialUi
      ? Theme.of(_context).bottomSheetTheme.modalBarrierColor
      : sdk.Theme.of(_context).bottomSheetTheme.modalBarrierColor;
}
