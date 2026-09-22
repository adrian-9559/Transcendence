# database/ — carpeta simple (no es submódulo)

La base de datos de Transcendence es **Supabase gestionado**
(proyecto `trascendence`, Postgres 17), no un Postgres local.
Por eso esta carpeta no contiene un schema activo: vive en el repo padre
para documentar y versionar lo relacionado con datos.

## Estado actual

- Proyecto Supabase `trascendence` creado y conectado desde el backend
  (ver `backend/docs/USO.md` §5: `SupabaseService`, env vars, `GET /health`).
- Aún **sin tablas**: el schema llegará en su propia rama con migraciones
  y políticas RLS desde el primer día.

## Cómo evolucionará

- Tablas y RLS se gestionan en Supabase (Dashboard o migraciones
  `supabase db`), no con un `init.sql` local.
- `init.sql` queda como placeholder solo por si algún día se añade un
  Postgres local para desarrollo; hoy no se usa.
- Nunca guardes credenciales aquí: las keys viven en el `.env` del backend
  (ignorado por git) y se documentan en `backend/.env.example`.
