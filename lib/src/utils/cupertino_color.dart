import 'package:cupertino_ui/cupertino_ui.dart';
// The 2.0 page default and caller-supplied SDK dynamic colors retain their types.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' as sdk;
import 'package:flutter_declarative_popups/src/cupertino/cupertino_host.dart';

/// The original constant used by the modal popup page and its extensions.
const Color defaultCupertinoModalBarrierColor = sdk.kCupertinoModalBarrierColor;

/// Resolves barrier colors using the traits captured when a route is created.
///
/// Retaining the opening context's brightness, accessibility contrast and
/// interface level lets updated page colors resolve after the caller unmounts.
class CupertinoPopupColorResolver {
  /// Captures the traits of the Cupertino library that supplies the route.
  CupertinoPopupColorResolver(BuildContext context)
    : this._(context, CupertinoPopupHost.of(context));

  CupertinoPopupColorResolver._(BuildContext context, this.host)
    : _brightness = host.brightnessOf(context),
      _isElevated = host.isElevated(context),
      _highContrast = MediaQuery.maybeHighContrastOf(context) ?? false;

  /// The host whose traits were captured.
  final CupertinoPopupHost host;
  final Brightness _brightness;
  final bool _isElevated;
  final bool _highContrast;

  /// Preserves null and ordinary colors, and selects a dynamic color's variant.
  ///
  /// If the selected variant is itself dynamic, Flutter uses that variant's
  /// existing effective color. Copying its components preserves that behavior
  /// and its color space without retaining a dynamic color's debug context.
  Color? resolve(Color? color) {
    final variants = switch (color) {
      CupertinoDynamicColor() => color,
      sdk.CupertinoDynamicColor() => CupertinoDynamicColor(
        color: color.color,
        darkColor: color.darkColor,
        elevatedColor: color.elevatedColor,
        darkElevatedColor: color.darkElevatedColor,
        highContrastColor: color.highContrastColor,
        darkHighContrastColor: color.darkHighContrastColor,
        highContrastElevatedColor: color.highContrastElevatedColor,
        darkHighContrastElevatedColor: color.darkHighContrastElevatedColor,
      ),
      _ => null,
    };
    if (variants == null) {
      return color;
    }
    final selected = switch ((_brightness, _isElevated, _highContrast)) {
      (Brightness.light, false, false) => variants.color,
      (Brightness.light, false, true) => variants.highContrastColor,
      (Brightness.light, true, false) => variants.elevatedColor,
      (Brightness.light, true, true) => variants.highContrastElevatedColor,
      (Brightness.dark, false, false) => variants.darkColor,
      (Brightness.dark, false, true) => variants.darkHighContrastColor,
      (Brightness.dark, true, false) => variants.darkElevatedColor,
      (Brightness.dark, true, true) => variants.darkHighContrastElevatedColor,
    };
    return Color.from(
      alpha: selected.a,
      red: selected.r,
      green: selected.g,
      blue: selected.b,
      colorSpace: selected.colorSpace,
    );
  }
}
