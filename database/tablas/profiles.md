# `profiles` — el piloto visible

Fila por cuenta registrada: nombre público, tema, avatar, nivel.
Es la tabla que la web pinta como «tú/otro piloto» en perfil, ranking,
chat y logros ajenos. Definición: `backend/src/database/schema.ts`
(`profiles`), creada en la baseline (`0000`) y ampliada en `0002`.

## Columnas

| Columna | Tipo | Nulo | Defecto | Notas |
| --- | --- | --- | --- | --- |
| `user_id` | uuid | no (PK) | — | FK a `auth.users(id)` **solo en SQL** (ver Abajo). |
| `name` | text | sí | null | Nombre visible, 1–50 caracteres si no es null. Espejo de `user_metadata.name` de Auth (el servicio de perfil los mantiene sincronizados). |
| `theme` | text | sí | null | Tema neón de la interfaz (`cyan, magenta, lime, amber, crimson, violet, acid, mono`). |
| `avatar_shape` | text | sí | null | Forma del avatar (`Circle, Cube, Pill, …`, lista `AVATAR_SHAPES`). |
| `avatar_eyes` | text | sí | null | Ojos del avatar (`Slant, Dots, Squares, …`, lista `AVATAR_EYES`). Forma y ojos van juntos: o los dos nulos o los dos con valor (`profiles_check`). |
| `avatar_color` | text | sí | null | Color **solo del avatar** (misma paleta que `theme`, sin cambiar la interfaz). |
| `avatar_url` | text | sí | null | Ruta del objeto en el bucket `avatars` de Storage (`<userId>/<uuid>.ext`); la URL pública se construye al responder. |
| `level` | integer | no | `1` | Nivel del piloto. **Solo lo escribe el servidor** al registrar partidas (`levelForTotalScore`); el cliente nunca lo envía. |
| `created_at` | timestamptz | no | `now()` | |
| `updated_at` | timestamptz | no | `now()` | Sin trigger: lo pone el repositorio en cada `UPDATE`. |

## Claves y restricciones

- PK: `user_id`. FK a `auth.users(id)` `ON DELETE CASCADE` — vive solo
  en la migración SQL (`profiles_user_id_fkey`); Drizzle no la declara
  a propósito (ver el aviso de cabecera en `schema.ts`).
- CHECKs con nombre estable: `profiles_name_check` (1–50),
  `profiles_level_check` (`level >= 1`), `profiles_theme_check`,
  `profiles_avatar_shape_check`, `profiles_avatar_eyes_check`,
  `profiles_avatar_color_check`, `profiles_check` (forma/ojos en par).

## RLS

Activada con tres políticas propias (baseline): `SELECT`/`INSERT`/
`UPDATE` solo si `auth.uid() = user_id`. Sin política de DELETE: el
borrado llega por cascada al borrar `auth.users` (cuenta borrada con
`service_role`).

## Quién la lee y la escribe

| Operación | Dónde |
| --- | --- |
| Alta perezosa (`ensureProfileRow`: inserta si falta, nunca pisa) | `backend/src/profiles/profiles.repository.ts` |
| Leer/actualizar perfil (nombre, tema, avatar, foto) | `backend/src/profiles/` + `backend/src/avatars/` (bucket `avatars`) |
| Subir `level` | `backend/src/matches/matches.service.ts` (umbrales de `totalScore`) |
| Leer nombre/avatar/nivel | leaderboard, amigos/chat, logros de otro piloto (`?userId=`) |
| Borrado total | cascada desde `auth.users` (`backend/src/auth/account.repository.ts`) |

## Flujos

- [Auth y perfil](../flujos/auth-y-perfil.md)
- [Partidas, logros y ranking](../flujos/partidas-logros-ranking.md)
- [Chat y amistades](../flujos/chat-y-amistades.md)

## Gotchas

- `name` vive en dos sitios (`profiles.name` y metadatos de Auth); el
  servicio de perfil es quien los mantiene iguales. Si un cliente
  actualiza solo uno, la web y el lobby de carrera pueden enseñar
  nombres distintos.
- `level` acumulado no baja: se recalcula desde el total histórico de
  `matches`, no desde la última partida.
