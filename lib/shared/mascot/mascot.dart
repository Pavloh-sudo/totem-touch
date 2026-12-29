import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/animations/app_motion.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/area_colors.dart';

part 'src/mascot_artwork.dart';
part 'src/mascot_assets.dart';
part 'src/mascot_context_accessories.dart';
part 'src/mascot_motion.dart';
part 'src/mascot_state.dart';
part 'src/mascot_timing.dart';

enum MascotState { idle, wave, thinking, guide, celebrate, error }

enum MascotContext {
  defaultOutfit,
  robotics,
  cutting,
  manufacturing,
  machinery,
  software,
  careers,
}

class Mascot extends StatefulWidget {
  const Mascot({
    this.artwork,
    this.state = MascotState.idle,
    this.mascotContext = MascotContext.defaultOutfit,
    this.size = 240,
    this.alignment = Alignment.bottomCenter,
    this.enableIdleMotion = true,
    this.playEntranceAnimation = true,
    super.key,
  });

  final Widget? artwork;
  final MascotState state;
  final MascotContext mascotContext;
  final double size;
  final AlignmentGeometry alignment;
  final bool enableIdleMotion;
  final bool playEntranceAnimation;

  @visibleForTesting
  static Widget layeredArtworkForTesting({
    required Widget body,
    required Widget head,
    required Widget openEyes,
    required Widget closedEyes,
    Widget? headAccessories,
    Widget? foreground,
    Widget? shadow,
  }) {
    return _ArtworkLayers(
      body: body,
      head: head,
      openEyes: openEyes,
      closedEyes: closedEyes,
      mouthNeutral: null,
      mouthSmile: null,
      mouthThinking: null,
      mouthError: null,
      armLeftIdle: null,
      armRightIdle: null,
      armRightWave: null,
      armRightGuide: null,
      armLeftCelebrate: null,
      armRightCelebrate: null,
      headAccessories: headAccessories,
      foreground: foreground,
      shadow: shadow,
      headAlignment: _AssetRig.headAlignment,
      armLeftAlignment: _AssetRig.armLeftAlignment,
      armRightAlignment: _AssetRig.armRightAlignment,
    );
  }

  @override
  State<Mascot> createState() => _MascotState();
}
