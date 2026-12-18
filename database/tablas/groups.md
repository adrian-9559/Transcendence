# `groups` — grupos de chat

Cabecera de un grupo de conversación. Los miembros viven en
[`group_members`](group-members.md) y los mensajes en
[`messages`](messages.md). Definición:
`backend/src/database/schema.ts` (`groups`), baseline `0000`.

## Columnas

| Columna | Tipo | Nulo | Defecto | Notas |
| --- | --- | --- | --- | --- |
| `id` | uuid | no (PK) | `gen_random_uuid()` | |
| `name` | text | no | — | 1–50 caracteres (`groups_name_check`). |
| `created_by` | uuid | sí | null | Creador. FK a `auth.users(id)` **solo en SQL**, `ON DELETE SET NULL` (el grupo sobrevive al creador). |
| `created_at` | timestamptz | no | `now()` | |

## Claves y restricciones

- PK `id`. Sin índices propios: se llega a los grupos por membresía
  (`group_members`), no por esta tabla.
- `groups_name_check`: longitud del nombre entre 1 y 50.

## RLS

- `SELECT`: eres el creador **o** existe una fila tuya en
  `group_members` para este grupo.
- `INSERT`: solo con `created_by = auth.uid()`.
- `DELETE`: solo el creador.
- Sin política de `UPDATE` (el nombre no se edita por esta vía).

## Quién la lee y la escribe

- `backend/src/groups/groups.service.ts` + `groups.repository.ts`:
  crear (inserta grupo y alta del creador como miembro), listar los
  míos, abandonar/borrar.
- `backend/src/chat/`: resuelve el grupo de cada mensaje de grupo y
  sus miembros para entregar en vivo por WebSocket.
- Al borrar la cuenta creadora: `created_by` queda NULL y el grupo
  sigue; borrar el grupo cascada a miembros y mensajes.

## Flujos

- [Chat y amistades](../flujos/chat-y-amistades.md)
