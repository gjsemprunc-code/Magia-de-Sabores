# Magia de Sabores · by Raquel Monserratt

Página de repostería artesanal (Chile) con catálogo, carrito, cotizador de tortas personalizadas y pedidos por WhatsApp.

- **Página:** https://gjsemprunc-code.github.io/Magia-de-Sabores/
- **Panel:** https://gjsemprunc-code.github.io/Magia-de-Sabores/admin.html

## Archivos

| Archivo | Para qué sirve |
|---|---|
| `index.html` | La página pública. Lee el contenido desde Supabase. |
| `admin.html` | Panel para editar productos, fotos, precios, textos, banner, logo y colores, con vista previa en vivo. |
| `datos.json` | Copia de respaldo del contenido. |
| `img/` | Logo original. Las fotos nuevas se guardan en Supabase. |

## Panel con usuarios (Supabase)

El panel usa Supabase: cada persona entra con correo y contraseña, con rol **Administrador** o **Editor**. Los pasos de instalación están en [SUPABASE.md](SUPABASE.md).

| Archivo | Para qué sirve |
|---|---|
| `config.js` | URL y clave publicable del proyecto de Supabase. |
| `supabase/setup.sql` | Tablas, roles, reglas de seguridad, espacio de fotos y contenido inicial. |
| `supabase/functions/usuarios/index.ts` | Función que permite al administrador manejar usuarios. |

`datos.json` queda como copia de respaldo: la página la usa solo si Supabase no está configurado o no responde.
