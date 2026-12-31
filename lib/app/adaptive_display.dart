import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_preferences.dart';

double interfaceScaleFor(
  double width,
  InterfaceScale choice, {
  required bool desktop,
}) {
  final automatic = !desktop
      ? 1.0
      : width >= 3800
      ? 2.0
      : width >= 3200
      ? 1.7
      : width >= 2400
      ? 1.4
      : width >= 1800
      ? 1.15
      : 1.0;
  return switch (choice) {
    InterfaceScale.automatic => automatic,
    InterfaceScale.standard => 1.0,
    InterfaceScale.large => 1.25,
    InterfaceScale.television => automatic < 1.5 ? 1.5 : automatic,
  };
}

/// One coordinate system for text, icons, hit targets, popups and breakpoints.
class AdaptiveDisplay extends StatelessWidget {
  const AdaptiveDisplay({required this.child, required this.scale, super.key});
  final Widget child;
  final InterfaceScale scale;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final desktop = [
        TargetPlatform.windows,
        TargetPlatform.macOS,
        TargetPlatform.linux,
      ].contains(defaultTargetPlatform);
      final factor = interfaceScaleFor(
        constraints.maxWidth,
        scale,
        desktop: desktop,
      );
      if (factor == 1 ||
          !constraints.hasBoundedHeight ||
          !constraints.hasBoundedWidth) {
        return child;
      }
      final media = MediaQuery.of(context);
      return SizedBox(
        width: constraints.maxWidth,
        height: constraints.maxHeight,
        child: FittedBox(
          fit: BoxFit.fill,
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: constraints.maxWidth / factor,
            height: constraints.maxHeight / factor,
            child: MediaQuery(
              data: media.copyWith(
                size: Size(
                  constraints.maxWidth / factor,
                  constraints.maxHeight / factor,
                ),
                padding: media.padding / factor,
                viewPadding: media.viewPadding / factor,
                viewInsets: media.viewInsets / factor,
              ),
              child: child,
            ),
          ),
        ),
      );
    },
  );
}
