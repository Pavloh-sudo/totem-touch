import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiosco_demo/app/kiosk_shell.dart';
import 'package:kiosco_demo/core/animations/app_motion.dart';
import 'package:kiosco_demo/core/audio/sound_controller.dart';
import 'package:kiosco_demo/core/configuration/kiosk_configuration.dart';
import 'package:kiosco_demo/core/theme/app_theme.dart';
import 'package:kiosco_demo/features/attract/presentation/attract_page.dart';
import 'package:kiosco_demo/shared/mascot/mascot.dart';

import '../../helpers/fake_sound_playback_engine.dart';

void main() {
  testWidgets('Mascota entra, saluda y después vuelve a idle', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 768);
    addTearDown(tester.view.reset);
    final controller = SoundController(engine: FakeSoundPlaybackEngine());
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.kiosk,
        home: KioskShell(
          soundController: controller,
          inactivityTimeout: null,
          headerHeight: KioskConfiguration.attractHeaderHeight,
          logoSize: KioskConfiguration.attractLogoSize,
          child: const AttractPage(onStart: _completedStart),
        ),
      ),
    );

    Mascot mascot() => tester.widget<Mascot>(find.byType(Mascot));

    expect(mascot().state, MascotState.idle);
    await tester.pump(AppMotion.emphasis);
    expect(mascot().state, MascotState.wave);
    await tester.pump(const Duration(milliseconds: 920));
    expect(mascot().state, MascotState.idle);
    await tester.pump(const Duration(seconds: 15));
    expect(mascot().state, MascotState.guide);
  });

  testWidgets('el CTA usa selección y la mascota reacciona', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 768);
    addTearDown(tester.view.reset);
    final engine = FakeSoundPlaybackEngine();
    final controller = SoundController(engine: engine);
    final navigation = Completer<void>();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.kiosk,
        home: KioskShell(
          soundController: controller,
          inactivityTimeout: null,
          headerHeight: KioskConfiguration.attractHeaderHeight,
          logoSize: KioskConfiguration.attractLogoSize,
          child: AttractPage(onStart: () => navigation.future),
        ),
      ),
    );
    await tester.tap(find.text('Quiero conocer más'));
    await tester.pump();

    expect(controller.isUnlocked, isTrue);
    expect(engine.playCalls.single.$1, 'audio/ui_select.wav');
    expect(tester.widget<Mascot>(find.byType(Mascot)).state, MascotState.wave);
    navigation.complete();
    await tester.pump();
  });
}

Future<void> _completedStart() async {}
