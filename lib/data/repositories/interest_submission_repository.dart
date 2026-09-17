import '../models/registration_session.dart';
import '../models/kiosk_identity.dart';
import '../models/stored_registration.dart';

class RegistrationStorageSummary {
  const RegistrationStorageSummary({
    required this.total,
    required this.pending,
    required this.synced,
    required this.lastRegistrationAt,
  });

  final int total;
  final int pending;
  final int synced;
  final DateTime? lastRegistrationAt;
}

class RegistrationDeletionResult {
  const RegistrationDeletionResult({
    required this.deletedLocally,
    required this.deletedFromServer,
  });

  final bool deletedLocally;
  final bool deletedFromServer;

  bool get deletedEverywhere => deletedLocally && deletedFromServer;
}

abstract interface class InterestSubmissionRepository {
  Future<void> initialize();

  Future<KioskIdentity?> getKioskIdentity();

  Future<void> saveKioskIdentity(KioskIdentity identity);

  Future<void> save(RegistrationSession session);

  Future<List<StoredRegistration>> getAll();

  Future<RegistrationDeletionResult> deleteRecord(String sessionId);

  Future<RegistrationStorageSummary> getSummary();

  Future<bool> checkStorage();

  Future<bool> checkServer();

  Future<void> synchronize();

  Future<void> clearAll();
}

abstract interface class SyncableInterestSubmissionRepository
    implements InterestSubmissionRepository {
  Future<List<StoredRegistration>> getPending();

  Future<void> markSynced(String sessionId);
}
