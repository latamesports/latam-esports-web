# LATAM ESPORTS — Plan de profesionalización

Este documento define la evolución de la plataforma existente. No se deben duplicar funciones ya construidas ni marcar una etapa como terminada solo porque exista su interfaz.

## Principios de producto
- Organización independiente; no afirmar alianzas ni autorizaciones de publishers sin aprobación verificable.
- Seguridad por defecto: RLS, mínimo privilegio, validación en servidor y protección de datos personales.
- Cada acción importante debe persistirse y dejar trazabilidad.
- Diseño adaptable a móvil, accesible, consistente y sin controles decorativos que no funcionen.
- Los resultados competitivos deben ser verificables y tener historial de cambios.

## Estado base ya existente
- Autenticación de Supabase y perfil gamer personalizable.
- Directorio público de jugadores con campos de visibilidad.
- Equipos públicos, invitaciones, gestión del creador y espera de siete días.
- Chat público con lectura pública y escritura autenticada.
- Torneos, solicitudes de inscripción, partidos, resultados, noticias y rankings.
- Centro de mando con acceso restringido a cuentas registradas como administradores.

## Etapa 0 — Integridad y seguridad (preparación en rama; pendiente de aplicar y probar)
- Corregir restricciones y estados que impidan operaciones reales.
- Revisar todas las políticas RLS y permisos de tablas/vistas.
- Evitar que el frontend decida roles o resultados sin validación en base de datos.
- Registrar acciones administrativas relevantes.
- Probar flujos con cuenta visitante, jugador, capitán y administrador.
- Mantener migraciones SQL versionadas y reproducibles.
- Endurecimiento aplicado en producción: revocar ejecución RPC pública/autenticada de seis funciones que solo deben ejecutarse como triggers.

## Etapa 1 — Experiencia de jugador (interfaz y migración preparadas; pruebas reales pendientes)
- Solicitudes de amistad con aceptar, rechazar, cancelar, eliminar amistad y bloquear jugadores (implementación preparada; pruebas pendientes).
- Mensajes privados entre amistades aceptadas, con bloqueo y políticas de lectura (implementación preparada; pruebas pendientes).
- Centro de notificaciones con eventos de equipo, amistades, mensajes y torneos.
- Reportar jugadores y conductas; bandeja administrativa con registro de decisiones (implementación preparada; pruebas pendientes).
- Logros verificables y perfil competitivo con historial.
- Preferencias de privacidad y controles de cuenta claros.

## Etapa 2 — Operación competitiva (controles de base de datos preparados; pruebas de torneo pendientes)
- Fichas completas de torneos: fechas, formato, reglamento, cupos, requisitos y estado.
- Inscripción guiada; validación de elegibilidad y cupos en base de datos.
- Gestión de participantes, reservas y lista de espera.
- Calendario y cuadro de enfrentamientos.
- Reporte de resultados, evidencia y validación administrativa.
- Historial de cambios y clasificación calculada desde resultados validados.
- Publicación clara de reglas, sanciones, desempates y reclamaciones.

## Etapa 3 — Administración de la organización (permisos y cola de moderación preparados; asignación de roles y pruebas pendientes)
- Roles diferenciados: propietario, administrador, moderador y operador de torneo.
- Panel con métricas útiles y filtros, no solo contadores.
- Cola de reportes y decisiones de moderación auditables.
- Gestión de anuncios, noticias, torneos, equipos y cuentas.
- Registro de auditoría no editable por usuarios normales.
- Procedimientos de soporte, reclamaciones y apelaciones.

## Etapa 4 — Confianza y presencia institucional (páginas base preparadas; completar datos legales y canales reales)
- Términos de uso, reglamento general y política de privacidad completos.
- Identificación y canales reales del responsable del tratamiento de datos.
- Consentimientos y reglas de edad apropiados para cada competición.
- Identidad visual consistente, favicon, metadatos sociales y SEO técnico.
- Correo de dominio, canal formal de soporte y página de estado/avisos.
- Transparencia sobre independencia y ausencia de afiliación no autorizada.

## Etapa 5 — Preparación para producción (pendiente de pruebas integrales y publicación)
- Pruebas automatizadas de flujos críticos y pruebas manuales por rol.
- Revisión de seguridad, RLS, almacenamiento, sesiones y exposición de datos.
- Límites anti-spam, moderación y protección contra abuso.
- Copias de seguridad y procedimiento de recuperación.
- Rendimiento, accesibilidad, compatibilidad móvil y monitoreo.
- Checklist de lanzamiento firmado antes de anunciar apertura pública.

## Criterio de finalización
Una función solo se considera lista cuando tiene interfaz, lógica real, permisos correctos, estados de error y éxito, pruebas y documentación. Los requisitos legales, autorizaciones externas y verificaciones de identidad no se deben inventar ni simular.


## Trabajo preparado en la rama release/profesionalizacion-integral
- Sistema visual ampliado para escritorio y móvil; portada renovada, favicon, metadatos y página de condiciones de uso.
- Centro social: página Amigos, solicitudes, aceptar/rechazar/cancelar, lista de amistades, eliminar/bloquear/desbloquear y mensajes privados en tiempo real al abrir una conversación.
- Moderación: reportes de jugadores, cola administrativa y registro de decisiones.
- Permisos por rol: owner, admin, moderator y tournament_operator; el rol admin existente conserva permisos completos. Moderadores no pueden consultar perfiles privados ni datos de contacto de interesados.
- Optimización de base preparada y probada en transacción: 14 índices para claves foráneas faltantes, cero solapamientos de políticas permisivas y cero campos de políticas con auth.uid() sin inicialización por sentencia.
- Competición: cupos y estado de inscripción verificados en PostgreSQL, validación de equipos participantes, validación de marcadores, historial de resultados y notificaciones de eventos.
- Migración social/administrativa aplicada en producción y verificada: 9 tablas creadas, 8 triggers esperados, 14 índices FK iniciales y 12 índices adicionales; cero FK sin índice, cero grupos de políticas permisivas solapadas y cero funciones trigger expuestas a anon/authenticated.

## Seguridad observada en producción
- Los seis avisos de funciones trigger `SECURITY DEFINER` ejecutables por `anon`/`authenticated` desaparecieron después de aplicar `revoke_trigger_rpc_execution`.
- Supabase mantiene avisos sobre siete RPC SECURITY DEFINER intencionales para acciones sociales/reportes; sus funciones validan auth.uid(), pertenencia o permisos antes de actuar. También permanece el aviso de protección de contraseñas filtradas desactivada, función no disponible en el plan Free confirmado.

## Bloqueos previos al lanzamiento
- Ejecutar pruebas manuales con cuentas separadas: visitante, jugador, capitán, moderador, operador de torneo y administrador.
- Probar con cuentas separadas: visitante, jugador, capitán, moderador, operador de torneo y administrador.
- Registrar la limitación de protección de contraseñas filtradas del plan Free; no se hará upgrade ni gasto sin autorización.
- Completar y revisar jurídicamente los datos del responsable, privacidad, condiciones y reglas de cada torneo.
- Confirmar el canal de soporte, política de edad y proceso de apelación.
- Verificar GitHub Pages y los flujos reales desde navegador móvil y escritorio.
