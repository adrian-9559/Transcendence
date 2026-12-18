# Flujo: amistades, grupos y mensajes

Cómo se relacionan las cuatro tablas sociales y quién puede ver qué.
Tablas: [`friendships`](../tablas/friendships.md),
[`groups`](../tablas/groups.md), [`group_members`](../tablas/group-members.md),
[`messages`](../tablas/messages.md).

```text
Solicitud ──INSERT friendships(status=pending)──► pendiente
    └─ el destinatario acepta (UPDATE propio) ──► accepted
         └─ DM habilitado ──INSERT messages(recipient_id)──► historial 1:1

Crear grupo ──INSERT groups + INSERT group_members(creador)──► grupo
    ├─ invitar ──INSERT group_members──► miembro
    ├─ enviar ───INSERT messages(group_id)──► historial del grupo
    └─ abandonar/borrar ──DELETE group_members / DELETE groups
         (borrar el grupo cascada a miembros y mensajes)
```

## Reglas que importan

- **Amistad antes que DM**: enviar un mensaje 1:1 exige la fila en
  `accepted` (lo comprueba el servicio además de la RLS). Rechazar o
  quitar un amigo borra la fila; el historial de mensajes se conserva
  en `messages` pero deja de ser accesible por la relación.
- **Grupos**: el creador entra como primer miembro en la misma alta.
  Leer/escribir en un grupo exige membresía (RLS con `EXISTS` sobre
  `group_members`, y el servicio lo revalida).
- **Entrega en vivo vs historial**: el WebSocket de chat entrega al
  momento a los sockets conectados; `messages` es la fuente del
  historial al abrir la conversación. La **presencia** (quién está en
  línea) es memoria del gateway, no una tabla.
- **Invitados no tienen identidad global**: la carpeta social trabaja
  con `auth.users`; sin cuenta no hay amigos ni grupos persistentes
  (la carrera de invitado no usa estas tablas).

## RLS en una línea por tabla

| Tabla | Lectura | Escritura |
| --- | --- | --- |
| `friendships` | implicados | insertar como solicitante, aceptar como destinatario, borrar implicado |
| `groups` | creador o miembro | insertar como creador, borrar como creador |
| `group_members` | solo tus filas (el resto lo sirve el backend con rol elevado) | vía servicio |
| `messages` | implicado o miembro del grupo | como remitente (y miembro si es de grupo) |
