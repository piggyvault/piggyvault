import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Holds the user's System / Light / Dark preference and persists it with
/// `shared_preferences`.
class ThemeModeCubit extends Cubit<ThemeMode> {
  ThemeModeCubit() : super(ThemeMode.system);

  static const String preferenceKey = 'piggy.theme_mode';

  /// Restores the persisted preference, keeping [ThemeMode.system] when none
  /// is stored or the stored value is unknown.
  Future<void> load() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final String? stored = preferences.getString(preferenceKey);
    final ThemeMode mode = ThemeMode.values.firstWhere(
      (ThemeMode value) => value.name == stored,
      orElse: () => ThemeMode.system,
    );
    if (!isClosed) {
      emit(mode);
    }
  }

  /// Applies [mode] immediately and persists it.
  Future<void> set(ThemeMode mode) async {
    emit(mode);
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    await preferences.setString(preferenceKey, mode.name);
  }
}
