import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:idb_shim/idb_shim.dart';
import 'package:kiosco_demo/data/local/indexed_db_interest_submission_repository.dart';
import 'package:kiosco_demo/data/models/registration_session.dart';
import 'package:kiosco_demo/data/models/visitor_registration.dart';
import 'package:kiosco_demo/data/remote/registration_api_client.dart';
import 'package:kiosco_demo/data/repositories/syncing_interest_submission_repository.dart';

void main() {
  test(
    'guarda primero local y marca sincronizado cuando responde la API',
    () async {
      final local = IndexedDbInterestSubmissionRepository(
        factory: idbFactoryMemory,
        databaseName:
            'kiosco-sync-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}',
      );
      final remote = _ControlledRemote();
      final repository = SyncingInterestSubmissionRepository(
        local: local,
        remote: remote,
        syncInterval: const Duration(days: 1),
      );
      addTearDown(repository.dispose);
      await repository.initialize();

      await repository.save(_session());
      await remote.started.future;

      var summary = await repository.getSummary();
      expect(summary.total, 1);
      expect(summary.pending, 1);
      expect(summary.synced, 0);

      final synchronization = repository.synchronize();
      remote.release.complete();
      await synchronization;

      summary = await repository.getSummary();
      expect(summary.pending, 0);
      expect(summary.synced, 1);
      expect(remote.submittedIds, [_session().sessionId]);
      expect(await repository.checkStorage(), isTrue);
      expect(await repository.checkServer(), isTrue);

      final deletion = await repository.deleteRecord(_session().sessionId);
      summary = await repository.getSummary();
      expect(summary.total, 0);
      expect(remote.deletedIds, [_session().sessionId]);
      expect(deletion.deletedEverywhere, isTrue);
    },
  );

  test('borra localmente aunque el servidor no tenga conexión', () async {
    final local = IndexedDbInterestSubmissionRepository(
      factory: idbFactoryMemory,
      databaseName:
          'kiosco-delete-offline-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}',
    );
    final remote = _OfflineDeleteRemote();
    final repository = SyncingInterestSubmissionRepository(
      local: local,
      remote: remote,
      syncInterval: const Duration(days: 1),
    );
    addTearDown(repository.dispose);
    await repository.initialize();

    await repository.save(_session());
    await repository.synchronize();

    final deletion = await repository.deleteRecord(_session().sessionId);
    final summary = await repository.getSummary();

    expect(summary.total, 0);
    expect(deletion.deletedLocally, isTrue);
    expect(deletion.deletedFromServer, isFalse);
    expect(deletion.deletedEverywhere, isFalse);
  });

  test('borra localmente si falta eliminar.php en el servidor', () async {
    final local = IndexedDbInterestSubmissionRepository(
      factory: idbFactoryMemory,
      databaseName:
          'kiosco-delete-404-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}',
    );
    final remote = _DeleteNotFoundRemote();
    final repository = SyncingInterestSubmissionRepository(
      local: local,
      remote: remote,
      syncInterval: const Duration(days: 1),
    );
    addTearDown(repository.dispose);
    await repository.initialize();

    await repository.save(_session());
    await repository.synchronize();

    final deletion = await repository.deleteRecord(_session().sessionId);

    expect(remote.deletionAttempts, 1);
    expect((await repository.getSummary()).total, 0);
    expect(deletion.deletedLocally, isTrue);
    expect(deletion.deletedFromServer, isFalse);
  });
}

class _ControlledRemote implements RegistrationRemoteGateway {
  final started = Completer<void>();
  final release = Completer<void>();
  final submittedIds = <String>[];
  final deletedIds = <String>[];

  @override
  Future<void> submit(RegistrationSession session) async {
    submittedIds.add(session.sessionId);
    if (!started.isCompleted) started.complete();
    await release.future;
  }

  @override
  Future<void> deleteRecord(String sessionId) async {
    deletedIds.add(sessionId);
  }

  @override
  Future<bool> isAvailable() async => true;

  @override
  void close() {
    if (!release.isCompleted) release.complete();
  }
}

class _OfflineDeleteRemote implements RegistrationRemoteGateway {
  @override
  Future<void> submit(RegistrationSession session) async {}

  @override
  Future<void> deleteRecord(String sessionId) {
    throw const RegistrationApiException('Sin conexión.');
  }

  @override
  Future<bool> isAvailable() async => false;

  @override
  void close() {}
}

class _DeleteNotFoundRemote implements RegistrationRemoteGateway {
  int deletionAttempts = 0;

  @override
  Future<void> submit(RegistrationSession session) async {}

  @override
  Future<void> deleteRecord(String sessionId) {
    deletionAttempts++;
    throw const RegistrationApiException(
      'No se encontró eliminar.php.',
      statusCode: 404,
    );
  }

  @override
  Future<bool> isAvailable() async => true;

  @override
  void close() {}
}

RegistrationSession _session() {
  return RegistrationSession(
    sessionId: 'KIO-20260827-550E8400-E29B-41D4-A716-446655440000',
    startedAt: DateTime(2026, 8, 27, 10),
    personType: VisitorProfile.professional,
    name: 'Pablo',
    company: 'Empresa Demo',
    email: 'pablo25@correo.com',
    phone: '6141234567',
    wantsInformation: true,
    interestPath: const [
      'Robótica & Automatización',
      'Automatización con Robots',
    ],
    completedAt: DateTime(2026, 8, 27, 10, 3),
    duration: const Duration(minutes: 3),
    kioskId: 'kiosco-prueba',
    eventId: 'evento-prueba',
  );
}
