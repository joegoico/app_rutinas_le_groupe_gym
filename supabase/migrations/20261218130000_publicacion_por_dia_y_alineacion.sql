-- ============================================================================
-- MIGRACIÓN ADITIVA: Publicación por día ("Día terminado") y alineación RPC/RLS
-- Respeta CON-01 y RNF-05: mantiene firmas RPC existentes y políticas de profesores.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. BACKFILL, DEFAULT Y ÍNDICE PARCIAL EN "Dias_Rutina"."publicado"
-- ----------------------------------------------------------------------------
UPDATE "public"."Dias_Rutina" d
SET "publicado" = false
FROM "public"."Rutinas" r
WHERE d."id_rutina" = r."id_rutina"
  AND r."es_borrador" = true;

ALTER TABLE "public"."Dias_Rutina"
    ALTER COLUMN "publicado" SET DEFAULT false;

CREATE INDEX IF NOT EXISTS "idx_dias_rutina_rutina_publicado"
    ON "public"."Dias_Rutina" ("id_rutina")
    WHERE "publicado" = true;

-- ----------------------------------------------------------------------------
-- 2. RPC insert_rutina_completa (misma firma y permisos; soporta dia.publicado)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "public"."insert_rutina_completa"(
    "p_nombre" "text",
    "p_id_alumno" "uuid",
    "p_notas_generales" "text",
    "p_es_predeterminada" boolean,
    "p_dias" "jsonb",
    "p_es_borrador" boolean DEFAULT false
) RETURNS bigint
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare 
  v_id_rutina bigint; 
  v_user_id uuid := auth.uid(); 
  v_dia jsonb; 
  v_id_dia bigint; 
  v_bloque jsonb; 
  v_id_bloque bigint; 
  v_ejercicio jsonb;
begin
  if v_user_id is null then 
    raise exception 'No hay sesión activa.' using errcode = '28000'; 
  end if;
  
  if jsonb_typeof(p_dias) <> 'array' then 
    raise exception 'El detalle de días es inválido.' using errcode = '22023'; 
  end if;
  
  if not coalesce(p_es_predeterminada, false) and p_id_alumno is null then 
    raise exception 'La rutina debe pertenecer a un alumno.' using errcode = '23514'; 
  end if;
  
  if p_id_alumno is not null and not exists (select 1 from public."Alumno" where id_alumno = p_id_alumno and user_id = v_user_id) then 
    raise exception 'No tenés permisos sobre el alumno indicado.' using errcode = '42501'; 
  end if;

  -- Se persiste es_borrador
  insert into public."Rutinas" (
    nombre_rutina,
    id_alumno,
    notas_generales,
    es_predeterminada,
    es_borrador,
    user_id
  ) values (
    p_nombre,
    p_id_alumno,
    p_notas_generales,
    coalesce(p_es_predeterminada, false),
    coalesce(p_es_borrador, false),
    v_user_id
  ) returning id_rutina into v_id_rutina;

  for v_dia in select * from jsonb_array_elements(p_dias) loop
    insert into public."Dias_Rutina" (id_rutina, nombre_dia, orden, publicado) 
    values (
      v_id_rutina,
      v_dia->>'nombre_dia',
      (v_dia->>'orden')::integer,
      coalesce((v_dia->>'publicado')::boolean, not coalesce(p_es_borrador, false))
    ) 
    returning id_dia into v_id_dia;

    for v_bloque in select * from jsonb_array_elements(coalesce(v_dia->'bloques', '[]'::jsonb)) loop
      insert into public."Bloques_Rutina" (id_dia, nombre, orden) 
      values (v_id_dia, v_bloque->>'nombre', (v_bloque->>'orden')::integer) 
      returning id_bloque into v_id_bloque;

      for v_ejercicio in select * from jsonb_array_elements(coalesce(v_bloque->'ejercicios', '[]'::jsonb)) loop
        if not exists (select 1 from public."Ejercicios" where id_ejercicio = (v_ejercicio->>'id_ejercicio')::integer) then 
          raise exception 'El ejercicio indicado no existe.' using errcode = '23503'; 
        end if;

        insert into public."Rutina_Ejercicios" (
          id_dia,
          id_bloque,
          id_ejercicio,
          series,
          repeticiones,
          orden,
          observaciones
        ) values (
          v_id_dia,
          v_id_bloque,
          (v_ejercicio->>'id_ejercicio')::integer,
          (v_ejercicio->>'series')::integer,
          v_ejercicio->>'repeticiones',
          (v_ejercicio->>'orden')::integer,
          coalesce(v_ejercicio->>'observaciones', '')
        );
      end loop;
    end loop;
  end loop;

  insert into public."Log_Sistema" (evento, detalle, user_id) 
  values (
    'Rutina creada',
    'Se creó la rutina "' || p_nombre || '" (' || v_id_rutina || ')' || case when coalesce(p_es_borrador, false) then ' [Borrador]' else '' end || '.',
    v_user_id
  );

  return v_id_rutina;
end;
$$;

-- ----------------------------------------------------------------------------
-- 3. RPC update_rutina (misma firma y permisos; soporta publicado y observaciones)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "public"."update_rutina"(
    "p_id_rutina" integer,
    "p_nombre" character varying,
    "p_notas_generales" "text",
    "p_dias" "jsonb",
    "p_es_borrador" boolean DEFAULT false
) RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare 
  v_user_id uuid := auth.uid(); 
  v_dia jsonb; 
  v_bloque jsonb; 
  v_ejercicio jsonb; 
  v_id_dia integer; 
  v_id_bloque integer; 
  v_bloque_orden integer;
begin
  if v_user_id is null then 
    raise exception 'No hay sesión activa.' using errcode = '28000'; 
  end if;

  if jsonb_typeof(p_dias) <> 'array' then 
    raise exception 'El detalle de días es inválido.' using errcode = '22023'; 
  end if;

  if not exists (select 1 from public."Rutinas" where id_rutina = p_id_rutina and user_id = v_user_id) then 
    raise exception 'No tenés permisos sobre la rutina indicada.' using errcode = '42501'; 
  end if;

  -- Se actualiza es_borrador
  update public."Rutinas" 
  set 
    nombre_rutina = p_nombre,
    notas_generales = p_notas_generales,
    es_borrador = coalesce(p_es_borrador, false)
  where id_rutina = p_id_rutina 
    and user_id = v_user_id;

  delete from public."Dias_Rutina" where id_rutina = p_id_rutina;

  for v_dia in select * from jsonb_array_elements(p_dias) loop
    insert into public."Dias_Rutina" (id_rutina, nombre_dia, orden, publicado) 
    values (
      p_id_rutina,
      v_dia->>'nombre_dia',
      (v_dia->>'orden')::integer,
      coalesce((v_dia->>'publicado')::boolean, not coalesce(p_es_borrador, false))
    ) 
    returning id_dia into v_id_dia; 
    
    v_bloque_orden := 0;

    for v_bloque in select * from jsonb_array_elements(coalesce(v_dia->'bloques', '[]'::jsonb)) loop
      insert into public."Bloques_Rutina" (id_dia, nombre, orden) 
      values (v_id_dia, v_bloque->>'nombre', v_bloque_orden) 
      returning id_bloque into v_id_bloque; 
      
      v_bloque_orden := v_bloque_orden + 1;

      for v_ejercicio in select * from jsonb_array_elements(coalesce(v_bloque->'ejercicios', '[]'::jsonb)) loop
        if not exists (select 1 from public."Ejercicios" where id_ejercicio = (v_ejercicio->>'id_ejercicio')::integer) then 
          raise exception 'El ejercicio indicado no existe.' using errcode = '23503'; 
        end if;

        insert into public."Rutina_Ejercicios" (
          id_dia,
          id_bloque,
          id_ejercicio,
          series,
          repeticiones,
          orden,
          observaciones
        ) values (
          v_id_dia,
          v_id_bloque,
          (v_ejercicio->>'id_ejercicio')::integer,
          (v_ejercicio->>'series')::integer,
          v_ejercicio->>'repeticiones',
          (v_ejercicio->>'orden')::integer,
          coalesce(v_ejercicio->>'observaciones', '')
        );
      end loop;
    end loop;
  end loop;

  insert into public."Log_Sistema" (evento, detalle, user_id) 
  values (
    'Rutina actualizada',
    'Se actualizó la rutina "' || p_nombre || '" (' || p_id_rutina || ')' || case when coalesce(p_es_borrador, false) then ' [Borrador]' else '' end || '.',
    v_user_id
  );
end;
$$;

-- ----------------------------------------------------------------------------
-- 4. POLÍTICAS RLS DE ALUMNOS: VISIBILIDAD BASADA EN DÍAS PUBLICADOS
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Alumnos leen sus rutinas activas" ON "public"."Rutinas";
CREATE POLICY "Alumnos leen sus rutinas activas"
    ON "public"."Rutinas"
    FOR SELECT
    TO authenticated
    USING (
        "id_alumno" = public.current_alumno_id()
        AND "es_predeterminada" = false
        AND EXISTS (
            SELECT 1
            FROM "public"."Dias_Rutina" d
            WHERE d."id_rutina" = "Rutinas"."id_rutina"
              AND d."publicado" = true
        )
    );

DROP POLICY IF EXISTS "Alumnos actualizan sus rutinas activas" ON "public"."Rutinas";
CREATE POLICY "Alumnos actualizan sus rutinas activas"
    ON "public"."Rutinas"
    FOR UPDATE
    TO authenticated
    USING (
        "id_alumno" = public.current_alumno_id()
        AND "es_predeterminada" = false
        AND EXISTS (
            SELECT 1
            FROM "public"."Dias_Rutina" d
            WHERE d."id_rutina" = "Rutinas"."id_rutina"
              AND d."publicado" = true
        )
    )
    WITH CHECK (
        "id_alumno" = public.current_alumno_id()
        AND "es_predeterminada" = false
        AND EXISTS (
            SELECT 1
            FROM "public"."Dias_Rutina" d
            WHERE d."id_rutina" = "Rutinas"."id_rutina"
              AND d."publicado" = true
        )
    );

DROP POLICY IF EXISTS "Alumnos leen dias publicados de sus rutinas" ON "public"."Dias_Rutina";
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
              AND r."es_predeterminada" = false
        )
    );

DROP POLICY IF EXISTS "Alumnos leen bloques de sus rutinas" ON "public"."Bloques_Rutina";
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
              AND r."es_predeterminada" = false
        )
    );

DROP POLICY IF EXISTS "Alumnos leen ejercicios asignados en sus rutinas" ON "public"."Rutina_Ejercicios";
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
              AND r."es_predeterminada" = false
        )
    );

DROP POLICY IF EXISTS "Alumnos insertan solicitudes sobre sus rutinas" ON "public"."Solicitudes_Cambio_Ejercicio";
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
              AND d."publicado" = true
              AND r."id_alumno" = public.current_alumno_id()
              AND r."es_predeterminada" = false
        )
    );

-- ----------------------------------------------------------------------------
-- 5. ENDURECER INSERCIÓN DE EJERCICIOS CONTRA JWT DE ALUMNOS
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS "Inserción propia ejercicios" ON "public"."Ejercicios";
CREATE POLICY "Inserción propia ejercicios"
    ON "public"."Ejercicios"
    FOR INSERT
    TO authenticated
    WITH CHECK (public.current_alumno_id() IS NULL);

DROP POLICY IF EXISTS "Inserción propia rel ejercicio categoria" ON "public"."Rel_Ejercicio_Categoria";
CREATE POLICY "Inserción propia rel ejercicio categoria"
    ON "public"."Rel_Ejercicio_Categoria"
    FOR INSERT
    TO authenticated
    WITH CHECK (public.current_alumno_id() IS NULL);
