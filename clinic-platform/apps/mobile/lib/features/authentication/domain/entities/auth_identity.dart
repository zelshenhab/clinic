class AuthIdentity {
  const AuthIdentity(this.id, this.phone);
  final String id, phone;
}

class PatientProfile {
  const PatientProfile({
    required this.id,
    required this.fullName,
    this.email,
    this.dateOfBirth,
  });
  final String id, fullName;
  final String? email;
  final DateTime? dateOfBirth;
  bool get complete => fullName.trim().length >= 2;
}
