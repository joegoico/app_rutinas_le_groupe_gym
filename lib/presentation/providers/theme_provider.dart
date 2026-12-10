import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Controlador reactivo del modo visual (`ThemeMode.system` por defecto, D1)
/// con persistencia local en [SharedPreferences].
class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const String _prefsKey = 'le_groupe_theme_mode';

  @override
  ThemeMode build() {
    Future<void>.microtask(_loadSavedPreference);
    return ThemeMode.system;
  }

  /// Lee la preferencia guardada en el dispositivo (`light`, `dark` o `system`).
  Future<void> _loadSavedPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      if (!ref.mounted || saved == null) return;
      state = switch (saved) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
    } catch (_) {
      // En tests sin plugin inicializado mantiene ThemeMode.system sin fallar.
    }
  }

  /// Alterna entre modo claro y modo oscuro tomando como referencia [currentBrightness].
  Future<void> toggleTheme(Brightness currentBrightness) {
    final next = currentBrightness == Brightness.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    return setThemeMode(next);
  }

  /// Establece explícitamente [mode] y lo persiste localmente en [SharedPreferences].
  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      };
      await prefs.setString(_prefsKey, value);
    } catch (_) {
      // Best-effort en entornos de test.
    }
  }
}

/// Proveedor global del modo de tema activo (`light`, `dark` o `system`).
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
