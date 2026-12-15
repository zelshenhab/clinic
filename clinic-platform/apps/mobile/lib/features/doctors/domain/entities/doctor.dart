class DoctorSpecialty {
  const DoctorSpecialty(this.id, this.name);
  final String id;
  final Map<String, String> name;
}

class Doctor {
  const Doctor({
    required this.id,
    required this.clinicId,
    required this.name,
    required this.description,
    required this.title,
    this.photoUrl,
    this.experienceYears,
    this.startingPrice,
    this.specialties = const [],
    this.rating,
    this.reviewCount = 0,
  });
  final String id, clinicId;
  final Map<String, String> name, description, title;
  final String? photoUrl;
  final int? experienceYears;
  final double? startingPrice;
  final List<DoctorSpecialty> specialties;
  // Average of published patient reviews (1–5), null until the first review.
  final double? rating;
  final int reviewCount;
}
