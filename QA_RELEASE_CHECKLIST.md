# LATAM ESPORTS — checklist de liberación

Este checklist se debe completar antes de fusionar la rama de profesionalización a `main`. El workflow de GitHub valida sintaxis y rutas; no sustituye pruebas de navegador ni pruebas de permisos reales.

## 1. Preparación y respaldo
- [ ] Confirmar respaldo/exportación de Supabase y plan de recuperación.
- [ ] Revisar que la rama de lanzamiento no haya modificado `main`.
- [ ] Confirmar que la migración social está versionada y que se aplicará una sola vez.
- [ ] Confirmar que la clave del navegador es publishable y que no existe service_role/secret key en archivos públicos.

## 2. Cuentas y perfiles
- [ ] Visitante puede ver solo el directorio público y la comunidad de lectura.
- [ ] Visitante no puede publicar mensajes, enviar solicitudes ni abrir conversaciones privadas.
- [ ] Registro, inicio, cierre y recuperación de contraseña.
- [ ] Sesión persistente al navegar entre páginas.
- [ ] Edición de gamer tag, biografía, juegos, país, plataforma y enlaces.
- [ ] Subida de avatar y portada; validar tipo, tamaño, ruta y permisos de Storage.
- [x] Nuevos perfiles privados por defecto; preferencias de visibilidad editables y país vacío por defecto.
- [x] El directorio público excluye perfiles privados o que ocultan su gamer tag; país, juegos/plataforma y estadísticas respetan sus controles.
- [x] Prueba transaccional reversible: perfil privado desaparece del directorio y campos desactivados no se exponen; cambios de prueba revertidos.
- [x] Bucket de avatares/portadas configurado como privado; la lectura pública requiere que el perfil esté en el directorio autorizado y se entregan URLs firmadas.
- [ ] Probar subida propia, visualización pública autorizada y rechazo de lectura de imágenes de perfiles privados con cuentas separadas.
- [ ] Probar registro y cada preferencia de privacidad desde una segunda cuenta real.
- [ ] Confirmar desde una sesión visitante que correo, UUID, ID de juego y otros detalles privados no aparecen.

## 3. Equipos
- [ ] Crear equipo y validar cooldown.
- [ ] Editar nombre, descripción, identidad visual, redes y reclutamiento como creador/capitán.
- [ ] Enviar, aceptar y rechazar invitaciones.
- [ ] Salir o disolver equipo y validar el periodo de espera.
- [ ] Confirmar que un jugador no puede estar activo en dos equipos a la vez.
- [ ] Confirmar que un usuario ajeno no puede editar ni eliminar el equipo.

## 4. Amistades y mensajes
- [ ] Buscar jugador por gamer tag.
- [ ] Enviar, aceptar, rechazar y cancelar solicitudes.
- [ ] No permitir auto-solicitudes, duplicados ni solicitudes entre usuarios bloqueados.
- [ ] Eliminar amistad y bloquear/desbloquear usuario.
- [ ] Abrir conversación solo con amistad aceptada.
- [ ] Confirmar mensajes en tiempo real y que un tercero no pueda leer ni enviar mensajes.
- [ ] Confirmar notificaciones de solicitud, aceptación y mensaje.
- [ ] Confirmar que bloquear impide seguir leyendo/enviando mensajes privados.

## 5. Torneos y resultados
- [ ] Crear torneo en borrador y publicarlo con reglas, fecha, formato y cupo.
- [ ] Un capitán puede inscribir solo un equipo que administra.
- [ ] Cerrar inscripciones y confirmar que el servidor rechaza nuevas solicitudes.
- [ ] Confirmar que el cupo máximo no puede superarse con solicitudes simultáneas.
- [ ] Aprobar/rechazar inscripción y notificar al capitán.
- [ ] Programar partidos solo con equipos aprobados en ese torneo.
- [ ] Registrar marcador, rechazar puntajes negativos y ganador inconsistente.
- [ ] Confirmar que empate no tiene ganador.
- [ ] Confirmar historial de cambios de resultado y notificaciones a capitanes.

## 6. Moderación y roles
- [ ] Jugador puede reportar otro perfil; no puede reportarse a sí mismo ni duplicar reportes abiertos en 24 horas.
- [ ] Moderador puede revisar y cerrar reportes, pero no administrar perfiles privados, equipos o torneos.
- [ ] Operador de torneo puede gestionar torneos/resultados, pero no resolver reportes.
- [ ] Admin/owner puede realizar tareas de administración.
- [ ] Cada resolución de reporte deja registro de auditoría.
- [ ] Verificar RLS con cuentas reales y pruebas negativas (intentos no autorizados).

## 7. Interfaz y compatibilidad
- [ ] Revisar Inicio, Torneos, Jugadores, Equipos, Rankings, Noticias y Comunidad en móvil y escritorio.
- [ ] Revisar menú móvil, navegación interna, botones, formularios y estados vacíos.
- [ ] Verificar carga y visualización de imágenes externas/Storage.
- [ ] Revisar contraste, foco de teclado, etiquetas accesibles y mensajes de error.
- [ ] Confirmar favicon, títulos, metadatos, sitemap y enlaces legales.

## 8. Requisitos externos antes de abrir al público
- [x] Registrar los datos públicos autorizados: LATAM ESPORTS, latamesports5@gmail.com, Colombia; edad mínima de 16 años para cuentas y torneos.
- [x] Identificar al responsable declarado del tratamiento: Andrés Mauricio Rincón Cárdenas, persona natural (autorización expresa para publicación recibida).
- [ ] Revisar jurídicamente política de privacidad, condiciones y reglamentos.
- [x] Definir edad mínima anunciada de 16 años para cuentas y torneos.
- [ ] Validar el procedimiento de autorización y consentimiento aplicable a participantes de 16 y 17 años.
- [x] Registrar la limitación de protección de contraseñas filtradas: proyecto en plan Free; la función requiere Pro o superior. No actualizar plan ni generar gastos sin autorización.
- [ ] Confirmar autorizaciones de publishers cuando una actividad las requiera; no insinuar afiliación oficial sin documento verificable.
- [ ] Definir proceso de reclamación/apelación y soporte.

## 9. Publicación única
- [x] Migración Supabase aplicada y verificada: tablas, triggers, permisos y políticas; auditoría con cero FK sin índice, cero solapamientos de políticas y cero funciones trigger expuestas.
- [x] CI de GitHub aprobado en el commit `a922b7774065f0c528bd2719831dbeef3cf01fba`; cualquier cambio posterior vuelve a ejecutar el workflow.
- [ ] Pruebas manuales de todos los roles aprobadas.
- [ ] Revisión final del diff y confirmación de que no se sobrescribieron sistemas previos.
- [ ] Fusionar una sola vez a `main`.
- [ ] Confirmar GitHub Pages en estado `success`.
- [ ] Prueba de humo en la web pública y revisión de errores de consola/red.

**No fusionar mientras quede algún punto crítico sin completar.**
