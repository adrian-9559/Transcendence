# `messages` — mensajes de chat (DM y grupo)

Historial persistido del chat. Los mensajes en vivo van por WebSocket
(`backend/src/chat/chat.gateway.ts`); esta tabla es la verdad que se
lee al abrir una conversación. Definición:
`backend/src/database/schema.ts` (`messages`), baseline `0000`.

## Columnas

| Columna | Tipo | Nulo | Defecto | Notas |
| --- | --- | --- | --- | --- |
| `id` | uuid | no (PK) | `gen_random_uuid()` | |
| `sender_id` | uuid | no | — | FK a `auth.users(id)` `ON DELETE CASCADE` (solo SQL). |
| `recipient_id` | uuid | sí | null | Destinatario en DM. FK a `auth.users(id)` en cascada (solo SQL). |
| `group_id` | uuid | sí | null | Grupo si es mensaje de grupo. FK a `groups(id)` en cascada (también en Drizzle). |
| `body` | text | no | — | 1–1000 caracteres (`messages_body_check`). |
| `created_at` | timestamptz | no | `now()` | Ordena el historial. |

## Claves y restricciones

- `messages_destination_check`: exactamente uno de `recipient_id` /
  `group_id` es no-nulo (un DM **o** un grupo, nunca ambos ni ninguno).
- `messages_check`: `sender_id <> recipient_id`.
- Índices:
  - `messages_conversation_idx`: `(least(sender, recipient),
    greatest(sender, recipient), created_at DESC)` — el historial 1:1
    sea quien sea el remitente.
  - `messages_group_idx`: `(group_id, created_at DESC)`.

## RLS

- `SELECT`: eres remitente o destinatario, o miembro del grupo.
- `INSERT`: `sender_id = auth.uid()` y, si es de grupo, ser miembro.
- Sin `UPDATE`/`DELETE` para el rol usuario: el historial es
  inmutable; lo único que borra filas es la cascada (cuenta o grupo).

## Quién la lee y la escribe

- `backend/src/chat/chat.repository.ts` + `chat.service.ts`: enviar
  (valida amistad/membresía antes), historial 1:1 y de grupo.
- `backend/src/chat/chat.gateway.ts`: entrega en vivo; persiste vía el
  servicio de chat.
- Al borrar una cuenta, sus mensajes desaparecen en cascada; al
  borrar un grupo, también los suyos.

## Flujos

- [Chat y amistades](../flujos/chat-y-amistades.md)

## Gotchas

- No hay «editado» ni «borrado por el usuario» en el esquema: si se
  quiere esa función, es columna + políticas nuevas (migración).
- El par ordenado del índice hace que el historial 1:1 sea una sola
  consulta sin duplicar mensajes por dirección.
