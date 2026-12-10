import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:le_groupe_gym/core/theme/app_colors.dart';
import 'package:le_groupe_gym/core/theme/app_spacing.dart';
import 'package:le_groupe_gym/core/theme/app_theme.dart';
import 'package:le_groupe_gym/presentation/widgets/action_confirmation_dialog.dart';

Widget _wrapWithApp(Widget child) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    themeMode: ThemeMode.light,
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('ActionConfirmationConfig presets', () {
    test('provee textos diferenciados por cada disparador manteniendo el mismo modelo', () {
      const logout = ActionConfirmationConfig.logout();
      final rename = ActionConfirmationConfig.renameRoutine(
        newName: 'Fuerza 4 Días',
      );
      final swap = ActionConfirmationConfig.swapExercise(
        currentExercise: 'Press Banca',
        newExercise: 'Press con Mancuernas',
      );
      final request = ActionConfirmationConfig.permanentChangeRequest(
        exerciseName: 'Sentadilla Barra',
      );
      const cancelWorkout = ActionConfirmationConfig.cancelWorkout();
      final finishIncomplete = ActionConfirmationConfig.finishWorkout(
        incompleteItems: const ['Bloque 2 · Fondos en Paralelas'],
      );

      expect(logout.title, isNotEmpty);
      expect(rename.message, contains('Fuerza 4 Días'));
      expect(swap.message, contains('Press Banca'));
      expect(swap.message, contains('Press con Mancuernas'));
      expect(request.message, contains('Sentadilla Barra'));
      expect(cancelWorkout.isDestructive, isTrue);
      expect(finishIncomplete.details, ['Bloque 2 · Fondos en Paralelas']);
    });
  });

  group('ActionConfirmationDialog (Widget único reutilizable)', () {
    testWidgets('renderiza el mismo widget plano de Stitch cambiando solo los textos', (
      tester,
    ) async {
      const config = ActionConfirmationConfig(
        title: 'Cambiar ejercicio',
        message: '¿Querés reemplazar Press Plano únicamente en esta sesión?',
        confirmLabel: 'Reemplazar',
        cancelLabel: 'Volver',
        details: ['Afecta solo la sesión en curso'],
      );

      await tester.pumpWidget(
        _wrapWithApp(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => ActionConfirmationDialog.show(
                context,
                config: config,
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      expect(find.byType(ActionConfirmationDialog), findsOneWidget);
      expect(find.text('Cambiar ejercicio'), findsOneWidget);
      expect(
        find.text('¿Querés reemplazar Press Plano únicamente en esta sesión?'),
        findsOneWidget,
      );
      expect(find.text('Reemplazar'), findsOneWidget);
      expect(find.text('Volver'), findsOneWidget);
      expect(find.text('Afecta solo la sesión en curso'), findsOneWidget);

      // Verifica diseño plano sin sombras y con borde 1px #E2E8F0
      final dialog = tester.widget<Dialog>(find.byType(Dialog));
      expect(dialog.elevation, 0);
      expect(dialog.backgroundColor, AppColors.cardSurface);
      final shape = dialog.shape as RoundedRectangleBorder;
      expect(shape.side.color, AppColors.border);
      expect(shape.side.width, AppSpacing.strokeThin);
    });

    testWidgets('show retorna true al confirmar y false al cancelar o cerrar con X', (
      tester,
    ) async {
      final results = <bool>[];
      const config = ActionConfirmationConfig.logout();

      await tester.pumpWidget(
        _wrapWithApp(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                final ok = await ActionConfirmationDialog.show(
                  context,
                  config: config,
                );
                results.add(ok);
              },
              child: const Text('Disparar'),
            ),
          ),
        ),
      );

      // 1. Cancelar con botón secundario
      await tester.tap(find.text('Disparar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmation_cancel_button')));
      await tester.pumpAndSettle();

      // 2. Cerrar con botón X superior
      await tester.tap(find.text('Disparar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmation_close_button')));
      await tester.pumpAndSettle();

      // 3. Confirmar con botón primario
      await tester.tap(find.text('Disparar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmation_confirm_button')));
      await tester.pumpAndSettle();

      expect(results, [false, false, true]);
    });

    testWidgets('execute corre onConfirm solo cuando se confirma y onCancel al cancelar', (
      tester,
    ) async {
      var confirmCount = 0;
      var cancelCount = 0;

      await tester.pumpWidget(
        _wrapWithApp(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => ActionConfirmationDialog.execute(
                context,
                config: const ActionConfirmationConfig.cancelWorkout(),
                onConfirm: () async {
                  confirmCount++;
                },
                onCancel: () {
                  cancelCount++;
                },
              ),
              child: const Text('Ejecutar'),
            ),
          ),
        ),
      );

      // Cancelación
      await tester.tap(find.text('Ejecutar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmation_cancel_button')));
      await tester.pumpAndSettle();

      expect(confirmCount, 0);
      expect(cancelCount, 1);

      // Confirmación
      await tester.tap(find.text('Ejecutar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmation_confirm_button')));
      await tester.pumpAndSettle();

      expect(confirmCount, 1);
      expect(cancelCount, 1);
    });
  });
}
