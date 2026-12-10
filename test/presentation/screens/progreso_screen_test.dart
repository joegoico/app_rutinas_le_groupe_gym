import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:le_groupe_gym/core/theme/app_theme.dart';
import 'package:le_groupe_gym/domain/entities/alumno_session.dart';
import 'package:le_groupe_gym/domain/entities/catalog_result.dart';
import 'package:le_groupe_gym/domain/entities/progress_entities.dart';
import 'package:le_groupe_gym/presentation/providers/progress_provider.dart';
import 'package:le_groupe_gym/presentation/screens/progreso/progreso_screen.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  final testSession = AlumnoSession(
    idAlumno: 'alumno-1',
    nombre: 'Carolina',
    apellido: 'Flores',
    mail: 'carofloresmara@gmail.com',
    accessToken: 'jwt-token',
    authenticatedAt: DateTime.utc(2026, 12, 6),
  );

  List<ExerciseProgressSummary> buildSampleSummaries() {
    return ExerciseProgressSummary.buildFromEntries([
      RecordedSetEntry(
        idSerie: 1,
        idSesion: 10,
        idEjercicio: 305,
        nombreEjercicio: 'Press de Banca Plano',
        numeroSerie: 1,
        pesoKg: 75,
        repeticiones: 8,
        fecha: DateTime.utc(2026, 11, 14, 18, 0),
      ),
      RecordedSetEntry(
        idSerie: 2,
        idSesion: 10,
        idEjercicio: 305,
        nombreEjercicio: 'Press de Banca Plano',
        numeroSerie: 2,
        pesoKg: 85,
        repeticiones: 6,
        fecha: DateTime.utc(2026, 11, 14, 18, 5),
      ),
    ]);
  }

  testWidgets(
    'muestra PR único, banners condicionales por métrica (Series/Reps y 1RM) y desglose cronológico',
    (tester) async {
      final summaries = buildSampleSummaries();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            progressHistoryProvider.overrideWith(
              (ref) async => CatalogResult<List<ExerciseProgressSummary>>(
                data: summaries,
                origin: DataOrigin.remote,
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: ProgresoScreen(session: testSession, showBottomNavBar: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Selector + PR único + sin banner explicativo en Peso (kg)
      expect(find.text('Press de Banca Plano'), findsOneWidget);
      expect(find.text('RÉCORD PERSONAL (PR)'), findsOneWidget);
      expect(find.text('85 kg × 6 reps'), findsOneWidget);
      expect(find.byKey(const Key('metric_info_banner')), findsNothing);
      expect(find.text('PESO MÁXIMO (KG)'), findsOneWidget);

      // Cambiar a 1RM Est. -> aparece el banner de Epley y la tarjeta KPI OneRmSummaryCard (sin gráfico de líneas)
      await tester.tap(find.byKey(const Key('metric_tab_1rm')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('metric_info_banner')), findsOneWidget);
      expect(find.textContaining('fórmula de Epley'), findsOneWidget);
      expect(find.byKey(const Key('progreso_1rm_summary_card')), findsOneWidget);
      expect(find.text('1RM ESTIMADO (EPLEY)'), findsOneWidget);
      expect(find.byKey(const Key('progreso_line_chart')), findsNothing);

      // Cambiar a Series / Reps -> cambia el banner explicativo y la métrica
      await tester.tap(find.byKey(const Key('metric_tab_reps')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('metric_info_banner')), findsOneWidget);
      expect(find.textContaining('total de repeticiones'), findsOneWidget);
      expect(find.text('REPETICIONES TOTALES'), findsOneWidget);

      // Volver a Peso (kg) -> desaparece el banner
      await tester.tap(find.byKey(const Key('metric_tab_weight')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('metric_info_banner')), findsNothing);

      // Desglose cronológico (haciendo scroll dentro del ListView) y barra inferior con 2 ítems
      await tester.scrollUntilVisible(
        find.text('Serie 1: 75 kg × 8 reps'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Serie 1: 75 kg × 8 reps'), findsOneWidget);
      expect(find.text('Serie 2: 85 kg × 6 reps'), findsOneWidget);
      expect(find.byKey(const Key('bottom_nav_mis_rutinas')), findsOneWidget);
      expect(find.byKey(const Key('bottom_nav_progreso')), findsOneWidget);
    },
  );
}
