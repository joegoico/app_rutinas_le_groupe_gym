-- ============================================================================
-- MIGRACIÓN: Soporte App Alumnos (Blind Index DNI, Historial, Sync RPC y 1RM)
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;

-- ----------------------------------------------------------------------------
-- 1. EXTENSIONES NO INVASIVAS A TABLAS EXISTENTES (CON-01)
-- ----------------------------------------------------------------------------

-- 1.1 Alumno: Soporte para autenticación ciega por DNI (ADR-02 / RNF-04)
ALTER TABLE "public"."Alumno"
    ADD COLUMN IF NOT EXISTS "dni_hash" text,
    ADD COLUMN IF NOT EXISTS "dni_encrypted" bytea,
    ADD COLUMN IF NOT EXISTS "activo" boolean DEFAULT true NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS "idx_alumno_dni_hash"
    ON "public"."Alumno" ("dni_hash")
    WHERE "dni_hash" IS NOT NULL;

-- 1.2 Dias_Rutina: Publicación parcial por día terminado (RF-17)
ALTER TABLE "public"."Dias_Rutina"
    ADD COLUMN IF NOT EXISTS "publicado" boolean DEFAULT true NOT NULL;

-- 1.3 Ejercicios: Equipamiento visible en sala (RF-06)
ALTER TABLE "public"."Ejercicios"
    ADD COLUMN IF NOT EXISTS "equipamiento" character varying(50);

-- ----------------------------------------------------------------------------
-- 2. NUEVAS TABLAS: SESIONES, HISTORIAL DE SERIES Y CAMBIOS PERMANENTES
-- ----------------------------------------------------------------------------

-- 2.1 Sesiones de Entrenamiento (RF-08, RF-15, RF-18)
CREATE TABLE IF NOT EXISTS "public"."Sesiones_Entrenamiento" (
    "id_sesion" bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    "id_alumno" uuid NOT NULL REFERENCES "public"."Alumno"("id_alumno") ON DELETE CASCADE,
    "id_dia" integer REFERENCES "public"."Dias_Rutina"("id_dia") ON DELETE SET NULL,
    "estado" character varying(20) DEFAULT 'en_curso'::character varying NOT NULL,
    "fecha_inicio" timestamp with time zone NOT NULL,
    "fecha_fin" timestamp with time zone,
    "duracion_segundos" integer,
    "created_at" timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT "check_estado_sesion" CHECK (
        ("estado")::text = ANY (ARRAY['en_curso', 'completada', 'cerrada_forzada']::text[])
    )
);

CREATE INDEX IF NOT EXISTS "idx_sesiones_alumno_fecha"
    ON "public"."Sesiones_Entrenamiento" ("id_alumno", "fecha_inicio" DESC);

CREATE INDEX IF NOT EXISTS "idx_sesiones_activas"
    ON "public"."Sesiones_Entrenamiento" ("estado")
    WHERE "estado" = 'en_curso';

-- 2.2 Registro Histórico de Series (RF-09, RF-14, RF-16, RNF-06)
CREATE TABLE IF NOT EXISTS "public"."Series_Registro" (
    "id_serie" bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    "id_sesion" bigint NOT NULL REFERENCES "public"."Sesiones_Entrenamiento"("id_sesion") ON DELETE CASCADE,
    "id_alumno" uuid NOT NULL REFERENCES "public"."Alumno"("id_alumno") ON DELETE CASCADE,
    "id_ejercicio" integer NOT NULL REFERENCES "public"."Ejercicios"("id_ejercicio") ON DELETE RESTRICT,
    "numero_serie" smallint NOT NULL,
    "peso_kg" numeric(5,2) DEFAULT 0 NOT NULL,
    "repeticiones" smallint DEFAULT 0 NOT NULL,
    "es_sustitucion_temporal" boolean DEFAULT false NOT NULL,
    "created_at" timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT "check_peso_no_negativo" CHECK ("peso_kg" >= 0),
    CONSTRAINT "check_reps_no_negativas" CHECK ("repeticiones" >= 0)
);

CREATE INDEX IF NOT EXISTS "idx_series_historial_alumno_ejercicio"
    ON "public"."Series_Registro" ("id_alumno", "id_ejercicio", "created_at" DESC);

-- 2.3 Solicitudes de Cambio Permanente de Ejercicio (RF-12, RF-19)
CREATE TABLE IF NOT EXISTS "public"."Solicitudes_Cambio_Ejercicio" (
    "id_cambio" bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    "id_alumno" uuid NOT NULL REFERENCES "public"."Alumno"("id_alumno") ON DELETE CASCADE,
    "id_detalle" integer NOT NULL REFERENCES "public"."Rutina_Ejercicios"("id_detalle") ON DELETE CASCADE,
    "id_ejercicio_actual" integer NOT NULL REFERENCES "public"."Ejercicios"("id_ejercicio"),
    "id_ejercicio_nuevo" integer REFERENCES "public"."Ejercicios"("id_ejercicio"),
    "motivo" text NOT NULL,
    "estado" character varying(20) DEFAULT 'pendiente'::character varying NOT NULL,
    "fecha_solicitud" timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT "check_estado_cambio" CHECK (
        ("estado")::text = ANY (ARRAY['pendiente', 'aprobado', 'rechazado']::text[])
    )
);

-- ----------------------------------------------------------------------------
-- 3. SEGURIDAD MULTI-INQUILINO (RLS - RNF-05)
-- ----------------------------------------------------------------------------
ALTER TABLE "public"."Sesiones_Entrenamiento" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "public"."Series_Registro" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "public"."Solicitudes_Cambio_Ejercicio" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Profesores gestionan sesiones de sus alumnos"
    ON "public"."Sesiones_Entrenamiento"
    FOR ALL
    USING (
        EXISTS (
            SELECT 1 FROM "public"."Alumno" a
            WHERE a."id_alumno" = "Sesiones_Entrenamiento"."id_alumno"
              AND a."user_id" = auth.uid()
        )
    );

CREATE POLICY "Profesores leen series de sus alumnos"
    ON "public"."Series_Registro"
    FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM "public"."Alumno" a
            WHERE a."id_alumno" = "Series_Registro"."id_alumno"
              AND a."user_id" = auth.uid()
        )
    );

CREATE POLICY "Profesores gestionan cambios de ejercicio de sus alumnos"
    ON "public"."Solicitudes_Cambio_Ejercicio"
    FOR ALL
    USING (
        EXISTS (
            SELECT 1 FROM "public"."Alumno" a
            WHERE a."id_alumno" = "Solicitudes_Cambio_Ejercicio"."id_alumno"
              AND a."user_id" = auth.uid()
        )
    );

-- ----------------------------------------------------------------------------
-- 4. FUNCIONES RPC Y VISTAS ANALÍTICAS
-- ----------------------------------------------------------------------------

-- 4.1 Helper para asignar/actualizar DNI cifrado + Blind Index
CREATE OR REPLACE FUNCTION "public"."registrar_dni_alumno"(
    p_id_alumno uuid,
    p_dni text,
    p_secret text DEFAULT 'clave_local_desarrollo_2026'
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_dni_limpio text := regexp_replace(trim(p_dni), '[^0-9]', '', 'g');
BEGIN
    UPDATE "public"."Alumno"
    SET
        "dni_hash" = encode(extensions.hmac(v_dni_limpio::bytea, p_secret::bytea, 'sha256'), 'hex'),
        "dni_encrypted" = extensions.pgp_sym_encrypt(v_dni_limpio, p_secret, 'cipher-algo=aes256')
    WHERE "id_alumno" = p_id_alumno;
END;
$$;

-- 4.2 Autenticación de alumno por DNI vía Blind Index (RF-01 / ADR-02)
CREATE OR REPLACE FUNCTION "public"."autenticar_alumno_dni"(
    p_dni text,
    p_secret text DEFAULT 'clave_local_desarrollo_2026'
)
RETURNS TABLE (
    id_alumno uuid,
    nombre character varying,
    apellido character varying
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_dni_limpio text := regexp_replace(trim(p_dni), '[^0-9]', '', 'g');
    v_hash text;
BEGIN
    v_hash := encode(extensions.hmac(v_dni_limpio::bytea, p_secret::bytea, 'sha256'), 'hex');

    RETURN QUERY
    SELECT a."id_alumno", a."Nombre", a."Apellido"
    FROM "public"."Alumno" a
    WHERE a."dni_hash" = v_hash
      AND a."activo" = true
    LIMIT 1;
END;
$$;

-- 4.3 Obtener último peso y repeticiones por ejercicio para un alumno
CREATE OR REPLACE FUNCTION "public"."obtener_ultimas_cargas"(
    p_id_alumno uuid,
    p_ejercicios_ids integer[]
)
RETURNS TABLE (
    id_ejercicio integer,
    ultimo_peso_kg numeric(5,2),
    ultimas_repeticiones smallint,
    fecha_registro timestamp with time zone
)
LANGUAGE sql
SECURITY DEFINER
STABLE
AS $$
    SELECT DISTINCT ON (s."id_ejercicio")
        s."id_ejercicio",
        s."peso_kg" AS ultimo_peso_kg,
        s."repeticiones" AS ultimas_repeticiones,
        s."created_at" AS fecha_registro
    FROM "public"."Series_Registro" s
    WHERE s."id_alumno" = p_id_alumno
      AND s."id_ejercicio" = ANY(p_ejercicios_ids)
    ORDER BY s."id_ejercicio", s."created_at" DESC;
$$;

-- 4.4 Sincronización atómica en lote desde Outbox local (RF-14 / RNF-03 / ADR-04)
CREATE OR REPLACE FUNCTION "public"."sincronizar_entrenamiento"(p_payload jsonb)
RETURNS bigint
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_id_sesion bigint;
    v_id_alumno uuid := (p_payload->>'id_alumno')::uuid;
    v_estado text := COALESCE(p_payload->>'estado', 'completada');
BEGIN
    IF v_estado = 'cancelada' THEN
        RETURN NULL;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM "public"."Alumno" WHERE "id_alumno" = v_id_alumno AND "activo" = true) THEN
        RAISE EXCEPTION 'Alumno no válido o inactivo';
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
        NULLIF(p_payload->>'id_dia', '')::integer,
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
    FROM jsonb_array_elements(p_payload->'series') AS serie;

    RETURN v_id_sesion;
END;
$$;

-- 4.5 Vista analítica unificada de progreso y 1RM estimado (Fórmula de Epley - RF-16)
CREATE OR REPLACE VIEW "public"."v_progreso_1rm" AS
SELECT
    s."id_alumno",
    s."id_ejercicio",
    e."nombre" AS ejercicio,
    DATE(s."created_at") AS fecha,
    MAX(s."peso_kg") AS peso_maximo_kg,
    SUM(s."peso_kg" * s."repeticiones") AS volumen_total_kg,
    MAX(ROUND(s."peso_kg" * (1 + s."repeticiones" / 30.0), 2)) AS estimado_1rm_kg
FROM "public"."Series_Registro" s
JOIN "public"."Ejercicios" e ON e."id_ejercicio" = s."id_ejercicio"
WHERE s."repeticiones" > 0
GROUP BY s."id_alumno", s."id_ejercicio", e."nombre", DATE(s."created_at");
