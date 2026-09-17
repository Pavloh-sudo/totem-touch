import 'package:flutter/material.dart';

import '../configuration/kiosk_configuration.dart';

enum KioskFormFactor { compact, standard, wide }

@immutable
class KioskLayoutData {
  const KioskLayoutData({
    required this.formFactor,
    required this.viewportSize,
    required this.canvasSize,
  });

  factory KioskLayoutData.resolve(Size viewportSize) {
    final width = viewportSize.width.isFinite && viewportSize.width > 0
        ? viewportSize.width
        : KioskConfiguration.designWidth;
    final height = viewportSize.height.isFinite && viewportSize.height > 0
        ? viewportSize.height
        : KioskConfiguration.designHeight;
    final safeViewport = Size(width, height);
    final aspectRatio = width / height;
    final compact = width < 720 || height < 600 || aspectRatio < 1.1;

    if (compact) {
      return KioskLayoutData(
        formFactor: KioskFormFactor.compact,
        viewportSize: safeViewport,
        canvasSize: safeViewport,
      );
    }

    if (aspectRatio >= 1.45) {
      final logicalWidth = (aspectRatio * KioskConfiguration.designHeight)
          .clamp(KioskConfiguration.designWidth, 1536.0)
          .toDouble();
      return KioskLayoutData(
        formFactor: KioskFormFactor.wide,
        viewportSize: safeViewport,
        canvasSize: Size(logicalWidth, KioskConfiguration.designHeight),
      );
    }

    return KioskLayoutData(
      formFactor: KioskFormFactor.standard,
      viewportSize: safeViewport,
      canvasSize: const Size(
        KioskConfiguration.designWidth,
        KioskConfiguration.designHeight,
      ),
    );
  }

  final KioskFormFactor formFactor;
  final Size viewportSize;
  final Size canvasSize;

  bool get isCompact => formFactor == KioskFormFactor.compact;
  bool get isStandard => formFactor == KioskFormFactor.standard;
  bool get isWide => formFactor == KioskFormFactor.wide;
  bool get isLandscape => viewportSize.width > viewportSize.height;
  bool get isCompactLandscape => isCompact && isLandscape;

  double get horizontalMargin {
    if (!isCompact) return isWide ? 56 : 48;
    return viewportSize.width < 400 ? 16 : 24;
  }

  double get bottomMargin => isCompact ? 16 : 36;
  double get contentMaxWidth => isCompact ? 720 : double.infinity;

  double effectiveHeaderHeight(double requested) {
    if (!isCompact) return requested;
    if (isCompactLandscape) return 64;
    return requested > 100 ? 96 : 64;
  }

  double effectiveLogoSize(double requested) {
    if (!isCompact) return requested;
    if (isCompactLandscape) return requested > 100 ? 52 : 44;
    return requested > 100 ? 82 : 44;
  }
}

class KioskLayoutScope extends InheritedWidget {
  const KioskLayoutScope({required this.data, required super.child, super.key});

  final KioskLayoutData data;

  static KioskLayoutData of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<KioskLayoutScope>();
    return scope?.data ?? KioskLayoutData.resolve(MediaQuery.sizeOf(context));
  }

  @override
  bool updateShouldNotify(KioskLayoutScope oldWidget) => data != oldWidget.data;
}
