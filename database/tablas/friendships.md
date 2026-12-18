# `friendships` — solicitudes y amistades

Una fila por relación dirigida solicitante→destinatario. La amistad
confirmada es la misma fila con `status='accepted'` (no hay tabla de
borrado lógico: quitar un amigo **borra la fila**). Definición:
`backend/src/database/schema.ts` (`friendships`), baseline `0000`.

## Columnas

| Columna | Tipo | Nulo | Defecto | Notas |
| --- | --- | --- | --- | --- |
| `requester_id` | uuid | no (PK) | — | Quien envía la solicitud. FK a `auth.users` (solo SQL). |
| `addressee_id` | uuid | no (PK) | — | Quien la recibe. FK a `auth.users` (solo SQL). |
| `status` | text | no | `'pending'` | `CHECK`: `pending` o `accepted`. |
| `created_at` | timestamptz | no | `now()` | Cuándo se pidió. |
| `updated_at` | timestamptz | no | `now()` | Lo pone el repositorio al aceptar. |

## Claves y restricciones

- PK compuesta `(requester_id, addressee_id)`.
- `friendships_check`: `requester_id <> addressee_id` (nada de
  auto-amistad).
- FKs a `auth.users(id)` `ON DELETE CASCADE` en la baseline SQL.
- Ojo: `(A,B)` y `(B,A)` son filas distintas para la PK; que no haya
  dos solicitudes cruzadas lo garantiza el servicio, no la BD.

## RLS

Las cuatro operaciones, siempre «estás implicado»:

- `SELECT`: eres solicitante o destinatario.
- `INSERT`: solo puedes crear solicitudes como solicitante.
- `UPDATE`: solo el destinatario (aceptar).
- `DELETE`: cualquiera de los dos (retirar/rehusar/quitar).

## Quién la lee y la escribe

- `backend/src/friends/friendships.repository.ts`: enviar, aceptar,
  rechazar/quitar y listar (pendientes y aceptadas).
- `backend/src/chat/`: la amistad aceptada es lo que habilita el DM
  (la conversación 1:1 lee esta tabla para el permiso).
- `backend/src/leaderboard/`: el ámbito «amigos» del ranking filtra
  por estas filas.
- Cascada al borrar una cuenta (ambas FKs).

## Flujos

- [Chat y amistades](../flujos/chat-y-amistades.md)

## Gotchas

- Rechazar una solicitud **borra** la fila (no existe estado
  `rejected`): tras un rechazo se puede volver a pedir.
- Sin fila `accepted` no hay DM: el chat lo comprueba además de la RLS.
