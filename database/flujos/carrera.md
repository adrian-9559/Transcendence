# Flujo: carrera (race) y logros ACH-010…013

La carrera online **no usa ninguna tabla mientras se juega**: salas,
cola, revancha y posiciones viven en memoria del proceso
(`backend/src/race/`). La base de datos solo se toca al cerrar cada
carrera, y solo para los logros. Guía completa del modo:
`frontend/docs/MULTIPLAYER.md` y `backend/docs/RACE.md`.

```text
Carrera en memoria (WS /api/race)
  ├─ landed/crash → árbitro (rooms) decide el fin
  ├─ hits por proximidad (radio 1,6 u, cooldown 3 s) en el gateway
  └─ al cerrar la sala (sendEnds):
       por cada piloto CON CUENTA:
         recordRaceProgress(userId, {
           racePlayed: 1,
           raceWins: 1 si ganó, raceDraws: 1 si empató,
           raceCleanLandings: aterrizajes AUTORITATIVOS del árbitro,
           raceHits: contactos contados en esta carrera,
         })
         └─ incrementProgress() atómico (value += delta)
            en achievement_progress → tiers ACH-010…013 (+006/007)
       invitados: sin registro (logros locales del navegador)
```

## Claves del flujo

- **Aterrizajes autoritativos**: el contador que llega a la BD es el
  del árbitro al cerrar la sala (con enfriamiento anti-spam y respeto
  al crash), no el que declare el cliente en su telemetría.
- **Hits**: los cuenta el gateway midiendo la distancia entre las
  últimas posiciones relayadas de ambos pilotos (frescas y a velocidad
  plausible), con enfriamiento por jugador. Alimentan ACH-006/007
  recalibrados en la migración `0006`.
- **Apagado del servidor**: `close()` descarga los `ended` y logros
  pendientes antes de cerrar sockets y BD (flush con timeout).
- **Revancha, presencia y espectadores** son estado volátil del
  gateway: si el proceso reinicia, se pierden (y las carreras abiertas
  se cierran como desconexión en el siguiente arranque vía memoria
  vacía + inactividad).

## Tablas tocadas

| Tabla | Cuándo |
| --- | --- |
| `achievement_progress` | Una escritura por piloto con cuenta al cerrar cada carrera. |
| `achievements` | Solo lectura (catálogo `active`). |
| `matches` | **No**: las carreras online no crean filas de partida; el resultado de carrera vive solo en progreso de logros. |
