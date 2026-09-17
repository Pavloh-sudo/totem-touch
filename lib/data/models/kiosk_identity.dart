class KioskIdentity {
  const KioskIdentity({required this.kioskName, required this.eventName});

  final String kioskName;
  final String eventName;

  Map<String, Object?> toJson() {
    return {'kioskName': kioskName, 'eventName': eventName};
  }

  factory KioskIdentity.fromJson(Map<String, Object?> json) {
    return KioskIdentity(
      kioskName: json['kioskName']! as String,
      eventName: json['eventName']! as String,
    );
  }
}
