# database/ — carpeta simple (no es submódulo)

Aquí vive lo relacionado con datos que no pertenece a ningún hijo: el
`init.sql` del Postgres local de Docker. El esquema y las migraciones
viven en el backend (`backend/src/database/schema.ts` +
`backend/drizzle/`); la base de datos de producción es **Supabase
gestionado** (proyecto `trascendence`, Postgres 17).

## Estado actual

- **Producción**: Supabase Cloud. Tablas (`profiles`, `matches`,
  `achievements`, `achievement_progress`, chat, grupos…), RLS por
  `auth.uid()` y Auth gestionados allí. Las migraciones Drizzle
  (`0000`–`0005`) se aplican contra esa base (en Render, `DB_SYNC=false`
  solo informa de las pendientes: se aplican a mano o con
  `npm run db:migrate` en `backend/`).
- **Local con Docker** (`make` en la raíz): Postgres 17 en contenedor
  con volumen `pgdata`. Al arrancar el backend, `DB_SYNC=true` aplica
  las mismas migraciones. Como un Postgres vainilla no tiene el esquema
  `auth` de Supabase (las migraciones crean FKs a `auth.users`, políticas
  con `auth.uid()` y grants a `authenticated`/`service_role`), el
  servicio monta [`init.sql`](init.sql) en
  `/docker-entrypoint-initdb.d/`: crea roles, `auth.users`, `auth.uid()`
  leyendo los GUC de `withRls()`, privilegios por defecto y un trigger
  que crea la fila de usuario al insertar en tablas públicas. **Solo
  corre al inicializar un volumen nuevo**; si el tuyo es anterior al
  stub, recrea con `make fclean`.
- **Local sin Docker**: el backend de desarrollo apunta a la BD de
  Supabase vía `SUPABASE_DB_URL` (pooler), así que no hace falta nada
  de esta carpeta.

## Qué NO hay aquí

- **Credenciales**: las keys viven en los `.env` de cada repo/entorno
  (ignorados por git) y se documentan en `backend/.env.example`. Nunca
  guardes un secreto en esta carpeta.
- **Un schema alternativo**: el esquema bueno es el de Drizzle en el
  backend; `init.sql` no define tablas del producto, solo el andamiaje
  `auth` para que las migraciones de Supabase apliquen en local.

## Referencias

- Esquema, migraciones y RLS: `backend/docs/ORM.md`.
- Conexión y variables: `backend/docs/SUPABASE.md`.
- Catálogo de logros (tabla `achievements` + semilla): `frontend/docs/LOGROS.md`.
- Arranque Docker completo: el `README.md` de la raíz (`make`).
