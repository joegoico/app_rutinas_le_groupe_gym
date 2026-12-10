-- 1. Eliminar funciones e índices del login por DNI
DROP FUNCTION IF EXISTS "public"."autenticar_alumno_dni"(text, text);
DROP FUNCTION IF EXISTS "public"."registrar_dni_alumno"(uuid, text, text);
DROP INDEX IF EXISTS "public"."idx_alumno_dni_hash";

-- 2. Limpiar columnas de DNI no utilizadas en "Alumno" (se conserva "activo" y "Mail")
ALTER TABLE "public"."Alumno"
    DROP COLUMN IF EXISTS "dni_hash",
    DROP COLUMN IF EXISTS "dni_encrypted";

-- 3. Índice funcional case-insensitive sobre "Mail" para login rápido
CREATE INDEX IF NOT EXISTS "idx_alumno_mail_lower"
    ON "public"."Alumno" (LOWER(TRIM("Mail")))
    WHERE "Mail" IS NOT NULL;

-- 4. Nueva RPC de autenticación por Email (sin contraseña, mismo flujo de sala)
CREATE OR REPLACE FUNCTION "public"."autenticar_alumno_email"(p_email text)
RETURNS TABLE (
    id_alumno uuid,
    nombre character varying,
    apellido character varying,
    mail text
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$ DECLARE v_email_limpio text := LOWER(TRIM(p_email)); BEGIN IF v_email_limpio IS NULL OR v_email_limpio = '' THEN RETURN; END IF;      RETURN QUERY SELECT a."id_alumno", a."Nombre", a."Apellido", a."Mail" FROM "public"."Alumno" a WHERE LOWER(TRIM(a."Mail")) = v_email_limpio AND a."activo" = true LIMIT 1; END; $$;
