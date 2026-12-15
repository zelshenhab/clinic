import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:clinic_mobile/core/cancellation/request_cancellation.dart';
import 'package:clinic_mobile/core/localization/app_localizations.dart';
import 'package:clinic_mobile/core/theme/app_theme.dart';
import 'package:clinic_mobile/features/appointments/domain/entities/appointment.dart';
import 'package:clinic_mobile/features/appointments/domain/repositories/patient_tools_repository.dart';
import 'package:clinic_mobile/features/appointments/presentation/widgets/review_sheet.dart';
import 'package:clinic_mobile/features/doctors/data/models/doctor_model.dart';
import 'package:clinic_mobile/features/doctors/presentation/widgets/doctor_extras.dart';
import 'package:clinic_mobile/features/home/presentation/widgets/next_appointment_card.dart';
import 'patient_tools_test.dart' show repository;
import 'support/catalog_fixtures.dart';
import 'support/fakes.dart' show clinicA;

class MockTools extends Mock implements PatientToolsRepository {}

class FakeToken extends Fake implements RequestCancellation {}

NearestAppointment slot(String doctor, String at) => NearestAppointment(
  doctorId: doctor,
  serviceId: 's',
  doctorName: const {},
  serviceName: const {},
  startsAt: DateTime.parse(at),
  price: 1000,
);

Widget app(Widget child) => MaterialApp(
  theme: clinicTheme(),
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  setUpAll(() {
    tzdata.initializeTimeZones();
    registerFallbackValue(FakeToken());
  });

  test('doctor rating is parsed and odd values hide the stars', () {
    final rated = DoctorModel.parse({
      ...doctorJson(clinicA.id),
      'rating': 4.8,
      'review_count': 12,
    }, clinicA.id);
    expect(rated.rating, 4.8);
    expect(rated.reviewCount, 12);
    final odd = DoctorModel.parse({
      ...doctorJson(clinicA.id),
      'rating': 9,
      'review_count': -3,
    }, clinicA.id);
    expect(odd.rating, isNull);
    expect(odd.reviewCount, 0);
    final none = DoctorModel.parse(doctorJson(clinicA.id), clinicA.id);
    expect(none.rating, isNull);
  });

  test(
    'next slots keep the earliest time per doctor and cache briefly',
    () async {
      final tools = MockTools();
      var now = DateTime(2026, 12, 1, 9);
      when(() => tools.nearest(any(), any(), any())).thenAnswer(
        (_) async => NearestResults(
          [
            slot('a', '2026-12-02T10:00:00Z'),
            slot('b', '2026-12-01T12:00:00Z'),
            slot('a', '2026-12-01T15:00:00Z'),
          ],
          const {},
          '2026-12-14',
          false,
        ),
      );
      final slots = DoctorNextSlots(tools, now: () => now);
      final first = await slots.forClinic('c');
      expect(first['a'], DateTime.parse('2026-12-01T15:00:00Z'));
      expect(first['b'], DateTime.parse('2026-12-01T12:00:00Z'));
      await slots.forClinic('c');
      verify(() => tools.nearest('c', any(), any())).called(1);
      now = now.add(DoctorNextSlots.ttl);
      await slots.forClinic('c');
      verify(() => tools.nearest('c', any(), any())).called(1);
    },
  );

  test('a failed lookup shows nothing and is retried next time', () async {
    final tools = MockTools();
    when(() => tools.nearest(any(), any(), any())).thenThrow(Exception('down'));
    final slots = DoctorNextSlots(tools);
    expect(await slots.forClinic('c'), isEmpty);
    await slots.forClinic('c');
    verify(() => tools.nearest('c', any(), any())).called(2);
  });

  test('a review is sent as PUT with rating and trimmed comment', () async {
    final calls = <RequestOptions>[];
    await repository(calls).review('clinic', 'visit', 4, '  Very kind  ');
    expect(calls.single.method, 'PUT');
    expect(
      calls.single.path,
      endsWith('/clinics/clinic/booking/appointments/visit/review'),
    );
    expect(calls.single.data, {'rating': 4, 'comment': 'Very kind'});
  });

  testWidgets('rating sheet needs a star before it can be sent', (
    tester,
  ) async {
    final tools = MockTools();
    when(
      () => tools.review(any(), any(), any(), any()),
    ).thenAnswer((_) async {});
    bool? saved;
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => saved = await showReviewSheet(
              context,
              tools: tools,
              clinicId: 'clinic',
              appointmentId: 'visit',
              doctorName: 'Dr Test',
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final submit = find.widgetWithText(FilledButton, 'Submit');
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tester.tap(find.bySemanticsLabel('4 stars'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Great');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    verify(() => tools.review('clinic', 'visit', 4, 'Great')).called(1);
    expect(saved, isTrue);
  });

  testWidgets('next appointment card shows time, doctor and service', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        NextAppointmentCard(
          timezone: 'Europe/Moscow',
          appointment: Appointment(
            id: 'a',
            clinicId: 'c',
            status: 'confirmed',
            startsAt: DateTime.now().toUtc().add(const Duration(days: 3)),
            doctorName: const {'en': 'Dr Vetrova'},
            serviceName: const {'en': 'Consultation'},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Dr Vetrova'), findsOneWidget);
    expect(find.text('Consultation'), findsOneWidget);
    expect(find.text('Next appointment'), findsOneWidget);
  });
}
