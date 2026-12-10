import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/supabase_constants.dart';
import '../../data/local/datasources/workout_local_datasource.dart';
import '../../data/remote/datasources/workout_remote_datasource.dart';
import '../../data/repositories/workout_repository_impl.dart';
import '../../domain/entities/rutina_entities.dart';
import '../../domain/entities/workout_entities.dart';
import '../../domain/repositories/workout_repository.dart';
import 'auth_provider.dart';
import 'progress_provider.dart';
import 'routines_provider.dart';

/// Fuente local sin persistencia usada cuando `Hive` no fue abierto en widget tests aislados.
final class _NoOpWorkoutLocalDataSource implements WorkoutLocalDataSource {
  const _NoOpWorkoutLocalDataSource();

  @override
  Future<void> clearActiveSession() async {}

  @override
  Future<void> enqueueOutbox(OutboxEntry entry) async {}

  @override
  Future<WorkoutSession?> readActiveSession() async => null;

  @override
  Future<List<CatalogExercise>> readExerciseCatalog() async => const [];

  @override
  Future<List<OutboxEntry>> readOutboxEntries() async => const [];

  @override
  Future<void> removeOutboxEntry(String id) async {}

  @override
  Future<void> writeActiveSession(WorkoutSession session) async {}

  @override
  Future<void> writeExerciseCatalog(List<CatalogExercise> exercises) async {}

  @override
  Future<({DateTime? endsAt, int presetSeconds})?> readRestTimer() async =>
      null;

  @override
  Future<void> writeRestTimer({
    DateTime? endsAt,
    required int presetSeconds,
  }) async {}
}

/// Proveedor de la fuente local `Hive` para sesión activa y cola Outbox.
final workoutLocalDataSourceProvider = Provider<WorkoutLocalDataSource>((ref) {
  if (!Hive.isBoxOpen(SupabaseConstants.boxActiveWorkout) ||
      !Hive.isBoxOpen(SupabaseConstants.boxSyncOutbox)) {
    return const _NoOpWorkoutLocalDataSource();
  }
  return HiveWorkoutLocalDataSource(
    activeWorkoutBox: Hive.box<dynamic>(SupabaseConstants.boxActiveWorkout),
    outboxBox: Hive.box<dynamic>(SupabaseConstants.boxSyncOutbox),
  );
});

/// Proveedor de la fuente remota de entrenamientos con resolución perezosa de `SupabaseClient`.
final workoutRemoteDataSourceProvider = Provider<WorkoutRemoteDataSource>((
  ref,
) {
  return SupabaseWorkoutRemoteDataSource.custom(
    syncInvoker: (payload) => Supabase.instance.client.rpc(
      SupabaseConstants.rpcSincronizarEntrenamiento,
      params: <String, dynamic>{'p_payload': payload},
    ),
    catalogInvoker: () async {
      final rows = await Supabase.instance.client
          .from(SupabaseConstants.tableEjercicios)
          .select('''
            id_ejercicio,
            nombre,
            equipamiento,
            Rel_Ejercicio_Categoria(
              Categorias_Ejercicio(
                id_categoria,
                nombre,
                tipo
              )
            )
          ''')
          .order('nombre', ascending: true);
      return List<Map<String, dynamic>>.from(rows);
    },
  );
});

/// Proveedor del repositorio *Offline-First* de entrenamientos [WorkoutRepository].
final workoutRepositoryProvider = Provider<WorkoutRepository>((ref) {
  return WorkoutRepositoryImpl(
    localDataSource: ref.watch(workoutLocalDataSourceProvider),
    remoteDataSource: ref.watch(workoutRemoteDataSourceProvider),
  );
});

/// Proveedor del catálogo de ejercicios disponible para sustitución temporal (`RF-11`).
final exerciseCatalogProvider = FutureProvider<List<CatalogExercise>>((ref) {
  return ref.watch(workoutRepositoryProvider).getExerciseCatalog();
});

/// Estado inmutable del temporizador de descanso entre series (`RF-10`, D2: 90s default).
final class RestTimerState {
  /// Presets rápidos de descanso en segundos aprobados en D2.
  static const List<int> presets = <int>[60, 90, 120];

  /// Duración configurada por defecto en segundos (90 s).
  final int presetSeconds;

  /// Marca temporal absoluta UTC en la que vence el descanso actual (`null` si detenido).
  final DateTime? endsAt;

  /// Segundos restantes calculados para renderizado reactivo.
  final int remainingSeconds;

  const RestTimerState({
    this.presetSeconds = 90,
    this.endsAt,
    this.remainingSeconds = 0,
  });

  /// Retorna `true` mientras la cuenta regresiva sigue corriendo.
  bool get isRunning => endsAt != null && remainingSeconds > 0;

  /// Crea una copia inmutable actualizando selectivamente los campos provistos.
  RestTimerState copyWith({
    int? presetSeconds,
    DateTime? endsAt,
    bool clearEndsAt = false,
    int? remainingSeconds,
  }) {
    return RestTimerState(
      presetSeconds: presetSeconds ?? this.presetSeconds,
      endsAt: clearEndsAt ? null : (endsAt ?? this.endsAt),
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
    );
  }
}

/// Controlador del temporizador de descanso calculado por `endsAt` absoluto (`RNF-07`).
class RestTimerNotifier extends Notifier<RestTimerState> {
  Timer? _ticker;

  /// Inicializa el temporizador restaurando `endsAt` persistido en `Hive` si sigue vigente.
  @override
  RestTimerState build() {
    Future<void>.microtask(_restoreRestTimer);
    ref.onDispose(() {
      _ticker?.cancel();
      _ticker = null;
    });
    return const RestTimerState(presetSeconds: 90);
  }

  /// Restaura el descanso guardado en `Hive` tras un cierre/reinicio completo de la app.
  Future<void> _restoreRestTimer() async {
    final saved = await ref
        .read(workoutLocalDataSourceProvider)
        .readRestTimer();
    if (!ref.mounted || saved == null) return;

    final target = saved.endsAt;
    if (target != null) {
      final diff = target.difference(DateTime.now().toUtc()).inSeconds;
      if (diff > 0) {
        state = RestTimerState(
          presetSeconds: saved.presetSeconds,
          endsAt: target,
          remainingSeconds: diff,
        );
        _startTicker();
        return;
      }
      unawaited(
        ref
            .read(workoutLocalDataSourceProvider)
            .writeRestTimer(endsAt: null, presetSeconds: saved.presetSeconds),
      );
    }

    state = RestTimerState(presetSeconds: saved.presetSeconds);
  }

  /// Inicia o reinicia la cuenta regresiva con [seconds] (o el preset vigente) y persiste en `Hive`.
  void start({int? seconds}) {
    final duration = seconds ?? state.presetSeconds;
    final endsAt = DateTime.now().toUtc().add(Duration(seconds: duration));
    state = RestTimerState(
      presetSeconds: duration,
      endsAt: endsAt,
      remainingSeconds: duration,
    );
    unawaited(
      ref
          .read(workoutLocalDataSourceProvider)
          .writeRestTimer(endsAt: endsAt, presetSeconds: duration),
    );
    _startTicker();
  }

  /// Cambia el preset seleccionado (`60s / 90s / 120s`) y reinicia si estaba corriendo.
  void selectPreset(int seconds) {
    if (state.isRunning) {
      start(seconds: seconds);
    } else {
      state = state.copyWith(presetSeconds: seconds);
      unawaited(
        ref
            .read(workoutLocalDataSourceProvider)
            .writeRestTimer(endsAt: null, presetSeconds: seconds),
      );
    }
  }

  /// Detiene manualmente el temporizador de descanso y limpia `endsAt` en `Hive`.
  void stop() {
    _ticker?.cancel();
    _ticker = null;
    state = RestTimerState(presetSeconds: state.presetSeconds);
    unawaited(
      ref
          .read(workoutLocalDataSourceProvider)
          .writeRestTimer(endsAt: null, presetSeconds: state.presetSeconds),
    );
  }

  /// Arranca un `Timer.periodic` liviano que recalcula el restante contra `endsAt`.
  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final target = state.endsAt;
      if (target == null) {
        stop();
        return;
      }
      final diff = target.difference(DateTime.now().toUtc()).inSeconds;
      if (diff <= 0) {
        stop();
      } else {
        state = state.copyWith(remainingSeconds: diff);
      }
    });
  }
}

/// Proveedor global del temporizador de descanso entre series.
final restTimerProvider = NotifierProvider<RestTimerNotifier, RestTimerState>(
  RestTimerNotifier.new,
);

/// Estado de la cola Outbox local (`RF-14`).
final class OutboxSyncState {
  /// Cantidad de entrenamientos finalizados pendientes de sincronizar.
  final int pendingCount;

  /// Indica si hay un barrido de sincronización activo en este momento.
  final bool isSyncing;

  /// Mensaje de diagnóstico del último intento fallido (si hubo).
  final String? lastError;

  const OutboxSyncState({
    this.pendingCount = 0,
    this.isSyncing = false,
    this.lastError,
  });
}

/// Controlador reactivo de sincronización automática de la cola Outbox (`connectivity_plus`).
class OutboxSyncNotifier extends Notifier<OutboxSyncState> {
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  /// Lee el conteo inicial de pendientes y escucha reconexiones de red.
  @override
  OutboxSyncState build() {
    Future<void>.microtask(_init);
    ref.onDispose(() {
      _connectivitySub?.cancel();
      _connectivitySub = null;
    });
    return const OutboxSyncState();
  }

  /// Inicializa el conteo de Outbox y suscribe el listener de conectividad.
  Future<void> _init() async {
    await refreshCount();
    try {
      _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
        final hasConnection = results.any((r) => r != ConnectivityResult.none);
        if (hasConnection && state.pendingCount > 0) {
          unawaited(flush());
        }
      });
    } catch (_) {
      // En entornos de test sin plugin de plataforma, el flujo sigue funcionando manualmente.
    }
  }

  /// Actualiza la cantidad de entrenamientos pendientes en `boxSyncOutbox`.
  Future<void> refreshCount() async {
    final count = await ref
        .read(workoutRepositoryProvider)
        .getPendingOutboxCount();
    if (!ref.mounted) return;
    state = OutboxSyncState(pendingCount: count, isSyncing: state.isSyncing);
  }

  /// Intenta sincronizar todos los ítems pendientes de la Outbox con Supabase.
  Future<int> flush() async {
    if (state.isSyncing) return 0;
    state = OutboxSyncState(pendingCount: state.pendingCount, isSyncing: true);
    try {
      final synced = await ref.read(workoutRepositoryProvider).flushOutbox();
      final remaining = await ref
          .read(workoutRepositoryProvider)
          .getPendingOutboxCount();
      if (ref.mounted) {
        state = OutboxSyncState(
          pendingCount: remaining,
          isSyncing: false,
          lastError: remaining > 0 && synced == 0
              ? 'No se pudo sincronizar todavía. Verificá tu señal y reintentá.'
              : null,
        );
        if (synced > 0) {
          ref.invalidate(routineLastLoadsProvider);
          ref.invalidate(progressHistoryProvider);
        }
      }
      return synced;
    } catch (_) {
      if (ref.mounted) {
        state = OutboxSyncState(
          pendingCount: state.pendingCount,
          isSyncing: false,
          lastError: 'Error al sincronizar. Se reintentará automáticamente.',
        );
      }
      return 0;
    }
  }
}

/// Proveedor global del estado y barrido de la cola Outbox.
final outboxSyncProvider =
    NotifierProvider<OutboxSyncNotifier, OutboxSyncState>(
      OutboxSyncNotifier.new,
    );

/// Controlador de la sesión de entrenamiento activa con persistencia inmediata (`RF-08`..`RF-14`).
class ActiveWorkoutNotifier extends Notifier<WorkoutSession?> {
  static const Uuid _uuid = Uuid();

  /// Restaura la sesión activa desde `Hive` si existía una en curso antes de cerrar la app.
  @override
  WorkoutSession? build() {
    Future<void>.microtask(_restoreActiveSession);
    return null;
  }

  /// Lee la sesión activa guardada localmente en `boxActiveWorkout`.
  Future<void> _restoreActiveSession() async {
    final saved = await ref.read(workoutRepositoryProvider).getActiveSession();
    if (!ref.mounted) return;
    final currentAlumno = ref.read(authNotifierProvider).session?.idAlumno;
    if (saved != null &&
        (currentAlumno == null || saved.idAlumno == currentAlumno)) {
      state = saved;
    }
  }

  /// Inicia una nueva sesión de entrenamiento para [dia], precargando [lastLoads].
  Future<WorkoutSession> startWorkout({
    required DiaRutina dia,
    required String nombreRutina,
    required Map<int, UltimaCarga> lastLoads,
  }) async {
    final idAlumno = ref.read(authNotifierProvider).session?.idAlumno ?? '';
    final session = WorkoutSession.fromDay(
      localId: _uuid.v4(),
      idAlumno: idAlumno,
      idRutina: dia.idRutina,
      nombreRutina: nombreRutina,
      dia: dia,
      lastLoads: lastLoads,
    );
    state = session;
    await ref.read(workoutRepositoryProvider).saveActiveSession(session);
    return session;
  }

  /// Alterna entre pausa y reanudación congelando la duración efectiva (`RF-08`).
  Future<void> togglePause() async {
    final current = state;
    if (current == null) return;
    final now = DateTime.now().toUtc();

    final WorkoutSession updated;
    if (current.status == WorkoutSessionStatus.active) {
      updated = current.copyWith(
        status: WorkoutSessionStatus.paused,
        accumulatedSeconds: current.elapsedSecondsAt(now),
        clearLastResumedAt: true,
      );
    } else {
      updated = current.copyWith(
        status: WorkoutSessionStatus.active,
        lastResumedAt: now,
      );
    }

    state = updated;
    await ref.read(workoutRepositoryProvider).saveActiveSession(updated);
  }

  /// Edita peso, repeticiones o estado completado de una serie y persiste inmediatamente (`RF-09`).
  ///
  /// Cuando [propagateWeight] es `true` (al terminar de escribir el peso),
  /// propaga [pesoKg] a las series posteriores no completadas del mismo ejercicio (D1).
  Future<void> updateSet({
    required int idBloque,
    required int idDetalle,
    required int numeroSerie,
    double? pesoKg,
    int? repeticiones,
    bool? completada,
    bool propagateWeight = false,
  }) async {
    final current = state;
    if (current == null) return;

    final updatedBlocks = current.bloques
        .map((block) {
          if (block.idBloque != idBloque) return block;
          return block.copyWith(
            ejercicios: block.ejercicios
                .map((ex) {
                  if (ex.idDetalle != idDetalle) return ex;
                  return ex.copyWith(
                    series: ex.series
                        .map((s) {
                          if (s.numeroSerie == numeroSerie) {
                            return s.copyWith(
                              pesoKg: pesoKg,
                              repeticiones: repeticiones,
                              completada: completada,
                            );
                          }
                          if (propagateWeight &&
                              pesoKg != null &&
                              s.numeroSerie > numeroSerie &&
                              !s.completada) {
                            return s.copyWith(pesoKg: pesoKg);
                          }
                          return s;
                        })
                        .toList(growable: false),
                  );
                })
                .toList(growable: false),
          );
        })
        .toList(growable: false);

    final updated = current.copyWith(bloques: updatedBlocks);
    state = updated;
    await ref.read(workoutRepositoryProvider).saveActiveSession(updated);
  }

  /// Elimina la serie [numeroSerie] y renumera secuencialmente `1..N`, conservando al menos 1 serie.
  Future<void> removeSet({
    required int idBloque,
    required int idDetalle,
    required int numeroSerie,
  }) async {
    final current = state;
    if (current == null) return;

    final updatedBlocks = current.bloques
        .map((block) {
          if (block.idBloque != idBloque) return block;
          return block.copyWith(
            ejercicios: block.ejercicios
                .map((ex) {
                  if (ex.idDetalle != idDetalle || ex.series.length <= 1) {
                    return ex;
                  }
                  final remaining = ex.series
                      .where((s) => s.numeroSerie != numeroSerie)
                      .toList(growable: false);
                  final renumbered = List<WorkoutSet>.generate(
                    remaining.length,
                    (i) => remaining[i].copyWith(numeroSerie: i + 1),
                    growable: false,
                  );
                  return ex.copyWith(series: renumbered);
                })
                .toList(growable: false),
          );
        })
        .toList(growable: false);

    final updated = current.copyWith(bloques: updatedBlocks);
    state = updated;
    await ref.read(workoutRepositoryProvider).saveActiveSession(updated);
  }

  /// Agrega una serie adicional al ejercicio indicado copiando la última carga.
  Future<void> addSet({required int idBloque, required int idDetalle}) async {
    final current = state;
    if (current == null) return;

    final updatedBlocks = current.bloques
        .map((block) {
          if (block.idBloque != idBloque) return block;
          return block.copyWith(
            ejercicios: block.ejercicios
                .map((ex) {
                  if (ex.idDetalle != idDetalle) return ex;
                  final last = ex.series.isNotEmpty ? ex.series.last : null;
                  final nextSet = WorkoutSet(
                    numeroSerie: ex.series.length + 1,
                    pesoKg: last?.pesoKg ?? 0.0,
                    repeticiones: last?.repeticiones ?? 0,
                    completada: false,
                  );
                  return ex.copyWith(
                    series: <WorkoutSet>[...ex.series, nextSet],
                  );
                })
                .toList(growable: false),
          );
        })
        .toList(growable: false);

    final updated = current.copyWith(bloques: updatedBlocks);
    state = updated;
    await ref.read(workoutRepositoryProvider).saveActiveSession(updated);
  }

  /// Sustituye temporalmente un ejercicio en esta sesión (`RF-11`).
  Future<void> swapExercise({
    required int idBloque,
    required int idDetalle,
    required CatalogExercise replacement,
  }) async {
    final current = state;
    if (current == null) return;

    final updatedBlocks = current.bloques
        .map((block) {
          if (block.idBloque != idBloque) return block;
          return block.copyWith(
            ejercicios: block.ejercicios
                .map((ex) {
                  if (ex.idDetalle != idDetalle) return ex;
                  return ex.copyWith(
                    idEjercicio: replacement.idEjercicio,
                    nombre: replacement.nombre,
                    equipamiento: replacement.equipamiento,
                    grupoMuscular: replacement.grupoMuscular,
                    esSustitucionTemporal: true,
                    omitido: false,
                  );
                })
                .toList(growable: false),
          );
        })
        .toList(growable: false);

    final updated = current.copyWith(bloques: updatedBlocks);
    state = updated;
    await ref.read(workoutRepositoryProvider).saveActiveSession(updated);
  }

  /// Omite temporalmente un ejercicio solo en la sesión actual (`RF-11`).
  Future<void> omitExercise({
    required int idBloque,
    required int idDetalle,
  }) async {
    final current = state;
    if (current == null) return;

    final updatedBlocks = current.bloques
        .map((block) {
          if (block.idBloque != idBloque) return block;
          return block.copyWith(
            ejercicios: block.ejercicios
                .map((ex) {
                  if (ex.idDetalle != idDetalle) return ex;
                  return ex.copyWith(omitido: true);
                })
                .toList(growable: false),
          );
        })
        .toList(growable: false);

    final updated = current.copyWith(bloques: updatedBlocks);
    state = updated;
    await ref.read(workoutRepositoryProvider).saveActiveSession(updated);
  }

  /// Restaura un ejercicio previamente omitido en la sesión actual.
  Future<void> restoreExercise({
    required int idBloque,
    required int idDetalle,
  }) async {
    final current = state;
    if (current == null) return;

    final updatedBlocks = current.bloques
        .map((block) {
          if (block.idBloque != idBloque) return block;
          return block.copyWith(
            ejercicios: block.ejercicios
                .map((ex) {
                  if (ex.idDetalle != idDetalle) return ex;
                  return ex.copyWith(omitido: false);
                })
                .toList(growable: false),
          );
        })
        .toList(growable: false);

    final updated = current.copyWith(bloques: updatedBlocks);
    state = updated;
    await ref.read(workoutRepositoryProvider).saveActiveSession(updated);
  }

  /// Cancela la sesión activa descartando todos los datos locales sin sincronizar (`RF-08`).
  Future<void> cancelWorkout() async {
    ref.read(restTimerProvider.notifier).stop();
    state = null;
    await ref.read(workoutRepositoryProvider).clearActiveSession();
  }

  /// Finaliza la sesión, encola en Outbox, invalida últimas cargas y actualiza conteo (`RF-14`).
  Future<void> finishWorkout() async {
    final current = state;
    if (current == null) return;

    ref.read(restTimerProvider.notifier).stop();
    state = null;
    await ref.read(workoutRepositoryProvider).finishAndEnqueue(current);
    if (ref.mounted) {
      ref.invalidate(routineLastLoadsProvider(current.idRutina));
      ref.invalidate(progressHistoryProvider);
    }
    await ref.read(outboxSyncProvider.notifier).refreshCount();
  }
}

/// Proveedor global de la sesión de entrenamiento activa en curso.
final activeWorkoutProvider =
    NotifierProvider<ActiveWorkoutNotifier, WorkoutSession?>(
      ActiveWorkoutNotifier.new,
    );
