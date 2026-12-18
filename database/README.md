# database/ — datos del proyecto: tablas, flujos y entornos

Esta carpeta es del repo padre: aquí vive lo que no pertenece a un solo
hijo — el `init.sql` del Postgres local de Docker y esta documentación
de datos. El esquema y las migraciones viven en el backend
(`backend/src/database/schema.ts` + `backend/drizzle/`); la base de
datos de producción es **Supabase gestionado** (proyecto
`trascendence`, Postgres 17).

## Mapa de tablas

Una ficha por tabla (columnas, claves, RLS, quién escribe y gotchas):

| Tabla | Ficha | Qué guarda |
| --- | --- | --- |
| `profiles` | [profiles](tablas/profiles.md) | Piloto visible: nombre, tema, avatar, nivel. |
| `friendships` | [friendships](tablas/friendships.md) | Solicitudes y amistades aceptadas. |
| `groups` | [groups](tablas/groups.md) | Cabecera de los grupos de chat. |
| `group_members` | [group-members](tablas/group-members.md) | Membresías (quién está en cada grupo). |
| `messages` | [messages](tablas/messages.md) | Historial de chat 1:1 y de grupo. |
| `achievements` | [achievements](tablas/achievements.md) | Catálogo de logros (fuente única de umbrales). |
| `achievement_progress` | [achievement-progress](tablas/achievement-progress.md) | Valor por piloto y logro. |
| `matches` | [matches](tablas/matches.md) | Una fila por partida registrada. |

Fuera del esquema Drizzle pero parte del sistema:

- **`auth.users`** (Supabase): identidad real; todo `user_id` cuelga de
  ahí. Las FK hacia ella viven solo en SQL (ver Reglas).
- **Bucket `avatars`** (Supabase Storage): fotos de perfil; en
  `profiles` solo se guarda la ruta del objeto.
- **Estado en memoria** (sin tabla): salas/cola/revancha de carrera,
  presencia de chat y de cola — se pierde al reiniciar el proceso.

## Flujos entre tablas

- [Auth y perfil](flujos/auth-y-perfil.md) — alta de cuenta → fila de
  perfil perezosa, foto, nivel solo-servidor y borrado en cascada.
- [Partidas → logros → ranking](flujos/partidas-logros-ranking.md) —
  `POST /api/matches` alimenta progreso, nivel y agregados públicos.
- [Carrera y logros ACH-010…013](flujos/carrera.md) — la carrera no
  toca tablas hasta el fin, y solo escribe progreso.
- [Chat y amistades](flujos/chat-y-amistades.md) — solicitud →
  amistad → DM; grupos, membresías e historial.

## Entornos

| Entorno | Base de datos | Cómo se aplica el esquema |
| --- | --- | --- |
| Producción | Supabase Cloud (Postgres 17) | Migraciones Drizzle a mano o `npm run db:migrate` en `backend/`; en Render `DB_SYNC=false` solo avisa de pendientes. |
| Local con Docker | Postgres 17 en contenedor (volumen `pgdata`) | `init.sql` crea el andamiaje `auth` al inicializar el volumen; el backend aplica migraciones al arrancar (`DB_SYNC=true`). Si tu volumen es anterior al stub: `make fclean`. |
| Local sin Docker | La misma de producción vía pooler (`SUPABASE_DB_URL`) | Nada que montar; el backend `start:dev` conecta directo. |

## Migraciones (qué hizo cada una)

| Migración | Qué contiene |
| --- | --- |
| `0000_baseline` | profiles, friendships, groups, group_members, messages + FKs a `auth.users`, índices de conversación/grupo, RLS + políticas de las cinco. |
| `0001` | achievements, achievement_progress, matches (+RLS/grants) y semilla ACH-001…009. |
| `0002` | `profiles.name`, `avatar_color`, `avatar_url`, `level` y sus CHECKs. |
| `0003` | `matches.fuel` e índices `matches_user_id_idx` / `matches_created_at_idx`. |
| `0004` | `matches.outcome` + CHECK `matches_outcome_check`. |
| `0005` | Semilla ACH-010…013 (carrera). |
| `0006` | ACH-006/007 pasan a `raceHits` (contactos en carrera) con umbrales nuevos. |

Todas son idempotentes a propósito (`IF NOT EXISTS`, `DROP POLICY
IF EXISTS`, `ON CONFLICT DO NOTHING`): repetir una aplicación a medias
no rompe nada.

## Reglas que conviene no perder

- **Las FK a `auth.users` solo viven en SQL**, no en Drizzle: si
  Drizzle conociera el schema `auth`, intentaría gestionar la tabla
  real de Supabase. Al añadir una tabla nueva con dueño, replica el
  patrón (FK en una migración `DO $$ … IF NOT EXISTS`).
- **CHECKs con nombre explícito** y gemelos en `schema.ts`
  (`THEMES`, `AVATAR_SHAPES`, …): sin nombre, Postgres los autogenera
  y una BD nueva y la de producción divergen.
- **RLS siempre activada** en tablas del producto; el backend trabaja
  con `withUserDb` (rol `authenticated`, RLS manda) y reserva
  `withAdminDb` (`service_role`) para lo que la RLS no expresa
  (outcome de partidas, borrado de cuenta, lecturas cruzadas).
- **El catálogo de logros manda desde la BD**: `archievements` se
  siembra por migración; la copia del frontend es solo respaldo.
  Cambiar un umbral = UPDATE de la fila (y su espejo en la copia).
- Añadir una tabla = schema Drizzle + migración idempotente +
  RLS/grants + su ficha en `tablas/` y enlace en este índice.

## Qué NO hay aquí

- **Credenciales**: viven en los `.env` de cada repo/entorno y se
  documentan en `backend/docs/ENV.md` (backend) y en el README del
  frontend (variables `NEXT_PUBLIC_*`, `SESSION_SECRET`). Nunca un
  secreto en esta carpeta.
- **Un schema alternativo**: el bueno es el de Drizzle en el backend;
  `init.sql` no define tablas del producto, solo el stub `auth`
  local (roles, `auth.users`, `auth.uid()` desde los GUC de
  `withRls()`, privilegios por defecto y trigger genérico de grants).

## Referencias

- Esquema, migraciones y RLS en detalle: `backend/docs/ORM.md`.
- Conexión, variables y modos de acceso: `backend/docs/SUPABASE.md`
  y `backend/docs/ENV.md`.
- Catálogo de logros y recalibración: `frontend/docs/LOGROS.md`.
- Arranque Docker completo: el `README.md` de la raíz (`make`).
