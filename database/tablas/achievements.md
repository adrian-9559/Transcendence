# `achievements` — catálogo de logros

La lista única de logros del juego: código, textos, umbrales por nivel
y la métrica que los alimenta. Nace de las migraciones (`0001` crea
la tabla y siembra ACH-001…009; `0005` añade los de carrera
ACH-010…013; `0006` recalibra ACH-006/007 a contactos de carrera).
Definición Drizzle: `backend/src/database/schema.ts`.

## Columnas

| Columna | Tipo | Nulo | Defecto | Notas |
| --- | --- | --- | --- | --- |
| `code` | text | no (PK) | — | Estable (`ACH-001`…): es la llave de todo el sistema. |
| `title` | text | no | — | Título visible (español en BD; la web lo sustituye por idioma vía diccionario en frontend). |
| `description` | text | no | — | Texto del reto y umbrales en prosa. |
| `tiers` | jsonb | no | — | Array de umbrales ascendente, p. ej. `[1,5,15]` (niveles I/II/III). |
| `unit` | text | no | `''` | Unidad de pintura (`PTS`, `KM`, `U/S`, `RACES`…). |
| `scope` | text | no | — | `global` (acumula en todas las partidas/carreras) o `match` (mejor partida individual). CHECK `achievements_scope_check`. |
| `mode` | text | sí | null | `landing`/`race` cuando el logro es de un modo. CHECK `achievements_mode_check`. |
| `metric` | text | no | — | Nombre del campo que alimenta el valor (`maxSpeed`, `raceWins`, `raceHits`…). No es FK: lo interpreta el servicio. |
| `active` | boolean | no | `true` | Solo las filas activas entran en el motor y en la lista. |
| `created_at` | timestamptz | no | `now()` | |

## Claves y restricciones

- PK `code`.
- `achievements_global_mode_check`: un logro `global` **no** puede
  tener `mode` (la mejor partida no existe en ámbito global).

## RLS

Activada con `achievements_select_all` (`USING (true)`): el catálogo
es legible por cualquier usuario autenticado (y por `service_role`).
Sin políticas de escritura para `authenticated`: el catálogo solo lo
tocan las migraciones/semillas (y, en producción, SQL manual con
`service_role`).

## Quién la lee y la escribe

| Operación | Dónde |
| --- | --- |
| Semilla (migraciones idempotentes `ON CONFLICT DO NOTHING`) | `backend/drizzle/0001`, `0005`, `0006` |
| Listar catálogo + progreso | `backend/src/achievements/achievements.service.ts` (`GET /api/achievements`) |
| Evaluar desbloqueos | mismo servicio: `recordMatch` (partidas) y `recordRaceProgress` (carreras) |
| Copia de respaldo en frontend | `frontend/src/data/achievements.ts` (solo si la ruta no responde; manda la BD) |

## Flujos

- [Partidas, logros y ranking](../flujos/partidas-logros-ranking.md)
- [Carrera](../flujos/carrera.md)

## Gotchas

- Cambiar un umbral es cambiar **la fila de esta tabla** (y su espejo
  en la copia del frontend); el código recompensa con `tiers`
  dinámicos, sin desplegar.
- Un `metric` desconocido simplemente no alimenta nada: el motor
  ignora métricas que nadie produce.
- Borrar una fila cascada a `achievement_progress` (FK en cascada):
  desactivar con `active=false` conserva el progreso.
