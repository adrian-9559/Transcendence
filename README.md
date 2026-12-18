# Transcendence

**Lunar Lander** en clave arcade vectorial, con web completa alrededor: portada recreativa, login, dos modos de juego (ENDLESS y una **carrera multijugador online**), perfil, logros, ranking, chat y ajustes de tema.

Este es el **repo padre**: orquesta el proyecto en equipo. El código vive en dos submódulos con repo propio (`backend/` y `frontend/`); aquí solo hay orquestación (`docker-compose.yml`, `Makefile`), la carpeta `database/` y los punteros Git que fijan qué versión de cada hijo va junta.

```
                         ┌─────────────────────────────────────────────┐
  navegador ───────────► │ frontend (Next.js 16)  :5500                 │
                         │  web + Unity WebGL embebido + puente WS     │
                         └──────────────┬──────────────────────────────┘
                                        │ HTTP (Bearer, vía rutas Next)
                         ┌──────────────▼──────────────────────────────┐
                         │ backend (Express 5 + TS)  :3000             │
                         │  API, auth, chat WS, carrera WS (árbitro)   │
                         └──────┬──────────────────────┬───────────────┘
                                │                      │
                     Drizzle    │                      │  Auth (JWT)
                     (datos)    ▼                      ▼
                         ┌──────────────┐    ┌──────────────────┐
                         │ Postgres 17  │    │ Supabase Cloud   │
                         │ local/Prod   │    │ Auth + BD prod   │
                         └──────────────┘    └──────────────────┘
```

## Repos

| Carpeta | Repo GitHub (privado) | Qué hay dentro |
|---|---|---|
| `backend/` | `git@github.com:adrian-9559/Transcendence-backend.git` | API REST + WebSockets (chat y carrera), auth, logros, ranking, migraciones Drizzle |
| `frontend/` | `git@github.com:adrian-9559/Transcendence-frontend.git` | Web Next.js 16 (SPA, SSR, Server Actions), juego Unity WebGL (`game/MoonLander`), build servido en `public/unity/` |
| `database/` | *(carpeta simple, no es repo)* | `init.sql`: stub local de auth para el Postgres de Docker (ver [Docker](#despliegue-local-con-docker)) |

Cada hijo es un repo completo y desplegable por separado (Vercel/Render); el padre solo los ata en una versión concreta para que el conjunto funcione.

## Correrlo en local

Requisitos: **Node 24** y, para la vía Docker, **Docker** (Docker Desktop, Colima o equivalente con el plugin compose).

### Opción A — Todo con Docker (recomendada para probar el conjunto)

```bash
git submodule update --init --recursive   # si acabas de clonar
cp .env.example .env                      # rellenar SUPABASE_* y SESSION_SECRET
make                                      # build + up de los 3 servicios
```

| Servicio | URL |
|---|---|
| Frontend | <http://localhost:5500> |
| Backend (API + WebSockets) | <http://localhost:3000> (`/health` para comprobar) |
| Postgres local | `localhost:5432` |

```bash
make logs          # arranque y migraciones ("X migration(s) applied")
make down          # parar conservando la BD
make clean         # parar y borrar contenedores/red (conserva la BD)
make fclean        # borrado TOTAL con confirmación (volúmenes incluidos: la BD local se pierde)
make re            # clean + all
make help          # todos los objetivos
```

Modelo **híbrido** (ver `.env.example`): los datos van al Postgres local en Docker (migraciones Drizzle al arrancar vía `DB_SYNC=true`), pero la **Auth sigue en Supabase Cloud** (login/JWT/correos) — hacen falta las claves del proyecto en el `.env`. Sin `SESSION_SECRET` o sin claves, `make check-env` falla antes de levantar nada con un mensaje claro. El `SUPABASE_DB_URL` de desarrollo local se ignora dentro de Docker: el compose fija siempre el Postgres del contenedor.

> El Postgres de Docker es un Postgres *vainilla* y las migraciones asumen el esquema `auth` de Supabase. Por eso el servicio monta `database/init.sql` en el entrypoint: crea roles, `auth.users`, `auth.uid()` y los privilegios por defecto **solo la primera vez** que se crea el volumen. Si vienes de un volumen anterior a ese stub, recrea con `make fclean`.

### Opción B — Sin Docker (desarrollo día a día)

Dos procesos, cada uno con su `.env` (ver el `.env.example` de cada repo):

```bash
# terminal 1 — backend (puerto 3000)
cd backend && npm install && npm run start:dev

# terminal 2 — frontend (puerto 5500, http://localhost:5500)
cd frontend && npm install && npm run dev
```

El frontend necesita `SESSION_SECRET` (suya, `openssl rand -base64 32`) y `NEXT_PUBLIC_API_URL=http://localhost:3000`; sin sesión también se puede jugar (ENDLESS y carrera como invitado), pero el login y los logros exigen cuenta.

## El juego y los modos

- **ENDLESS** — un descenso, un tanque: aterrizar suma y el siguiente baja desde más alto. El terreno es procedural e infinito por trozos (`TerrainGenerator` en Unity).
- **RACE (multijugador)** — carrera online de 2 pilotos sobre **el mismo terreno** (misma semilla): aterrizar limpio suma; **explotar es derrota directa** si el rival aterrizó bien; si los dos explotan, empate. Se entra **con amigos** (sala con código de 6) o en **aleatorio** (el servidor empareja y crea la sesión), y **sin registrarse**: el invitado juega con un nombre visible y una identidad efímera de pestaña.
- Logros de carrera **ACH-010…013** (jugar, ganar, aterrizar limpio, empatar), alimentados por el árbitro del servidor al cerrar cada sala.

La guía específica de la carrera —reglas, invitados, protocolo WebSocket frame a frame, Unity, logros y problemas típicos— está en **[`frontend/docs/MULTIPLAYER.md`](frontend/docs/MULTIPLAYER.md)**. El juego Unity (scripts, builds WebGL, puente web) se documenta en [`frontend/docs/UNITY.md`](frontend/docs/UNITY.md).

## Despliegue (producción)

| Pieza | Dónde | Cómo |
|---|---|---|
| Frontend | **Vercel** | Despliegue automático desde `main` de `Transcendence-frontend` |
| Backend | **Render** | Desde `main` de `Transcendence-backend` |
| Auth + BD de producción | **Supabase Cloud** (proyecto `trascendence`, Postgres 17) | Auth gestionada; el catálogo de logros va sembrado en su tabla `achievements` |

Notas que conviene no olvidar:

- El WebGL va **precompilado y versionado** en `frontend/public/unity/moonlander/Build/`; al recompilar Unity hay que copiar los artefactos ahí y subir `GAME_BUILD_VERSION` en `unity-game.tsx` (si no, la caché sirve el build viejo). Receta completa en [`frontend/docs/UNITY.md`](frontend/docs/UNITY.md) §9–10.
- Las migraciones Drizzle de producción se aplican aparte (`DB_SYNC=false` en Render es solo informativo): antes de desplegar código que las necesite, hay que correrlas contra la BD de Supabase.
- La cookie de sesión es `httpOnly` y del dominio de Vercel; por eso el navegador **nunca** llama al backend directamente: pasa por las rutas Next (`/api/*`), que son quienes llevan el token.

## Modelo de ramas y submódulos

Cada hijo lleva su propio mapa: **`main` ← `develop` ← rama de apartado** (`feature/…`, `fix/…`). El padre no tiene ramas de trabajo: primero se commitea y pushea en el hijo (apartado → `develop` → `main`), y después se commitea en el padre el nuevo puntero del submódulo.

```bash
# actualizarlo todo al empezar el día
git pull && git submodule update --remote --merge
```

El detalle completo (clonar, features, PRs, checklist de release, errores comunes) está en **[`docs/GUIA-EQUIPO.md`](docs/GUIA-EQUIPO.md)** — léela antes de tu primer `commit` en el padre. El *porqué* de trabajar con varios repos, las alternativas descartadas y los costes de los submódulos están en [`docs/ARQUITECTURA.md`](docs/ARQUITECTURA.md).

## Variables de entorno (raíz, para Docker)

Ver [`.env.example`](.env.example) (copiar a `.env`, nunca commitear). En resumen:

| Variable | Para qué |
|---|---|
| `POSTGRES_USER/PASSWORD/DB` | Credenciales del Postgres local de Docker |
| `SUPABASE_URL` · `SUPABASE_ANON_KEY` | Auth en la nube (login real incluso en local) |
| `SUPABASE_SERVICE_ROLE_KEY` | Opcional pero recomendada: sin ella, borrado de cuenta, búsqueda y enriquecimiento responden 500 |
| `SESSION_SECRET` | Cifrar la cookie de sesión del frontend (**obligatoria**) |
| `NEXT_PUBLIC_API_URL` | Backend visto desde el navegador (`http://localhost:3000` en local) |
| `CORS_ORIGIN` · `FRONTEND_URL` | Orígenes permitidos y enlaces de recuperación en el backend |

Los `.env` de desarrollo de cada hijo están documentados en su propio `.env.example` (`backend/.env.example`, `frontend/.env.example`).

## Documentación

**Este repo (padre):**

- [`docs/GUIA-EQUIPO.md`](docs/GUIA-EQUIPO.md) — operativa diaria con submódulos.
- [`docs/ARQUITECTURA.md`](docs/ARQUITECTURA.md) — por qué varios repos y evolución prevista.
- [`docs/specs/`](docs/specs/) — spec de diseño de la carrera multijugador ([`2026-12-17-race-multiplayer-design.md`](docs/specs/2026-12-17-race-multiplayer-design.md)).

**Frontend** (guía general en [`frontend/README.md`](frontend/README.md), con mapa visual y capturas):

- [`frontend/docs/MULTIPLAYER.md`](frontend/docs/MULTIPLAYER.md) — carrera online: reglas, invitados, protocolo, logros.
- [`frontend/docs/UNITY.md`](frontend/docs/UNITY.md) — el módulo de juego: scripts, builds, flujo de partidas.
- [`frontend/docs/LOGROS.md`](frontend/docs/LOGROS.md) — catálogo de logros en la BD, umbrales y semilla.
- [`frontend/docs/USO.md`](frontend/docs/USO.md) — arrancar en local, fallos de login, ramas y commits.
- [`frontend/docs/I18N.md`](frontend/docs/I18N.md) — traducciones ES/EN/FR: cómo funciona, cómo añadir claves y archivos utilizados.

**Backend** (referencia completa en [`backend/docs/API.md`](backend/docs/API.md)):

- [`backend/docs/CHAT.md`](backend/docs/CHAT.md), [`backend/docs/AUTH.md`](backend/docs/AUTH.md), [`backend/docs/SUPABASE.md`](backend/docs/SUPABASE.md), [`backend/docs/ORM.md`](backend/docs/ORM.md), [`backend/docs/TESTS.md`](backend/docs/TESTS.md), [`backend/docs/DEPLOY.md`](backend/docs/DEPLOY.md) — subsistemas y despliegue.
- [`backend/docs/Routes-API.md`](backend/docs/Routes-API.md) — rutas de un vistazo.

## Comandos útiles del padre

```bash
make            # levanta todo (build + up)
make build      # solo construye las imágenes
make ps         # estado de los servicios
make logs       # logs en vivo (logs-backend / logs-frontend / logs-db)
make update     # submódulos a la última de su rama
make down       # parar (conserva la BD)
make fclean     # borrado total (pide SI; la BD local se pierde)
make re         # clean + all
make help       # ayuda completa
```
