import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:clinic_mobile/app/router/route_guard.dart';
import 'package:clinic_mobile/core/localization/app_localizations.dart';
import 'package:clinic_mobile/core/network/clinic_scope.dart';
import 'package:clinic_mobile/features/authentication/domain/entities/auth_identity.dart';
import 'package:clinic_mobile/features/authentication/domain/usecases/auth_actions.dart';
import 'package:clinic_mobile/features/authentication/presentation/bloc/auth_cubit.dart';
import 'package:clinic_mobile/features/authentication/presentation/pages/profile_completion_page.dart';
import 'support/fakes.dart';

void main() {
  testWidgets(
    'onboarding saves chosen birth date and opens family setup despite the auth redirect',
    (tester) async {
      final source = FakeAuth()
            ..identity = const AuthIdentity('test-user', '+12025550123'),
          profiles = FakeProfiles();
      final auth = AuthCubit(AuthActions(source, profiles), ClinicScope());
      await auth.restore();
      final refresh = ValueNotifier<int>(0),
          sub = auth.stream.listen((_) => refresh.value++);
      final router = GoRouter(
        initialLocation: '/profile-completion',
        refreshListenable: refresh,
        redirect: (_, s) => guardRoute(
          path: s.uri.path,
          ready: true,
          clinicSelected: true,
          auth: auth.state,
        ),
        routes: [
          GoRoute(
            path: '/profile-completion',
            builder: (_, _) => const ProfileCompletionPage(),
          ),
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: Text('Home target')),
          ),
          GoRoute(
            path: '/family',
            builder: (_, _) =>
                const Scaffold(body: Text('Family setup target')),
          ),
        ],
      );
      await tester.pumpWidget(
        BlocProvider.value(
          value: auth,
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'Demo Patient');
      await tester.tap(find.byType(TextFormField).at(2));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Switch to input'));
      await tester.pumpAndSettle();
      final date = find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(date, '05/06/1995');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      final save = find.text('Save and add a family member');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(profiles.profile!.dateOfBirth, DateTime(1995, 5, 6));
      expect(find.text('Family setup target'), findsOneWidget);
      // Family opens on top of home, so the patient can go back.
      expect(router.canPop(), isTrue);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Home target'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      router.dispose();
      await tester.runAsync(() async {
        await sub.cancel();
        await auth.close();
        await source.events.close();
      });
      refresh.dispose();
    },
  );
  testWidgets(
    'existing patients can edit details and birth date without being redirected to onboarding',
    (tester) async {
      final source = FakeAuth()
            ..identity = const AuthIdentity('test-user', '+12025550123'),
          profiles = FakeProfiles()
            ..profile = PatientProfile(
              id: 'test-user',
              fullName: 'Existing Patient',
              dateOfBirth: DateTime(1990, 1, 2),
            );
      final auth = AuthCubit(AuthActions(source, profiles), ClinicScope());
      await auth.restore();
      final router = GoRouter(
        initialLocation: '/profile/edit',
        routes: [
          GoRoute(
            path: '/profile/edit',
            builder: (_, _) => const ProfileCompletionPage(editing: true),
          ),
          GoRoute(
            path: '/profile',
            builder: (_, _) => const Scaffold(body: Text('Profile target')),
          ),
        ],
      );
      await tester.pumpWidget(
        BlocProvider.value(
          value: auth,
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Existing Patient'), findsOneWidget);
      expect(find.text('Jan 2, 1990'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).first,
        'Updated Patient',
      );
      final save = find.text('Save');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(auth.state.status, AuthStatus.authenticated);
      expect(profiles.profile!.dateOfBirth, DateTime(1990, 1, 2));
      expect(find.text('Profile target'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      router.dispose();
      await tester.runAsync(() async {
        await auth.close();
        await source.events.close();
      });
    },
  );
  testWidgets(
    'saving edits and adding a relative opens family with a way back to the profile',
    (tester) async {
      final source = FakeAuth()
            ..identity = const AuthIdentity('test-user', '+12025550123'),
          profiles = FakeProfiles()
            ..profile = PatientProfile(
              id: 'test-user',
              fullName: 'Existing Patient',
            );
      final auth = AuthCubit(AuthActions(source, profiles), ClinicScope());
      await auth.restore();
      final router = GoRouter(
        initialLocation: '/profile/edit',
        routes: [
          GoRoute(
            path: '/profile/edit',
            builder: (_, _) => const ProfileCompletionPage(editing: true),
          ),
          GoRoute(
            path: '/profile',
            builder: (_, _) => const Scaffold(body: Text('Profile target')),
          ),
          GoRoute(
            path: '/family',
            builder: (_, _) => const Scaffold(body: Text('Family target')),
          ),
        ],
      );
      await tester.pumpWidget(
        BlocProvider.value(
          value: auth,
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final save = find.text('Save and add a family member');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('Family target'), findsOneWidget);
      expect(router.canPop(), isTrue);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Profile target'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      router.dispose();
      await tester.runAsync(() async {
        await auth.close();
        await source.events.close();
      });
    },
  );
}
