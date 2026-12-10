import { createClient } from 'npm:@supabase/supabase-js@2';
import { SignJWT } from 'npm:jose@5';

const corsHeaders: Record<string, string> = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

/** Construye una respuesta JSON con encabezados CORS habilitados. */
function jsonResponse(body: Record<string, unknown>, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      'Content-Type': 'application/json',
    },
  });
}

/**
 * Edge Function de autenticación sin contraseña por Email para Alumnos (CON-05 / RNF-05).
 *
 * Valida la existencia y vigencia (`activo = true`) del email en `"public"."Alumno"`
 * usando `SUPABASE_SERVICE_ROLE_KEY` y emite un JWT HS256 firmado con `SUPABASE_JWT_SECRET`
 * bajo el rol `authenticated` con `app_metadata.id_alumno` para habilitar RLS nativo.
 */
Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  if (req.method !== 'POST') {
    return jsonResponse({ error: 'Método no permitido' }, 405);
  }

  try {
    const payload = await req.json().catch(() => null);
    const rawEmail =
      payload && typeof payload.email === 'string' ? payload.email : '';
    const normalizedEmail = rawEmail.trim().toLowerCase();

    if (!normalizedEmail || !normalizedEmail.includes('@')) {
      return jsonResponse({ error: 'Formato de email inválido' }, 400);
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL');
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    const jwtSecret =
      Deno.env.get('SUPABASE_JWT_SECRET') ?? Deno.env.get('JWT_SECRET');

    if (!supabaseUrl || !serviceRoleKey || !jwtSecret) {
      return jsonResponse(
        { error: 'Configuración incompleta en el servidor de autenticación' },
        500,
      );
    }

    const adminClient = createClient(supabaseUrl, serviceRoleKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });

    const { data: alumno, error: queryError } = await adminClient
      .from('Alumno')
      .select('id_alumno, Nombre, Apellido, Mail, activo')
      .ilike('Mail', normalizedEmail)
      .eq('activo', true)
      .limit(1)
      .maybeSingle();

    if (queryError) {
      return jsonResponse(
        { error: 'Error consultando el padrón de alumnos' },
        500,
      );
    }

    if (!alumno) {
      return jsonResponse(
        { error: 'Email no encontrado o membresía inactiva' },
        401,
      );
    }

    const idAlumno = String(alumno.id_alumno);
    const mail = String(alumno.Mail ?? normalizedEmail).trim().toLowerCase();
    const nombre = String(alumno.Nombre ?? '');
    const apellido = String(alumno.Apellido ?? '');

    const secretKey = new TextEncoder().encode(jwtSecret);
    const accessToken = await new SignJWT({
      aud: 'authenticated',
      role: 'authenticated',
      sub: idAlumno,
      email: mail,
      app_metadata: {
        id_alumno: idAlumno,
        user_role: 'alumno',
      },
    })
      .setProtectedHeader({ alg: 'HS256', typ: 'JWT' })
      .setIssuedAt()
      .setExpirationTime('30d')
      .sign(secretKey);

    return jsonResponse(
      {
        access_token: accessToken,
        alumno: {
          id_alumno: idAlumno,
          nombre,
          apellido,
          mail,
        },
      },
      200,
    );
  } catch (_) {
    return jsonResponse({ error: 'Error interno al autenticar alumno' }, 500);
  }
});
