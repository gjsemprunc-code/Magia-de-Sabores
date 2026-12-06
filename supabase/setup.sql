-- =====================================================================
--  Magia de Sabores · Instalación en Supabase
--  Pega TODO este archivo en Supabase → SQL Editor → New query → Run.
--  Se puede ejecutar más de una vez sin dañar nada.
-- =====================================================================

-- 1) Tablas -------------------------------------------------------------
-- Todo el contenido de la página vive en una sola fila (id = 1).
create table if not exists public.sitio (
  id              int primary key default 1 check (id = 1),
  datos           jsonb not null,
  actualizado     timestamptz not null default now(),
  actualizado_por uuid references auth.users(id) on delete set null
);

-- Quién puede entrar al panel y con qué rol.
create table if not exists public.perfiles (
  id     uuid primary key references auth.users(id) on delete cascade,
  email  text not null,
  nombre text,
  rol    text not null check (rol in ('admin', 'editor')),
  creado timestamptz not null default now()
);

-- 2) Rol del usuario con sesión iniciada -------------------------------
create or replace function public.mi_rol()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select rol from public.perfiles where id = auth.uid()
$$;
revoke all on function public.mi_rol() from public;
grant execute on function public.mi_rol() to anon, authenticated;

-- 3) Seguridad (RLS) ----------------------------------------------------
alter table public.sitio    enable row level security;
alter table public.perfiles enable row level security;

drop policy if exists "sitio: lectura pública" on public.sitio;
create policy "sitio: lectura pública" on public.sitio
  for select to anon, authenticated using (true);

drop policy if exists "sitio: editar con rol" on public.sitio;
create policy "sitio: editar con rol" on public.sitio
  for update to authenticated
  using      ((select public.mi_rol()) in ('admin', 'editor'))
  with check ((select public.mi_rol()) in ('admin', 'editor'));

drop policy if exists "perfiles: ver el propio o admin" on public.perfiles;
create policy "perfiles: ver el propio o admin" on public.perfiles
  for select to authenticated
  using (id = (select auth.uid()) or (select public.mi_rol()) = 'admin');
-- Crear, cambiar o borrar usuarios solo se hace desde la función "usuarios".

-- Permisos de la API (las reglas de arriba deciden qué filas se ven o cambian)
grant usage on schema public to anon, authenticated;
grant select on public.sitio to anon, authenticated;
grant update (datos, actualizado, actualizado_por) on public.sitio to authenticated;
grant select on public.perfiles to authenticated;
-- La función «usuarios» usa el rol service_role: necesita acceso explícito a las tablas.
grant usage on schema public to service_role;
grant select, insert, update, delete on public.perfiles to service_role;
grant select, update on public.sitio to service_role;

-- 4) Fotos (Storage) ----------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('imagenes', 'imagenes', true, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

drop policy if exists "imagenes: subir con rol" on storage.objects;
create policy "imagenes: subir con rol" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'imagenes' and (select public.mi_rol()) in ('admin', 'editor'));

drop policy if exists "imagenes: modificar con rol" on storage.objects;
create policy "imagenes: modificar con rol" on storage.objects
  for update to authenticated
  using (bucket_id = 'imagenes' and (select public.mi_rol()) in ('admin', 'editor'));

drop policy if exists "imagenes: borrar con rol" on storage.objects;
create policy "imagenes: borrar con rol" on storage.objects
  for delete to authenticated
  using (bucket_id = 'imagenes' and (select public.mi_rol()) in ('admin', 'editor'));

-- 5) Contenido inicial (copia del datos.json actual) ---------------------
insert into public.sitio (id, datos) values (1, $json$
{
  "tienda": {
    "nombre": "Magia de Sabores",
    "firma": "by Raquel Monserratt",
    "logo": "img/logo.jpg",
    "whatsapp": "56984156983",
    "saludo": "¡Hola Magia de Sabores! 👋",
    "ciudad": "Chile",
    "direccionMapa": "",
    "instagram": "",
    "facebook": "",
    "tiktok": "",
    "email": "",
    "horario": "Lunes a sábado: 9:00 a 20:00",
    "horaApertura": "09:00",
    "horaCierre": "20:00",
    "dias": [1, 2, 3, 4, 5, 6],
    "anticipacionDias": 3,
    "anticipacion": "Haz tu pedido con al menos 3 días de anticipación.",
    "entrega": "Retiro coordinado o delivery (costo según la comuna).",
    "notaPagos": "Al confirmar tu pedido por WhatsApp te enviamos los datos para pagar. Para tortas personalizadas se solicita un abono para reservar la fecha.",
    "descripcionPie": "Repostería artesanal hecha con amor, para que cada celebración tenga su toque de magia."
  },
  "tema": {
    "primario": "#e2187a",
    "oscuro": "#1c0d17",
    "acento": "#ffc94d",
    "fondo": "#fff7fb"
  },
  "secciones": {
    "personalizada": true,
    "nosotros": true,
    "testimonios": true,
    "faq": true,
    "anilloLogo": true
  },
  "banner": {
    "etiqueta": "Repostería artesanal · Chile",
    "titulo": "Endulzamos tus",
    "tituloScript": "momentos mágicos",
    "subtitulo": "Tortas, cupcakes y postres hechos a mano, con ingredientes de calidad y mucho cariño. Elige, arma tu pedido y envíalo por WhatsApp en un minuto.",
    "botonPrincipal": "Ver catálogo",
    "botonSecundario": "Diseña tu torta",
    "fondos": [],
    "stats": [
      { "n": "100%", "t": "Hecho a mano" },
      { "n": "A tu gusto", "t": "Tortas personalizadas" },
      { "n": "Delivery", "t": "Según comuna" }
    ]
  },
  "marquesina": ["Tortas", "Cupcakes", "Postres", "Mesas dulces", "Cumpleaños", "Matrimonios", "Baby shower"],
  "pagos": [
    { "icono": "🏦", "nombre": "Transferencia", "detalle": "Bancos chilenos" },
    { "icono": "💵", "nombre": "Efectivo", "detalle": "Al retirar o recibir" },
    { "icono": "💳", "nombre": "Débito / Crédito", "detalle": "Consultar disponibilidad" }
  ],
  "productos": [
    {
      "id": "p1",
      "nombre": "Torta Tres Leches",
      "categoria": "Clásicas",
      "descripcion": "Bizcocho esponjoso bañado en tres leches, cubierto de crema chantilly y un toque de canela.",
      "disponible": true,
      "destacado": true,
      "tamanos": [
        { "nombre": "15 personas", "precio": 0 },
        { "nombre": "20 personas", "precio": 0 },
        { "nombre": "30 personas", "precio": 0 }
      ],
      "imagenes": [],
      "colores": ["#fff1d6", "#ffffff", "#e2187a"]
    },
    {
      "id": "p2",
      "nombre": "Torta Mil Hojas Manjar",
      "categoria": "Clásicas",
      "descripcion": "Capas crujientes de hoja rellenas con abundante manjar y nueces. La favorita de siempre.",
      "disponible": true,
      "destacado": false,
      "tamanos": [
        { "nombre": "15 personas", "precio": 0 },
        { "nombre": "20 personas", "precio": 0 },
        { "nombre": "30 personas", "precio": 0 }
      ],
      "imagenes": [],
      "colores": ["#e8c08a", "#8a4b1a", "#fff3df"]
    },
    {
      "id": "p3",
      "nombre": "Torta Selva Negra",
      "categoria": "Clásicas",
      "descripcion": "Bizcocho de chocolate, crema, guindas y virutas de chocolate.",
      "disponible": true,
      "destacado": false,
      "tamanos": [
        { "nombre": "15 personas", "precio": 0 },
        { "nombre": "20 personas", "precio": 0 }
      ],
      "imagenes": [],
      "colores": ["#3d1f1a", "#fff8f1", "#c0143c"]
    },
    {
      "id": "p4",
      "nombre": "Torta Personalizada",
      "categoria": "Especiales",
      "descripcion": "Diseñada a tu medida: temática, colores, sabores y mensaje. Ideal para cumpleaños, bautizos y baby showers.",
      "disponible": true,
      "destacado": true,
      "tamanos": [
        { "nombre": "15 personas", "precio": 0 },
        { "nombre": "25 personas", "precio": 0 },
        { "nombre": "40 personas", "precio": 0 }
      ],
      "imagenes": [],
      "colores": ["#f9c6dc", "#ffffff", "#e2187a"]
    },
    {
      "id": "p5",
      "nombre": "Cupcakes decorados",
      "categoria": "Dulces",
      "descripcion": "Esponjosos y decorados con frosting a elección. Perfectos para regalar o para tu mesa dulce.",
      "disponible": true,
      "destacado": false,
      "tamanos": [
        { "nombre": "Caja de 6", "precio": 0 },
        { "nombre": "Caja de 12", "precio": 0 }
      ],
      "imagenes": [],
      "colores": ["#c9a27a", "#ffd1e3", "#ffc94d"]
    },
    {
      "id": "p6",
      "nombre": "Pie de Limón",
      "categoria": "Postres",
      "descripcion": "Masa crocante, crema de limón suave y merengue tostado.",
      "disponible": true,
      "destacado": false,
      "tamanos": [
        { "nombre": "Mediano", "precio": 0 },
        { "nombre": "Grande", "precio": 0 }
      ],
      "imagenes": [],
      "colores": ["#fff6c7", "#ffffff", "#f5d33d"]
    },
    {
      "id": "p7",
      "nombre": "Mesa dulce para eventos",
      "categoria": "Eventos",
      "descripcion": "Shots, alfajores, cupcakes y mini postres armados según tu celebración. Cotiza según cantidad de invitados.",
      "disponible": true,
      "destacado": false,
      "tamanos": [
        { "nombre": "Cotizar", "precio": 0 }
      ],
      "imagenes": [],
      "colores": ["#ffe0ee", "#ffffff", "#9b5de5"]
    }
  ],
  "personalizada": {
    "ocasiones": ["Cumpleaños", "Matrimonio", "Baby shower", "Bautizo", "Aniversario", "Otra"],
    "sabores": ["Vainilla", "Chocolate", "Tres leches", "Red velvet", "Zanahoria"],
    "rellenos": ["Manjar", "Crema pastelera", "Frutilla", "Mousse de chocolate", "Frambuesa"],
    "coberturas": ["Crema chantilly", "Buttercream", "Fondant", "Ganache de chocolate"]
  },
  "nosotros": {
    "titulo": "Cada torta, una pequeña obra de magia",
    "texto": "Soy Raquel y en Magia de Sabores horneo cada pedido como si fuera para mi propia familia. Uso ingredientes de calidad, recetas probadas y muchísimo cariño para que tu celebración tenga ese sabor que se recuerda.\n\nCuéntame tu idea y la hacemos realidad juntas.",
    "foto": ""
  },
  "testimonios": [],
  "faq": [
    { "p": "¿Con cuánta anticipación debo pedir?", "r": "Idealmente con 3 días o más. Para tortas personalizadas y mesas dulces, mientras antes mejor para reservar tu fecha." },
    { "p": "¿Hacen delivery?", "r": "Sí, el costo depende de la comuna. Te lo confirmamos por WhatsApp al tomar tu pedido." },
    { "p": "¿Cómo pago?", "r": "Por transferencia o en efectivo. Para tortas personalizadas se pide un abono para reservar la fecha." }
  ]
}
$json$::jsonb)
on conflict (id) do nothing;

-- =====================================================================
--  6) PRIMER ADMINISTRADOR  (hazlo DESPUÉS de crear tu usuario en
--     Authentication → Users → Add user). Cambia el correo y ejecuta
--     solo estas líneas:
--
--  insert into public.perfiles (id, email, nombre, rol)
--  select id, email, 'Administrador', 'admin'
--  from auth.users where email = 'TU_CORREO@ejemplo.com'
--  on conflict (id) do update set rol = 'admin';
-- =====================================================================
