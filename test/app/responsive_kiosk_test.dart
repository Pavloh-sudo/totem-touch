import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiosco_demo/app/kiosk_shell.dart';
import 'package:kiosco_demo/core/animations/app_motion.dart';
import 'package:kiosco_demo/core/audio/sound_controller.dart';
import 'package:kiosco_demo/core/configuration/kiosk_configuration.dart';
import 'package:kiosco_demo/core/session/registration_session_controller.dart';
import 'package:kiosco_demo/core/theme/app_theme.dart';
import 'package:kiosco_demo/data/export/kiosk_excel_exporter.dart';
import 'package:kiosco_demo/data/local/memory_interest_submission_repository.dart';
import 'package:kiosco_demo/data/models/registration_session.dart';
import 'package:kiosco_demo/data/models/visitor_registration.dart';
import 'package:kiosco_demo/features/admin/presentation/admin_screen.dart';
import 'package:kiosco_demo/features/additional_message/presentation/additional_message_screen.dart';
import 'package:kiosco_demo/features/attract/presentation/attract_page.dart';
import 'package:kiosco_demo/features/interests/presentation/interests_screen.dart';
import 'package:kiosco_demo/features/registration/presentation/registration_page.dart';
import 'package:kiosco_demo/features/success/presentation/success_page.dart';
import 'package:kiosco_demo/shared/inputs/kiosk_touch_field.dart';
import 'package:kiosco_demo/shared/keyboard/kiosk_virtual_keyboard.dart';

import '../helpers/fake_sound_playback_engine.dart';

void main() {
  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher.clearAllTestValues();
  });

  for (final size in <Size>[
    const Size(390, 844),
    const Size(844, 390),
    const Size(1920, 1080),
    const Size(2560, 1440),
  ]) {
    testWidgets('la bienvenida se adapta a ${size.width} x ${size.height}', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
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
      await tester.pump();

      expect(
        find.text('Tu siguiente idea puede empezar aquí.'),
        findsOneWidget,
      );
      expect(find.text('Quiero conocer más'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('registro móvil conserva formulario y teclado táctil', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    final controller = SoundController(engine: FakeSoundPlaybackEngine());
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.kiosk,
        home: KioskShell(
          soundController: controller,
          inactivityTimeout: null,
          child: RegistrationPage(onBack: () {}, onContinue: (_) async {}),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Estudiante'));
    await tester.pump(AppMotion.fast);
    final nameField = find.byType(KioskTouchField).first;
    await tester.ensureVisible(nameField);
    await tester.pump(AppMotion.screen);
    await tester.tap(nameField);
    await tester.pump(AppMotion.keyboardShow);

    expect(
      tester
          .widget<KioskVirtualKeyboard>(find.byType(KioskVirtualKeyboard))
          .visible,
      isTrue,
    );
    expect(find.text('Q'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('intereses móviles usan una cuadrícula desplazable', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.kiosk,
        home: InterestsScreen(
          onBack: () {},
          onContinue: (_) {},
          onSessionExpired: () {},
        ),
      ),
    );
    await tester.pump(
      (AppMotion.interestCardStagger * 5) + AppMotion.interestCardEntry,
    );

    expect(find.byKey(const ValueKey('compact-interest-grid')), findsOneWidget);
    expect(find.text('¿Qué te gustaría explorar?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('agradecimiento móvil mantiene todo el contenido accesible', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    final controller = SoundController(engine: FakeSoundPlaybackEngine());
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.kiosk,
        home: KioskShell(
          soundController: controller,
          inactivityTimeout: null,
          child: SuccessPage(submission: _submission(), onFinish: () {}),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Gracias por conectar con Empresa Demo'), findsOneWidget);
    expect(find.text('Finalizar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mensaje adicional móvil conserva el teclado y las acciones', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    final sessionController = RegistrationSessionController();
    addTearDown(sessionController.dispose);
    sessionController.begin();
    sessionController.setRegistration(
      const VisitorRegistration(
        profile: VisitorProfile.professional,
        name: 'Prueba',
        organization: 'Empresa Demo',
        email: 'prueba@correo.com',
        phone: '(614) 123-4567',
        acceptsInformation: true,
      ),
    );
    final repository = MemoryInterestSubmissionRepository();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.kiosk,
        home: AdditionalMessageScreen(
          interestPaths: const [
            ['Software Industrial', 'Sistemas Web'],
          ],
          sessionController: sessionController,
          repository: repository,
          onBack: () {},
          onCompleted: (_) async {},
          onSessionExpired: () {},
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('additional-message-field')));
    await tester.pump(AppMotion.keyboardShow);

    expect(
      tester
          .widget<KioskVirtualKeyboard>(find.byType(KioskVirtualKeyboard))
          .visible,
      isTrue,
    );
    expect(find.text('Finalizar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('administración móvil se organiza en una vista desplazable', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    final repository = MemoryInterestSubmissionRepository();
    final sessionController = RegistrationSessionController();
    addTearDown(sessionController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.kiosk,
        home: KioskShell(
          inactivityTimeout: null,
          child: AdminScreen(
            repository: repository,
            exporter: const KioskExcelExporter(),
            sessionController: sessionController,
            onBack: () {},
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Administración'), findsOneWidget);
    expect(find.text('Exportar Excel'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _completedStart() async {}

RegistrationSession _submission() {
  return RegistrationSession(
    sessionId: 'registro-responsive',
    startedAt: DateTime(2026, 9, 15, 10),
    personType: VisitorProfile.professional,
    name: 'Prueba',
    company: 'Empresa Demo',
    email: 'prueba@correo.com',
    phone: '(614) 123-4567',
    wantsInformation: true,
    interestPath: const [
      'Robótica & Automatización',
      'Automatización con Robots',
    ],
    additionalInterestPaths: const [
      ['Software Industrial', 'Sistemas Web'],
    ],
    completedAt: DateTime(2026, 9, 15, 10, 2),
    duration: const Duration(minutes: 2),
    kioskId: 'kiosco-prueba',
    eventId: 'evento-prueba',
  );
}
