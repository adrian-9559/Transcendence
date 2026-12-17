# Carrera multijugador (RACE) — diseño

**Fecha**: 2026-12-17 · **Estado**: aprobado en conversación, en implementación.

## 1. Qué es

Carrera online de2 jugadores sobre el **mismo terreno** (mismo seed): aterrizar
bien suma progreso; **explotar es derrota directa**. Reutiliza el juego normal
sin duplicar generación: ambos clientes corren el mismo `TerrainGenerator` con
el mismo seed, así que cualquier cambio futuro de la generación vale para los
dos por construcción.

## 2. Reglas (árbitro = backend)

- Progreso = aterrizajes buenos (`success` en `FinishLanding`).
- **`crash(P)`**:
  - rival con ≥1 aterrizaje → **gana el rival** (motivo: aterrizó bien).
  - rival con 0 → P queda `crashed` y la carrera sigue:
    - rival aterriza ≥1 → **gana el rival**.
    - rival explota → **empate**.
- **Desconexión / inactividad >10 s de P**: mismo árbol que `crash`, pero si el
  rival tiene 0 aterrizajes es **empate** directo (no hay vuelta atrás).
- **Fallback**: si la carrera no acaba en5 min → gana quien tenga más
  aterrizajes; igual → empate. (El tanque es por partida y nunca se recarga:
  en la práctica siempre acaba un crash.)
- El progreso ("más lejos") solo decide el fallback; no salva a quien explota.

## 3. Flujo de usuario

```
/game → RACE (available) → MENÚ DE CARRERA (solo web, sin Unity aún)
  ├─ CON AMIGOS: CREAR SALA (código de6) / UNIRSE (campo de código)
  └─ ALEATORIO: "BUSCANDO RIVAL…" → aparece rival
        └─ lobby (nombres/avatares) → start automático cuando hay2
             └─ Unity arranca con #mode=race&seed=<N>
                  chip web "RIVAL: N ATERRIZAJES" + flecha Unity al rival
                  → overlay YOU WIN / RIVAL WINS / DRAW (REMATCH / EXIT)
```

## 4. Protocolo WS `/api/race` (JSON, auth = primer frame con token, como chat)

Cliente→servidor:
`{t:"create"}` · `{t:"join",code}` · `{t:"queue"}` ·
`{t:"progress",landings,x,y,state}` · `{t:"landed"}` · `{t:"crash"}` ·
`{t:"ping"}`

Servidor→cliente:
`{t:"created",code}` · `{t:"joined",code,opponent}` · `{t:"queued"}` ·
`{t:"start",seed,you,opponent}` · `{t:"rival",landings,x,y,state}` ·
`{t:"ended",result:"win"|"lose"|"draw",reason}` · `{t:"error",code}` ·
`{t:"pong"}`

Semántica: `landed`/`crash` los manda el cliente al ver
`moonlander:match-result`; el servidor cuenta `landed` de forma
autoritativa y relaya `progress` a12 Hz→4 Hz como `rival`. Salas en
memoria (precedente: chat, instancia única en Render). Código de sala de
6 caracteres alfanuméricos.

## 5. Cambios por repo

### `backend/` (módulo `src/race/`)
- `race.types.ts` — mensajes y tipos.
- `race.rooms.ts` — almacén de salas + cola + **árbitro** (lógica pura).
- `race.gateway.ts` — `attachRaceGateway(server)` en `/api/race`,
  espejo de `chat.gateway` (auth con `fetchAuthUser`, timeout, heartbeat).
- `main.ts` — adjuntar el gateway.
- Specs: `race.rooms.spec.ts` (matriz completa de reglas: crash con/ sin
  progreso del rival, empates, desconexión, timeout, códigos, cola) y
  `race.gateway.spec.ts` (auth, enlace de mensajes). **Cobertura ≥80%**
  (umbral del repo).

### `frontend/game/MoonLander/` (Unity)
1. **Seed compartido**: `TerrainGenerator.ResolveSeed()` lee `seed=` del
   hash de la URL (`Application.absoluteURL`); si está, la usa y salta
   `randomizeEachRun`. Así RETRY (recarga de escena) mantiene el mismo
   terreno y los dos jugadores ven idéntico relieve. No se toca nada más
   de la generación.
2. **Telemetría con posición**: `HUDController.EmitTelemetry` añade `x`,`y`
   (posición de la nave) al payload (para la flecha del rival).
3. **`RivalIndicator.cs`** (nuevo, UI creada por código como
   `EnsureResultPanel`, sin tocar la escena): solo en `mode=race`;
   dibuja flecha/borde apuntando al rival (fuera de pantalla) o marcador
   sobre él (dentro) + estado `VOLANDO/ATERRIZADO/EXPLOTADO`. Recibe
   `SendMessage("RivalIndicator","SetRival",json)`. Se auto-crea con
   nombre conocido (patrón `APIManager.Ensure()`).
4. Sin cambios en reglas de aterrizaje ni modal: el overlay de la carrera
   lo pinta la web por encima (z-10).

### `frontend/` (web)
- `data/modes.ts` — RACE `available` + copy de las reglas nuevas.
- `lib/race.ts` — cliente WS (estado: idle/creating/joining/queueing/
  lobby/racing/ended) con reintento y `ping`.
- `components/game/race-menu.tsx` — menú AMIGOS/ALEATORIO, lobby,
  cuenta atrás implícita (arranque automático con los2).
- `unity-game.tsx` — en carrera: montar Unity **solo al `start`** con
  `#mode=race&seed=N`; enrutar `moonlander:match-result`→`landed`/`crash`,
  telemetría→`progress`; `rival`→`SendMessage RivalIndicator`; overlay
  de resultado de carrera (WIN/LOSE/DRAW + REMATCH/EXIT).
- Chip `RIVAL` en el HUD (junto a los instrumentos, sin romperlos).
- `rematch` = salir y crear/unirse de nuevo (v1: recarga de lobby).

### `docs/`
- Este spec + actualizar README (sección Modos: RACE disponible) al final.

## 6. Testing

- **Backend**: `npm test` (jest, matriz de reglas + gateway).
- **Unity (instrucción del equipo): iterar en el Editor — Play mode
  (`unity open` + Play, o `unity-pipeline`), NO compilar WebGL por cambio.**
  Verificar: mapa con seed fija (dos arranques = mismo relieve), flecha del
  rival con datos simulados, telemetría con x/y. **Un solo build WebGL
  final** al terminar todo.
- **Web**: `npm run lint` + `npm run build`; prueba manual en dev con dos
  pestañas (cola aleatoria empareja contra sí misma en local).
