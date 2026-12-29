import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/configuration/kiosk_configuration.dart';
import '../core/session/registration_session_controller.dart';
import '../data/local/indexed_db_interest_submission_repository.dart';
import '../data/remote/registration_api_client.dart';
import '../data/repositories/syncing_interest_submission_repository.dart';
import 'app_preloader.dart';
import 'app_router.dart';

class KioscoApp extends StatefulWidget {
  const KioscoApp({super.key});

  @override
  State<KioscoApp> createState() => _KioscoAppState();
}

class _KioscoAppState extends State<KioscoApp> {
  late final RegistrationSessionController _sessionController;
  late final SyncingInterestSubmissionRepository _interestRepository;

  @override
  void initState() {
    super.initState();
    _sessionController = RegistrationSessionController(
      kioskId: KioskConfiguration.kioskId,
      eventId: KioskConfiguration.eventId,
    );
    _interestRepository = SyncingInterestSubmissionRepository(
      local: IndexedDbInterestSubmissionRepository(),
      remote: RegistrationApiClient(baseUri: KioskConfiguration.apiBaseUri),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RegistrationSessionScope(
      controller: _sessionController,
      child: MaterialApp(
        title: 'Kiosco interactivo',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.kiosk,
        initialRoute: AppRouter.attract,
        builder: (context, child) => AppPreloader(
          repository: _interestRepository,
          sessionController: _sessionController,
          child: child ?? const SizedBox.shrink(),
        ),
        onGenerateRoute: (settings) => AppRouter.onGenerateRoute(
          settings,
          repository: _interestRepository,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _interestRepository.dispose();
    _sessionController.dispose();
    super.dispose();
  }
}
