import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiosco_demo/app/kiosk_shell.dart';
import 'package:kiosco_demo/core/session/registration_session_controller.dart';
import 'package:kiosco_demo/core/theme/app_theme.dart';
import 'package:kiosco_demo/data/export/kiosk_excel_exporter.dart';
import 'package:kiosco_demo/data/local/memory_interest_submission_repository.dart';
import 'package:kiosco_demo/data/models/registration_session.dart';
import 'package:kiosco_demo/data/models/visitor_registration.dart';
import 'package:kiosco_demo/features/admin/presentation/admin_screen.dart';
import 'package:kiosco_demo/shared/keyboard/kiosk_virtual_keyboard.dart';

void main() {
  testWidgets('exige dos confirmaciones antes de borrar registros locales', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 768);
    addTearDown(tester.view.reset);

    final repository = MemoryInterestSubmissionRepository();
    final sessionController = RegistrationSessionController();
    addTearDown(sessionController.dispose);
    await repository.save(_session());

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
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Estado de guardado'), findsOneWidget);
    expect(find.text('En este kiosco'), findsOneWidget);
    expect(find.text('Servidor'), findsOneWidget);
    expect(find.textContaining('se conectará después'), findsNothing);
    expect(find.text('Reiniciar registros de prueba'), findsOneWidget);
    expect(find.text('Gestionar registros'), findsOneWidget);
    expect(find.text('Activar pantalla completa'), findsOneWidget);
    expect(
      find.textContaining('Solo borra los registros de este navegador'),
      findsNothing,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Reiniciar registros de prueba'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('¿Estás seguro?'), findsOneWidget);
    expect(repository.submissions, hasLength(1));

    await tester.tap(find.text('Continuar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('¿De verdad estás seguro?'), findsOneWidget);
    expect(repository.submissions, hasLength(1));

    await tester.tap(find.text('Sí, borrar registros'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(repository.submissions, isEmpty);
    expect(find.text('¿De verdad estás seguro?'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('guarda el nombre del kiosco y evento para registros nuevos', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 768);
    addTearDown(tester.view.reset);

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

    expect(find.text('Kiosco: kiosco-01'), findsOneWidget);
    expect(find.text('Evento: evento-demo'), findsOneWidget);

    await tester.tap(
      find.bySemanticsLabel('Cambiar nombre del kiosco y evento'),
    );
    await tester.pump();
    expect(find.text('Identificar este kiosco'), findsOneWidget);
    expect(find.byType(KioskVirtualKeyboard), findsOneWidget);
    expect(find.text('123'), findsOneWidget);

    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('kiosk-name-field')),
        matching: find.byType(TextField),
      ),
      'Recepción norte',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('event-name-field')),
        matching: find.byType(TextField),
      ),
      'Expo Manufactura 2026',
    );
    await tester.tap(find.text('Guardar datos'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Kiosco: Recepción norte'), findsOneWidget);
    expect(find.text('Evento: Expo Manufactura 2026'), findsOneWidget);
    final storedIdentity = await repository.getKioskIdentity();
    expect(storedIdentity?.kioskName, 'Recepción norte');
    expect(storedIdentity?.eventName, 'Expo Manufactura 2026');

    final session = sessionController.begin();
    expect(session.kioskId, 'Recepción norte');
    expect(session.eventId, 'Expo Manufactura 2026');
    expect(tester.takeException(), isNull);
  });

  testWidgets('permite revisar y borrar un registro individual', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 768);
    addTearDown(tester.view.reset);

    final repository = MemoryInterestSubmissionRepository();
    final sessionController = RegistrationSessionController();
    addTearDown(sessionController.dispose);
    await repository.save(_session());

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

    await tester.tap(find.text('Gestionar registros'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Registros guardados'), findsOneWidget);
    expect(find.text('Registro de prueba'), findsOneWidget);
    final recordsScrollbar = tester.widget<Scrollbar>(find.byType(Scrollbar));
    expect(recordsScrollbar.controller, isNotNull);
    expect(recordsScrollbar.controller!.hasClients, isTrue);

    await tester.tap(
      find.byKey(const ValueKey('delete-record-KIO-20260828-PRUEBA')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('¿Estás seguro?'), findsOneWidget);
    expect(find.byType(KioskVirtualKeyboard), findsNothing);
    expect(find.text('Sí, borrar registro'), findsOneWidget);
    expect(find.text('No, conservarlo'), findsOneWidget);

    await tester.tap(find.text('Sí, borrar registro'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(repository.submissions, isEmpty);
    expect(find.text('No hay registros guardados.'), findsOneWidget);
    expect(
      find.text(
        'Registro eliminado de este kiosco. No se pudo confirmar el borrado en el servidor; su copia podría seguir ahí.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('close-admin-records')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Registros guardados'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

RegistrationSession _session() {
  return RegistrationSession(
    sessionId: 'KIO-20260828-PRUEBA',
    startedAt: DateTime(2026, 8, 28, 10),
    personType: VisitorProfile.professional,
    name: 'Registro de prueba',
    company: 'Empresa Demo',
    email: 'prueba1@correo.com',
    phone: '6141234567',
    wantsInformation: true,
    interestPath: const [
      'Robótica & Automatización',
      'Automatización con Robots',
    ],
    completedAt: DateTime(2026, 8, 28, 10, 2),
    duration: const Duration(minutes: 2),
    kioskId: 'kiosco-prueba',
    eventId: 'evento-prueba',
  );
}
