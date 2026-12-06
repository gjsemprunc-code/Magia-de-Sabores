# Instalar el panel con usuarios (Supabase)

Con esto el panel deja de usar tokens de GitHub: cada persona entra con **correo y contraseña**, y un **administrador** crea, cambia o quita usuarios desde el propio panel.

| Rol | Puede |
|---|---|
| **Administrador** | Todo: productos, fotos, textos, apariencia **y usuarios** |
| **Editor** | Productos, fotos, precios, textos y apariencia (no ve «Usuarios») |

Tiempo estimado: 15 minutos. Todo se hace en https://supabase.com/dashboard con tu cuenta.

---

## 1. Crear el proyecto

1. **New project** → nombre `magia-de-sabores`.
2. Región: **South America (São Paulo)**, la más cercana a Chile.
3. Crea una contraseña para la base de datos y guárdala (no se usa en la página).
4. Espera a que termine de crearse (1 a 2 minutos).

## 2. Crear las tablas, la seguridad y el espacio para fotos

1. Menú izquierdo → **SQL Editor** → **New query**.
2. Abre el archivo [`supabase/setup.sql`](supabase/setup.sql), copia **todo** su contenido y pégalo.
3. Presiona **Run**. Debe decir *Success. No rows returned*.

Esto crea:
- `sitio`: todo el contenido de la página (ya viene con los datos actuales).
- `perfiles`: quién puede entrar al panel y con qué rol.
- Las reglas de seguridad: los visitantes **solo leen**; solo usuarios con rol pueden modificar.
- El espacio `imagenes` para las fotos que se suban desde el panel.

## 3. Configurar el acceso (Authentication)

1. **Authentication → Sign In / Providers**: desactiva **Allow new users to sign up**.
   Así nadie puede registrarse solo; los usuarios los crea el administrador desde el panel.
2. **Authentication → URL Configuration**:
   - **Site URL**: `https://gjsemprunc-code.github.io/Magia-de-Sabores/`
   - **Redirect URLs** → *Add URL*: `https://gjsemprunc-code.github.io/Magia-de-Sabores/admin.html`

   Esto es para que el enlace de «¿Olvidaste tu contraseña?» vuelva al panel.

## 4. Crear la función «usuarios»

Es la que permite al administrador crear y quitar usuarios de forma segura.

1. Menú izquierdo → **Edge Functions** → **Deploy a new function** → **Via Editor**.
2. Nombre de la función: **`usuarios`** (exactamente así).
3. Borra el código de ejemplo, pega todo el contenido de [`supabase/functions/usuarios/index.ts`](supabase/functions/usuarios/index.ts) y presiona **Deploy function**.
4. Una vez desplegada, entra a la función → **Details** (o *Settings*) → desactiva **Verify JWT with legacy secret** (o *Enforce JWT verification*) y guarda.
   La función ya revisa por sí misma que quien llama sea un administrador.

No hay que pegar ninguna clave secreta: Supabase se la entrega a la función automáticamente.

## 5. Crear tu usuario administrador

1. **Authentication → Users → Add user → Create new user**.
2. Escribe tu correo y una contraseña, y marca **Auto Confirm User**.
3. Vuelve a **SQL Editor**, pega esto (cambiando el correo) y presiona **Run**:

```sql
insert into public.perfiles (id, email, nombre, rol)
select id, email, 'Administrador', 'admin'
from auth.users where email = 'TU_CORREO@ejemplo.com'
on conflict (id) do update set rol = 'admin';
```

Debe decir *Success. 1 row*. Si dice *0 rows*, el correo no coincide con el del paso anterior.

## 6. Conectar la página con tu proyecto

1. **Project Settings → Data API** (o **API**): copia la **Project URL** (`https://xxxx.supabase.co`).
2. **Project Settings → API Keys**: copia la **Publishable key** (`sb_publishable_…`).
   Si tu proyecto muestra claves «legacy», sirve la **anon public**.
3. Envíame esos dos datos y yo los coloco en `config.js`, o edítalo tú mismo:

```js
window.MDS_CONFIG = {
  supabaseUrl: "https://xxxx.supabase.co",
  supabaseKey: "sb_publishable_xxxxxxxx"
};
```

> La clave publicable es pública por diseño (va dentro de la página). **Nunca** compartas ni pegues la clave **secret** / **service_role**.

## 7. Probar

1. Abre `https://gjsemprunc-code.github.io/Magia-de-Sabores/admin.html` y entra con tu correo y contraseña.
2. Ve a **Usuarios** y crea un usuario de prueba con rol **Editor**.
3. Entra con ese usuario en otra ventana privada: no debe ver la sección «Usuarios».
4. Cambia algo (por ejemplo un precio), presiona **Publicar cambios** y revisa que se vea en la página al recargar.

---

## Preguntas frecuentes

**¿Cuánto cuesta?** El plan gratuito de Supabase alcanza de sobra para esta página. Los proyectos gratuitos se pausan tras una semana sin actividad; si pasa, se reactivan con un clic en el dashboard. Si la página está en la versión pausada, sigue mostrando el contenido de `datos.json` (la última copia del repositorio).

**¿Y si alguien olvida su contraseña?** Puede usar «¿Olvidaste tu contraseña?» en el panel (llega un correo), o un administrador le pone una nueva desde **Usuarios → 🔑**. El correo gratuito de Supabase tiene un límite de pocos envíos por hora.

**¿Qué pasa si dos personas editan a la vez?** Si alguien publica mientras otra persona edita, a la segunda se le avisa al publicar, para no borrar los cambios de la primera.
