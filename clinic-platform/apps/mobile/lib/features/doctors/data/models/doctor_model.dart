import '../../../../core/catalog/catalog_parser.dart';
import '../../domain/entities/doctor.dart';

class DoctorModel {
  static Doctor parse(dynamic data, String clinic) => CatalogParser.safe(() {
    final r = CatalogParser.object(data);
    CatalogParser.clinic(r, clinic);
    return Doctor(
      id: CatalogParser.id(r['id']),
      clinicId: clinic,
      name: CatalogParser.text(r['name']),
      description: CatalogParser.text(r['description']),
      title: CatalogParser.text(r['professional_title']),
      photoUrl: r['photo_url'] as String?,
      experienceYears: r['experience_years'] == null
          ? null
          : CatalogParser.integer(r['experience_years'], max: 80),
      startingPrice: r['starting_price_rub'] == null
          ? null
          : CatalogParser.price(r['starting_price_rub']),
      rating: _rating(r['rating']),
      reviewCount: r['review_count'] is int && (r['review_count'] as int) > 0
          ? r['review_count'] as int
          : 0,
      specialties: (r['specialties'] as List)
          .map(
            (s) => DoctorSpecialty(
              CatalogParser.id(s['id']),
              CatalogParser.text(s['name']),
            ),
          )
          .toList(),
    );
  });

  // Ratings are decoration: an odd value hides the stars instead of failing
  // the whole doctor.
  static double? _rating(dynamic value) {
    final number = value is num
        ? value.toDouble()
        : value is String
        ? double.tryParse(value)
        : null;
    return number != null && number >= 1 && number <= 5 ? number : null;
  }
}
