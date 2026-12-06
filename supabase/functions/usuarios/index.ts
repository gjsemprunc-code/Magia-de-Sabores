// Magia de Sabores · Función "usuarios"
// Solo un administrador con sesión iniciada puede listar, crear, cambiar o eliminar usuarios.
// La clave secreta (service role) la entrega Supabase automáticamente: no hay que pegarla en ningún lado.
import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

const ROLES = ["admin", "editor"];
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Método no permitido" }, 405);

  try {
    const sb = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
      auth: { persistSession: false, autoRefreshToken: false },
    });

    // ¿Quién llama?
    const token = (req.headers.get("Authorization") || "").replace(/^Bearer\s+/i, "");
    const { data: quien, error: errU } = await sb.auth.getUser(token);
    if (errU || !quien?.user) return json({ error: "Tu sesión no es válida. Vuelve a entrar al panel." }, 401);
    const yo = quien.user;
    const { data: miPerfil, error: errPerfil } = await sb.from("perfiles").select("rol").eq("id", yo.id).maybeSingle();
    if (errPerfil) return json({ error: "No se pudo leer tu perfil: " + errPerfil.message }, 500);
    if (miPerfil?.rol !== "admin") return json({ error: "Solo un administrador puede manejar usuarios." }, 403);

    const b = await req.json().catch(() => ({}));
    const contarAdmins = async () => (await sb.from("perfiles").select("id", { count: "exact", head: true }).eq("rol", "admin")).count ?? 0;
    const perfilDe = async (id: string) => (await sb.from("perfiles").select("*").eq("id", id).maybeSingle()).data;

    switch (b.accion) {
      case "listar": {
        const { data: perfiles, error } = await sb.from("perfiles").select("*").order("creado");
        if (error) throw error;
        const { data: lista } = await sb.auth.admin.listUsers({ page: 1, perPage: 1000 });
        const accesos = new Map((lista?.users || []).map((u) => [u.id, u.last_sign_in_at]));
        return json({ usuarios: perfiles.map((p) => ({ ...p, ultimo_acceso: accesos.get(p.id) || null, soyYo: p.id === yo.id })) });
      }

      case "crear": {
        const email = String(b.email || "").trim().toLowerCase();
        const nombre = String(b.nombre || "").trim();
        const password = String(b.password || "");
        const rol = String(b.rol || "editor");
        if (!EMAIL.test(email)) return json({ error: "El correo no es válido." }, 400);
        if (password.length < 8) return json({ error: "La contraseña debe tener al menos 8 caracteres." }, 400);
        if (!ROLES.includes(rol)) return json({ error: "Rol no válido." }, 400);
        const { data, error } = await sb.auth.admin.createUser({ email, password, email_confirm: true, user_metadata: { nombre } });
        if (error) {
          const ya = /already|registered|exists/i.test(error.message);
          return json({ error: ya ? "Ya existe un usuario con ese correo." : error.message }, 400);
        }
        const { error: errP } = await sb.from("perfiles").insert({ id: data.user.id, email, nombre, rol });
        if (errP) { await sb.auth.admin.deleteUser(data.user.id); throw errP; }
        return json({ ok: true });
      }

      case "rol": {
        const rol = String(b.rol || "");
        if (!ROLES.includes(rol)) return json({ error: "Rol no válido." }, 400);
        if (b.id === yo.id) return json({ error: "No puedes cambiar tu propio rol." }, 400);
        const p = await perfilDe(b.id);
        if (!p) return json({ error: "Usuario no encontrado." }, 404);
        if (p.rol === "admin" && rol !== "admin" && (await contarAdmins()) <= 1) return json({ error: "Debe quedar al menos un administrador." }, 400);
        const { error } = await sb.from("perfiles").update({ rol }).eq("id", b.id);
        if (error) throw error;
        return json({ ok: true });
      }

      case "clave": {
        const password = String(b.password || "");
        if (password.length < 8) return json({ error: "La contraseña debe tener al menos 8 caracteres." }, 400);
        if (!(await perfilDe(b.id))) return json({ error: "Usuario no encontrado." }, 404);
        const { error } = await sb.auth.admin.updateUserById(b.id, { password });
        if (error) throw error;
        return json({ ok: true });
      }

      case "eliminar": {
        if (b.id === yo.id) return json({ error: "No puedes eliminar tu propia cuenta." }, 400);
        const p = await perfilDe(b.id);
        if (!p) return json({ error: "Usuario no encontrado." }, 404);
        if (p.rol === "admin" && (await contarAdmins()) <= 1) return json({ error: "Debe quedar al menos un administrador." }, 400);
        const { error } = await sb.auth.admin.deleteUser(b.id); // el perfil se borra solo (on delete cascade)
        if (error) throw error;
        return json({ ok: true });
      }

      default:
        return json({ error: "Acción no válida." }, 400);
    }
  } catch (e) {
    return json({ error: (e as Error)?.message || String(e) }, 500);
  }
});
