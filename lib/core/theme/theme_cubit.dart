import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

/// App theme state.
///
/// Bonde is dark-first (locked dark in v1). This cubit is the single seam
/// where light-mode support can be added later without touching screens.
@injectable
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit() : super(ThemeMode.dark);

  /// Dark is the locked default; no-op that documents the constraint.
  void setDark() => emit(ThemeMode.dark);

  /// Reserved for a future light-mode rollout. Currently ignored (dark only).
  void setLight() {}
}
