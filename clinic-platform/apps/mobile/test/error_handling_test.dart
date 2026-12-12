import 'package:clinic_mobile/core/errors/app_exception.dart';
import 'package:clinic_mobile/core/network/clinic_scope.dart';
import 'package:clinic_mobile/core/network/scoped_list_cubit.dart';
import 'package:clinic_mobile/core/widgets/app_error_fallback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AppException.from keeps known failures and maps the rest', () {
    const known = AppException(FailureKind.network);
    expect(AppException.from(known), same(known));
    expect(AppException.from(StateError('bug')).kind, FailureKind.unknown);
    expect(
      AppException.from(const FormatException()).kind,
      FailureKind.unknown,
    );
  });

  test('a list never stays loading when something unexpected fails', () async {
    final cubit = ScopedListCubit<int>(
      ClinicScope(),
      (_, _) async => throw StateError('unexpected'),
    );
    await cubit.load('clinic');
    expect(cubit.state.status, ListStatus.error);
    expect(cubit.state.failure, FailureKind.unknown);
    await cubit.close();
  });

  test('a list still reports typed failures', () async {
    final cubit = ScopedListCubit<int>(
      ClinicScope(),
      (_, _) async => throw const AppException(FailureKind.timeout),
    );
    await cubit.load('clinic');
    expect(cubit.state.failure, FailureKind.timeout);
    await cubit.close();
  });

  testWidgets('release fallback renders a calm message', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AppErrorFallback()));
    expect(find.textContaining('could not be shown'), findsOneWidget);
  });
}
