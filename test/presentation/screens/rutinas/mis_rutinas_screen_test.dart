import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:le_groupe_gym/core/errors/routines_failure.dart';
import 'package:le_groupe_gym/core/theme/app_theme.dart';
import 'package:le_groupe_gym/domain/entities/alumno_session.dart';
import 'package:le_groupe_gym/domain/entities/catalog_result.dart';
import 'package:le_groupe_gym/domain/entities/rutina_entities.dart';
import 'package:le_groupe_gym/domain/repositories/auth_repository.dart';
import 'package:le_groupe_gym/domain/repositories/routines_repository.dart';
import 'package:le_groupe_gym/presentation/providers/auth_provider.dart';
import 'package:le_groupe_gym/presentation/providers/routines_provider.dart';
import 'package:le_groupe_gym/presentation/screens/rutinas/mis_rutinas_screen.dart';

class _StubAuthRepo implements AuthRepository {
  final AlumnoSession session;
  const _StubAuthRepo(this.session);

  @override
  Future<AlumnoSession?> getSavedSession() async => session;

  @override
  Future<AlumnoSession> loginWithEmail(String rawEmail) =>
      throw UnimplementedError();

  @override
  Future<void> logout() async {}
}

class _TestRoutinesRepo implements RoutinesRepository {
  List<Rutina> routines;
  DataOrigin origin;
  DateTime? cachedAt;
  RoutinesFailure? loadFailure;

  _TestRoutinesRepo({
    required this.routines,
    this.origin = DataOrigin.remote,
    this.cachedAt,
    this.loadFailure,
  });

  @override
  Future<CatalogResult<List<Rutina>>> getRoutines(String idAlumno) async {
    if (loadFailure != null) throw loadFailure!;
    return CatalogResult(
      data: List<Rutina>.unmodifiable(routines),
      origin: origin,
      cachedAt: cachedAt,
    );
  }

  @override
  Future<CatalogResult<RutinaEstructura>> getRoutineStructure(
    String idAlumno,
    int idRutina,
  ) async {
    return CatalogResult(
      data: RutinaEstructura(
        idRutina: idRutina,
        nombreRutina: routines.first.nombreRutina,
        dias: const [],
      ),
      origin: origin,
    );
  }

  @override
  Future<CatalogResult<Map<int, UltimaCarga>>> getLastLoads({
    required String idAlumno,
    required int idRutina,
    required List<int> exerciseIds,
  }) async => CatalogResult(data: const {}, origin: origin);

  @override
  Future<String> renameRoutine({
    required String idAlumno,
    required int idRutina,
    required String newName,
  }) async {
    final trimmed = newName.trim();
    routines = routines
        .map(
          (r) => r.idRutina == idRutina
              ? r.copyWith(nombreRutina: trimmed)
              : r,
        )
        .toList(growable: false);
    return trimmed;
  }

  @override
  Future<void> prefetchAll({
    required String idAlumno,
    required List<Rutina> routines,
  }) async {}

  @override
  Future<void> clearCache() async {}
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  final session = AlumnoSession(
    idAlumno: 'cb6a15ac-b2f5-431f-9ca3-b43770300f8a',
    nombre: 'Carolina',
    apellido: 'Flores',
    mail: 'carofloresmara@gmail.com',
    authenticatedAt: DateTime.utc(2026, 12, 3, 21, 0),
  );

  Widget buildHarness(_TestRoutinesRepo repo) {
    return ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(_StubAuthRepo(session)),
        routinesRepositoryProvider.overrideWithValue(repo),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: MisRutinasScreen(session: session),
      ),
    );
  }

  group('MisRutinasScreen Widget Suite', () {
    testWidgets(
      'renderiza tarjetas con chip N DÍAS / SEM, barra inferior única y omite elementos ficticios',
      (tester) async {
        final repo = _TestRoutinesRepo(
          routines: const [
            Rutina(
              idRutina: 262,
              nombreRutina: 'Hipertrofia Tren Superior',
              totalDias: 4,
            ),
            Rutina(idRutina: 242, nombreRutina: 'Full Body', totalDias: 1),
          ],
        );

        await tester.pumpWidget(buildHarness(repo));
        await tester.pumpAndSettle();

        expect(find.text('Mis Rutinas'), findsOneWidget);
        expect(find.text('4 DÍAS / SEM'), findsOneWidget);
        expect(find.text('1 DÍA / SEM'), findsOneWidget);
        expect(find.text('Hipertrofia Tren Superior'), findsOneWidget);
        expect(find.text('Ver días'), findsNWidgets(2));
        expect(find.text('Mis rutinas'), findsOneWidget);

        // Omite elementos sin respaldo en BD (D5)
        expect(find.text('Cumplimiento Semanal'), findsNothing);
        expect(find.text('3 en curso'), findsNothing);
      },
    );

    testWidgets(
      'flujo de renombrado usa RenameRoutineSheet + ActionConfirmationDialog centralizado',
      (tester) async {
        final repo = _TestRoutinesRepo(
          routines: const [
            Rutina(idRutina: 262, nombreRutina: 'Ygritte', totalDias: 3),
          ],
        );

        await tester.pumpWidget(buildHarness(repo));
        await tester.pumpAndSettle();

        // 1. Abrir modal de edición y validar vacío
        await tester.tap(find.byKey(const Key('edit_routine_262')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('rename_routine_input')),
          '   ',
        );
        await tester.tap(find.byKey(const Key('rename_save_button')));
        await tester.pumpAndSettle();
        expect(
          find.text('Ingresá un nombre para la rutina.'),
          findsOneWidget,
        );

        // 2. Ingresar nuevo nombre pero cancelar en ActionConfirmationDialog
        await tester.enterText(
          find.byKey(const Key('rename_routine_input')),
          'Fuerza Base',
        );
        await tester.tap(find.byKey(const Key('rename_save_button')));
        await tester.pumpAndSettle();

        expect(
          find.text(
            '¿Confirmás cambiar el nombre de tu rutina a "Fuerza Base"?',
          ),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('confirmation_cancel_button')));
        await tester.pumpAndSettle();
        expect(find.text('Ygritte'), findsOneWidget);

        // 3. Ingresar nuevo nombre y confirmar en ActionConfirmationDialog
        await tester.tap(find.byKey(const Key('edit_routine_262')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('rename_routine_input')),
          'Fuerza Base',
        );
        await tester.tap(find.byKey(const Key('rename_save_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirmation_confirm_button')));
        await tester.pumpAndSettle();

        expect(find.text('Fuerza Base'), findsOneWidget);
        expect(find.text('Ygritte'), findsNothing);
      },
    );

    testWidgets('muestra OfflineBanner cuando los datos provienen de caché', (
      tester,
    ) async {
      final repo = _TestRoutinesRepo(
        routines: const [
          Rutina(idRutina: 262, nombreRutina: 'Ygritte', totalDias: 3),
        ],
        origin: DataOrigin.cache,
        cachedAt: DateTime.utc(2026, 12, 3, 18, 30),
      );

      await tester.pumpWidget(buildHarness(repo));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('offline_cache_banner')), findsOneWidget);
    });

    testWidgets('muestra estado de error con botón Reintentar funcional', (
      tester,
    ) async {
      final repo = _TestRoutinesRepo(
        routines: const [
          Rutina(idRutina: 262, nombreRutina: 'Recuperada', totalDias: 2),
        ],
        loadFailure: const RoutinesNotCachedFailure(),
      );

      await tester.pumpWidget(buildHarness(repo));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('catalog_retry_button')), findsOneWidget);

      repo.loadFailure = null;
      await tester.tap(find.byKey(const Key('catalog_retry_button')));
      await tester.pumpAndSettle();

      expect(find.text('Recuperada'), findsOneWidget);
    });
  });
}
