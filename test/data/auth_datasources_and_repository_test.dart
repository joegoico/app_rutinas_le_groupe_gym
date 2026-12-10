import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:le_groupe_gym/core/constants/supabase_constants.dart';
import 'package:le_groupe_gym/core/errors/auth_failure.dart';
import 'package:le_groupe_gym/data/local/datasources/auth_local_datasource.dart';
import 'package:le_groupe_gym/data/remote/datasources/auth_remote_datasource.dart';
import 'package:le_groupe_gym/data/repositories/auth_repository_impl.dart';
import 'package:le_groupe_gym/domain/entities/alumno_session.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late Directory tempDir;
  late Box<dynamic> authBox;
  late HiveAuthLocalDataSource localDataSource;

  const sampleJwt = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.sample.signature';

  Map<String, dynamic> validEdgePayload() => {
    'access_token': sampleJwt,
    'alumno': {
      'id_alumno': '6e1a3466-c62f-4753-90c1-526238d1c831',
      'nombre': 'Fer',
      'apellido': 'Rojas',
      'mail': 'rojasfermin2012@gmail.com',
    },
  };

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('le_groupe_hive_test_');
    Hive.init(tempDir.path);
    authBox = await Hive.openBox<dynamic>(SupabaseConstants.boxAuthSession);
    localDataSource = HiveAuthLocalDataSource(authBox);
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('HiveAuthLocalDataSource (RNF-01 / RNF-02)', () {
    test('persiste con mail y JWT, recupera en <= 10ms y limpia la sesión', () async {
      expect(await localDataSource.readSession(), isNull);

      final session = AlumnoSession(
        idAlumno: '6e1a3466-c62f-4753-90c1-526238d1c831',
        nombre: 'Fer',
        apellido: 'Rojas',
        mail: 'rojasfermin2012@gmail.com',
        accessToken: sampleJwt,
        authenticatedAt: DateTime.utc(2026, 12, 3, 19, 0),
      );

      final stopwatch = Stopwatch()..start();
      await localDataSource.saveSession(session);
      stopwatch.stop();

      expect(stopwatch.elapsedMilliseconds, lessThanOrEqualTo(10));

      final restored = await localDataSource.readSession();
      expect(restored, equals(session));

      await localDataSource.clearSession();
      expect(await localDataSource.readSession(), isNull);
    });
  });

  group('SupabaseAuthRemoteDataSource (Edge Function auth-alumno)', () {
    test('invoca auth-alumno enviando { email } y parsea access_token + alumno', () async {
      String? capturedFn;
      Map<String, dynamic>? capturedBody;

      final remote = SupabaseAuthRemoteDataSource.custom(
        functionInvoker: (fn, body) async {
          capturedFn = fn;
          capturedBody = body;
          return FunctionResponse(status: 200, data: validEdgePayload());
        },
      );

      final dto = await remote.authenticateByEmail('rojasfermin2012@gmail.com');

      expect(capturedFn, SupabaseConstants.edgeFunctionAuthAlumno);
      expect(capturedBody, {'email': 'rojasfermin2012@gmail.com'});
      expect(dto, isNotNull);
      expect(dto!.accessToken, sampleJwt);
      expect(dto.idAlumno, '6e1a3466-c62f-4753-90c1-526238d1c831');
      expect(dto.nombre, 'Fer');
      expect(dto.apellido, 'Rojas');
      expect(dto.mail, 'rojasfermin2012@gmail.com');
    });

    test('retorna null cuando la Edge Function responde 401', () async {
      final remote = SupabaseAuthRemoteDataSource.custom(
        functionInvoker: (_, _) async =>
            throw const FunctionException(status: 401, details: 'Unauthorized'),
      );

      final dto = await remote.authenticateByEmail('inexistente@email.com');
      expect(dto, isNull);
    });

    test('traduce excepciones de red a NetworkAuthFailure', () async {
      final remote = SupabaseAuthRemoteDataSource.custom(
        functionInvoker: (_, _) async =>
            throw const SocketException('Connection refused'),
      );

      expect(
        () => remote.authenticateByEmail('alumno@email.com'),
        throwsA(isA<NetworkAuthFailure>()),
      );
    });
  });

  group('AuthRepositoryImpl (Login por Email + Custom JWT)', () {
    test(
      'login exitoso normaliza trim().toLowerCase(), persiste JWT local y notifica onTokenChanged',
      () async {
        final tokensApplied = <String?>[];
        final remote = SupabaseAuthRemoteDataSource.custom(
          functionInvoker: (_, body) async {
            expect(body['email'], 'rojasfermin2012@gmail.com');
            return FunctionResponse(status: 200, data: validEdgePayload());
          },
        );

        final repo = AuthRepositoryImpl(
          localDataSource: localDataSource,
          remoteDataSource: remote,
          onTokenChanged: tokensApplied.add,
        );

        final session = await repo.loginWithEmail(
          '  RojasFermin2012@Gmail.COM  ',
        );

        expect(session.idAlumno, '6e1a3466-c62f-4753-90c1-526238d1c831');
        expect(session.nombreCompleto, 'Fer Rojas');
        expect(session.mail, 'rojasfermin2012@gmail.com');
        expect(session.accessToken, sampleJwt);
        expect(tokensApplied, [sampleJwt]);

        final saved = await repo.getSavedSession();
        expect(saved, equals(session));
      },
    );

    test(
      'lanza InvalidEmailFormatFailure sin llamar a red si el email es inválido',
      () async {
        var networkCalled = false;
        final remote = SupabaseAuthRemoteDataSource.custom(
          functionInvoker: (_, _) async {
            networkCalled = true;
            return FunctionResponse(status: 200, data: validEdgePayload());
          },
        );

        final repo = AuthRepositoryImpl(
          localDataSource: localDataSource,
          remoteDataSource: remote,
        );

        await expectLater(
          repo.loginWithEmail('correo-invalido'),
          throwsA(isA<InvalidEmailFormatFailure>()),
        );
        expect(networkCalled, isFalse);
      },
    );

    test(
      'lanza UnauthorizedAlumnoFailure y no guarda sesión si Edge Function devuelve 401',
      () async {
        final remote = SupabaseAuthRemoteDataSource.custom(
          functionInvoker: (_, _) async =>
              FunctionResponse(status: 401, data: {'error': 'No encontrado'}),
        );

        final repo = AuthRepositoryImpl(
          localDataSource: localDataSource,
          remoteDataSource: remote,
        );

        await expectLater(
          repo.loginWithEmail('noexiste@email.com'),
          throwsA(isA<UnauthorizedAlumnoFailure>()),
        );
        expect(await repo.getSavedSession(), isNull);
      },
    );

    test('logout borra la sesión persistida localmente y limpia el token', () async {
      final tokensApplied = <String?>[];
      final remote = SupabaseAuthRemoteDataSource.custom(
        functionInvoker: (_, _) async =>
            FunctionResponse(status: 200, data: validEdgePayload()),
      );

      final repo = AuthRepositoryImpl(
        localDataSource: localDataSource,
        remoteDataSource: remote,
        onTokenChanged: tokensApplied.add,
      );

      await repo.loginWithEmail('rojasfermin2012@gmail.com');
      expect(await repo.getSavedSession(), isNotNull);

      await repo.logout();
      expect(await repo.getSavedSession(), isNull);
      expect(tokensApplied.last, isNull);
    });
  });
}
