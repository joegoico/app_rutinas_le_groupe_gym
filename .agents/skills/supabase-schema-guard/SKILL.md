---
name: supabase-schema-guard
description: Valida consultas, modelos Dart y llamadas RPC contra el esquema exacto de PostgreSQL en supabase/migrations/. Usar siempre que se toque la capa de datos remota o repositorios de Supabase.
---

# Reglas de Base de Datos (Le Groupe Gym)
1. **Fuente de verdad:** Antes de escribir cualquier query o modelo Dart, verificá los nombres exactos de tablas y columnas en `supabase/migrations/`.
2. **Casing estricto:** Las tablas usan PascalCase (`Alumno`, `Rutinas`, `Dias_Rutina`, `Bloques_Rutina`, `Rutina_Ejercicios`, `Ejercicios`, `Sesiones_Entrenamiento`, `Series_Registro`, `Solicitudes_Cambio_Ejercicio`). Nunca asumas snake_case en nombres de tabla.
3. **Aislamiento Legacy (`CON-01`):** No alteres políticas RLS ni flujos usados por los profesores (`user_id`). El alumno opera exclusivamente mediante RPCs (`autenticar_alumno_dni`, `obtener_ultimas_cargas`, `sincronizar_entrenamiento`) y lecturas filtradas (`es_borrador = false`, `publicado = true`).
4. **Entorno:** Apuntá siempre al stack local (`http://127.0.0.1:54321`) configurado en `.env`.
