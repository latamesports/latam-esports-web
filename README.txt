LATAM ESPORTS — plataforma web

Páginas: Inicio, LE, Torneos, Jugadores, Equipos, Rankings, Noticias, Comunidad, Nosotros, Contacto, Perfil, Centro de mando, Amigos, Reglamento y Privacidad.

ACTIVACIÓN OBLIGATORIA:
1. Supabase > SQL Editor > ejecutar completo supabase-schema.sql.
2. La migración migrations/20261219_revoke_trigger_rpc_execution.sql ya se aplicó para cerrar seis funciones internas que estaban expuestas como RPC.
3. La migración migrations/20261219_social_graph_private_messaging.sql ya fue aplicada y verificada en producción. También se aplicaron migrations/20261219_social_fk_indexes_performance.sql y migrations/20261219_deny_client_access_to_admin_role_matrix.sql.
4. Authentication > URL Configuration: Site URL https://latamesports.github.io y añadir el dominio como Redirect URL.
5. Crear una cuenta propia en Perfil y copiar su UUID desde Authentication > Users.
6. En SQL Editor ejecutar: INSERT INTO public.admin_users(user_id,role) VALUES('UUID_DE_TU_CUENTA','owner') ON CONFLICT (user_id) DO UPDATE SET role=EXCLUDED.role;
7. Para asignar personal, insertar/actualizar su UUID en `admin_users` con uno de estos roles: `owner`, `admin`, `moderator` o `tournament_operator`. No compartir UUID ni credenciales.
8. Probar RLS con cuentas separadas de jugador, capitán, moderador, operador de torneo y administrador antes de abrir al público.

La clave publishable es pública por diseño; nunca publicar service_role/secret keys. El sitio no modifica la app móvil. La política de privacidad y las condiciones aún requieren completar la identidad pública del responsable del tratamiento y un canal de contacto verificable antes de abrir registros/torneos al público.


Lanzamiento integral en preparación: la rama release/profesionalizacion-integral contiene cambios de web aún no publicados. La base Supabase ya recibió las migraciones sociales y de seguridad. Faltan pruebas manuales con cuentas separadas, completar los datos legales de privacidad y confirmar GitHub Pages después de fusionar.
