


SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;


CREATE EXTENSION IF NOT EXISTS "pg_cron" WITH SCHEMA "pg_catalog";






CREATE EXTENSION IF NOT EXISTS "pg_net" WITH SCHEMA "extensions";






COMMENT ON SCHEMA "public" IS 'standard public schema';



CREATE EXTENSION IF NOT EXISTS "pg_stat_statements" WITH SCHEMA "extensions";






CREATE EXTENSION IF NOT EXISTS "pgcrypto" WITH SCHEMA "extensions";






CREATE EXTENSION IF NOT EXISTS "supabase_vault" WITH SCHEMA "vault";






CREATE EXTENSION IF NOT EXISTS "unaccent" WITH SCHEMA "public";






CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA "extensions";






CREATE OR REPLACE FUNCTION "public"."delete_rutina_pdf"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
begin
  if old.url_pdf is not null then
    delete from storage.objects
    where bucket_id = 'rutinas-pdf'
      and name = concat('alumnos/', old.id_alumno, '/rutina_', old.id_rutina, '.pdf');
    insert into public."Log_Sistema" (evento, detalle, user_id)
    values ('PDF de rutina eliminado', 'Se eliminó el PDF de la rutina ' || old.id_rutina || '.', old.user_id);
  end if;
  return old;
end;
$$;


ALTER FUNCTION "public"."delete_rutina_pdf"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."fn_actualizar_contabilidad_mes"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public'
    AS $$
BEGIN
    -- CASO: NUEVO GASTO (INSERT)
    IF (TG_OP = 'INSERT') THEN
        UPDATE public.meses 
        SET 
            total_gastos = COALESCE(total_gastos, 0) + NEW.monto,
            total = COALESCE(total, 0) - NEW.monto -- Restamos del neto
        WHERE id_mes = NEW.id_mes;

    -- CASO: GASTO ELIMINADO (DELETE)
    ELSIF (TG_OP = 'DELETE') THEN
        UPDATE public.meses 
        SET 
            total_gastos = COALESCE(total_gastos, 0) - OLD.monto,
            total = COALESCE(total, 0) + OLD.monto -- Revolvemos la plata al neto
        WHERE id_mes = OLD.id_mes;

    -- CASO: GASTO MODIFICADO (UPDATE)
    ELSIF (TG_OP = 'UPDATE') THEN
        -- 1. Revertimos el impacto del gasto viejo
        UPDATE public.meses 
        SET 
            total_gastos = COALESCE(total_gastos, 0) - OLD.monto,
            total = COALESCE(total, 0) + OLD.monto
        WHERE id_mes = OLD.id_mes;
        
        -- 2. Aplicamos el impacto del gasto nuevo
        UPDATE public.meses 
        SET 
            total_gastos = COALESCE(total_gastos, 0) + NEW.monto,
            total = COALESCE(total, 0) - NEW.monto
        WHERE id_mes = NEW.id_mes;
    END IF;

    RETURN NULL;
END;
$$;


ALTER FUNCTION "public"."fn_actualizar_contabilidad_mes"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."fn_limpiar_deudor"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare diferencia_dias integer; nombre_alumno text;
begin
  select "Nombre" || ' ' || "Apellido" into nombre_alumno from public."Alumno" where id_alumno=new.id_alumno;
  diferencia_dias:=current_date-new."Fecha_de_pago"::date;
  if diferencia_dias<=30 then delete from public."Deudor" where id_deudor=new.id_alumno and user_id=new.user_id; end if;
  insert into public."Log_Sistema" (evento,detalle,user_id) values (case when diferencia_dias<=30 then 'Pago reciente' else 'Pago antiguo' end,'Alumno ' || coalesce(nombre_alumno,'Desconocido') || ' registró un pago.',new.user_id);
  return new;
end;
$$;


ALTER FUNCTION "public"."fn_limpiar_deudor"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_resumenes_mensuales"("p_desde" "date" DEFAULT NULL::"date", "p_hasta" "date" DEFAULT NULL::"date", "p_fecha" "date" DEFAULT NULL::"date") RETURNS TABLE("anio" integer, "mes" integer, "total_efectivo" numeric, "total_transferencia" numeric, "total" numeric, "cantidad_pagos" integer)
    LANGUAGE "sql"
    AS $$SELECT
    EXTRACT(YEAR  FROM fecha_ingreso)::INT  AS anio,
    EXTRACT(MONTH FROM fecha_ingreso)::INT  AS mes,
    
    COALESCE(
      SUM(COALESCE(monto_efectivo, CASE WHEN LOWER(medio_de_pago) = 'efectivo' THEN monto ELSE 0 END))
    , 0)::NUMERIC AS total_efectivo,
    
    COALESCE(
      SUM(COALESCE(monto_transferencia, CASE WHEN LOWER(medio_de_pago) = 'transferencia' THEN monto ELSE 0 END))
    , 0)::NUMERIC AS total_transferencia,
    
    COALESCE(SUM(monto), 0)::NUMERIC         AS total,
    COUNT(id_ingreso)::INT                   AS cantidad_pagos
  FROM "Ingresos"
  WHERE user_id = auth.uid()
    AND (p_fecha IS NULL OR fecha_ingreso = p_fecha)
    AND (p_desde IS NULL OR fecha_ingreso >= p_desde)
    AND (p_hasta IS NULL OR fecha_ingreso <= p_hasta)
  GROUP BY anio, mes
  ORDER BY anio DESC, mes DESC;$$;


ALTER FUNCTION "public"."get_resumenes_mensuales"("p_desde" "date", "p_hasta" "date", "p_fecha" "date") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."insert_ingreso_from_pago"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$begin 
  if tg_op = 'INSERT' then 
  insert into public."Ingresos" 
    (fecha_ingreso, concepto, monto,  medio_de_pago, id_pago, user_id, monto_efectivo, monto_transferencia) 
    values (new."Fecha_de_pago", 'Plan de ' || new.cantidad_dias || ' días', new.monto, new.medio_de_pago, new.id_pago, new.user_id, new.monto_efectivo, new.monto_transferencia); 
    insert into public."Log_Sistema" (evento, detalle, user_id) values ('Ingreso generado', 'Se generó el ingreso asociado al pago ' || new.id_pago || '.', new.user_id); 

    else update public."Ingresos" 
      set fecha_ingreso = new."Fecha_de_pago", concepto = 'Plan de ' || new.cantidad_dias || ' días', monto = new.monto, medio_de_pago = new.medio_de_pago, monto_efectivo = new.monto_efectivo, monto_transferencia = new.monto_transferencia where id_pago = new.id_pago; 
      
      insert into public."Log_Sistema" (evento, detalle, user_id) values ('Ingreso actualizado', 'Se actualizó el ingreso asociado al pago ' || new.id_pago || '.', new.user_id); end if; 
    return new; 
end;$$;


ALTER FUNCTION "public"."insert_ingreso_from_pago"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."insert_rutina_completa"("p_nombre" "text", "p_id_alumno" "uuid", "p_notas_generales" "text", "p_es_predeterminada" boolean, "p_dias" "jsonb", "p_es_borrador" boolean DEFAULT false) RETURNS bigint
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
    insert into public."Dias_Rutina" (id_rutina, nombre_dia, orden) 
    values (v_id_rutina, v_dia->>'nombre_dia', (v_dia->>'orden')::integer) 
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


ALTER FUNCTION "public"."insert_rutina_completa"("p_nombre" "text", "p_id_alumno" "uuid", "p_notas_generales" "text", "p_es_predeterminada" boolean, "p_dias" "jsonb", "p_es_borrador" boolean) OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."limit_rutinas_por_alumno"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare v_eliminadas integer;
begin
  delete from public."Rutinas"
  where id_alumno = new.id_alumno
    and id_rutina not in (
      select id_rutina from public."Rutinas"
      where id_alumno = new.id_alumno
      order by fecha_creacion desc
      limit 3
    );
  get diagnostics v_eliminadas = row_count;
  if v_eliminadas > 0 then
    insert into public."Log_Sistema" (evento, detalle, user_id)
    values ('Rutinas antiguas eliminadas', 'Se eliminaron ' || v_eliminadas || ' rutina(s) por el límite del alumno.', new.user_id);
  end if;
  return new;
end;
$$;


ALTER FUNCTION "public"."limit_rutinas_por_alumno"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."limpiar_deudores_antiguos"() RETURNS "void"
    LANGUAGE "plpgsql"
    AS $$DECLARE
    cantidad_eliminados INTEGER;
    lista_nombres TEXT;
BEGIN
    -- 1. Capturamos los nombres de los ALUMNOS que tienen deudas > 80 días para el log
    SELECT string_agg(a."Nombre" || ' ' || a."Apellido", ', ')
    INTO lista_nombres
    FROM public."Alumno" a
    INNER JOIN public."Deudor" d ON a.id_alumno = d.id_deudor
    WHERE d."dias_adeudados" > 80;

    -- 2. Eliminamos de la tabla ALUMNO a quienes cumplen la condición.
    -- La FK ON DELETE CASCADE se encargará de borrar sus registros en Deudor y otras tablas dependientes.
    DELETE FROM public."Alumno"
    WHERE id_alumno IN (
        SELECT id_deudor 
        FROM public."Deudor"
        WHERE "dias_adeudados" > 80
    );

    -- 3. Obtenemos la cantidad de alumnos eliminados
    GET DIAGNOSTICS cantidad_eliminados = ROW_COUNT;

    -- 4. Registramos el evento en el Log de Auditoría
    IF cantidad_eliminados > 0 THEN
        INSERT INTO public."Log_Sistema" (evento, detalle,user_id) 
        VALUES (
            'Baja Automática Deudores', 
            'Se dieron de baja del sistema ' || cantidad_eliminados || ' alumnos con >80 días de deuda: ' || COALESCE(lista_nombres, 'Sin nombres')
        , '52753a90-c6b6-4031-b22c-6a02d370d442');
        RAISE NOTICE 'BAJA COMPLETADA: Se eliminaron % alumnos del sistema.', cantidad_eliminados;
    ELSE
        RAISE NOTICE 'LIMPIEZA AUTOMÁTICA: No se encontraron alumnos con deudas mayores a 80 días.';
    END IF;

END;$$;


ALTER FUNCTION "public"."limpiar_deudores_antiguos"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."revisar_vencimientos_y_deudores"() RETURNS "void"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
declare r_alumno record; v_ultima_fecha_pago date; v_dias_desde_pago integer; v_atraso_real integer;
begin
  for r_alumno in select id_alumno,"Nombre","Apellido",user_id from public."Alumno" loop
    select max("Fecha_de_pago") into v_ultima_fecha_pago from public."Pagos" where id_alumno=r_alumno.id_alumno;
    if v_ultima_fecha_pago is not null and current_date-v_ultima_fecha_pago>30 then
      v_dias_desde_pago:=current_date-v_ultima_fecha_pago; v_atraso_real:=v_dias_desde_pago-30;
      insert into public."Deudor" (id_deudor,dias_adeudados,nombre,apellido,user_id) values (r_alumno.id_alumno,v_atraso_real,r_alumno."Nombre",r_alumno."Apellido",r_alumno.user_id)
      on conflict (id_deudor) do update set dias_adeudados=excluded.dias_adeudados,nombre=excluded.nombre,apellido=excluded.apellido,user_id=excluded.user_id;
      insert into public."Log_Sistema" (evento,detalle,user_id) values ('Deudor actualizado','Se actualizó la deuda de ' || r_alumno."Nombre" || ' ' || r_alumno."Apellido" || '.',r_alumno.user_id);
    end if;
  end loop;
end;
$$;


ALTER FUNCTION "public"."revisar_vencimientos_y_deudores"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."rls_auto_enable"() RETURNS "event_trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  cmd record;
BEGIN
  FOR cmd IN
    SELECT *
    FROM pg_event_trigger_ddl_commands()
    WHERE command_tag IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
      AND object_type IN ('table','partitioned table')
  LOOP
     IF cmd.schema_name IS NOT NULL AND cmd.schema_name IN ('public') AND cmd.schema_name NOT IN ('pg_catalog','information_schema') AND cmd.schema_name NOT LIKE 'pg_toast%' AND cmd.schema_name NOT LIKE 'pg_temp%' THEN
      BEGIN
        EXECUTE format('alter table if exists %s enable row level security', cmd.object_identity);
        RAISE LOG 'rls_auto_enable: enabled RLS on %', cmd.object_identity;
      EXCEPTION
        WHEN OTHERS THEN
          RAISE LOG 'rls_auto_enable: failed to enable RLS on %', cmd.object_identity;
      END;
     ELSE
        RAISE LOG 'rls_auto_enable: skip % (either system schema or not in enforced list: %.)', cmd.object_identity, cmd.schema_name;
     END IF;
  END LOOP;
END;
$$;


ALTER FUNCTION "public"."rls_auto_enable"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."update_rutina"("p_id_rutina" integer, "p_nombre" character varying, "p_notas_generales" "text", "p_dias" "jsonb", "p_es_borrador" boolean DEFAULT false) RETURNS "void"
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
    insert into public."Dias_Rutina" (id_rutina, nombre_dia, orden) 
    values (p_id_rutina, v_dia->>'nombre_dia', (v_dia->>'orden')::integer) 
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
          orden
        ) values (
          v_id_dia,
          v_id_bloque,
          (v_ejercicio->>'id_ejercicio')::integer,
          (v_ejercicio->>'series')::integer,
          v_ejercicio->>'repeticiones',
          (v_ejercicio->>'orden')::integer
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


ALTER FUNCTION "public"."update_rutina"("p_id_rutina" integer, "p_nombre" character varying, "p_notas_generales" "text", "p_dias" "jsonb", "p_es_borrador" boolean) OWNER TO "postgres";

SET default_tablespace = '';

SET default_table_access_method = "heap";


CREATE TABLE IF NOT EXISTS "public"."Alumno" (
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "Nombre" character varying NOT NULL,
    "Apellido" character varying NOT NULL,
    "Mail" "text",
    "id_alumno" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid",
    "Telefono" "text",
    CONSTRAINT "check_apellido_alumno" CHECK (("length"(TRIM(BOTH FROM "Apellido")) > 0)),
    CONSTRAINT "check_mail_alumno" CHECK ((("Mail" IS NULL) OR ("Mail" ~~ '%@%.%'::"text"))),
    CONSTRAINT "check_nombre_alumno" CHECK (("length"(TRIM(BOTH FROM "Nombre")) > 0))
);


ALTER TABLE "public"."Alumno" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."Bloques_Rutina" (
    "id_bloque" integer NOT NULL,
    "id_dia" integer NOT NULL,
    "nombre" character varying(100) NOT NULL,
    "orden" integer DEFAULT 0 NOT NULL,
    CONSTRAINT "check_nombre_bloque" CHECK (("length"(TRIM(BOTH FROM "nombre")) > 0)),
    CONSTRAINT "check_orden_rutina" CHECK (("orden" >= 0))
);


ALTER TABLE "public"."Bloques_Rutina" OWNER TO "postgres";


CREATE SEQUENCE IF NOT EXISTS "public"."Bloques_Rutina_id_bloque_seq"
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE "public"."Bloques_Rutina_id_bloque_seq" OWNER TO "postgres";


ALTER SEQUENCE "public"."Bloques_Rutina_id_bloque_seq" OWNED BY "public"."Bloques_Rutina"."id_bloque";



CREATE TABLE IF NOT EXISTS "public"."Categorias_Ejercicio" (
    "id_categoria" integer NOT NULL,
    "nombre" character varying(50) NOT NULL,
    "tipo" character varying(50) NOT NULL,
    "id_categoria_padre" integer,
    CONSTRAINT "check_nombre_cat_ejercicio" CHECK (("length"(TRIM(BOTH FROM "nombre")) > 0)),
    CONSTRAINT "check_tipo_cat_ejercicio" CHECK ((("tipo")::"text" = ANY ((ARRAY['grupo_muscular'::character varying, 'subgrupo'::character varying])::"text"[])))
);


ALTER TABLE "public"."Categorias_Ejercicio" OWNER TO "postgres";


CREATE SEQUENCE IF NOT EXISTS "public"."Categorias_Ejercicio_id_categoria_seq"
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE "public"."Categorias_Ejercicio_id_categoria_seq" OWNER TO "postgres";


ALTER SEQUENCE "public"."Categorias_Ejercicio_id_categoria_seq" OWNED BY "public"."Categorias_Ejercicio"."id_categoria";



CREATE TABLE IF NOT EXISTS "public"."Categorias_gastos" (
    "id_categoria" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "nombre" "text" NOT NULL,
    "user_id" "uuid",
    CONSTRAINT "check_nombre_categoria" CHECK (("nombre" IS NOT NULL))
);


ALTER TABLE "public"."Categorias_gastos" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."Descuentos" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "Valor" integer NOT NULL,
    "user_id" "uuid",
    CONSTRAINT "check_descuento_valor" CHECK (("Valor" > 0))
);


ALTER TABLE "public"."Descuentos" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."Deudor" (
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "dias_adeudados" smallint NOT NULL,
    "id_deudor" "uuid" NOT NULL,
    "nombre" "text" NOT NULL,
    "apellido" "text" NOT NULL,
    "user_id" "uuid",
    CONSTRAINT "check_apellido_deudor" CHECK (("length"(TRIM(BOTH FROM "apellido")) > 0)),
    CONSTRAINT "check_dias_adeudados" CHECK (("dias_adeudados" > 0)),
    CONSTRAINT "check_nombre_deudor" CHECK (("length"(TRIM(BOTH FROM "nombre")) > 0))
);


ALTER TABLE "public"."Deudor" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."Dias_Rutina" (
    "id_dia" integer NOT NULL,
    "id_rutina" integer NOT NULL,
    "nombre_dia" character varying(100) NOT NULL,
    "orden" integer DEFAULT 0 NOT NULL,
    CONSTRAINT "check_nombre_dia" CHECK (("length"(TRIM(BOTH FROM "nombre_dia")) > 0)),
    CONSTRAINT "check_orden" CHECK (("orden" >= 0))
);


ALTER TABLE "public"."Dias_Rutina" OWNER TO "postgres";


CREATE SEQUENCE IF NOT EXISTS "public"."Dias_Rutina_id_dia_seq"
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE "public"."Dias_Rutina_id_dia_seq" OWNER TO "postgres";


ALTER SEQUENCE "public"."Dias_Rutina_id_dia_seq" OWNED BY "public"."Dias_Rutina"."id_dia";



CREATE TABLE IF NOT EXISTS "public"."Ejercicios" (
    "id_ejercicio" integer NOT NULL,
    "nombre" character varying(100) NOT NULL,
    CONSTRAINT "check_nombre_ejercicio" CHECK (("nombre" IS NOT NULL))
);


ALTER TABLE "public"."Ejercicios" OWNER TO "postgres";


CREATE SEQUENCE IF NOT EXISTS "public"."Ejercicios_id_ejercicio_seq"
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE "public"."Ejercicios_id_ejercicio_seq" OWNER TO "postgres";


ALTER SEQUENCE "public"."Ejercicios_id_ejercicio_seq" OWNED BY "public"."Ejercicios"."id_ejercicio";



CREATE TABLE IF NOT EXISTS "public"."Gastos" (
    "monto" integer NOT NULL,
    "descripcion" character varying,
    "fecha" "date" NOT NULL,
    "id_gasto" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "id_categoria" "uuid" NOT NULL,
    "user_id" "uuid",
    "metodo_gasto" "text",
    CONSTRAINT "Gastos_monto_check" CHECK (("monto" > 0))
);


ALTER TABLE "public"."Gastos" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."Ingresos" (
    "id_ingreso" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "fecha_ingreso" "date" DEFAULT "now"() NOT NULL,
    "concepto" character varying(200) NOT NULL,
    "monto" numeric NOT NULL,
    "user_id" "uuid",
    "medio_de_pago" character varying(50),
    "id_pago" "uuid",
    "monto_efectivo" integer,
    "monto_transferencia" integer,
    CONSTRAINT "Ingresos_monto_efectivo_check" CHECK (("monto_efectivo" >= 0)),
    CONSTRAINT "Ingresos_monto_transferencia_check" CHECK (("monto_transferencia" >= 0)),
    CONSTRAINT "check_forma_ingreso" CHECK ((("medio_de_pago")::"text" = ANY ((ARRAY['Efectivo'::character varying, 'Transferencia'::character varying, 'Combinado'::character varying])::"text"[]))),
    CONSTRAINT "check_ingreso_monto" CHECK (("monto" > (0)::numeric))
);


ALTER TABLE "public"."Ingresos" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."Log_Sistema" (
    "id" integer NOT NULL,
    "fecha" timestamp without time zone DEFAULT "now"(),
    "evento" "text",
    "detalle" "text",
    "user_id" "uuid"
);


ALTER TABLE "public"."Log_Sistema" OWNER TO "postgres";


COMMENT ON COLUMN "public"."Log_Sistema"."user_id" IS '[SENSITIVE]';



CREATE SEQUENCE IF NOT EXISTS "public"."Log_Sistema_id_seq"
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE "public"."Log_Sistema_id_seq" OWNER TO "postgres";


ALTER SEQUENCE "public"."Log_Sistema_id_seq" OWNED BY "public"."Log_Sistema"."id";



CREATE TABLE IF NOT EXISTS "public"."Pagos" (
    "Fecha_de_pago" "date" NOT NULL,
    "monto" numeric NOT NULL,
    "medio_de_pago" character varying NOT NULL,
    "comentarios" character varying,
    "id_pago" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "id_alumno" "uuid",
    "cantidad_dias" smallint NOT NULL,
    "user_id" "uuid",
    "aplica_descuento" boolean,
    "monto_efectivo" numeric DEFAULT 0,
    "monto_transferencia" numeric DEFAULT 0,
    CONSTRAINT "Pagos_aplica_descuento_check" CHECK (("aplica_descuento" = ANY (ARRAY[true, false]))),
    CONSTRAINT "check_forma_ingreso" CHECK ((("medio_de_pago")::"text" = ANY ((ARRAY['Efectivo'::character varying, 'Transferencia'::character varying, 'Combinado'::character varying])::"text"[]))),
    CONSTRAINT "check_pago_dias" CHECK ((("cantidad_dias" >= 1) AND ("cantidad_dias" <= 7))),
    CONSTRAINT "check_pago_monto" CHECK (("monto" > (0)::numeric))
);


ALTER TABLE "public"."Pagos" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."Precios" (
    "cantidad_dias" smallint NOT NULL,
    "valor" integer NOT NULL,
    "id_precio" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid",
    CONSTRAINT "check_precio_dias" CHECK ((("cantidad_dias" >= 1) AND ("cantidad_dias" <= 7))),
    CONSTRAINT "check_precio_valor" CHECK (("valor" > 0))
);


ALTER TABLE "public"."Precios" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."Rel_Ejercicio_Categoria" (
    "id_ejercicio" integer NOT NULL,
    "id_categoria" integer NOT NULL
);


ALTER TABLE "public"."Rel_Ejercicio_Categoria" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."Rutina_Ejercicios" (
    "id_detalle" integer NOT NULL,
    "id_rutina" integer,
    "id_ejercicio" integer,
    "series" integer NOT NULL,
    "repeticiones" character varying(50) NOT NULL,
    "observaciones" "text",
    "orden" integer DEFAULT 0 NOT NULL,
    "id_combo" integer,
    "id_bloque" integer,
    "id_dia" integer,
    CONSTRAINT "check_orden_ejercicio" CHECK (("orden" >= 0)),
    CONSTRAINT "check_repeticiones" CHECK (("length"(TRIM(BOTH FROM "repeticiones")) > 0)),
    CONSTRAINT "check_series" CHECK (("series" > 0))
);


ALTER TABLE "public"."Rutina_Ejercicios" OWNER TO "postgres";


CREATE SEQUENCE IF NOT EXISTS "public"."Rutina_Ejercicios_id_detalle_seq"
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE "public"."Rutina_Ejercicios_id_detalle_seq" OWNER TO "postgres";


ALTER SEQUENCE "public"."Rutina_Ejercicios_id_detalle_seq" OWNED BY "public"."Rutina_Ejercicios"."id_detalle";



CREATE TABLE IF NOT EXISTS "public"."Rutinas" (
    "id_rutina" integer NOT NULL,
    "id_alumno" "uuid",
    "nombre_rutina" character varying(100) NOT NULL,
    "fecha_creacion" "date" DEFAULT CURRENT_DATE,
    "url_pdf" "text",
    "notas_generales" "text",
    "user_id" "uuid",
    "es_predeterminada" boolean DEFAULT false NOT NULL,
    "es_borrador" boolean DEFAULT false NOT NULL,
    CONSTRAINT "check_nombre_rutina" CHECK (("length"(TRIM(BOTH FROM "nombre_rutina")) > 0))
);


ALTER TABLE "public"."Rutinas" OWNER TO "postgres";


CREATE SEQUENCE IF NOT EXISTS "public"."Rutinas_id_rutina_seq"
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE "public"."Rutinas_id_rutina_seq" OWNER TO "postgres";


ALTER SEQUENCE "public"."Rutinas_id_rutina_seq" OWNED BY "public"."Rutinas"."id_rutina";



CREATE TABLE IF NOT EXISTS "public"."Solicitudes_Rutina" (
    "id_solicitud" integer NOT NULL,
    "id_alumno" "uuid" NOT NULL,
    "fecha_solicitud" timestamp with time zone DEFAULT "now"() NOT NULL,
    "notas" "text",
    "user_id" "uuid",
    CONSTRAINT "check_notas_solicitud" CHECK ((("notas" IS NULL) OR ("length"(TRIM(BOTH FROM "notas")) > 0)))
);


ALTER TABLE "public"."Solicitudes_Rutina" OWNER TO "postgres";


CREATE SEQUENCE IF NOT EXISTS "public"."Solicitudes_Rutina_id_solicitud_seq"
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE "public"."Solicitudes_Rutina_id_solicitud_seq" OWNER TO "postgres";


ALTER SEQUENCE "public"."Solicitudes_Rutina_id_solicitud_seq" OWNED BY "public"."Solicitudes_Rutina"."id_solicitud";



ALTER TABLE ONLY "public"."Bloques_Rutina" ALTER COLUMN "id_bloque" SET DEFAULT "nextval"('"public"."Bloques_Rutina_id_bloque_seq"'::"regclass");



ALTER TABLE ONLY "public"."Categorias_Ejercicio" ALTER COLUMN "id_categoria" SET DEFAULT "nextval"('"public"."Categorias_Ejercicio_id_categoria_seq"'::"regclass");



ALTER TABLE ONLY "public"."Dias_Rutina" ALTER COLUMN "id_dia" SET DEFAULT "nextval"('"public"."Dias_Rutina_id_dia_seq"'::"regclass");



ALTER TABLE ONLY "public"."Ejercicios" ALTER COLUMN "id_ejercicio" SET DEFAULT "nextval"('"public"."Ejercicios_id_ejercicio_seq"'::"regclass");



ALTER TABLE ONLY "public"."Log_Sistema" ALTER COLUMN "id" SET DEFAULT "nextval"('"public"."Log_Sistema_id_seq"'::"regclass");



ALTER TABLE ONLY "public"."Rutina_Ejercicios" ALTER COLUMN "id_detalle" SET DEFAULT "nextval"('"public"."Rutina_Ejercicios_id_detalle_seq"'::"regclass");



ALTER TABLE ONLY "public"."Rutinas" ALTER COLUMN "id_rutina" SET DEFAULT "nextval"('"public"."Rutinas_id_rutina_seq"'::"regclass");



ALTER TABLE ONLY "public"."Solicitudes_Rutina" ALTER COLUMN "id_solicitud" SET DEFAULT "nextval"('"public"."Solicitudes_Rutina_id_solicitud_seq"'::"regclass");



ALTER TABLE ONLY "public"."Alumno"
    ADD CONSTRAINT "Alumno_pkey" PRIMARY KEY ("id_alumno");



ALTER TABLE ONLY "public"."Bloques_Rutina"
    ADD CONSTRAINT "Bloques_Rutina_pkey" PRIMARY KEY ("id_bloque");



ALTER TABLE ONLY "public"."Categorias_Ejercicio"
    ADD CONSTRAINT "Categorias_Ejercicio_nombre_key" UNIQUE ("nombre");



ALTER TABLE ONLY "public"."Categorias_Ejercicio"
    ADD CONSTRAINT "Categorias_Ejercicio_pkey" PRIMARY KEY ("id_categoria");



ALTER TABLE ONLY "public"."Categorias_gastos"
    ADD CONSTRAINT "Categorias_gastos_nombre_key" UNIQUE ("nombre");



ALTER TABLE ONLY "public"."Categorias_gastos"
    ADD CONSTRAINT "Categorias_gastos_pkey" PRIMARY KEY ("id_categoria");



ALTER TABLE ONLY "public"."Gastos"
    ADD CONSTRAINT "Control_de_gastos_pkey" PRIMARY KEY ("id_gasto");



ALTER TABLE ONLY "public"."Descuentos"
    ADD CONSTRAINT "Descuentos_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."Deudor"
    ADD CONSTRAINT "Deudor_pkey" PRIMARY KEY ("id_deudor");



ALTER TABLE ONLY "public"."Ejercicios"
    ADD CONSTRAINT "Ejercicios_nombre_key" UNIQUE ("nombre");



ALTER TABLE ONLY "public"."Ejercicios"
    ADD CONSTRAINT "Ejercicios_pkey" PRIMARY KEY ("id_ejercicio");



ALTER TABLE ONLY "public"."Log_Sistema"
    ADD CONSTRAINT "Log_Sistema_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."Pagos"
    ADD CONSTRAINT "Pagos_pkey" PRIMARY KEY ("id_pago");



ALTER TABLE ONLY "public"."Precios"
    ADD CONSTRAINT "Precios_pkey" PRIMARY KEY ("id_precio");



ALTER TABLE ONLY "public"."Rel_Ejercicio_Categoria"
    ADD CONSTRAINT "Rel_Ejercicio_Categoria_pkey" PRIMARY KEY ("id_ejercicio", "id_categoria");



ALTER TABLE ONLY "public"."Rutina_Ejercicios"
    ADD CONSTRAINT "Rutina_Ejercicios_pkey" PRIMARY KEY ("id_detalle");



ALTER TABLE ONLY "public"."Rutinas"
    ADD CONSTRAINT "Rutinas_pkey" PRIMARY KEY ("id_rutina");



ALTER TABLE ONLY "public"."Solicitudes_Rutina"
    ADD CONSTRAINT "Solicitudes_Rutina_pkey" PRIMARY KEY ("id_solicitud");



ALTER TABLE ONLY "public"."Dias_Rutina"
    ADD CONSTRAINT "dias_rutina_pkey" PRIMARY KEY ("id_dia");



ALTER TABLE ONLY "public"."Ingresos"
    ADD CONSTRAINT "ingresos_pkey" PRIMARY KEY ("id_ingreso");



CREATE UNIQUE INDEX "idx_alumno_unico_nombre_apellido" ON "public"."Alumno" USING "btree" ("lower"(("Nombre")::"text"), "lower"(("Apellido")::"text"));



CREATE UNIQUE INDEX "idx_ejercicio_nombre_normalizado" ON "public"."Ejercicios" USING "btree" ("lower"(TRIM(BOTH FROM "nombre")));



CREATE UNIQUE INDEX "idx_pago_unico_por_mes" ON "public"."Pagos" USING "btree" ("id_alumno", EXTRACT(month FROM "Fecha_de_pago"), EXTRACT(year FROM "Fecha_de_pago"));



CREATE UNIQUE INDEX "unique_nombre_rutina_predeterminada" ON "public"."Rutinas" USING "btree" ("user_id", "nombre_rutina") WHERE ("es_predeterminada" = true);



CREATE OR REPLACE TRIGGER "confirmar_pago_alumno" AFTER INSERT ON "public"."Pagos" FOR EACH ROW EXECUTE FUNCTION "supabase_functions"."http_request"('https://otvesnlurchpswkwqeyj.supabase.co/functions/v1/confirmar-pago', 'POST', '{"Content-type":"application/json","Authorization":"Bearer <SUPABASE_SECRET_KEY>"}', '{}', '1000');



CREATE OR REPLACE TRIGGER "t_limpiar_deudor_pago" AFTER INSERT ON "public"."Pagos" FOR EACH ROW EXECUTE FUNCTION "public"."fn_limpiar_deudor"();



CREATE OR REPLACE TRIGGER "trigger_ingreso_from_pago" AFTER INSERT OR UPDATE OF "Fecha_de_pago", "monto", "medio_de_pago", "cantidad_dias" ON "public"."Pagos" FOR EACH ROW EXECUTE FUNCTION "public"."insert_ingreso_from_pago"();



CREATE OR REPLACE TRIGGER "trigger_limit_rutinas" AFTER INSERT ON "public"."Rutinas" FOR EACH ROW EXECUTE FUNCTION "public"."limit_rutinas_por_alumno"();



ALTER TABLE ONLY "public"."Alumno"
    ADD CONSTRAINT "Alumno_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id");



ALTER TABLE ONLY "public"."Bloques_Rutina"
    ADD CONSTRAINT "Bloques_Rutina_id_dia_fkey" FOREIGN KEY ("id_dia") REFERENCES "public"."Dias_Rutina"("id_dia") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."Categorias_gastos"
    ADD CONSTRAINT "Categorias_gastos_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id");



ALTER TABLE ONLY "public"."Gastos"
    ADD CONSTRAINT "Control_de_gastos_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id");



ALTER TABLE ONLY "public"."Descuentos"
    ADD CONSTRAINT "Descuentos_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id");



ALTER TABLE ONLY "public"."Deudor"
    ADD CONSTRAINT "Deudor_id_deudor_fkey" FOREIGN KEY ("id_deudor") REFERENCES "public"."Alumno"("id_alumno") ON UPDATE CASCADE ON DELETE CASCADE;



ALTER TABLE ONLY "public"."Deudor"
    ADD CONSTRAINT "Deudor_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id");



ALTER TABLE ONLY "public"."Gastos"
    ADD CONSTRAINT "Gastos_id_categoria_fkey" FOREIGN KEY ("id_categoria") REFERENCES "public"."Categorias_gastos"("id_categoria") ON UPDATE CASCADE ON DELETE SET DEFAULT;



ALTER TABLE ONLY "public"."Pagos"
    ADD CONSTRAINT "Pagos_id_alumno_fkey" FOREIGN KEY ("id_alumno") REFERENCES "public"."Alumno"("id_alumno") ON UPDATE CASCADE ON DELETE SET NULL;



ALTER TABLE ONLY "public"."Pagos"
    ADD CONSTRAINT "Pagos_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id");



ALTER TABLE ONLY "public"."Precios"
    ADD CONSTRAINT "Precios_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id");



ALTER TABLE ONLY "public"."Rel_Ejercicio_Categoria"
    ADD CONSTRAINT "Rel_Ejercicio_Categoria_id_categoria_fkey" FOREIGN KEY ("id_categoria") REFERENCES "public"."Categorias_Ejercicio"("id_categoria") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."Rel_Ejercicio_Categoria"
    ADD CONSTRAINT "Rel_Ejercicio_Categoria_id_ejercicio_fkey" FOREIGN KEY ("id_ejercicio") REFERENCES "public"."Ejercicios"("id_ejercicio") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."Rutina_Ejercicios"
    ADD CONSTRAINT "Rutina_Ejercicios_id_ejercicio_fkey" FOREIGN KEY ("id_ejercicio") REFERENCES "public"."Ejercicios"("id_ejercicio") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."Rutina_Ejercicios"
    ADD CONSTRAINT "Rutina_Ejercicios_id_rutina_fkey" FOREIGN KEY ("id_rutina") REFERENCES "public"."Rutinas"("id_rutina") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."Rutinas"
    ADD CONSTRAINT "Rutinas_id_alumno_fkey" FOREIGN KEY ("id_alumno") REFERENCES "public"."Alumno"("id_alumno") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."Rutinas"
    ADD CONSTRAINT "Rutinas_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id");



ALTER TABLE ONLY "public"."Solicitudes_Rutina"
    ADD CONSTRAINT "Solicitudes_Rutina_id_alumno_fkey" FOREIGN KEY ("id_alumno") REFERENCES "public"."Alumno"("id_alumno");



ALTER TABLE ONLY "public"."Solicitudes_Rutina"
    ADD CONSTRAINT "Solicitudes_Rutina_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id");



ALTER TABLE ONLY "public"."Dias_Rutina"
    ADD CONSTRAINT "dias_rutina_id_rutina_fkey" FOREIGN KEY ("id_rutina") REFERENCES "public"."Rutinas"("id_rutina") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."Rutina_Ejercicios"
    ADD CONSTRAINT "fk_bloque" FOREIGN KEY ("id_bloque") REFERENCES "public"."Bloques_Rutina"("id_bloque") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."Categorias_Ejercicio"
    ADD CONSTRAINT "fk_categoria_padre" FOREIGN KEY ("id_categoria_padre") REFERENCES "public"."Categorias_Ejercicio"("id_categoria");



ALTER TABLE ONLY "public"."Ingresos"
    ADD CONSTRAINT "ingresos_id_pago_fkey" FOREIGN KEY ("id_pago") REFERENCES "public"."Pagos"("id_pago") ON UPDATE CASCADE ON DELETE CASCADE;



ALTER TABLE ONLY "public"."Ingresos"
    ADD CONSTRAINT "ingresos_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id");



ALTER TABLE ONLY "public"."Rutina_Ejercicios"
    ADD CONSTRAINT "rutina_ejercicios_id_combo_fkey" FOREIGN KEY ("id_combo") REFERENCES "public"."Rutina_Ejercicios"("id_detalle");



ALTER TABLE ONLY "public"."Rutina_Ejercicios"
    ADD CONSTRAINT "rutina_ejercicios_id_dia_fkey" FOREIGN KEY ("id_dia") REFERENCES "public"."Dias_Rutina"("id_dia") ON DELETE CASCADE;



CREATE POLICY "Acceso total para autenticados" ON "public"."Descuentos" TO "authenticated" USING (("user_id" = "auth"."uid"())) WITH CHECK (("user_id" = "auth"."uid"()));



CREATE POLICY "Acceso total para autenticados" ON "public"."Precios" TO "authenticated" USING (("user_id" = "auth"."uid"())) WITH CHECK (("user_id" = "auth"."uid"()));



ALTER TABLE "public"."Alumno" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."Bloques_Rutina" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "CRUD bloques propios" ON "public"."Bloques_Rutina" TO "authenticated" USING (("id_dia" IN ( SELECT "d"."id_dia"
   FROM ("public"."Dias_Rutina" "d"
     JOIN "public"."Rutinas" "r" ON (("d"."id_rutina" = "r"."id_rutina")))
  WHERE ("r"."user_id" = "auth"."uid"())))) WITH CHECK (("id_dia" IN ( SELECT "d"."id_dia"
   FROM ("public"."Dias_Rutina" "d"
     JOIN "public"."Rutinas" "r" ON (("d"."id_rutina" = "r"."id_rutina")))
  WHERE ("r"."user_id" = "auth"."uid"()))));



CREATE POLICY "CRUD dias propios" ON "public"."Dias_Rutina" TO "authenticated" USING (("id_rutina" IN ( SELECT "Rutinas"."id_rutina"
   FROM "public"."Rutinas"
  WHERE ("Rutinas"."user_id" = "auth"."uid"())))) WITH CHECK (("id_rutina" IN ( SELECT "Rutinas"."id_rutina"
   FROM "public"."Rutinas"
  WHERE ("Rutinas"."user_id" = "auth"."uid"()))));



CREATE POLICY "CRUD ejercicios rutina propios" ON "public"."Rutina_Ejercicios" TO "authenticated" USING (("id_dia" IN ( SELECT "d"."id_dia"
   FROM ("public"."Dias_Rutina" "d"
     JOIN "public"."Rutinas" "r" ON (("d"."id_rutina" = "r"."id_rutina")))
  WHERE ("r"."user_id" = "auth"."uid"())))) WITH CHECK (("id_dia" IN ( SELECT "d"."id_dia"
   FROM ("public"."Dias_Rutina" "d"
     JOIN "public"."Rutinas" "r" ON (("d"."id_rutina" = "r"."id_rutina")))
  WHERE ("r"."user_id" = "auth"."uid"()))));



CREATE POLICY "CRUD propias categorias_gastos" ON "public"."Categorias_gastos" TO "authenticated" USING (("user_id" = "auth"."uid"())) WITH CHECK (("user_id" = "auth"."uid"()));



CREATE POLICY "CRUD propias rutinas" ON "public"."Rutinas" TO "authenticated" USING (("user_id" = "auth"."uid"())) WITH CHECK (("user_id" = "auth"."uid"()));



CREATE POLICY "CRUD propias solicitudes" ON "public"."Solicitudes_Rutina" TO "authenticated" USING (("user_id" = "auth"."uid"())) WITH CHECK (("user_id" = "auth"."uid"()));



CREATE POLICY "CRUD propio alumno" ON "public"."Alumno" TO "authenticated" USING (("user_id" = "auth"."uid"())) WITH CHECK (("user_id" = "auth"."uid"()));



CREATE POLICY "CRUD propio pagos" ON "public"."Pagos" TO "authenticated" USING (("user_id" = "auth"."uid"())) WITH CHECK (("user_id" = "auth"."uid"()));



CREATE POLICY "CRUD propios descuentos" ON "public"."Descuentos" TO "authenticated" USING (("user_id" = "auth"."uid"())) WITH CHECK (("user_id" = "auth"."uid"()));



CREATE POLICY "CRUD propios gastos" ON "public"."Gastos" TO "authenticated" USING (("user_id" = "auth"."uid"())) WITH CHECK (("user_id" = "auth"."uid"()));



CREATE POLICY "CRUD propios ingresos" ON "public"."Ingresos" TO "authenticated" USING (("user_id" = "auth"."uid"())) WITH CHECK (("user_id" = "auth"."uid"()));



CREATE POLICY "CRUD propios precios" ON "public"."Precios" TO "authenticated" USING (("user_id" = "auth"."uid"())) WITH CHECK (("user_id" = "auth"."uid"()));



ALTER TABLE "public"."Categorias_Ejercicio" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."Categorias_gastos" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."Descuentos" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."Deudor" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."Dias_Rutina" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."Ejercicios" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."Gastos" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."Ingresos" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "Inserción propia ejercicios" ON "public"."Ejercicios" FOR INSERT TO "authenticated" WITH CHECK (true);



CREATE POLICY "Inserción propia rel ejercicio categoria" ON "public"."Rel_Ejercicio_Categoria" FOR INSERT TO "authenticated" WITH CHECK (true);



CREATE POLICY "Insert authenticated log" ON "public"."Log_Sistema" FOR INSERT TO "authenticated" WITH CHECK (("user_id" = "auth"."uid"()));



CREATE POLICY "Lectura global categorias" ON "public"."Categorias_Ejercicio" FOR SELECT TO "authenticated" USING (true);



CREATE POLICY "Lectura global ejercicios" ON "public"."Ejercicios" FOR SELECT TO "authenticated" USING (true);



CREATE POLICY "Lectura global rel ejercicio categoria" ON "public"."Rel_Ejercicio_Categoria" FOR SELECT TO "authenticated" USING (true);



CREATE POLICY "Lectura propia de deudores" ON "public"."Deudor" FOR SELECT TO "authenticated" USING (("user_id" = "auth"."uid"()));



ALTER TABLE "public"."Log_Sistema" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."Pagos" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."Precios" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."Rel_Ejercicio_Categoria" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."Rutina_Ejercicios" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."Rutinas" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "SELECT auth" ON "public"."Deudor" FOR SELECT TO "authenticated" USING (("user_id" = "auth"."uid"()));



ALTER TABLE "public"."Solicitudes_Rutina" ENABLE ROW LEVEL SECURITY;




ALTER PUBLICATION "supabase_realtime" OWNER TO "postgres";








GRANT USAGE ON SCHEMA "public" TO "postgres";
GRANT USAGE ON SCHEMA "public" TO "anon";
GRANT USAGE ON SCHEMA "public" TO "authenticated";
GRANT USAGE ON SCHEMA "public" TO "service_role";




REVOKE ALL ON FUNCTION "public"."delete_rutina_pdf"() FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."delete_rutina_pdf"() TO "service_role";



REVOKE ALL ON FUNCTION "public"."fn_actualizar_contabilidad_mes"() FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."fn_actualizar_contabilidad_mes"() TO "service_role";



REVOKE ALL ON FUNCTION "public"."fn_limpiar_deudor"() FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."fn_limpiar_deudor"() TO "service_role";



GRANT ALL ON FUNCTION "public"."get_resumenes_mensuales"("p_desde" "date", "p_hasta" "date", "p_fecha" "date") TO "authenticated";
GRANT ALL ON FUNCTION "public"."get_resumenes_mensuales"("p_desde" "date", "p_hasta" "date", "p_fecha" "date") TO "service_role";



REVOKE ALL ON FUNCTION "public"."insert_ingreso_from_pago"() FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."insert_ingreso_from_pago"() TO "service_role";



GRANT ALL ON FUNCTION "public"."insert_rutina_completa"("p_nombre" "text", "p_id_alumno" "uuid", "p_notas_generales" "text", "p_es_predeterminada" boolean, "p_dias" "jsonb", "p_es_borrador" boolean) TO "authenticated";
GRANT ALL ON FUNCTION "public"."insert_rutina_completa"("p_nombre" "text", "p_id_alumno" "uuid", "p_notas_generales" "text", "p_es_predeterminada" boolean, "p_dias" "jsonb", "p_es_borrador" boolean) TO "service_role";



REVOKE ALL ON FUNCTION "public"."limit_rutinas_por_alumno"() FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."limit_rutinas_por_alumno"() TO "service_role";



REVOKE ALL ON FUNCTION "public"."limpiar_deudores_antiguos"() FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."limpiar_deudores_antiguos"() TO "service_role";



REVOKE ALL ON FUNCTION "public"."revisar_vencimientos_y_deudores"() FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."revisar_vencimientos_y_deudores"() TO "service_role";



REVOKE ALL ON FUNCTION "public"."rls_auto_enable"() FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."rls_auto_enable"() TO "service_role";



GRANT ALL ON FUNCTION "public"."unaccent"("text") TO "postgres";
GRANT ALL ON FUNCTION "public"."unaccent"("text") TO "anon";
GRANT ALL ON FUNCTION "public"."unaccent"("text") TO "authenticated";
GRANT ALL ON FUNCTION "public"."unaccent"("text") TO "service_role";



GRANT ALL ON FUNCTION "public"."unaccent"("regdictionary", "text") TO "postgres";
GRANT ALL ON FUNCTION "public"."unaccent"("regdictionary", "text") TO "anon";
GRANT ALL ON FUNCTION "public"."unaccent"("regdictionary", "text") TO "authenticated";
GRANT ALL ON FUNCTION "public"."unaccent"("regdictionary", "text") TO "service_role";



GRANT ALL ON FUNCTION "public"."unaccent_init"("internal") TO "postgres";
GRANT ALL ON FUNCTION "public"."unaccent_init"("internal") TO "anon";
GRANT ALL ON FUNCTION "public"."unaccent_init"("internal") TO "authenticated";
GRANT ALL ON FUNCTION "public"."unaccent_init"("internal") TO "service_role";



GRANT ALL ON FUNCTION "public"."unaccent_lexize"("internal", "internal", "internal", "internal") TO "postgres";
GRANT ALL ON FUNCTION "public"."unaccent_lexize"("internal", "internal", "internal", "internal") TO "anon";
GRANT ALL ON FUNCTION "public"."unaccent_lexize"("internal", "internal", "internal", "internal") TO "authenticated";
GRANT ALL ON FUNCTION "public"."unaccent_lexize"("internal", "internal", "internal", "internal") TO "service_role";



GRANT ALL ON FUNCTION "public"."update_rutina"("p_id_rutina" integer, "p_nombre" character varying, "p_notas_generales" "text", "p_dias" "jsonb", "p_es_borrador" boolean) TO "authenticated";
GRANT ALL ON FUNCTION "public"."update_rutina"("p_id_rutina" integer, "p_nombre" character varying, "p_notas_generales" "text", "p_dias" "jsonb", "p_es_borrador" boolean) TO "service_role";
























GRANT ALL ON TABLE "public"."Alumno" TO "authenticated";
GRANT ALL ON TABLE "public"."Alumno" TO "service_role";



GRANT ALL ON TABLE "public"."Bloques_Rutina" TO "authenticated";
GRANT ALL ON TABLE "public"."Bloques_Rutina" TO "service_role";



GRANT ALL ON SEQUENCE "public"."Bloques_Rutina_id_bloque_seq" TO "anon";
GRANT ALL ON SEQUENCE "public"."Bloques_Rutina_id_bloque_seq" TO "authenticated";
GRANT ALL ON SEQUENCE "public"."Bloques_Rutina_id_bloque_seq" TO "service_role";



GRANT ALL ON TABLE "public"."Categorias_Ejercicio" TO "authenticated";
GRANT ALL ON TABLE "public"."Categorias_Ejercicio" TO "service_role";



GRANT ALL ON SEQUENCE "public"."Categorias_Ejercicio_id_categoria_seq" TO "anon";
GRANT ALL ON SEQUENCE "public"."Categorias_Ejercicio_id_categoria_seq" TO "authenticated";
GRANT ALL ON SEQUENCE "public"."Categorias_Ejercicio_id_categoria_seq" TO "service_role";



GRANT ALL ON TABLE "public"."Categorias_gastos" TO "authenticated";
GRANT ALL ON TABLE "public"."Categorias_gastos" TO "service_role";



GRANT ALL ON TABLE "public"."Descuentos" TO "authenticated";
GRANT ALL ON TABLE "public"."Descuentos" TO "service_role";



GRANT ALL ON TABLE "public"."Deudor" TO "authenticated";
GRANT ALL ON TABLE "public"."Deudor" TO "service_role";



GRANT ALL ON TABLE "public"."Dias_Rutina" TO "authenticated";
GRANT ALL ON TABLE "public"."Dias_Rutina" TO "service_role";



GRANT ALL ON SEQUENCE "public"."Dias_Rutina_id_dia_seq" TO "anon";
GRANT ALL ON SEQUENCE "public"."Dias_Rutina_id_dia_seq" TO "authenticated";
GRANT ALL ON SEQUENCE "public"."Dias_Rutina_id_dia_seq" TO "service_role";



GRANT ALL ON TABLE "public"."Ejercicios" TO "authenticated";
GRANT ALL ON TABLE "public"."Ejercicios" TO "service_role";



GRANT ALL ON SEQUENCE "public"."Ejercicios_id_ejercicio_seq" TO "anon";
GRANT ALL ON SEQUENCE "public"."Ejercicios_id_ejercicio_seq" TO "authenticated";
GRANT ALL ON SEQUENCE "public"."Ejercicios_id_ejercicio_seq" TO "service_role";



GRANT ALL ON TABLE "public"."Gastos" TO "authenticated";
GRANT ALL ON TABLE "public"."Gastos" TO "service_role";



GRANT ALL ON TABLE "public"."Ingresos" TO "authenticated";
GRANT ALL ON TABLE "public"."Ingresos" TO "service_role";



GRANT ALL ON TABLE "public"."Log_Sistema" TO "authenticated";
GRANT ALL ON TABLE "public"."Log_Sistema" TO "service_role";



GRANT ALL ON SEQUENCE "public"."Log_Sistema_id_seq" TO "anon";
GRANT ALL ON SEQUENCE "public"."Log_Sistema_id_seq" TO "authenticated";
GRANT ALL ON SEQUENCE "public"."Log_Sistema_id_seq" TO "service_role";



GRANT ALL ON TABLE "public"."Pagos" TO "authenticated";
GRANT ALL ON TABLE "public"."Pagos" TO "service_role";



GRANT ALL ON TABLE "public"."Precios" TO "authenticated";
GRANT ALL ON TABLE "public"."Precios" TO "service_role";



GRANT ALL ON TABLE "public"."Rel_Ejercicio_Categoria" TO "authenticated";
GRANT ALL ON TABLE "public"."Rel_Ejercicio_Categoria" TO "service_role";



GRANT ALL ON TABLE "public"."Rutina_Ejercicios" TO "authenticated";
GRANT ALL ON TABLE "public"."Rutina_Ejercicios" TO "service_role";



GRANT ALL ON SEQUENCE "public"."Rutina_Ejercicios_id_detalle_seq" TO "anon";
GRANT ALL ON SEQUENCE "public"."Rutina_Ejercicios_id_detalle_seq" TO "authenticated";
GRANT ALL ON SEQUENCE "public"."Rutina_Ejercicios_id_detalle_seq" TO "service_role";



GRANT ALL ON TABLE "public"."Rutinas" TO "authenticated";
GRANT ALL ON TABLE "public"."Rutinas" TO "service_role";



GRANT ALL ON SEQUENCE "public"."Rutinas_id_rutina_seq" TO "anon";
GRANT ALL ON SEQUENCE "public"."Rutinas_id_rutina_seq" TO "authenticated";
GRANT ALL ON SEQUENCE "public"."Rutinas_id_rutina_seq" TO "service_role";



GRANT ALL ON TABLE "public"."Solicitudes_Rutina" TO "authenticated";
GRANT ALL ON TABLE "public"."Solicitudes_Rutina" TO "service_role";



GRANT ALL ON SEQUENCE "public"."Solicitudes_Rutina_id_solicitud_seq" TO "anon";
GRANT ALL ON SEQUENCE "public"."Solicitudes_Rutina_id_solicitud_seq" TO "authenticated";
GRANT ALL ON SEQUENCE "public"."Solicitudes_Rutina_id_solicitud_seq" TO "service_role";









ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "service_role";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "service_role";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "service_role";



































