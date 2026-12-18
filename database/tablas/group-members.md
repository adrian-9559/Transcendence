# `group_members` — miembros de un grupo

Tabla de unión grupo↔usuario con la fecha de alta. Es la fuente de
verdad de «quién está en este grupo» para RLS y para el chat.
Definición: `backend/src/database/schema.ts` (`groupMembers`),
baseline `0000`.

## Columnas

| Columna | Tipo | Nulo | Defecto | Notas |
| --- | --- | --- | --- | --- |
| `group_id` | uuid | no (PK) | — | FK a `groups(id)` `ON DELETE CASCADE` (declarada también en Drizzle). |
| `user_id` | uuid | no (PK) | — | FK a `auth.users(id)` `ON DELETE CASCADE` (solo SQL). |
| `joined_at` | timestamptz | no | `now()` | Alta en el grupo. |

## Claves y restricciones

- PK compuesta `(group_id, user_id)`: un usuario no entra dos veces.
- Sin más CHECKs.

## RLS

Una sola política, y es estrecha: `SELECT` solo de **tus propias**
filas (`user_id = auth.uid()`). Ver la lista completa de miembros de
un grupo no pasa por la RLS de usuario sino por el backend con
`service_role` cuando lo necesita (historial del grupo, entregas).

## Quién la lee y la escribe

- `backend/src/groups/groups.repository.ts`: alta del creador al
  crear el grupo, altas/bajas de miembros, listado.
- `backend/src/chat/`: permiso de lectura/envío en grupos (además de
  la RLS, el servicio comprueba membresía).
- Cascadas: borrar el grupo o la cuenta elimina las filas.

## Flujos

- [Chat y amistades](../flujos/chat-y-amistades.md)

## Gotchas

- La RLS de `SELECT` solo devuelve tus filas: un cliente que liste
  miembros por su cuenta vería solo a sí mismo. La lista completa la
  sirve el backend.
- Abandonar un grupo = borrar tu fila; el historial sigue para el
  resto.
