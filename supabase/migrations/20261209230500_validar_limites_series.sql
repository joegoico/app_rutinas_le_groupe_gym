-- ============================================================================
-- MIGRACIÓN ADITIVA: Validación estricta de rangos en Series_Registro y Sync RPC
-- Límites: peso_kg IN [0, 400], repeticiones IN [0, 100], duracion >= 0, numero_serie > 0
-- Respeta CON-01 y RNF-05 (SECURITY INVOKER + current_alumno_id()).
-- ============================================================================

-- 1. Constraints de rango en Series_Registro (nunca negativos, máx 400 kg y 100 reps)
ALTER TABLE "public"."Series_Registro"
    DROP CONSTRAINT IF EXISTS "check_peso_rango",
    ADD CONSTRAINT "check_peso_rango" CHECK ("peso_kg" >= 0 AND "peso_kg" <= 400);

ALTER TABLE "public"."Series_Registro"
    DROP CONSTRAINT IF EXISTS "check_reps_rango",
    ADD CONSTRAINT "check_reps_rango" CHECK ("repeticiones" >= 0 AND "repeticiones" <= 100);

-- 2. Refuerzo de validaciones de entrada en sincronizar_entrenamiento (SECURITY INVOKER)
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
    v_duracion integer := COALESCE((p_payload->>'duracion_segundos')::integer, 0);
    v_series jsonb := COALESCE(p_payload->'series', '[]'::jsonb);
    v_invalid_series integer;
BEGIN
    IF v_id_alumno IS NULL THEN
        RAISE EXCEPTION 'Sesión de alumno no autenticada'
            USING ERRCODE = '42501';
    END IF;

    IF v_estado = 'cancelada' THEN
        RETURN NULL;
    END IF;

    IF v_estado NOT IN ('en_curso', 'completada', 'cerrada_forzada') THEN
        RAISE EXCEPTION 'Estado de sesión inválido'
            USING ERRCODE = '22023';
    END IF;

    IF v_duracion < 0 THEN
        RAISE EXCEPTION 'La duración de la sesión no puede ser negativa'
            USING ERRCODE = '22023';
    END IF;

    IF jsonb_typeof(v_series) <> 'array' THEN
        RAISE EXCEPTION 'El campo series debe ser un arreglo JSON'
            USING ERRCODE = '22023';
    END IF;

    -- Validar rangos de todas las series antes de insertar la sesión
    SELECT COUNT(*)
    INTO v_invalid_series
    FROM jsonb_array_elements(v_series) AS serie
    WHERE COALESCE((serie->>'numero_serie')::integer, 0) <= 0
       OR COALESCE((serie->>'peso_kg')::numeric, -1) < 0
       OR COALESCE((serie->>'peso_kg')::numeric, 9999) > 400
       OR COALESCE((serie->>'repeticiones')::integer, -1) < 0
       OR COALESCE((serie->>'repeticiones')::integer, 9999) > 100;

    IF v_invalid_series > 0 THEN
        RAISE EXCEPTION 'Valores de serie fuera de rango (peso 0-400 kg, reps 0-100)'
            USING ERRCODE = '22023';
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
        v_duracion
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
    FROM jsonb_array_elements(v_series) AS serie;

    RETURN v_id_sesion;
END;
$$;

REVOKE ALL ON FUNCTION "public"."sincronizar_entrenamiento"(jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION "public"."sincronizar_entrenamiento"(jsonb) TO authenticated, service_role;
