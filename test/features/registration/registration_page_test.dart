import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiosco_demo/app/kiosk_shell.dart';
import 'package:kiosco_demo/core/animations/app_motion.dart';
import 'package:kiosco_demo/core/audio/sound_controller.dart';
import 'package:kiosco_demo/core/theme/app_theme.dart';
import 'package:kiosco_demo/data/models/visitor_registration.dart';
import 'package:kiosco_demo/features/registration/presentation/registration_page.dart';
import 'package:kiosco_demo/shared/buttons/kiosk_buttons.dart';
import 'package:kiosco_demo/shared/inputs/kiosk_consent_checkbox.dart';
import 'package:kiosco_demo/shared/inputs/kiosk_touch_field.dart';

import '../../helpers/fake_sound_playback_engine.dart';

void main() {
  Future<void> tapKeys(WidgetTester tester, List<String> keys) async {
    for (final key in keys) {
      await tester.tap(find.text(key).last);
      await tester.pump();
    }
  }

  Finder field(String label) {
    return find.widgetWithText(KioskTouchField, label);
  }

  testWidgets('completa los dos paneles usando el teclado del kiosco', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 768);
    addTearDown(tester.view.reset);
    final engine = FakeSoundPlaybackEngine();
    final soundController = SoundController(engine: engine);
    addTearDown(soundController.dispose);
    await soundController.unlock();
    VisitorRegistration? result;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.kiosk,
        home: KioskShell(
          soundController: soundController,
          inactivityTimeout: null,
          child: RegistrationPage(
            onBack: () {},
            onContinue: (registration) async {
              result = registration;
            },
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Primero, queremos conocerte.'), findsOneWidget);
    expect(
      find.text(
        'Déjanos tus datos para personalizar la información que encontrarás.',
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widget<KioskPrimaryButton>(
            find.widgetWithText(KioskPrimaryButton, 'Continuar'),
          )
          .onPressed,
      isNull,
    );

    await tester.tap(find.text('Estudiante'));
    await tester.pump();
    expect(find.text('Escuela / Institución'), findsOneWidget);

    await tester.tap(field('Nombre'));
    await tester.pump();
    await tester.pump(AppMotion.keyboardShow);
    await tapKeys(tester, ['P', 'A', 'B', 'L', 'O']);

    await tester.tap(field('Escuela / Institución'));
    await tester.pump();
    await tapKeys(tester, ['D', 'E', 'M', 'O']);

    expect(
      tester
          .widget<KioskPrimaryButton>(
            find.widgetWithText(KioskPrimaryButton, 'Continuar'),
          )
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.text('Continuar'));
    await tester.pump();
    await tester.pump(AppMotion.standard);

    expect(find.text('Queremos conocerte'), findsOneWidget);
    expect(
      find.text('¿Dónde podemos compartirte información?'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<KioskConsentCheckbox>(find.byType(KioskConsentCheckbox))
          .value,
      isFalse,
    );

    await tester.tap(field('Correo electrónico'));
    await tester.pump();
    await tester.pump(AppMotion.keyboardShow);
    await tapKeys(tester, ['P']);
    expect(find.text('Revisa el correo antes de continuar.'), findsNothing);
    await tester.tap(find.text('123'));
    await tester.pump();
    await tapKeys(tester, ['1']);
    expect(find.text('Revisa el correo antes de continuar.'), findsNothing);
    for (final domain in [
      '@gmail.com',
      '@hotmail.com',
      '@outlook.com',
      '@yahoo.com',
      '.com',
    ]) {
      expect(find.text(domain), findsOneWidget);
    }
    expect(find.text('@live.com'), findsNothing);
    expect(find.text('@icloud.com'), findsNothing);
    await tapKeys(tester, ['@gmail.com']);

    await tester.tap(field('Teléfono'));
    await tester.pump();
    await tapKeys(tester, List.filled(10, '1'));

    expect(
      tester
          .widget<KioskPrimaryButton>(
            find.widgetWithText(KioskPrimaryButton, 'Continuar'),
          )
          .onPressed,
      isNull,
    );

    await tester.tap(find.byType(KioskConsentCheckbox));
    await tester.pump(AppMotion.checkboxCheck);
    expect(
      tester
          .widget<KioskConsentCheckbox>(find.byType(KioskConsentCheckbox))
          .value,
      isTrue,
    );

    final continueButton = find.widgetWithText(KioskPrimaryButton, 'Continuar');
    expect(
      tester.widget<KioskPrimaryButton>(continueButton).onPressed,
      isNotNull,
    );
    await tester.tap(continueButton);
    await tester.pump();
    await tester.pump(
      AppMotion.keyboardHide +
          AppMotion.keyboardToScreen -
          const Duration(milliseconds: 1),
    );
    expect(result, isNull);
    await tester.pump(const Duration(milliseconds: 1));

    expect(result, isNotNull);
    expect(result!.profile, VisitorProfile.student);
    expect(result!.name, 'Pablo');
    expect(result!.organization, 'Demo');
    expect(result!.email, 'p1@gmail.com');
    expect(result!.phone, '(111) 111-1111');
    expect(result!.acceptsInformation, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('no muestra un aviso de privacidad inexistente', (tester) async {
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
          child: RegistrationPage(onBack: () {}, onContinue: (_) async {}),
        ),
      ),
    );

    await tester.tap(find.text('Otro'));
    await tester.tap(field('Nombre'));
    await tester.pump();
    await tester.pump(AppMotion.keyboardShow);
    await tapKeys(tester, ['A']);
    await tester.tap(find.text('Continuar'));
    await tester.pump();
    await tester.pump(AppMotion.standard);
    expect(find.textContaining('aviso de privacidad'), findsNothing);
    expect(
      find.byKey(const ValueKey('registration-contact-panel')),
      findsOneWidget,
    );
  });

  testWidgets('bloquea correos y teléfonos incompletos con mensajes claros', (
    tester,
  ) async {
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
          child: RegistrationPage(onBack: () {}, onContinue: (_) async {}),
        ),
      ),
    );

    await tester.tap(find.text('Otro'));
    await tester.tap(field('Nombre'));
    await tester.pump();
    await tester.pump(AppMotion.keyboardShow);
    await tapKeys(tester, ['A']);
    await tester.tap(find.text('Continuar'));
    await tester.pump();
    await tester.pump(AppMotion.standard);

    await tester.tap(field('Correo electrónico'));
    await tester.pump();
    await tester.pump(AppMotion.keyboardShow);
    await tapKeys(tester, ['P']);
    await tester.tap(field('Teléfono'));
    await tester.pump();
    expect(find.text('Revisa el correo antes de continuar.'), findsOneWidget);

    await tapKeys(tester, List.filled(5, '1'));
    await tester.tap(field('Correo electrónico'));
    await tester.pump();
    expect(find.text('Escribe un teléfono de 10 dígitos.'), findsOneWidget);
    expect(
      tester
          .widget<KioskPrimaryButton>(
            find.widgetWithText(KioskPrimaryButton, 'Continuar'),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets(
    'acepta teclado físico, conserva el virtual y mantiene el cursor al final',
    (tester) async {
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
            child: RegistrationPage(onBack: () {}, onContinue: (_) async {}),
          ),
        ),
      );

      await tester.tap(find.text('Otro'));
      await tester.tap(field('Nombre'));
      await tester.pump();
      await tester.pump(AppMotion.keyboardShow);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.pump();

      final nameField = tester.widget<KioskTouchField>(field('Nombre'));
      expect(nameField.controller.text, 'Pa');
      expect(find.text('Q'), findsOneWidget);
      expect(nameField.controller.selection.isCollapsed, isTrue);
      expect(
        nameField.controller.selection.baseOffset,
        nameField.controller.text.length,
      );

      nameField.controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: nameField.controller.text.length,
      );
      await tester.tap(field('Nombre'));
      await tester.pump();
      expect(nameField.controller.selection.isCollapsed, isTrue);
      expect(
        nameField.controller.selection.baseOffset,
        nameField.controller.text.length,
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(nameField.controller.text, 'P');
      expect(tester.takeException(), isNull);
    },
  );
}
