import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:le_groupe_gym/core/errors/auth_failure.dart';
import 'package:le_groupe_gym/core/utils/email_validator.dart';
import 'package:le_groupe_gym/domain/entities/alumno_session.dart';
import 'package:le_groupe_gym/domain/entities/catalog_result.dart';
import 'package:le_groupe_gym/domain/entities/rutina_entities.dart';
import 'package:le_groupe_gym/domain/repositories/auth_repository.dart';
import 'package:le_groupe_gym/domain/repositories/routines_repository.dart';
import 'package:le_groupe_gym/main.dart';
import 'package:le_groupe_gym/presentation/providers/auth_provider.dart';
import 'package:le_groupe_gym/presentation/providers/routines_provider.dart';

class _EmptyCatalogRoutinesRepository implements RoutinesRepository {
  const _EmptyCatalogRoutinesRepository();

  @override
  Future<void> clearCache() async {}

  @override
  Future<CatalogResult<Map<int, UltimaCarga>>> getLastLoads({
    required String idAlumno,
    required int idRutina,
    required List<int> exerciseIds,
  }) async => const CatalogResult(data: {}, origin: DataOrigin.remote);

  @override
  Future<CatalogResult<RutinaEstructura>> getRoutineStructure(
    String idAlumno,
    int idRutina,
  ) => throw UnimplementedError();

  @override
  Future<CatalogResult<List<Rutina>>> getRoutines(String idAlumno) async =>
      const CatalogResult(
        data: [Rutina(idRutina: 1, nombreRutina: 'Hipertrofia', totalDias: 3)],
        origin: DataOrigin.remote,
      );

  @override
  Future<void> prefetchAll({
    required String idAlumno,
    required List<Rutina> routines,
  }) async {}

  @override
  Future<String> renameRoutine({
    required String idAlumno,
    required int idRutina,
    required String newName,
  }) async => newName;
}

class _TestAuthRepository implements AuthRepository {
  AlumnoSession? persistedSession;
  Completer<AlumnoSession>? pendingLoginCompleter;
  int loginCalls = 0;

  _TestAuthRepository({this.persistedSession});

  @override
  Future<AlumnoSession?> getSavedSession() async => persistedSession;

  @override
  Future<AlumnoSession> loginWithEmail(String rawEmail) async {
    loginCalls++;
    if (!EmailValidator.isValid(rawEmail)) {
      throw const InvalidEmailFormatFailure();
    }

    if (pendingLoginCompleter != null) {
      return pendingLoginCompleter!.future;
    }

    final normalized = EmailValidator.normalize(rawEmail);
    if (normalized == 'rojasfermin2012@gmail.com') {
      final session = AlumnoSession(
        idAlumno: '6e1a3466-c62f-4753-90c1-526238d1c831',
        nombre: 'Fer',
        apellido: 'Rojas',
        mail: normalized,
        authenticatedAt: DateTime.utc(2026, 12, 3, 20, 0),
      );
      persistedSession = session;
      return session;
    }

    throw const UnauthorizedAlumnoFailure();
  }

  @override
  Future<void> logout() async {
    persistedSession = null;
  }
}

Widget _buildTestApp(_TestAuthRepository repo) {
  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(repo),
      routinesRepositoryProvider.overrideWithValue(
        const _EmptyCatalogRoutinesRepository(),
      ),
    ],
    child: const LeGroupeGymApp(),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('LoginScreen & AuthGate Widget Suite (Email)', () {
    testWidgets('renderiza jerarquía completa de Stitch con campo de Email', (
      tester,
    ) async {
      final repo = _TestAuthRepository();
      await tester.pumpWidget(_buildTestApp(repo));
      await tester.pumpAndSettle();

      expect(find.text('LE GROUPE GYM'), findsOneWidget);
      expect(find.text('TERMINAL DE ACCESO'), findsOneWidget);
      expect(find.text('Control de Ingreso'), findsOneWidget);
      expect(
        find.text('Ingresá para poder iniciar tu entrenamiento'),
        findsOneWidget,
      );
      expect(find.text('Ingresar Email'), findsOneWidget);
      expect(find.text('Ej: alumno@email.com'), findsOneWidget);
      expect(find.text('ACCEDER'), findsOneWidget);

      final textField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('email_input_field')),
          matching: find.byType(TextField),
        ),
      );
      expect(textField.keyboardType, TextInputType.emailAddress);
    });

    testWidgets(
      'valida formato de correo inválido en el formulario sin disparar login remoto',
      (tester) async {
        final repo = _TestAuthRepository();
        await tester.pumpWidget(_buildTestApp(repo));
        await tester.pumpAndSettle();

        final inputFinder = find.byKey(const Key('email_input_field'));
        expect(find.byKey(const Key('email_clear_button')), findsNothing);

        await tester.enterText(inputFinder, 'formato-invalido');
        await tester.pump();

        expect(find.byKey(const Key('email_clear_button')), findsOneWidget);

        await tester.tap(find.byKey(const Key('email_submit_button')));
        await tester.pumpAndSettle();

        expect(
          find.text('Ingresá un correo electrónico válido.'),
          findsOneWidget,
        );
        expect(repo.loginCalls, 0);

        // Limpiar con botón X
        await tester.tap(find.byKey(const Key('email_clear_button')));
        await tester.pump();
        expect(find.byKey(const Key('email_clear_button')), findsNothing);
      },
    );

    testWidgets(
      'muestra estado de validación en vuelo y error neutro ante email inexistente',
      (tester) async {
        final completer = Completer<AlumnoSession>();
        final repo = _TestAuthRepository()..pendingLoginCompleter = completer;

        await tester.pumpWidget(_buildTestApp(repo));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('email_input_field')),
          'inexistente@email.com',
        );
        await tester.pump();

        await tester.tap(find.byKey(const Key('email_submit_button')));
        await tester.pump();

        expect(
          find.text('Validando membresía deportiva...'),
          findsOneWidget,
        );

        completer.completeError(const UnauthorizedAlumnoFailure());
        await tester.pumpAndSettle();

        expect(
          find.text(
            'No pudimos validar tu acceso. Verificá tu email o consultá en recepción.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'autentica con email válido, solicita confirmación al salir y cierra sesión',
      (tester) async {
        final repo = _TestAuthRepository();
        await tester.pumpWidget(_buildTestApp(repo));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('email_input_field')),
          '  RojasFermin2012@Gmail.com ',
        );
        await tester.pump();

        await tester.tap(find.byKey(const Key('email_submit_button')));
        await tester.pumpAndSettle();

        expect(find.text('Fer Rojas'), findsOneWidget);
        expect(find.text('FR'), findsOneWidget);

        await tester.tap(find.byKey(const Key('logout_button')));
        await tester.pumpAndSettle();
        expect(find.text('Cerrar sesión'), findsAtLeastNWidgets(1));

        await tester.tap(find.byKey(const Key('confirmation_cancel_button')));
        await tester.pumpAndSettle();
        expect(find.text('Fer Rojas'), findsOneWidget);

        await tester.tap(find.byKey(const Key('logout_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirmation_confirm_button')));
        await tester.pumpAndSettle();

        expect(find.text('Control de Ingreso'), findsOneWidget);
      },
    );

    testWidgets(
      'ingresa directamente sin pasar por LoginScreen si ya existe sesión local (RNF-01)',
      (tester) async {
        final saved = AlumnoSession(
          idAlumno: '88160b3b-9469-438d-9ed9-a5b9af004121',
          nombre: 'Morena',
          apellido: 'Martinez',
          mail: 'morenavillanuevamartinez@gmail.com',
          authenticatedAt: DateTime.utc(2026, 12, 3, 18, 0),
        );
        final repo = _TestAuthRepository(persistedSession: saved);

        await tester.pumpWidget(_buildTestApp(repo));
        await tester.pumpAndSettle();

        expect(find.text('Control de Ingreso'), findsNothing);
        expect(find.text('Morena Martinez'), findsOneWidget);
        expect(find.text('MM'), findsOneWidget);
      },
    );
  });
}
