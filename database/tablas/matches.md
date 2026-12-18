# `matches` — registro de partidas

Una fila por llamada a `POST /api/matches` (una partida jugada en
modo aterrizaje o carrera). Es la materia prima del perfil, del
historial y del ranking. Definición:
`backend/src/database/schema.ts` (`matches`); creada en `0001`,
ampliada con `fuel` (`0002`… índices) y `outcome` (`0004`).

## Columnas

| Columna | Tipo | Nulo | Defecto | Notas |
| --- | --- | --- | --- | --- |
| `id` | uuid | no (PK) | `gen_random_uuid()` | Lo devuelve el POST; la web lo usa para apuntar el outcome. |
| `user_id` | uuid | no | — | FK a `auth.users(id)` en cascada (solo SQL). |
| `mode` | text | no | — | `landing` o `race` (CHECK `matches_mode_check`). |
| `score` | numeric | no | `0` | Puntos de la partida. |
| `max_speed` / `avg_speed` | numeric | no | `0` | Velocidades medidas por el cliente. |
| `distance` | numeric | no | `0` | Distancia recorrida. |
| `terrain_tons` | numeric | no | `0` | Toneladas de terreno destruidas (cráteres). |
| `asteroids_destroyed` | integer | no | `0` | Asteroides rotos con el motor. |
| `player_hits` | integer | no | `0` | Golpes a jugadores (histórico; hoy manda `raceHits` de carrera). |
| `hit_all_players` | boolean | no | `false` | Si golpeó a todos los jugadores de la partida. |
| `time_ms` | numeric | no | `0` | Duración medida por el cliente (sin contar pausa). |
| `fuel` | numeric | no | `0` | Combustible restante tal como lo mide el cliente; alimenta la métrica `fuel` del ranking. |
| `outcome` | text | **sí** | null | `landed`/`hard`/`crash`. No viene en el POST: lo apunta la web después con `PATCH /api/matches/:id/outcome`. Null en partidas antiguas. |
| `created_at` | timestamptz | no | `now()` | Fecha de registro (el periodo del ranking filtra por aquí). |

## Claves, índices y restricciones

- PK `id`.
- CHECKs: `matches_mode_check`, `matches_outcome_check` (null o los
  tres valores).
- Índices: `matches_user_id_idx` (historial por piloto),
  `matches_created_at_idx` (ranking por periodo).

## RLS y grants (`0001`)

- `SELECT`/`INSERT` propios (`auth.uid() = user_id`), grants
  `SELECT, INSERT` a `authenticated`.
- **Sin UPDATE explícito para el rol usuario**: el `PATCH` de outcome
  se aplica con `service_role` (`withAdminDb`) desde el servicio de
  partidas, que además valida propiedad antes de tocar la fila.

## Quién la lee y la escribe

| Operación | Dónde |
| --- | --- |
| Insertar partida + evaluar logros/nivel | `backend/src/matches/matches.service.ts` (`recordMatch`, con `withUserDb`) |
| Apuntar outcome | mismo servicio (`withAdminDb`), tras el `PATCH` de la web |
| Historial del perfil | `GET /api/matches` (propias, paginado) |
| Agregados del ranking | `backend/src/leaderboard/` (sumas/máximas por piloto, modo y periodo) |
| Borrado | cascada desde `auth.users` |

## Flujos

- [Partidas, logros y ranking](../flujos/partidas-logros-ranking.md)
- [Carrera](../flujos/carrera.md) (las carreras **no** crean filas
  aquí: su resultado vive en `achievement_progress` vía el árbitro;
  `matches` es el registro del juego Unity por partida)

## Gotchas

- Los valores son **declarados por el cliente** (el servidor valida
  forma y rangos, no puede auditar la física): el ranking es de
  honor, no anti-cheat.
- `outcome` puede quedar nulo para siempre si la web nunca lo apunta
  (cierre de pestaña): no es error, es histórico.
