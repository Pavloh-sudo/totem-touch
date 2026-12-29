part of '../mascot.dart';

class _ArtworkLayers extends StatelessWidget {
  const _ArtworkLayers({
    required this.body,
    required this.head,
    required this.openEyes,
    required this.closedEyes,
    required this.mouthNeutral,
    required this.mouthSmile,
    required this.mouthThinking,
    required this.mouthError,
    required this.armLeftIdle,
    required this.armRightIdle,
    required this.armRightWave,
    required this.armRightGuide,
    required this.armLeftCelebrate,
    required this.armRightCelebrate,
    required this.headAccessories,
    required this.foreground,
    required this.shadow,
    required this.headAlignment,
    required this.armLeftAlignment,
    required this.armRightAlignment,
  });

  final Widget body;
  final Widget? head;
  final Widget? openEyes;
  final Widget? closedEyes;
  final Widget? mouthNeutral;
  final Widget? mouthSmile;
  final Widget? mouthThinking;
  final Widget? mouthError;
  final Widget? armLeftIdle;
  final Widget? armRightIdle;
  final Widget? armRightWave;
  final Widget? armRightGuide;
  final Widget? armLeftCelebrate;
  final Widget? armRightCelebrate;
  final Widget? headAccessories;
  final Widget? foreground;
  final Widget? shadow;
  final Alignment headAlignment;
  final Alignment armLeftAlignment;
  final Alignment armRightAlignment;

  bool get hasArticulatedPoses {
    return armRightWave != null ||
        armRightGuide != null ||
        armLeftCelebrate != null ||
        armRightCelebrate != null ||
        mouthThinking != null ||
        mouthError != null;
  }

  Widget animated({
    required MascotState state,
    required double reactionProgress,
    required bool reduceMotion,
    required bool eyesClosed,
    required double headAngleRadians,
    required double shadowScale,
    required double shadowOpacity,
  }) {
    final persistentWeight = Curves.easeOutCubic.transform(reactionProgress);
    final oneShotWeight = reduceMotion
        ? 1.0
        : math.sin(math.pi * reactionProgress).clamp(0.0, 1.0);

    final poseWeight = switch (state) {
      MascotState.wave ||
      MascotState.celebrate ||
      MascotState.error => oneShotWeight,
      MascotState.thinking || MascotState.guide => persistentWeight,
      MascotState.idle => 0.0,
    };

    final leftArmTarget = switch (state) {
      MascotState.celebrate => armLeftCelebrate,
      _ => null,
    };
    final rightArmTarget = switch (state) {
      MascotState.wave => armRightWave,
      MascotState.guide => armRightGuide,
      MascotState.celebrate => armRightCelebrate,
      _ => null,
    };
    final mouthTarget = switch (state) {
      MascotState.wave || MascotState.celebrate => mouthSmile,
      MascotState.thinking => mouthThinking,
      MascotState.error => mouthError,
      _ => null,
    };

    final armPulse = reduceMotion
        ? 0.0
        : math.sin(reactionProgress * math.pi * 5) * poseWeight;
    final leftArmAngle = switch (state) {
      MascotState.celebrate => -armPulse * 3 * math.pi / 180,
      _ => 0.0,
    };
    final rightArmAngle = switch (state) {
      MascotState.wave => armPulse * 5 * math.pi / 180,
      MascotState.guide => -persistentWeight * 2 * math.pi / 180,
      MascotState.celebrate => armPulse * 3 * math.pi / 180,
      _ => 0.0,
    };
    final stateHeadAngle = switch (state) {
      MascotState.thinking => -persistentWeight * 2.5 * math.pi / 180,
      MascotState.guide => persistentWeight * 0.8 * math.pi / 180,
      MascotState.error when !reduceMotion =>
        math.sin(reactionProgress * math.pi * 3) *
            oneShotWeight *
            0.8 *
            math.pi /
            180,
      _ => 0.0,
    };

    final leftArm = _crossfade(armLeftIdle, leftArmTarget, poseWeight);
    final rightArm = _crossfade(armRightIdle, rightArmTarget, poseWeight);
    final mouth = _crossfade(mouthNeutral, mouthTarget, poseWeight);

    return Stack(
      fit: StackFit.expand,
      alignment: Alignment.center,
      children: [
        if (shadow != null)
          Align(
            alignment: Alignment.bottomCenter,
            child: Opacity(
              opacity: shadowOpacity,
              child: Transform.scale(
                scaleX: shadowScale,
                scaleY: 1,
                child: shadow,
              ),
            ),
          ),
        if (leftArm != null)
          Transform.rotate(
            angle: leftArmAngle,
            alignment: armLeftAlignment,
            child: leftArm,
          ),
        if (rightArm != null)
          Transform.rotate(
            angle: rightArmAngle,
            alignment: armRightAlignment,
            child: rightArm,
          ),
        body,
        if (head != null ||
            openEyes != null ||
            mouth != null ||
            headAccessories != null)
          Transform.rotate(
            angle: headAngleRadians + stateHeadAngle,
            alignment: headAlignment,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ?head,
                if (!eyesClosed) ?openEyes,
                if (eyesClosed) ?closedEyes,
                ?mouth,
                ?headAccessories,
              ],
            ),
          ),
        ?foreground,
      ],
    );
  }

  Widget? _crossfade(Widget? base, Widget? target, double weight) {
    if (base == null) return target;
    if (target == null || weight <= 0) return base;
    if (weight >= 1) return target;

    return Stack(
      fit: StackFit.expand,
      children: [
        Opacity(opacity: 1 - weight, child: base),
        Opacity(opacity: weight, child: target),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return animated(
      state: MascotState.idle,
      reactionProgress: 0,
      reduceMotion: false,
      eyesClosed: false,
      headAngleRadians: 0,
      shadowScale: 1,
      shadowOpacity: 1,
    );
  }
}
