import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'core/widgets/app_error_fallback.dart';
import 'core/errors/app_diagnostics.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'app/app.dart';
import 'app/di/dependencies.dart';
import 'core/config/app_config.dart';
import 'app/bootstrap/bootstrap_error_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  FlutterError.onError = (details) {
    AppDiagnostics.report('flutter_error', details.exception);
    // Keep the detailed red error screen and console output while developing.
    if (kDebugMode) FlutterError.presentError(details);
  };
  // In release a broken widget shows a calm message instead of a grey box.
  if (kReleaseMode) {
    ErrorWidget.builder = (_) => const AppErrorFallback();
  }
  PlatformDispatcher.instance.onError = (error, stack) {
    AppDiagnostics.report('platform_error', error);
    return true;
  };
  try {
    final dependencies = await configureDependencies(AppConfig.environment);
    runApp(ClinicApp(dependencies: dependencies));
  } catch (error) {
    AppDiagnostics.report('bootstrap_error', error);
    runApp(BootstrapErrorApp(retry: main));
  }
}
