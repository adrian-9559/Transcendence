# Flujo: auth y perfil

Cómo nace y vive la fila de un piloto: identidad en Supabase Auth,
perfil en `public.profiles`, foto en Storage y nivel solo-servidor.
Detalle de tablas: [`profiles`](../tablas/profiles.md).

```text
Registro/login (Supabase Auth)
  └─ auth.users (id, email, user_metadata)
        │
        ▼ primer acceso a perfil
  ensureProfileRow() ──INSERT profiles (si falta, nunca pisa)──► profiles
        │
        ├─ PATCH perfil ──► profiles.name/theme/avatar_* (+ espejo en
        │                    user_metadata.name para el nombre)
        ├─ POST avatar ───► bucket Storage `avatars`
        │                    (<userId>/<uuid>.ext) ──► profiles.avatar_url
        └─ partidas ──────► profiles.level (recalculado en servidor)
```

## Pasos

1. **Cuenta**: el registro crea el usuario en `auth.users` (Supabase).
   La app nunca crea esa fila a mano.
2. **Perfil perezoso**: la primera vez que el backend toca el perfil,
   `ensureProfileRow()` inserta la fila en `profiles` con el nombre de
   los metadatos si falta — y nunca sobrescribe una existente
   (`onConflictDoNothing` con relectura).
3. **Edición**: `PATCH /api/profile` actualiza `profiles` con el
   `withUserDb` del propio usuario (la RLS deja solo sus filas) y
   mantiene `user_metadata.name` en sync para el nombre que enseña
   Auth (p. ej. los frames de carrera/chat).
4. **Foto**: subir avatar escribe el objeto en el bucket `avatars` y
   guarda la **ruta** en `profiles.avatar_url`; la URL pública se
   construye al responder. Cambiarla borra el objeto anterior.
5. **Nivel**: no lo toca el cliente. Al registrar partidas,
   `levelForTotalScore()` compara la puntuación total histórica con
   los umbrales y sube `profiles.level` si toca.
6. **Borrado de cuenta**: `auth.admin.deleteUser` (service_role) borra
   el usuario en `auth.users` y las FK en cascada se llevan perfiles,
   amistades, membresías, mensajes propios, progreso y partidas;
   `groups.created_by` queda a NULL (el grupo sobrevive).

## Roles de conexión que intervienen

| Vía | Rol SQL | RLS | Para qué |
| --- | --- | --- | --- |
| `withUserDb(userId, …)` | `authenticated` | Sí (`auth.uid()`) | Todo lo del propio usuario (perfil, partidas, progreso). |
| `withAdminDb(…)` | `service_role` | No | Lo que la RLS no expresa: outcome de partidas, borrado de cuenta, lecturas cruzadas puntuales. |

Ver `backend/src/database/client.ts` y `docs/SUPABASE.md` del backend.
