import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

/// App theme state.
///
/// Dark is the default. Account preferences select light, dark or the system theme.
@injectable
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit() : super(ThemeMode.dark);

  /// Restore the default theme.
  void setDark() => emit(ThemeMode.dark);

  /// Explicit light appearance.
  void setLight() => emit(ThemeMode.light);
  void setMode(String mode) => emit(switch (mode) {
    'light' => ThemeMode.light,
    'system' => ThemeMode.system,
    _ => ThemeMode.dark,
  });
}
