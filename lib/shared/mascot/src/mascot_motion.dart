part of '../mascot.dart';

class _MascotCapabilities {
  const _MascotCapabilities({
    required this.supportsBlink,
    required this.supportsHeadMotion,
    required this.supportsShadow,
    required this.supportsArticulation,
  });

  const _MascotCapabilities.flat()
    : supportsBlink = false,
      supportsHeadMotion = false,
      supportsShadow = false,
      supportsArticulation = false;

  final bool supportsBlink;
  final bool supportsHeadMotion;
  final bool supportsShadow;
  final bool supportsArticulation;

  factory _MascotCapabilities.fromArtwork(Widget artwork) {
    if (artwork case _ArtworkLayers layers) {
      return _MascotCapabilities(
        supportsBlink: layers.closedEyes != null,
        supportsHeadMotion: layers.head != null,
        supportsShadow: layers.shadow != null,
        supportsArticulation: layers.hasArticulatedPoses,
      );
    }
    return const _MascotCapabilities.flat();
  }
}

class _MascotPose {
  const _MascotPose({
    this.scale = 1,
    this.translateX = 0,
    this.translateY = 0,
    this.rotationDegrees = 0,
  });

  final double scale;
  final double translateX;
  final double translateY;
  final double rotationDegrees;
}

_MascotPose _poseForState(
  MascotState state,
  double progress,
  double pixelScale,
  bool reduceMotion,
  bool articulated,
) {
  if (articulated) {
    if (reduceMotion) return const _MascotPose();

    return switch (state) {
      MascotState.wave => _MascotPose(
        translateY: -1.5 * pixelScale * math.sin(math.pi * progress),
      ),
      MascotState.celebrate => _MascotPose(
        scale: 1 + (math.sin(math.pi * progress) * 0.025),
        translateY: -7 * pixelScale * math.sin(math.pi * progress),
      ),
      MascotState.error => _MascotPose(
        translateX:
            math.sin(progress * math.pi * 3) * 3 * pixelScale * (1 - progress),
      ),
      _ => const _MascotPose(),
    };
  }

  if (reduceMotion) {
    return switch (state) {
      MascotState.thinking => const _MascotPose(
        scale: 0.995,
        rotationDegrees: -0.7,
      ),
      MascotState.guide => _MascotPose(translateX: 1.5 * pixelScale),
      _ => const _MascotPose(),
    };
  }

  final eased = Curves.easeOutCubic.transform(progress);
  return switch (state) {
    MascotState.idle => const _MascotPose(),
    MascotState.wave => _MascotPose(
      scale: 1 + (math.sin(math.pi * progress) * 0.004),
      translateY: -1.5 * pixelScale * math.sin(math.pi * progress),
      rotationDegrees:
          math.sin(progress * math.pi * 5) * 0.8 * (1 - progress * 0.3),
    ),
    MascotState.thinking => _MascotPose(
      scale: 1 - (0.005 * eased),
      rotationDegrees: -1.4 * eased,
    ),
    MascotState.guide => _MascotPose(
      translateX: 3.5 * pixelScale * eased,
      rotationDegrees: -0.6 * eased,
    ),
    MascotState.celebrate => _MascotPose(
      scale: 1 + (math.sin(math.pi * progress) * 0.035),
      translateY: -8 * pixelScale * math.sin(math.pi * progress),
      rotationDegrees: math.sin(progress * math.pi * 2) * 0.8,
    ),
    MascotState.error => _MascotPose(
      translateX:
          math.sin(progress * math.pi * 3) * 3 * pixelScale * (1 - progress),
      rotationDegrees: math.sin(progress * math.pi * 2) * 0.55 * (1 - progress),
    ),
  };
}

extension _MascotStateBehavior on MascotState {
  bool get isOneShot {
    return switch (this) {
      MascotState.wave || MascotState.celebrate || MascotState.error => true,
      _ => false,
    };
  }

  String get semanticsLabel {
    return switch (this) {
      MascotState.idle => 'Mascota listo para ayudarte',
      MascotState.wave => 'Mascota saludando',
      MascotState.thinking => 'Mascota pensando',
      MascotState.guide => 'Mascota mostrando el camino',
      MascotState.celebrate => 'Mascota celebrando',
      MascotState.error => 'Mascota indicando que algo salió mal',
    };
  }
}

extension _MascotContextStyle on MascotContext {
  Color get accentColor {
    return switch (this) {
      MascotContext.defaultOutfit => AppColors.brandPrimary,
      MascotContext.robotics => AreaColors.robotics,
      MascotContext.cutting => AreaColors.cutting,
      MascotContext.manufacturing => AreaColors.manufacturing,
      MascotContext.machinery => AreaColors.machinery,
      MascotContext.software => AreaColors.software,
      MascotContext.careers => AreaColors.careers,
    };
  }
}
