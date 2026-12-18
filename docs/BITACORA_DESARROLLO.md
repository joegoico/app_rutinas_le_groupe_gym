# Bitácora de Desarrollo — Le Groupe Gym (App de Alumnos)

Registro incremental vivo de cambios, cobertura de requisitos (`CON` / `RF` / `RNF`) y validación de pruebas automatizadas bajo el ciclo **Plan-Driven Incremental + TDD**.

---

## [2026-12-18] Publicación por Día ("Día terminado" desmarcado por defecto) y Alineación Profesor ↔ Alumno

### Cambios implementados
- **Migración SQL aditiva (`app-alumnos`):**
  - `supabase/migrations/20261218130000_publicacion_por_dia_y_alineacion.sql`:
    - Backfill de `"Dias_Rutina"."publicado" = false` en borradores previos, `ALTER COLUMN "publicado" SET DEFAULT false` e índice parcial `idx_dias_rutina_rutina_publicado`.
    - Actualización retrocompatible de `insert_rutina_completa` y `update_rutina` para persistir `publicado` por día y `observaciones` en `Rutina_Ejercicios`.
    - Políticas RLS de alumnos actualizadas para mostrar rutinas (incluso parciales) con al menos 1 día `publicado = true`, ocultar automáticamente las que tengan 0 días publicados y mantener intacto el historial en `"Sesiones_Entrenamiento"` / `"Series_Registro"`.
    - Endurecimiento de políticas `INSERT` de `"Ejercicios"` y `"Rel_Ejercicio_Categoria"` (`public.current_alumno_id() IS NULL`).
- **Contratos y UI en `panel-profesor` (`/mnt/datos/le_groupe_gym`):**
  - `lib/data/models/dia_rutina_model.dart`: campo `publicado` (`false` por defecto, `fromMap` con fallback `true` para registros legacy).
  - `lib/data/repositories/routine_repository.dart`: `buildDiasPayload` compartiendo `publicado` y `observaciones` en `saveRoutine` y `updateRoutine`; `getRutinaCompleta` lee `publicado` y `observaciones`.
  - `lib/presentacion/builder/routine_builder_controller.dart`, `lib/presentacion/pages/routine_work_page.dart`, `lib/presentacion/builder/widgets/routien_day_accordion.dart`: `addDay` con `publicado = false` por defecto, `toggleDiaPublicado`, preservación de `publicado` al cargar rutinas y chip interactivo **"Terminado" / "Sin terminar"** en el acordeón de día.
  - Tests agregados/actualizados en `test/data_tests/models/dia_rutina_model_test.dart`, `test/data_tests/repositories/routine_repository_test.dart`, `test/presentacion/controllers/routine_builder_controller_test.dart` y `test/presentacion/builder/routine_workspace_test.dart`.
- **Filtrado, caché Hive y Outbox en `app-alumnos` (`/mnt/datos/le-groupe-gym`):**
  - `lib/data/remote/datasources/routines_remote_datasource.dart`: delegación de visibilidad al RLS por días publicados (`totalDias > 0` y `dias.isNotEmpty`), sin filtrar `es_borrador = false` en cliente.
  - `lib/data/local/datasources/routines_local_datasource.dart`, `lib/presentation/providers/routines_provider.dart`, `lib/data/repositories/routines_repository_impl.dart`: métodos `removeRoutineCache` y `pruneOrphanRoutines` para purgar de Hive rutinas ocultadas o eliminadas tras respuesta remota o `RoutineNotFoundFailure` (conservando caché ante timeout/error de red).
  - `lib/data/repositories/workout_repository_impl.dart`: `flushOutbox()` descarta ítems con rechazo permanente de validación (`PostgrestException` `22023`) sin bloquear la cola, manteniendo intactos los fallos de red/autorización.
  - Tests TDD agregados en `test/data/remote/routines_remote_datasource_test.dart`, `test/data/local/routines_local_datasource_test.dart`, `test/data/repositories/routines_repository_impl_test.dart` y `test/data/repositories/workout_repository_impl_test.dart`.

### Requisitos y Restricciones Cubiertos
- **`RF-17`:** Guardado parcial y visibilidad granular por día terminado (`publicado = true`), ocultamiento automático de rutinas sin días publicados y preservación total del historial en `"Series_Registro"`.
- **`RNF-01` / `RNF-02`:** Limpieza determinista de claves huérfanas en Hive sin comprometer disponibilidad offline ante fallos de red.
- **`RNF-05` / `CON-01`:** Aislamiento RLS nativo sin romper firmas ni políticas legacy de profesores.

### Verificación Ejecutada
- **Supabase local:** `supabase db reset` ejecutado con éxito aplicando todas las migraciones incluida `20261218130000_publicacion_por_dia_y_alineacion.sql`.
- **`panel-profesor` (Flutter `3.50.3` / Dart `3.14.3`):** `flutter test` (`80/80 tests passed` en `dia_rutina_model_test.dart`, `routine_repository_test.dart`, `routine_builder_controller_test.dart` y `routine_workspace_test.dart`) y `flutter analyze` sobre los archivos modificados sin errores ni warnings (solo `info` de deprecación de `package:flutter/material.dart` en Flutter 3.47+).
- **`app-alumnos` (Flutter `3.50.3` / Dart `3.14.3`):** `flutter analyze` sin errores ni warnings (solo `info` de deprecación de `package:flutter/material.dart` en Flutter 3.47+) y `flutter test -j 1` (`91/91 tests passed`).

---

## [2026-12-10] Ajustes UI, Navegación y Bloqueo de Salida en Entrenamiento

### Cambios implementados
- **Flecha atrás al lado del logo sin subtítulo:** `BrandTopBar` (`brand_top_bar.dart`) ahora ubica el botón de retroceso a la izquierda del logo dentro de la fila principal de `64px` sin texto subtítulo debajo.
- **Bloqueo de salida en Sesión Activa:** `SesionEntrenamientoScreen` envuelta en `PopScope(canPop: false)` para que solo se pueda salir finalizando o cancelando; si se cierra la app, la sesión persiste en `Hive` (`boxActiveWorkout`).
- **Contraste Modo Oscuro en Login, Bloques y Cambiar Ejercicio:** migrados a `context.appColors` los widgets de `login/` (`login_screen.dart`, `login_hero_header.dart`, `email_entry_card.dart`, `login_ergonomic_footer.dart`), `vista_previa/widgets/` (`block_section.dart`, `block_header_bar.dart`, `exercise_prescription_row.dart`, `last_load_badge.dart`, `inspection_mode_notice.dart`) y `exercise_swap_sheet.dart`.

---

## [2026-12-09] Incremento 6 — Endurecimiento, Límites (400 kg / 100 reps), Persistencia de Descanso y Concurrencia

### Cambios implementados
- **Límites estrictos en BD, Dominio y UI:**
  - Migración SQL `supabase/migrations/20261209230500_validar_limites_series.sql` (`check_peso_rango` `0..400`, `check_reps_rango` `0..100` en `"Series_Registro"` + validación en `sincronizar_entrenamiento` con `ERRCODE = '22023'`).
  - `lib/core/constants/workout_limits.dart` (`WorkoutLimits`) aplicado en `WorkoutSession.toSyncPayload` y `WorkoutSetRow`.
- **Persistencia del temporizador de descanso:** `HiveWorkoutLocalDataSource.readRestTimer` / `writeRestTimer` y restauración automática en `RestTimerNotifier.build()` tras cierre completo de la app.
- **Timeouts y excepciones:** timeout de 8 s en `SupabaseAuthRemoteDataSource.authenticateByEmail` con mensaje claro; `lastError` en `OutboxSyncState` / `OutboxSyncNotifier.flush()`.
- **Constantes UI estandarizadas:** `touchHeightCompact`, `touchHeightButtonSm` y `chartHeight` en `AppSpacing`.
- **Prueba de carga/concurrencia (20 usuarios):** script `scripts/load_test_20_users.py` para validar 20 sesiones simultáneas (`auth-alumno`, `Rutinas`, `Series_Registro`, `sincronizar_entrenamiento`), aislamiento RLS y rechazo de valores fuera de rango en PostgreSQL.
- **Tests nuevos:** `test/core/constants/workout_limits_and_hardening_test.dart`.

---

## [2026-12-06] Incremento 5 — Modo Oscuro Plano (`AppSemanticColors` + `ThemeMode.system`)

### Decisiones cerradas
- **D1:** Tema inicial por defecto en `ThemeMode.system` (sigue el sistema operativo hasta que el usuario alterna manualmente con el botón de tema, persistido en `SharedPreferences`).
- **D2:** En modo oscuro, `logo.png` se renderiza sobre una placa circular clara (`#F8FAFC`) en `BrandTopBar` para preservar el contraste de la marca.

### Archivos creados y modificados
- **Tema:** `core/theme/app_semantic_colors.dart` (`ThemeExtension<AppSemanticColors>` con paletas `light` y `dark` de Stitch), `core/theme/app_theme.dart` (`AppTheme.darkTheme` plano con elevación `0`), `main.dart` (`LeGroupeGymApp` con `darkTheme` y `themeMode`).
- **Estado:** `presentation/providers/theme_provider.dart` (`ThemeModeNotifier` + `themeModeProvider`).
- **UI:** `brand_top_bar.dart` (botón `theme_toggle_button` + placa clara en logo en modo oscuro), `app_bottom_nav_bar.dart`, `mis_rutinas_screen.dart`, `dias_rutina_screen.dart`, `vista_dia_screen.dart`, `sesion_entrenamiento_screen.dart`, `progreso_screen.dart` y todos los widgets de Progreso incluyendo `_ProgressLineChartPainter`.
- **Tests:** `test/presentation/providers/theme_provider_test.dart` y actualización de `test/widget_test.dart`.

---

## [2026-12-06] Incremento 4 — Pantalla "Progreso" y Navegación Inferior (2 ítems)

### Decisiones cerradas
- **D1:** Gráfico lineal plano implementado con **`CustomPainter`** propio (`_ProgressLineChartPainter`), replicando el SVG de Stitch sin dependencias externas.
- **D2:** La pestaña `Series / Reps` grafica las **repeticiones totales de la sesión** e incluye un **banner explicativo condicional** (igual que `1RM Est.` con la fórmula de Epley). En `Peso (kg)` no se muestra banner.
- **Navegación:** `AppBottomNavBar` suma el destino `"Progreso"` conservando exactamente el diseño, ícono y color carmesí activo de `"Mis rutinas"`.

### Archivos creados y modificados
- **Dominio:** `domain/entities/progress_entities.dart` (`ProgressMetric`, `ProgressTimeframe`, `RecordedSetEntry`, `PersonalRecord`, `ExerciseSessionLog`, `ExerciseProgressSummary` con fórmula de Epley), `domain/repositories/progress_repository.dart`.
- **Datos Offline-First (PostgREST + RLS nativo, sin `SECURITY DEFINER`):** `data/remote/datasources/progress_remote_datasource.dart`, `data/local/datasources/progress_local_datasource.dart` (`boxProgressCache` en `Hive`), `data/repositories/progress_repository_impl.dart`, `supabase_constants.dart`, `app_bootstrap.dart`.
- **Estado:** `presentation/providers/progress_provider.dart` (`progressHistoryProvider`), invalidado desde `workout_provider.dart` al finalizar/sincronizar y limpiado en `auth_provider.dart` al cerrar sesión.
- **UI Modular:** `presentation/screens/progreso/progreso_screen.dart` + widgets atómicos (`exercise_selector_card.dart`, `personal_record_card.dart`, `metric_segmented_control.dart`, `progress_line_chart_card.dart`, `session_history_card.dart`), `app_bottom_nav_bar.dart` y `authenticated_shell_screen.dart` (`IndexedStack`).
- **Tests:** `test/domain/entities/progress_entities_test.dart`, `test/data/repositories/progress_repository_impl_test.dart`, `test/presentation/screens/progreso_screen_test.dart`.

### Requisitos cubiertos y verificación
- **Requisitos:** `RF-16`, `RNF-01`, `RNF-02`, `RNF-05`, `RNF-07`, `CON-01`.
- `flutter analyze`: `No issues found`.
- `flutter test`: `77/77 tests passed`.

---

## [2026-12-05] Incrementos 3.1 y 3.2 — Ergonomía de Series, Cargas Previas, Chips de Grupo Muscular e Inicio desde Vista de Día

### Mejoras y correcciones implementadas
- **Cargas previas reactivas (fix):** Invalidación de `routineLastLoadsProvider` en `ActiveWorkoutNotifier.finishWorkout()` y `OutboxSyncNotifier.flush()`, más resolución asíncrona (`await ref.read(routineLastLoadsProvider(...).future)`) en `startWorkoutEntryProvider` para que las últimas cargas aparezcan sin necesidad de cerrar sesión.
- **Eliminar serie:** `ActiveWorkoutNotifier.removeSet()` con renumeración secuencial `1..N` (conservando mínimo 1 serie) y botón eliminar en `WorkoutSetRow`.
- **Propagación de peso (D1):** Al modificar el peso en una serie, se propaga automáticamente a las series posteriores no completadas del mismo ejercicio, sincronizando `TextEditingController` sin interferir con el foco.
- **Ejercicio terminado = todas sus series completas:** `WorkoutExercise.isFullyCompleted`, actualización de `incompleteBlockSummaries` (`RF-13`) mostrando `(hechas/total series)` y badge plano verde *"Completado"* en `WorkoutExerciseCard`.
- **Filtro por grupo muscular con chips:** `ExerciseSwapSheet` ahora muestra chips horizontales planos (*Todos* + grupos musculares únicos) combinados con búsqueda de texto y sin el botón redundante de omitir (D2).
- **Omisión directa en tarjeta:** Botón **"Omitir"** directo en `WorkoutExerciseCard` (con `ActionConfirmationDialog`) y botón **"Restaurar"** en tarjetas omitidas.
- **Inicio desde Vista de Día:** Botón principal **"Iniciar entrenamiento"** (`54px`, rojo carmesí) en `VistaDiaScreen`.

### Verificación
- `flutter analyze`: `No issues found`.
- `flutter test`: `73/73 tests passed`.

---

## [2026-12-05] Incremento 3 — Sesión de Entrenamiento Activa Offline-First, Cronómetro y Cola Outbox

### Decisiones cerradas
- **D2:** Temporizador de descanso con **90 s por defecto** y presets rápidos `60s / 90s / 120s`, calculado mediante `endsAt` absoluto (`RNF-07`).
- **D3:** Reanudación de sesión activa al reabrir la app mediante banner **"Entrenamiento en curso → Continuar"** en `MisRutinasScreen` (+ indicador de entrenamientos pendientes en Outbox).
- **Alcance:** Se omitió **`RF-12`** (solicitud de cambio permanente de ejercicio) por decisión del usuario.

### Archivos creados y modificados
- **Dominio:** `domain/entities/workout_entities.dart` (`WorkoutSession`, `WorkoutBlock`, `WorkoutExercise`, `WorkoutSet`, `CatalogExercise`, `OutboxEntry`), `domain/repositories/workout_repository.dart`.
- **Datos Offline-First:** `data/local/datasources/workout_local_datasource.dart` (`boxActiveWorkout` y `boxSyncOutbox` en `Hive`), `data/remote/datasources/workout_remote_datasource.dart` (catálogo `"Ejercicios"` vía PostgREST + RLS y RPC `sincronizar_entrenamiento`), `data/repositories/workout_repository_impl.dart`.
- **Estado Riverpod:** `presentation/providers/workout_provider.dart` (`activeWorkoutProvider`, `restTimerProvider`, `outboxSyncProvider` con `connectivity_plus`, `exerciseCatalogProvider`), `presentation/providers/routines_provider.dart` (`startWorkoutEntryProvider` conectado a `SesionEntrenamientoScreen`).
- **UI Modular (Modo Claro Plano Stitch):** `presentation/screens/sesion/sesion_entrenamiento_screen.dart` y sus widgets atómicos (`workout_session_header.dart`, `rest_timer_bar.dart`, `workout_set_row.dart`, `workout_exercise_card.dart`, `exercise_swap_sheet.dart`); `presentation/screens/rutinas/widgets/active_workout_banner.dart` integrado en `mis_rutinas_screen.dart`. Todas las acciones críticas (Cancelar, Finalizar con bloques incompletos `RF-13`, Sustituir/Omitir ejercicio `RF-11`) pasan por `ActionConfirmationDialog`.
- **Tests:** `test/domain/entities/workout_entities_test.dart`, `test/data/repositories/workout_repository_impl_test.dart`, `test/presentation/screens/sesion_entrenamiento_screen_test.dart`.

### Requisitos cubiertos y verificación
- **Requisitos:** `RF-08`, `RF-09`, `RF-10`, `RF-11`, `RF-13`, `RF-14`, `RNF-01`, `RNF-02`, `RNF-05`, `RNF-07`.
- `flutter analyze`: `No issues found`.
- `flutter test`: `73/73 tests passed`.
- Verificación en vivo: `sincronizar_entrenamiento` (`SECURITY INVOKER` + Custom JWT) retornó `200 OK` con `id_sesion` creado en PostgreSQL local.

---

## [2026-12-05] Refactor de Seguridad (ADR) — Edge Function `auth-alumno` + Custom JWT HS256 y RLS Nativo

### Decisión Arquitectónica (ADR: Custom JWT + RLS Nativo)
- **Contexto:** Las RPCs `SECURITY DEFINER` expuestas al rol `anon` dejaban un vector IDOR si un cliente manipulaba `p_id_alumno` (`RNF-05`).
- **Decisión:** Mantener acceso sin contraseña por email (`CON-05`) y cero impacto sobre las políticas legacy de profesores (`CON-01`), pero emitiendo un **JWT HS256** (`30d`, `role: "authenticated"`, `app_metadata: { id_alumno, user_role: "alumno" }`) desde la Edge Function `auth-alumno` (`SUPABASE_SERVICE_ROLE_KEY` + `SUPABASE_JWT_SECRET`). Todas las lecturas y escrituras de la app pasan a PostgREST estándar bajo políticas RLS nativas basadas en `public.current_alumno_id()`.
- **Nota de alcance Inc. 3:** Por decisión del usuario, se descarta `RF-12` (solicitud de cambio permanente de ejercicio desde la app del alumno).

### Archivos creados y modificados
- **Edge Function:** `supabase/functions/auth-alumno/index.ts` (CORS completo, normalización de email, verificación `activo = true` y firma HS256 con `jose`).
- **Migración SQL:** `supabase/migrations/20261205203500_jwt_rls_alumnos.sql` (`current_alumno_id()`, drop de las 5 RPCs `SECURITY DEFINER` previas, conversión de `sincronizar_entrenamiento` a `SECURITY INVOKER` con blindaje de `id_dia` nulo si el profesor recreó días offline, y políticas RLS nativas para `authenticated` en `"Alumno"`, `"Rutinas"`, `"Dias_Rutina"`, `"Bloques_Rutina"`, `"Rutina_Ejercicios"`, `"Ejercicios"`, `"Categorias_Ejercicio"`, `"Rel_Ejercicio_Categoria"`, `"Sesiones_Entrenamiento"`, `"Series_Registro"` y `"Solicitudes_Cambio_Ejercicio"`).
- **Flutter Auth & Bootstrap:** `supabase_constants.dart` (`edgeFunctionAuthAlumno`, caja `le_groupe_session`), `alumno_session.dart`, `alumno_auth_dto.dart`, `alumno_session_local_model.dart`, `auth_remote_datasource.dart` (`functions.invoke('auth-alumno')`), `auth_repository_impl.dart`, `app_bootstrap.dart` (restauración de `rest.setAuth` y `functions.setAuth` al arrancar), `auth_provider.dart` (`handleSessionExpired` ante `401`).
- **Flutter Rutinas (PostgREST + RLS):** `routines_remote_datasource.dart` (consultas directas `supabase.from(...)` para rutinas, árbol anidado, `"Series_Registro"` y `UPDATE` de nombre), `routines_failure.dart` (`RoutinesSessionExpiredFailure`), `routines_repository_impl.dart`, `routines_provider.dart`.
- **Tests actualizados:** `auth_datasources_and_repository_test.dart`, `routines_remote_datasource_test.dart`, `routines_repository_impl_test.dart`.

### Verificación
- `flutter analyze`: `No issues found`.
- `flutter test`: `65/65 tests passed`.

---

## [2026-12-03] Incremento 2 — Catálogo de Rutinas, Días y Vista de Día (solo lectura + caché offline)

### Decisiones cerradas (aprobadas por el usuario)
- **D1** Migración aditiva con RPCs `SECURITY DEFINER` (el alumno entra como `anon`; las políticas RLS de profesores no se tocan, `CON-01`).
- **D2** Renombrar rutina **solo con conexión** en este incremento.
- **D3** Renombrado vía modal `RenameRoutineSheet` + `ActionConfirmationDialog` centralizado.
- **D4** Desempate `numero_serie DESC` en `obtener_ultimas_cargas`.
- **D5** Se **descartan** de la UI los elementos de Stitch sin respaldo en BD (ver abajo).
- **D6** Estrategia *network-first* (timeout 5 s) con fallback a caché; no *cache-first*.

### Elementos de Stitch descartados (no existen en la BD; quedan registrados aquí)
`Cumplimiento semanal "4 de 5 sesiones"`, chip `"3 en curso"`, `Frecuencia/Objetivo` ("Hipertrofia Clásica", "Volumen & Fuerza"), `Consejo de progresión` con foto, `Volumen ref. / Intensidad RPE / Descanso`, `Tempo` / `Pausa`, `Estimado 45 min`, etiqueta `Hipertrofia A`. Se conservan: chip `N DÍAS / SEM` (días publicados), chip `RUTINA ACTIVA`, `Modo de Inspección` y `Último registro`.

### Archivos
- **BD:** `supabase/migrations/20261204010000_app_alumnos_catalogo_rutinas.sql` → `obtener_rutinas_alumno`, `obtener_estructura_rutina`, `renombrar_rutina_alumno` y `obtener_ultimas_cargas` (con desempate).
- **Dominio:** `entities/rutina_entities.dart`, `entities/catalog_result.dart`, `repositories/routines_repository.dart`, `core/errors/routines_failure.dart`.
- **Datos:** `remote/models/rutina_dtos.dart`, `remote/datasources/routines_remote_datasource.dart`, `local/datasources/routines_local_datasource.dart` (Hive, envelope JSON `{cached_at, data}`), `repositories/routines_repository_impl.dart` (prefetch, renombrado, limpieza de caché); `AuthRepositoryImpl.logout` ejecuta `onLogoutCleanup` y borra la caché de rutinas.
- **Estado:** `providers/routines_provider.dart` (`routinesProvider`, `routineStructureProvider`, `routineLastLoadsProvider`, `startWorkoutEntryProvider` como punto de entrada al Inc. 3).
- **UI:** widgets compartidos `brand_top_bar`, `app_bottom_nav_bar`, `offline_banner`, `catalog_state_views`, `rename_routine_sheet`; pantallas `mis_rutinas_screen`, `dias_rutina_screen`, `vista_dia_screen` con sus widgets atómicos. `AuthenticatedShellScreen` ahora aloja `MisRutinasScreen`.
- **Tests nuevos:** entidades, DTOs, datasource local y remoto, repositorio, providers y widget tests de las 3 pantallas.

### Requisitos cubiertos
`RF-02`, `RF-04`, `RF-06`, `RF-07`, `RF-17` (lado alumno), `RNF-01`, `RNF-02`, `RNF-05`, `RNF-07`, `CON-01`, `CON-02`.

### Notas técnicas
- Riverpod 3 reintenta providers fallidos (estado `AsyncLoading` con error): la vista de día prioriza `hasError` para mostrar "Últimas cargas no disponibles".
- `obtener_ultimas_cargas` devuelve una sola serie por ejercicio (no "3 series"). `"Series_Registro"` está vacía hasta el Inc. 3, por lo que "Sin registro previo" es el caso normal.
- `"Ejercicios"."equipamiento"` es `NULL` en toda la base: la UI lo oculta y muestra el grupo muscular.

### Riesgos asentados
- **Seguridad (`RNF-05`):** las RPCs confían en el `p_id_alumno` enviado por el cliente (igual que `sincronizar_entrenamiento`), consecuencia del login sin contraseña. Mitigarlo requiere un JWT por alumno (cambio de arquitectura).
- **Inc. 3:** al guardar, el profesor borra y reinserta `Dias_Rutina` (nuevos `id_dia`); un `id_dia` cacheado puede quedar obsoleto y hacer fallar `sincronizar_entrenamiento` por FK.
- El profesor puede pisar el `nombre_rutina` que edite el alumno.
- La migración también aplica a la BD de producción (`CON-02`) al desplegar.

### Verificación
- `flutter analyze`: `No issues found`.
- `flutter test`: `63/63 tests passed`.
- RPCs verificadas por PostgREST: lista de rutinas, estructura anidada, aislamiento entre alumnos (`null`/`42501` para rutinas ajenas) y renombrado.

---

## [2026-12-03] Ajuste Arquitectónico al Incremento 1 — Cambio de Método de Acceso (DNI → Email)

### Decisión Técnica Asentada
- Tras validación operativa con los profesores de Le Groupe Gym, el ingreso sin contraseña del alumno (`CON-05` / `RF-01`) migra del *Blind Index* por DNI (`autenticar_alumno_dni`) al **Email registrado** en `"Alumno"."Mail"` mediante la nueva RPC `public.autenticar_alumno_email(p_email text)` (`supabase/migrations/20261204001044_cambiar_login_dni_a_email.sql`).
- Se eliminó toda dependencia y configuración de secretos HMAC (`DNI_BLIND_INDEX_SECRET` / `p_secret`) tanto en código como en archivos de entorno.

### Archivos Creados, Modificados y Eliminados
- **Eliminados:** `lib/core/utils/dni_validator.dart`, `test/core/utils/dni_validator_test.dart` y `lib/presentation/screens/login/widgets/dni_entry_card.dart`.
- **Configuración y Constantes:** `.env`, `.env.example`, `lib/core/config/env_config.dart`, `lib/core/constants/supabase_constants.dart` (`rpcAutenticarAlumnoEmail`) y `lib/core/theme/app_spacing.dart`.
- **Dominio y Datos (`lib/core/`, `lib/domain/`, `lib/data/`):**
  - `lib/core/utils/email_validator.dart`: Normalización `trim().toLowerCase()` y validación de formato RFC/dominio.
  - `lib/core/errors/auth_failure.dart`: Reemplazo de `InvalidDniFormatFailure` por `InvalidEmailFormatFailure` y actualización de mensaje neutro en `UnauthorizedAlumnoFailure`.
  - `lib/domain/entities/alumno_session.dart`, `lib/data/remote/models/alumno_auth_dto.dart` y `lib/data/local/models/alumno_session_local_model.dart`: Incorporación del atributo `mail` devuelto por `autenticar_alumno_email` y persistencia en `Hive` (`IndexedDB` en Web).
  - `lib/domain/repositories/auth_repository.dart`, `lib/data/remote/datasources/auth_remote_datasource.dart` y `lib/data/repositories/auth_repository_impl.dart`: Migración a `authenticateByEmail` / `loginWithEmail`.
- **Presentación y Estado (`lib/presentation/`):**
  - `lib/presentation/providers/auth_provider.dart`: Migración a `loginWithEmail`.
  - `lib/presentation/screens/login/widgets/email_entry_card.dart` y `lib/presentation/screens/login/login_screen.dart`: Tarjeta plana en modo claro Stitch con label `"Ingresar Email"`, placeholder `"Ej: alumno@email.com"`, teclado `TextInputType.emailAddress` y `Form` con validación de correo.
  - `lib/presentation/screens/login/widgets/login_ergonomic_footer.dart` y `lib/presentation/widgets/action_confirmation_dialog.dart`: Limpieza de textos residuales referidos a DNI.
- **Pruebas (`test/`):**
  - `test/core/utils/email_validator_test.dart`, `test/domain/entities/alumno_session_test.dart`, `test/data/auth_datasources_and_repository_test.dart`, `test/presentation/providers/auth_notifier_test.dart`, `test/presentation/screens/login/login_screen_test.dart` y `test/widget_test.dart`.

### Requisitos Cubiertos
- **`CON-01` / `CON-05` / `RF-01`:** Ingreso directo sin contraseña mediante Email registrado (`LOWER(TRIM("Mail"))`), validación de formato en cliente, rechazo neutro ante socio inexistente o inactivo y persistencia local automática.
- **`RNF-01` / `RNF-02` / `RNF-07`:** Hidratación offline instantánea, escritura local $\leq 10\text{ms}$ y objetivos táctiles de `54px`.

### Verificación Ejecutada
- Auditoría de referencias: `0` coincidencias residuales a `dni` o `p_secret` en `lib/`, `test/`, `.env` y `.env.example`.
- `flutter analyze`: `No issues found`.
- `flutter test`: `28/28 tests passed`.
- **PostgREST local (`http://127.0.0.1:54321/rest/v1/rpc/autenticar_alumno_email`):** Verificado `HTTP 200 OK` con socio real con rutinas cargadas (`rojasfermin2012@gmail.com` → *Fer Rojas*).

---

## [2026-12-02] Componente Centralizado de Confirmación / Cancelación de Acciones

### Archivos Creados / Modificados
- `lib/presentation/widgets/action_confirmation_dialog.dart`: Clase reutilizable `ActionConfirmationDialog` + configuración inmutable `ActionConfirmationConfig` que centraliza confirmación y cancelación de acciones (`show` y `execute`) con un único widget plano de Stitch adaptado por texto e ícono según disparador (cerrar sesión, renombrar rutina, sustituir/omitir ejercicio, solicitar cambio permanente, cancelar o finalizar entrenamiento).
- `lib/presentation/screens/rutinas/authenticated_shell_screen.dart`: Integración de `ActionConfirmationDialog.execute` sobre el botón `Salir` utilizando `ActionConfirmationConfig.logout()`.
- `test/presentation/widgets/action_confirmation_dialog_test.dart` y `test/presentation/screens/login/login_screen_test.dart`: Pruebas unitarias y de widgets cubriendo presets por disparador, diseño plano (`#FFFFFF`, `1px solid #E2E8F0`), retorno booleano en confirmar/cancelar/`X`, ejecución condicional (`onConfirm` / `onCancel`) e integración con cierre de sesión.

### Requisitos y Restricciones Cubiertos
- **`RF-04`, `RF-08`, `RF-11`, `RF-12`, `RF-13` (Preparación transversal):** Base única de confirmación/cancelación lista para reutilizarse en edición de nombre, cambios temporales/permanentes de ejercicios y validaciones de cierre de sesión/entrenamiento.
- **`RNF-07`:** Botones táctiles de altura mínima `44px`, contraste diurno plano sin sombras ni modo oscuro y feedback háptico al confirmar.

### Verificación Ejecutada
- `flutter analyze`: `No issues found`.
- `flutter test`: `28/28 tests passed`.

---

## [2026-12-01] Incremento 1 Completo — Autenticación por DNI, Sesión Local y `LoginScreen`

### Archivos Creados / Modificados
- **Dominio y Validación (`lib/core/` y `lib/domain/`):**
  - `lib/core/errors/auth_failure.dart`: Jerarquía sellada `AuthFailure` (`InvalidDniFormatFailure`, `UnauthorizedAlumnoFailure`, `NetworkAuthFailure`) con mensajes neutros alineados a `RF-01`.
  - `lib/core/utils/dni_validator.dart`: Sanitizador y validador numérico de DNI (`7–9` dígitos).
  - `lib/domain/entities/alumno_session.dart`: Entidad inmutable con `idAlumno`, `nombre`, `apellido`, `authenticatedAt`, `nombreCompleto` e `iniciales`.
  - `lib/domain/repositories/auth_repository.dart`: Contrato abstracto `AuthRepository`.
- **Datos Remotos y Persistencia Local *Offline-First* (`lib/data/`):**
  - `lib/data/remote/models/alumno_auth_dto.dart`: DTO mapeado a `TABLE(id_alumno uuid, nombre varchar, apellido varchar)` de `public.autenticar_alumno_dni`.
  - `lib/data/remote/datasources/auth_remote_datasource.dart`: Cliente RPC contra `autenticar_alumno_dni(p_dni, p_secret)` con manejo seguro de `p_secret` según `ADR-02`.
  - `lib/data/local/models/alumno_session_local_model.dart` y `lib/data/local/datasources/auth_local_datasource.dart`: Persistencia instantánea sobre `Hive` (`IndexedDB` en Flutter Web / binario en móvil) con latencia verificada $\leq 10\text{ms}$.
  - `lib/data/repositories/auth_repository_impl.dart`: Orquestación de validación, RPC y almacenamiento local.
- **Presentación, Estado y Navegación (`lib/presentation/` y `lib/core/router/`):**
  - `lib/presentation/providers/auth_provider.dart`: `AuthUiState` y `AuthNotifier` (Riverpod) con hidratación automática en frío sin depender de red y manejo de estado sin desmontar el formulario.
  - `lib/core/router/auth_gate.dart` y `lib/main.dart`: Compuerta reactiva entre `LoginScreen` y el contenedor autenticado del socio.
  - `lib/presentation/screens/login/login_screen.dart` y widgets atómicos en `lib/presentation/screens/login/widgets/` (`login_top_bar.dart`, `login_hero_header.dart`, `dni_entry_card.dart`, `login_ergonomic_footer.dart`): Traducción fiel de Google Stitch al modo claro plano institucional (`#F8F9FA`, `#FFFFFF`, borde `1px solid #E2E8F0`, `#1B365D`, `#B8293D`, objetivos táctiles de `54px`).
  - `lib/presentation/screens/rutinas/authenticated_shell_screen.dart`: Contenedor autenticado del alumno con cabecera institucional, avatar con iniciales, acción `Salir` y barra inferior `Mis rutinas`.
- **Suite de Pruebas (`test/`):**
  - `test/core/utils/dni_validator_test.dart`
  - `test/domain/entities/alumno_session_test.dart`
  - `test/data/auth_datasources_and_repository_test.dart`
  - `test/presentation/providers/auth_notifier_test.dart`
  - `test/presentation/screens/login/login_screen_test.dart`
  - `test/widget_test.dart`

### Requisitos y Restricciones Cubiertos
- **`CON-01` / `CON-02`:** Cero alteración sobre tablas, triggers o políticas RLS del sistema administrativo legacy.
- **`CON-05`:** Acceso con fricción cero mediante número de DNI exclusivamente.
- **`RF-01` (Autenticación por DNI):** Validación numérica, consulta por *Blind Index* (`HMAC-SHA256` vía `autenticar_alumno_dni`), persistencia local automática para reingresos sin red y rechazo neutro ante socio inexistente o inactivo.
- **`RNF-01` / `RNF-02`:** Restauración instantánea de sesión offline y escritura local $\leq 10\text{ms}$ sobre `Hive` / `IndexedDB`.
- **`RNF-04` (`ADR-02`):** Autenticación ciega delegada a PostgreSQL (`dni_hash`), sin exponer documentos en texto plano.
- **`RNF-07`:** Controles táctiles amplios (`54px`), teclado numérico dedicado, botón de limpieza rápida y feedback háptico.

### Verificación Ejecutada
- `flutter analyze`: `No issues found`.
- `flutter test`: `24/24 tests passed`.
- **Base de datos local (`127.0.0.1:54322` / `54321`):** Se registró el DNI de prueba `40123456` para el socio activo *Juan Bosso* (`cf926066-3a54-4e44-82e3-b97a50e1818a`) mediante `public.registrar_dni_alumno` y se verificó su resolución contra `public.autenticar_alumno_dni`.

---

## [2026-12-01] Arranque de Proyecto y Cimientos del Incremento 1

### Archivos Creados / Modificados
- `pubspec.yaml`, `.env`, `.env.example`, `.gitignore`, `assets/images/logo.png`, `web/manifest.json`.
- `lib/core/constants/app_assets.dart`, `lib/core/constants/supabase_constants.dart`.
- `lib/core/config/env_config.dart`, `lib/core/config/app_bootstrap.dart`.
- `lib/core/theme/app_colors.dart`, `lib/core/theme/app_spacing.dart`, `lib/core/theme/app_typography.dart`, `lib/core/theme/app_theme.dart`.

### Pruebas Ejecutadas
- `flutter analyze`: `No issues found`.
- `flutter test`: `2/2 tests passed`.
