# LATAM ESPORTS — plataforma web

## Páginas
Inicio, LE, Torneos, Jugadores, Equipos, Rankings, Noticias, Comunidad, Nosotros, Contacto, Perfil, Centro de mando y Privacidad.

## Funciones del cliente web
- Supabase Auth: registro, inicio, sesión y recuperación de contraseña.
- Perfil: apodo, país, biografía, juegos, URL de avatar y controles de visibilidad.
- Directorio mediante vista public_profiles.
- Crear equipos, invitar/aceptar integrantes (la invitación por búsqueda todavía requiere completar UI).
- Ver torneos públicos y solicitar inscripción de equipo.
- Noticias y ranking por puntos cargados en player_stats.
- Panel con verificación de admin_users, creación de torneos/noticias y consulta de inscripciones/intereses.
- Formulario de interés comunitario.

## Activación
Ejecutar supabase-schema.sql en Supabase SQL Editor y asignar manualmente el primer owner. El código estático no puede crear de forma segura al primer administrador.

## Pendiente antes del lanzamiento
- Ejecutar y validar la migración en Supabase real; revisar políticas heredadas.
- Completar flujos administrativos de aprobación, resultados, calendario y puntuaciones.
- Completar invitaciones por búsqueda y gestión de plantilla/capitanes.
- Configurar almacenamiento de avatares (el perfil admite URL externa por ahora).
- Completar legalmente política de datos y datos del responsable.
- Configurar y probar confirmación de correo, recuperación y redirect URLs.
- Probar permisos RLS con cuentas separadas. No anunciar torneos sin reglas/autorizaciones confirmadas.
