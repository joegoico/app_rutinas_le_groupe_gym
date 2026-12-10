-- ============================================================================
-- MIGRACIÓN DE SEGURIDAD (ADR): Custom JWT + RLS Nativo para Alumnos (RNF-05)
-- Elimina RPCs SECURITY DEFINER expuestas a anon y habilita políticas RLS
-- nativas bajo el rol authenticated basadas en app_metadata.id_alumno.
-- Respeta CON-01: cero cambios en políticas o flujos legacy de profesores.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. HELPER SQL SECURITY INVOKER PARA EXTRAER id_alumno DEL JWT FIRMADO
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "public"."current_alumno_id"()
RETURNS uuid
LANGUAGE sql
STABLE
AS $$
    SELECT NULLIF((auth.jwt() -> 'app_metadata' ->> 'id_alumno'), '')::uuid;
$$;

GRANT EXECUTE ON FUNCTION "public"."current_alumno_id"() TO authenticated, service_role;

-- ----------------------------------------------------------------------------
-- 2. LIMPIEZA DE RPCs SECURITY DEFINER EXPUESTAS A ANON
-- ----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS "public"."autenticar_alumno_email"(text);
DROP FUNCTION IF EXISTS "public"."obtener_ultimas_cargas"(uuid, integer[]);
DROP FUNCTION IF EXISTS "public"."obtener_rutinas_alumno"(uuid);
DROP FUNCTION IF EXISTS "public"."obtener_estructura_rutina"(uuid, integer);
DROP FUNCTION IF EXISTS "public"."renombrar_rutina_alumno"(uuid, integer, text);

-- ----------------------------------------------------------------------------
-- 3. CONVERSIÓN DE sincronizar_entrenamiento A SECURITY INVOKER + BLINDAJE id_dia
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "public"."sincronizar_entrenamiento"(p_payload jsonb)
RETURNS bigint
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, extensions
AS $$
DECLARE
    v_id_sesion bigint;
    v_id_alumno uuid := public.current_alumno_id();
    v_estado text := COALESCE(p_payload->>'estado', 'completada');
    v_raw_id_dia integer := NULLIF(p_payload->>'id_dia', '')::integer;
    v_id_dia integer := NULL;
BEGIN
    IF v_id_alumno IS NULL THEN
        RAISE EXCEPTION 'Sesión de alumno no autenticada'
            USING ERRCODE = '42501';
    END IF;

    IF v_estado = 'cancelada' THEN
        RETURN NULL;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM "public"."Alumno" a
        WHERE a."id_alumno" = v_id_alumno
          AND a."activo" = true
    ) THEN
        RAISE EXCEPTION 'Alumno no válido o inactivo'
            USING ERRCODE = '42501';
    END IF;

    -- Blindaje de FK: si el profesor recreó los días mientras el alumno estaba offline,
    -- se inserta NULL en id_dia para preservar todas las series sin fallo de FK.
    IF v_raw_id_dia IS NOT NULL AND EXISTS (
        SELECT 1
        FROM "public"."Dias_Rutina" d
        JOIN "public"."Rutinas" r ON r."id_rutina" = d."id_rutina"
        WHERE d."id_dia" = v_raw_id_dia
          AND r."id_alumno" = v_id_alumno
    ) THEN
        v_id_dia := v_raw_id_dia;
    END IF;

    INSERT INTO "public"."Sesiones_Entrenamiento" (
        "id_alumno",
        "id_dia",
        "estado",
        "fecha_inicio",
        "fecha_fin",
        "duracion_segundos"
    )
    VALUES (
        v_id_alumno,
        v_id_dia,
        v_estado,
        (p_payload->>'fecha_inicio')::timestamptz,
        (p_payload->>'fecha_fin')::timestamptz,
        (p_payload->>'duracion_segundos')::integer
    )
    RETURNING "id_sesion" INTO v_id_sesion;

    INSERT INTO "public"."Series_Registro" (
        "id_sesion",
        "id_alumno",
        "id_ejercicio",
        "numero_serie",
        "peso_kg",
        "repeticiones",
        "es_sustitucion_temporal"
    )
    SELECT
        v_id_sesion,
        v_id_alumno,
        (serie->>'id_ejercicio')::integer,
        (serie->>'numero_serie')::smallint,
        (serie->>'peso_kg')::numeric(5,2),
        (serie->>'repeticiones')::smallint,
        COALESCE((serie->>'es_sustitucion_temporal')::boolean, false)
    FROM jsonb_array_elements(COALESCE(p_payload->'series', '[]'::jsonb)) AS serie;

    RETURN v_id_sesion;
END;
$$;

REVOKE ALL ON FUNCTION "public"."sincronizar_entrenamiento"(jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION "public"."sincronizar_entrenamiento"(jsonb) TO authenticated, service_role;

-- ----------------------------------------------------------------------------
-- 4. POLÍTICAS RLS NATIVAS PARA ALUMNOS (ROL authenticated)
-- ----------------------------------------------------------------------------

-- 4.1 Alumno: lectura del propio perfil
CREATE POLICY "Alumnos leen su propio perfil"
    ON "public"."Alumno"
    FOR SELECT
    TO authenticated
    USING ("id_alumno" = public.current_alumno_id());

-- 4.2 Rutinas: lectura y actualización (renombrado) solo de rutinas propias no borrador
CREATE POLICY "Alumnos leen sus rutinas activas"
    ON "public"."Rutinas"
    FOR SELECT
    TO authenticated
    USING (
        "id_alumno" = public.current_alumno_id()
        AND "es_borrador" = false
    );

CREATE POLICY "Alumnos actualizan sus rutinas activas"
    ON "public"."Rutinas"
    FOR UPDATE
    TO authenticated
    USING (
        "id_alumno" = public.current_alumno_id()
        AND "es_borrador" = false
    )
    WITH CHECK (
        "id_alumno" = public.current_alumno_id()
        AND "es_borrador" = false
    );

-- 4.3 Dias_Rutina: lectura de días publicados de rutinas propias
CREATE POLICY "Alumnos leen dias publicados de sus rutinas"
    ON "public"."Dias_Rutina"
    FOR SELECT
    TO authenticated
    USING (
        "publicado" = true
        AND EXISTS (
            SELECT 1
            FROM "public"."Rutinas" r
            WHERE r."id_rutina" = "Dias_Rutina"."id_rutina"
              AND r."id_alumno" = public.current_alumno_id()
              AND r."es_borrador" = false
        )
    );

-- 4.4 Bloques_Rutina: lectura vinculada a días publicados de rutinas propias
CREATE POLICY "Alumnos leen bloques de sus rutinas"
    ON "public"."Bloques_Rutina"
    FOR SELECT
    TO authenticated
    USING (
        EXISTS (
            SELECT 1
            FROM "public"."Dias_Rutina" d
            JOIN "public"."Rutinas" r ON r."id_rutina" = d."id_rutina"
            WHERE d."id_dia" = "Bloques_Rutina"."id_dia"
              AND d."publicado" = true
              AND r."id_alumno" = public.current_alumno_id()
              AND r."es_borrador" = false
        )
    );

-- 4.5 Rutina_Ejercicios: lectura vinculada a bloques de rutinas propias
CREATE POLICY "Alumnos leen ejercicios asignados en sus rutinas"
    ON "public"."Rutina_Ejercicios"
    FOR SELECT
    TO authenticated
    USING (
        EXISTS (
            SELECT 1
            FROM "public"."Bloques_Rutina" b
            JOIN "public"."Dias_Rutina" d ON d."id_dia" = b."id_dia"
            JOIN "public"."Rutinas" r ON r."id_rutina" = d."id_rutina"
            WHERE b."id_bloque" = "Rutina_Ejercicios"."id_bloque"
              AND d."publicado" = true
              AND r."id_alumno" = public.current_alumno_id()
              AND r."es_borrador" = false
        )
    );

-- 4.6 Catálogo de Ejercicios y Categorías: lectura habilitada para alumnos autenticados
CREATE POLICY "Alumnos leen catalogo de ejercicios"
    ON "public"."Ejercicios"
    FOR SELECT
    TO authenticated
    USING (public.current_alumno_id() IS NOT NULL);

CREATE POLICY "Alumnos leen categorias de ejercicios"
    ON "public"."Categorias_Ejercicio"
    FOR SELECT
    TO authenticated
    USING (public.current_alumno_id() IS NOT NULL);

CREATE POLICY "Alumnos leen relaciones ejercicio categoria"
    ON "public"."Rel_Ejercicio_Categoria"
    FOR SELECT
    TO authenticated
    USING (public.current_alumno_id() IS NOT NULL);

-- 4.7 Sesiones_Entrenamiento: lectura e inserción propias
CREATE POLICY "Alumnos leen sus sesiones de entrenamiento"
    ON "public"."Sesiones_Entrenamiento"
    FOR SELECT
    TO authenticated
    USING ("id_alumno" = public.current_alumno_id());

CREATE POLICY "Alumnos insertan sus sesiones de entrenamiento"
    ON "public"."Sesiones_Entrenamiento"
    FOR INSERT
    TO authenticated
    WITH CHECK ("id_alumno" = public.current_alumno_id());

-- 4.8 Series_Registro: lectura e inserción propias
CREATE POLICY "Alumnos leen sus series registradas"
    ON "public"."Series_Registro"
    FOR SELECT
    TO authenticated
    USING ("id_alumno" = public.current_alumno_id());

CREATE POLICY "Alumnos insertan sus series registradas"
    ON "public"."Series_Registro"
    FOR INSERT
    TO authenticated
    WITH CHECK ("id_alumno" = public.current_alumno_id());

-- 4.9 Solicitudes_Cambio_Ejercicio: lectura e inserción propias verificando pertenencia de id_detalle
CREATE POLICY "Alumnos leen sus solicitudes de cambio"
    ON "public"."Solicitudes_Cambio_Ejercicio"
    FOR SELECT
    TO authenticated
    USING ("id_alumno" = public.current_alumno_id());

CREATE POLICY "Alumnos insertan solicitudes sobre sus rutinas"
    ON "public"."Solicitudes_Cambio_Ejercicio"
    FOR INSERT
    TO authenticated
    WITH CHECK (
        "id_alumno" = public.current_alumno_id()
        AND EXISTS (
            SELECT 1
            FROM "public"."Rutina_Ejercicios" re
            JOIN "public"."Bloques_Rutina" b ON b."id_bloque" = re."id_bloque"
            JOIN "public"."Dias_Rutina" d ON d."id_dia" = b."id_dia"
            JOIN "public"."Rutinas" r ON r."id_rutina" = d."id_rutina"
            WHERE re."id_detalle" = "Solicitudes_Cambio_Ejercicio"."id_detalle"
              AND r."id_alumno" = public.current_alumno_id()
              AND r."es_borrador" = false
        )
    );
