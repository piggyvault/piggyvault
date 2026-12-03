import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piggy_flutter/blocs/theme_mode/theme_mode.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('defaults to system when nothing is stored', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final ThemeModeCubit cubit = ThemeModeCubit();
    addTearDown(cubit.close);

    expect(cubit.state, ThemeMode.system);
    await cubit.load();
    expect(cubit.state, ThemeMode.system);
  });

  test('persists the selection and restores it in a new cubit', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final ThemeModeCubit cubit = ThemeModeCubit();
    await cubit.set(ThemeMode.dark);
    expect(cubit.state, ThemeMode.dark);
    await cubit.close();

    final SharedPreferences preferences = await SharedPreferences.getInstance();
    expect(preferences.getString(ThemeModeCubit.preferenceKey), 'dark');

    final ThemeModeCubit restored = ThemeModeCubit();
    addTearDown(restored.close);
    await restored.load();
    expect(restored.state, ThemeMode.dark);
  });

  test('restores a stored value set before startup', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      ThemeModeCubit.preferenceKey: 'light',
    });
    final ThemeModeCubit cubit = ThemeModeCubit();
    addTearDown(cubit.close);

    await cubit.load();
    expect(cubit.state, ThemeMode.light);
  });

  test('falls back to system for an unknown stored value', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      ThemeModeCubit.preferenceKey: 'sepia',
    });
    final ThemeModeCubit cubit = ThemeModeCubit();
    addTearDown(cubit.close);

    await cubit.load();
    expect(cubit.state, ThemeMode.system);
  });
}
