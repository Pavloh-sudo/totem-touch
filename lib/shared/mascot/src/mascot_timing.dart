part of '../mascot.dart';

abstract final class _MascotTiming {
  static const breathing = Duration(milliseconds: 3200);
  static const entrance = AppMotion.emphasis;
  static const contextChange = AppMotion.standard;

  static Duration reaction(MascotState state) {
    return switch (state) {
      MascotState.idle => Duration.zero,
      MascotState.wave => const Duration(milliseconds: 900),
      MascotState.thinking => const Duration(milliseconds: 600),
      MascotState.guide => const Duration(milliseconds: 550),
      MascotState.celebrate => const Duration(milliseconds: 1200),
      MascotState.error => const Duration(milliseconds: 650),
    };
  }
}

class _MascotRandom {
  _MascotRandom([math.Random? random]) : _random = random ?? math.Random();

  final math.Random _random;

  Duration get nextBlinkInterval => _between(4000, 7000);
  Duration get nextBlinkDuration => _between(130, 170);
  Duration get doubleBlinkSeparation => _between(120, 220);
  Duration get nextHeadInterval => _between(6500, 12000);
  Duration get nextHeadDuration => _between(500, 700);
  bool get shouldDoubleBlink => _random.nextDouble() < 0.125;

  double get nextHeadAngleDegrees {
    final magnitude = 0.8 + (_random.nextDouble() * 1.2);
    return _random.nextBool() ? magnitude : -magnitude;
  }

  Duration _between(int minimum, int maximum) {
    return Duration(
      milliseconds: minimum + _random.nextInt(maximum - minimum + 1),
    );
  }
}
