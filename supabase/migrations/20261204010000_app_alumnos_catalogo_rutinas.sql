-- ============================================================================
-- MIGRACIÓN ADITIVA: Catálogo de Rutinas, Estructura y Renombrado (Incremento 2)
-- Respeta CON-01: cero cambios en tablas, triggers o políticas RLS de profesores.
-- ============================================================================

-- 1. Listar rutinas visibles del alumno activo (RF-02, RF-17)
CREATE OR REPLACE FUNCTION "public"."obtener_rutinas_alumno"(
    p_id_alumno uuid
)
RETURNS TABLE (
    id_rutina integer,
    nombre_rutina character varying,
    fecha_creacion date,
    total_dias integer
)
LANGUAGE plpgsql
SECURITY DEFINER
STABLE
SET search_path = public, extensions
AS $$
BEGIN
    IF p_id_alumno IS NULL OR NOT EXISTS (
        SELECT 1
        FROM "public"."Alumno" a
        WHERE a."id_alumno" = p_id_alumno
          AND a."activo" = true
    ) THEN
        RETURN;
    END IF;

    RETURN QUERY
    SELECT
        r."id_rutina",
        r."nombre_rutina",
        r."fecha_creacion",
        (
            SELECT COUNT(*)::integer
            FROM "public"."Dias_Rutina" d
            WHERE d."id_rutina" = r."id_rutina"
              AND d."publicado" = true
        ) AS total_dias
    FROM "public"."Rutinas" r
    WHERE r."id_alumno" = p_id_alumno
      AND r."es_borrador" = false
    ORDER BY r."fecha_creacion" DESC NULLS LAST, r."id_rutina" DESC;
END;
$$;

-- 2. Obtener estructura anidada completa de una rutina publicada (RF-06, RF-07, RF-17)
CREATE OR REPLACE FUNCTION "public"."obtener_estructura_rutina"(
    p_id_alumno uuid,
    p_id_rutina integer
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
STABLE
SET search_path = public, extensions
AS $$
DECLARE
    v_rutina record;
    v_dias jsonb;
BEGIN
    IF p_id_alumno IS NULL OR p_id_rutina IS NULL THEN
        RETURN NULL;
    END IF;

    SELECT r."id_rutina", r."nombre_rutina"
    INTO v_rutina
    FROM "public"."Rutinas" r
    JOIN "public"."Alumno" a ON a."id_alumno" = r."id_alumno"
    WHERE r."id_rutina" = p_id_rutina
      AND r."id_alumno" = p_id_alumno
      AND r."es_borrador" = false
      AND a."activo" = true
    LIMIT 1;

    IF NOT FOUND THEN
        RETURN NULL;
    END IF;

    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id_dia', d."id_dia",
                'id_rutina', d."id_rutina",
                'nombre_dia', d."nombre_dia",
                'orden', d."orden",
                'bloques', COALESCE(
                    (
                        SELECT jsonb_agg(
                            jsonb_build_object(
                                'id_bloque', b."id_bloque",
                                'id_dia', b."id_dia",
                                'nombre', b."nombre",
                                'orden', b."orden",
                                'ejercicios', COALESCE(
                                    (
                                        SELECT jsonb_agg(
                                            jsonb_build_object(
                                                'id_detalle', re."id_detalle",
                                                'id_ejercicio', e."id_ejercicio",
                                                'nombre', e."nombre",
                                                'grupo_muscular', (
                                                    SELECT c."nombre"
                                                    FROM "public"."Rel_Ejercicio_Categoria" rel
                                                    JOIN "public"."Categorias_Ejercicio" c
                                                      ON c."id_categoria" = rel."id_categoria"
                                                    WHERE rel."id_ejercicio" = e."id_ejercicio"
                                                      AND c."tipo" = 'grupo_muscular'
                                                    ORDER BY c."id_categoria" ASC
                                                    LIMIT 1
                                                ),
                                                'equipamiento', NULLIF(BTRIM(e."equipamiento"), ''),
                                                'series', re."series",
                                                'repeticiones', re."repeticiones",
                                                'observaciones', NULLIF(BTRIM(re."observaciones"), ''),
                                                'orden', re."orden"
                                            )
                                            ORDER BY re."orden" ASC, re."id_detalle" ASC
                                        )
                                        FROM "public"."Rutina_Ejercicios" re
                                        JOIN "public"."Ejercicios" e
                                          ON e."id_ejercicio" = re."id_ejercicio"
                                        WHERE re."id_bloque" = b."id_bloque"
                                    ),
                                    '[]'::jsonb
                                )
                            )
                            ORDER BY b."orden" ASC, b."id_bloque" ASC
                        )
                        FROM "public"."Bloques_Rutina" b
                        WHERE b."id_dia" = d."id_dia"
                    ),
                    '[]'::jsonb
                )
            )
            ORDER BY d."orden" ASC, d."id_dia" ASC
        ),
        '[]'::jsonb
    )
    INTO v_dias
    FROM "public"."Dias_Rutina" d
    WHERE d."id_rutina" = v_rutina."id_rutina"
      AND d."publicado" = true;

    RETURN jsonb_build_object(
        'id_rutina', v_rutina."id_rutina",
        'nombre_rutina', v_rutina."nombre_rutina",
        'dias', v_dias
    );
END;
$$;

-- 3. Renombrar rutina perteneciente al alumno activo (RF-04, RNF-05)
CREATE OR REPLACE FUNCTION "public"."renombrar_rutina_alumno"(
    p_id_alumno uuid,
    p_id_rutina integer,
    p_nombre text
)
RETURNS character varying
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
    v_nombre_limpio text := BTRIM(COALESCE(p_nombre, ''));
    v_nombre_guardado character varying;
BEGIN
    IF CHAR_LENGTH(v_nombre_limpio) = 0 OR CHAR_LENGTH(v_nombre_limpio) > 100 THEN
        RAISE EXCEPTION 'El nombre de la rutina debe tener entre 1 y 100 caracteres.'
            USING ERRCODE = '22023';
    END IF;

    UPDATE "public"."Rutinas" r
    SET "nombre_rutina" = v_nombre_limpio
    FROM "public"."Alumno" a
    WHERE r."id_rutina" = p_id_rutina
      AND r."id_alumno" = p_id_alumno
      AND r."es_borrador" = false
      AND a."id_alumno" = r."id_alumno"
      AND a."activo" = true
    RETURNING r."nombre_rutina" INTO v_nombre_guardado;

    IF v_nombre_guardado IS NULL THEN
        RAISE EXCEPTION 'No se encontró la rutina o no pertenece al alumno.'
            USING ERRCODE = '42501';
    END IF;

    RETURN v_nombre_guardado;
END;
$$;

-- 4. Desempate determinista por numero_serie DESC en obtener_ultimas_cargas (D4)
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
SET search_path = public, extensions
AS $$
    SELECT DISTINCT ON (s."id_ejercicio")
        s."id_ejercicio",
        s."peso_kg" AS ultimo_peso_kg,
        s."repeticiones" AS ultimas_repeticiones,
        s."created_at" AS fecha_registro
    FROM "public"."Series_Registro" s
    JOIN "public"."Alumno" a ON a."id_alumno" = s."id_alumno"
    WHERE s."id_alumno" = p_id_alumno
      AND a."activo" = true
      AND s."id_ejercicio" = ANY(p_ejercicios_ids)
    ORDER BY s."id_ejercicio", s."created_at" DESC, s."numero_serie" DESC;
$$;

-- 5. Permisos explícitos para cliente público (anon) y autenticado
GRANT EXECUTE ON FUNCTION "public"."obtener_rutinas_alumno"(uuid) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION "public"."obtener_estructura_rutina"(uuid, integer) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION "public"."renombrar_rutina_alumno"(uuid, integer, text) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION "public"."obtener_ultimas_cargas"(uuid, integer[]) TO anon, authenticated, service_role;
