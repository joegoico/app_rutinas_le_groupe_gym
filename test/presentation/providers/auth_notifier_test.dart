import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:le_groupe_gym/core/errors/auth_failure.dart';
import 'package:le_groupe_gym/domain/entities/alumno_session.dart';
import 'package:le_groupe_gym/domain/repositories/auth_repository.dart';
import 'package:le_groupe_gym/presentation/providers/auth_provider.dart';

class _FakeAuthRepository implements AuthRepository {
  AlumnoSession? savedSession;
  AuthFailure? failureToThrow;
  Duration delay;

  _FakeAuthRepository({
    this.savedSession,
    this.failureToThrow,
    this.delay = Duration.zero,
  });

  @override
  Future<AlumnoSession?> getSavedSession() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return savedSession;
  }

  @override
  Future<AlumnoSession> loginWithEmail(String rawEmail) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (failureToThrow != null) throw failureToThrow!;
    final session = AlumnoSession(
      idAlumno: '6e1a3466-c62f-4753-90c1-526238d1c831',
      nombre: 'Fer',
      apellido: 'Rojas',
      mail: rawEmail.trim().toLowerCase(),
      authenticatedAt: DateTime.utc(2026, 12, 3, 20, 0),
    );
    savedSession = session;
    return session;
  }

  @override
  Future<void> logout() async {
    savedSession = null;
  }
}

void main() {
  group('AuthNotifier (Riverpod - Login por Email)', () {
    test('hidrata automáticamente la sesión guardada al arrancar (RNF-01)', () async {
      final existing = AlumnoSession(
        idAlumno: '6e1a3466-c62f-4753-90c1-526238d1c831',
        nombre: 'Fer',
        apellido: 'Rojas',
        mail: 'rojasfermin2012@gmail.com',
        authenticatedAt: DateTime.utc(2026, 12, 3, 18, 0),
      );
      final fakeRepo = _FakeAuthRepository(savedSession: existing);
      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
      );
      addTearDown(container.dispose);

      container.read(authNotifierProvider);
      await Future<void>.delayed(Duration.zero);

      final state = container.read(authNotifierProvider);
      expect(state.isInitializing, isFalse);
      expect(state.isAuthenticated, isTrue);
      expect(state.session, equals(existing));
    });

    test(
      'loginWithEmail transiciona isSubmitting -> autenticado exitosamente',
      () async {
        final fakeRepo = _FakeAuthRepository(
          delay: const Duration(milliseconds: 10),
        );
        final container = ProviderContainer(
          overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
        );
        addTearDown(container.dispose);

        container.read(authNotifierProvider);
        await Future<void>.delayed(Duration.zero);

        final future = container
            .read(authNotifierProvider.notifier)
            .loginWithEmail('  RojasFermin2012@gmail.com ');

        expect(container.read(authNotifierProvider).isSubmitting, isTrue);

        final ok = await future;
        expect(ok, isTrue);

        final finalState = container.read(authNotifierProvider);
        expect(finalState.isSubmitting, isFalse);
        expect(finalState.isAuthenticated, isTrue);
        expect(finalState.session?.nombreCompleto, 'Fer Rojas');
        expect(finalState.session?.mail, 'rojasfermin2012@gmail.com');
        expect(finalState.errorMessage, isNull);
      },
    );

    test(
      'loginWithEmail expone mensaje neutro ante fallo y clearError lo limpia',
      () async {
        final fakeRepo = _FakeAuthRepository(
          failureToThrow: const UnauthorizedAlumnoFailure(),
        );
        final container = ProviderContainer(
          overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
        );
        addTearDown(container.dispose);

        container.read(authNotifierProvider);
        await Future<void>.delayed(Duration.zero);

        final ok = await container
            .read(authNotifierProvider.notifier)
            .loginWithEmail('desconocido@email.com');

        expect(ok, isFalse);
        expect(container.read(authNotifierProvider).isAuthenticated, isFalse);
        expect(container.read(authNotifierProvider).errorMessage, isNotNull);

        container.read(authNotifierProvider.notifier).clearError();
        expect(container.read(authNotifierProvider).errorMessage, isNull);
      },
    );

    test('logout limpia la sesión activa y regresa a estado no autenticado', () async {
      final existing = AlumnoSession(
        idAlumno: '6e1a3466-c62f-4753-90c1-526238d1c831',
        nombre: 'Fer',
        apellido: 'Rojas',
        mail: 'rojasfermin2012@gmail.com',
        authenticatedAt: DateTime.utc(2026, 12, 3, 18, 0),
      );
      final fakeRepo = _FakeAuthRepository(savedSession: existing);
      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
      );
      addTearDown(container.dispose);

      container.read(authNotifierProvider);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(authNotifierProvider).isAuthenticated, isTrue);

      await container.read(authNotifierProvider.notifier).logout();
      final state = container.read(authNotifierProvider);
      expect(state.isAuthenticated, isFalse);
      expect(state.session, isNull);
    });
  });
}
