# `achievement_progress` — progreso por piloto

Una fila por (piloto, logro) con el valor acumulado/superado. Es la
única tabla que los dos motores de logros escriben: el de partidas
(`recordMatch`) y el de carreras (`recordRaceProgress`).
Definición: `backend/src/database/schema.ts`
(`achievementProgress`), creada en `0001`.

## Columnas

| Columna | Tipo | Nulo | Defecto | Notas |
| --- | --- | --- | --- | --- |
| `user_id` | uuid | no (PK) | — | FK a `auth.users(id)` en cascada (solo SQL). |
| `code` | text | no (PK) | — | FK a `achievements(code)` en cascada (declarada en Drizzle). |
| `value` | numeric | no | `0` | Valor actual: acumulado (`global`) o mejor marca (`match`). |
| `updated_at` | timestamptz | no | `now()` | Lo pone el repositorio en cada escritura. |

## Claves y restricciones

- PK compuesta `(user_id, code)`.
- Sin CHECKs propios: los invariantes viven en `achievements`
  (umbrales) y en el servicio (quién puede sumar qué).

## RLS y grants (migración `0001`)

- `SELECT`/`INSERT`/`UPDATE` solo sobre tus filas
  (`auth.uid() = user_id`); grant explícito a `authenticated` y
  `service_role` para SELECT/INSERT/UPDATE (sin DELETE).
- El backend escribe casi siempre con `withUserDb` (RLS activa); el
  camino de carrera usa incremento atómico en SQL
  (`value = value + delta` en el `ON CONFLICT`) para que dos fines
  solapados no se pisen el valor.

## Semántica del valor según el ámbito

| `scope` del logro | Qué significa `value` | Quién lo escribe |
| --- | --- | --- |
| `global` | Suma histórica (puntos totales, victorias, aterrizajes…) | `recordMatch` (suma recalculada) y `recordRaceProgress` (incremento atómico) |
| `match` | Mejor partida individual en ese modo | `recordMatch` (valor absoluto si supera el anterior) |

Las métricas de carrera (ACH-010…013 y los `raceHits` de ACH-006/007)
son todas `global` y solo las alimenta el árbitro de race al cerrar
cada sala; las de `POST /api/matches` no las producen.

## Quién la lee y la escribe

- `backend/src/achievements/achievements.repository.ts`:
  `findProgressForUser`, `upsertProgress` (absoluto, partidas) e
  `incrementProgress` (atómico, carreras).
- `backend/src/achievements/achievements.service.ts`: decide los
  niveles desbloqueados comparando `value` antes/después.
- `backend/src/auth/account.repository.ts`: entra en la cascada al
  borrar la cuenta.

## Flujos

- [Partidas, logros y ranking](../flujos/partidas-logros-ranking.md)
- [Carrera](../flujos/carrera.md)

## Gotchas

- No hay fila hasta el primer desbloqueo que suma: la ausencia de
  fila equivale a `value = 0`.
- Invitados no tienen filas: sin cuenta no hay `user_id` de Auth que
  referenciar (sus logros de carrera son locales del navegador).
