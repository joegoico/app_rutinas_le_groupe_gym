import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:le_groupe_gym/core/theme/app_colors.dart';
import 'package:le_groupe_gym/core/theme/app_spacing.dart';
import 'package:le_groupe_gym/core/theme/app_theme.dart';
import 'package:le_groupe_gym/domain/entities/alumno_session.dart';
import 'package:le_groupe_gym/domain/repositories/auth_repository.dart';
import 'package:le_groupe_gym/main.dart';
import 'package:le_groupe_gym/presentation/providers/auth_provider.dart';

class _EmptySessionAuthRepository implements AuthRepository {
  const _EmptySessionAuthRepository();

  @override
  Future<AlumnoSession?> getSavedSession() async => null;

  @override
  Future<AlumnoSession> loginWithEmail(String rawEmail) {
    throw UnimplementedError();
  }

  @override
  Future<void> logout() async {}
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test(
    'AppTheme aplica estrictamente los tokens planos de Stitch en modo claro',
    () {
      final theme = AppTheme.lightTheme;

      expect(theme.brightness, Brightness.light);
      expect(theme.scaffoldBackgroundColor, const Color(0xFFF8F9FA));
      expect(theme.colorScheme.primary, const Color(0xFF1B365D));
      expect(theme.colorScheme.secondary, const Color(0xFFB8293D));
      expect(theme.colorScheme.surface, const Color(0xFFFFFFFF));
      expect(theme.colorScheme.outline, const Color(0xFFE2E8F0));
      expect(theme.cardTheme.elevation, 0);

      final cardShape = theme.cardTheme.shape as RoundedRectangleBorder;
      expect(cardShape.side.color, AppColors.border);
      expect(cardShape.side.width, AppSpacing.strokeThin);
    },
  );

  testWidgets('LeGroupeGymApp renderiza LoginScreen con soporte Claro/Oscuro (system)', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            const _EmptySessionAuthRepository(),
          ),
        ],
        child: const LeGroupeGymApp(),
      ),
    );
    await tester.pumpAndSettle();

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.themeMode, ThemeMode.system);
    expect(materialApp.darkTheme, isNotNull);
    expect(find.text('LE GROUPE GYM'), findsOneWidget);
    expect(find.text('Control de Ingreso'), findsOneWidget);
  });
}
