import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:le_groupe_gym/core/constants/supabase_constants.dart';
import 'package:le_groupe_gym/core/constants/workout_limits.dart';
import 'package:le_groupe_gym/core/errors/auth_failure.dart';
import 'package:le_groupe_gym/data/local/datasources/workout_local_datasource.dart';
import 'package:le_groupe_gym/data/remote/datasources/auth_remote_datasource.dart';
import 'package:le_groupe_gym/presentation/providers/workout_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('WorkoutLimits (0..400 kg y 0..100 reps)', () {
    test('clampea negativos a 0 y limita peso a 400 kg y reps a 100', () {
      expect(WorkoutLimits.clampWeight(-15), 0.0);
      expect(WorkoutLimits.clampWeight(120.5), 120.5);
      expect(WorkoutLimits.clampWeight(450), 400.0);

      expect(WorkoutLimits.clampReps(-5), 0);
      expect(WorkoutLimits.clampReps(12), 12);
      expect(WorkoutLimits.clampReps(150), 100);
    });
  });

  group('SupabaseAuthRemoteDataSource timeout', () {
    test('lanza NetworkAuthFailure claro cuando auth-alumno excede el timeout', () async {
      final remote = SupabaseAuthRemoteDataSource.custom(
        timeout: const Duration(milliseconds: 30),
        functionInvoker: (_, _) async {
          await Future<void>.delayed(const Duration(milliseconds: 120));
          return FunctionResponse(status: 200, data: const <String, dynamic>{});
        },
      );

      await expectLater(
        remote.authenticateByEmail('alumno@email.com'),
        throwsA(
          isA<NetworkAuthFailure>().having(
            (e) => e.message,
            'message',
            contains('tardó demasiado'),
          ),
        ),
      );
    });
  });

  group('RestTimerNotifier persistencia en Hive tras reinicio', () {
    late Directory tempDir;
    late Box<dynamic> activeBox;
    late Box<dynamic> outboxBox;
    late HiveWorkoutLocalDataSource localDataSource;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('le_groupe_timer_test_');
      Hive.init(tempDir.path);
      activeBox = await Hive.openBox<dynamic>(
        SupabaseConstants.boxActiveWorkout,
      );
      outboxBox = await Hive.openBox<dynamic>(SupabaseConstants.boxSyncOutbox);
      localDataSource = HiveWorkoutLocalDataSource(
        activeWorkoutBox: activeBox,
        outboxBox: outboxBox,
      );
    });

    tearDown(() async {
      await Hive.close();
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('restaura endsAt activo al recrear ProviderContainer', () async {
      final c1 = ProviderContainer(
        overrides: [
          workoutLocalDataSourceProvider.overrideWithValue(localDataSource),
        ],
      );
      c1.read(restTimerProvider.notifier).start(seconds: 90);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      c1.dispose();

      final c2 = ProviderContainer(
        overrides: [
          workoutLocalDataSourceProvider.overrideWithValue(localDataSource),
        ],
      );
      addTearDown(c2.dispose);

      // Dispara build() y espera microtask de restauración
      c2.read(restTimerProvider);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      final restored = c2.read(restTimerProvider);
      expect(restored.isRunning, isTrue);
      expect(restored.remainingSeconds, greaterThan(80));
      c2.read(restTimerProvider.notifier).stop();
    });
  });
}
