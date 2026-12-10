import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:le_groupe_gym/core/theme/app_semantic_colors.dart';
import 'package:le_groupe_gym/core/theme/app_theme.dart';
import 'package:le_groupe_gym/presentation/providers/theme_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ThemeModeNotifier & AppTheme dual (Claro / Oscuro)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    test('inicia en ThemeMode.system, alterna light/dark y persiste preferencia', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), ThemeMode.system);

      await container
          .read(themeModeProvider.notifier)
          .toggleTheme(Brightness.light);
      expect(container.read(themeModeProvider), ThemeMode.dark);

      await container
          .read(themeModeProvider.notifier)
          .toggleTheme(Brightness.dark);
      expect(container.read(themeModeProvider), ThemeMode.light);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('le_groupe_theme_mode'), 'light');
    });

    test('AppTheme.darkTheme expone AppSemanticColors.dark plano sin elevación', () {
      final dark = AppTheme.darkTheme;
      expect(dark.brightness, Brightness.dark);
      expect(dark.scaffoldBackgroundColor, AppSemanticColors.dark.canvas);
      expect(dark.cardTheme.elevation, 0);
      expect(
        dark.extension<AppSemanticColors>(),
        equals(AppSemanticColors.dark),
      );
    });
  });
}
