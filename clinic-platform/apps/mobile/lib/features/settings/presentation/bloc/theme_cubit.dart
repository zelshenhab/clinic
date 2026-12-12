import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/storage/preferences.dart';

/// Light, dark or follow the system; persisted like the app language.
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this.preferences) : super(_parse(preferences.read('theme')));
  final Preferences preferences;

  static ThemeMode _parse(String? value) => switch (value) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  Future<void> select(ThemeMode mode) async {
    await preferences.write('theme', mode.name);
    emit(mode);
  }
}
