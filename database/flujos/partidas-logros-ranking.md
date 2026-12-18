# Flujo: partidas → logros → ranking

El circuito de datos de jugar (sin carrera online): cada partida
registrada alimenta logros, el nivel del perfil y el ranking.
Tablas: [`matches`](../tablas/matches.md),
[`achievements`](../tablas/achievements.md),
[`achievement_progress`](../tablas/achievement-progress.md),
[`profiles`](../tablas/profiles.md).

```text
Unity termina la partida
  └─ web: POST /api/matches (sesión)
        ├─ INSERT matches (con withUserDb, RLS propia)
        ├─ recordMatch evalúa el catálogo:
        │    scope=match  → value = max(anterior, esta partida)
        │    scope=global → value = anterior + delta de esta partida
        │    └─ upsertProgress(achievement_progress) + tiers ganados
        ├─ nivel: levelForTotalScore(Σ score histórico)
        │    └─ UPDATE profiles.level si sube
        └─ respuesta con los logros desbloqueados (modal web)
  └─ web: PATCH /api/matches/:id/outcome (landed/hard/crash)
        └─ UPDATE matches.outcome (withAdminDb, valida propiedad)

GET /api/leaderboard?metric=&mode=&period=&scope=
  └─ agregación SQL sobre matches + JOIN profiles
     (nombre/avatar/nivel) y filtro de amigos vía friendships
```

## Reglas que importan

- **El cliente declara los números**: el servidor valida forma y
  rangos, pero no puede auditar la física de Unity. El ranking es de
  honor.
- **`outcome` llega después**: el POST no lo trae (el juego lo sabe al
  terminar, la web lo apunta con el PATCH). Puede quedar `null` si la
  pestaña se cierra antes — histórico, no error.
- **Invitados no tocan esta base de datos**: sin sesión, el POST ni
  sale a la red (guard en la web) y la partida vive solo en el
  navegador (`guest-matches`). Por eso el ranking MULTIPLAYER mezcla
  la fila local del invitado calculada en cliente.
- **Agregación del ranking** (por métrica): `bestScore`=máx(score),
  `distance`/`terrainTons`/`playerHits`/`asteroidsDestroyed`/
  `fuel`/`timeMs`=suma, `maxSpeed` y también `avgSpeed`=máx de la
  métrica por partida, `matchesPlayed`=conteo. Filtros por modo
  (`landing`/`race`), periodo (`created_at`) y ámbito (todos/amigos
  vía `friendships` aceptadas).
- Los logros `match` solo miran la mejor partida **de ese modo**
  cuando la fila del catálogo tiene `mode`.
