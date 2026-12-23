*This project has been created as part of the 42 curriculum by idiaz-ca, adiescr, agarcia, simgarci.*

# Lunar Lander — Transcendence

## Description

**Lunar Lander (Transcendence)** is a vector-arcade lunar lander game with a complete web application around it: arcade landing page, login, two game modes (**ENDLESS** solo and a **real-time online RACE**), pilot profile, achievements, leaderboard, match history, friends and real-time chat, theme/accessibility settings, and accessible Privacy Policy / Terms of Service pages.

This repository is the **parent repo**: it orchestrates the team project. The code lives in two submodule repositories (`backend/` and `frontend/`); here there is only orchestration (`docker-compose.yml`, `Makefile`), the `database/` folder and the Git pointers that pin which version of each child ships together.

```
                         ┌─────────────────────────────────────────────┐
  browser ── HTTPS ──► │ proxy (nginx + TLS)  https://localhost:8443 │
            (WSS)       │  /api/chat y /api/race → backend; resto → web│
                         └──────┬───────────────────────┬──────────────┘
                                │                       │ WSS → WS
                         ┌──────▼──────────────────┐    │
                         │ frontend (Next.js 16)   │    │
                         │  web + Unity WebGL      │    │
                         └──────┬──────────────────┘    │
                                │ HTTP interno (Bearer) │
                         ┌──────▼───────────────────────▼──────────────┐
                         │ backend (Express 5 + TS)                    │
                         │  API, auth, chat WS, race WS (referee)      │
                         └──────┬──────────────────────┬───────────────┘
                                │                      │
                     Drizzle    │                      │  Auth (JWT)
                     (data)     ▼                      ▼
                         ┌──────────────┐    ┌──────────────────┐
                         │ Postgres 17  │    │ Supabase Cloud   │
                         │ local / Prod │    │ Auth + prod DB   │
                         └──────────────┘    └──────────────────┘
```

Key features:

- **ENDLESS mode**: land on an ever-higher surface with one fuel tank; procedural infinite terrain generated in chunks (`TerrainGenerator` in Unity).
- **RACE mode**: two pilots race on the *same* terrain (shared seed) in real time over WebSockets — room by 6-character code with friends or random queue matchmaking (the server creates the session), rematch with the same rival, and spectate live races by code. Landing clean scores; exploding is a direct defeat if the rival landed well; both exploding is a draw. Guests without an account play fully with a visible name and an ephemeral per-tab identity (nothing is saved for them). Race achievements ACH-010…013 (played, won, clean landings, draws) are fed by the server referee when each room closes.
- Accounts with profile page, editable name/email, generated avatar or uploaded photo, friends with live presence, and direct/group chat.
- Achievements with tiers, player level, global leaderboard with filters, and a paginated match history (`/matches`).
- Interface in **Spanish, English and French** with a global language switcher, 8 neon theme accents, accessibility settings (reduced motion), and accessible Privacy Policy / Terms of Service pages (EN/ES/FR).

### Repos

| Folder | GitHub repo | Contents |
|---|---|---|
| `backend/` | `adrian-9559/Transcendence-backend` (private) | REST API + WebSockets (chat and race), auth, achievements, leaderboard, Drizzle migrations |
| `frontend/` | `adrian-9559/Transcendence-frontend` (private) | Next.js 16 web (SSR, Server Actions), embedded Unity WebGL game (`game/MoonLander`), build served from `public/unity/` |
| `database/` | plain folder, not a repo | `init.sql`: local auth stub for the Docker Postgres (see Docker deployment below) |

Each child is a complete, separately deployable repo (Vercel/Render); the parent only pins concrete versions so the whole set works.

## Team Information

| Login | Role(s) | Responsibilities |
|---|---|---|
| `agarcia` | Product Owner + Developer | Product vision, feature prioritization, and the web frontend (with `idiaz-ca`): screens, components and styles |
| `idiaz-ca` | Project Manager / Scrum Master + Developer | Team coordination, task tracking, and the web frontend (with `agarcia`) |
| `adiescr` | Technical Lead / Architect + Developer | Architecture and technical decisions; backend and database: API, auth, Drizzle/Supabase, WebSocket servers, deployment |
| `simgarci` | Developer | The whole game: Unity WebGL Lunar Lander (terrain, ship and rival, controls, RACE client inside Unity) |

All team members are also developers: everyone implements features, joins code reviews and tests their work.

## Project Management

- Work is tracked with **GitHub** (repositories, branches and pull requests; the frontend and backend are independent repos integrated here as submodules).
- Communication through **WhatsApp** and **Slack**, plus regular team syncs to plan, review progress and unblock each other.
- Code reviews: important changes are reviewed by at least one other member before merging, and the backend keeps an 80% test-coverage gate.
- Branch/submodule model: each child follows **`main` ← `develop` ← feature branch** (`feature/…`, `fix/…`). The parent has no working branches: first commit and push in the child (branch → `develop` → `main`), then commit the new submodule pointer in the parent. Daily update: `git pull && git submodule update --remote --merge`. Full detail in [`docs/GUIA-EQUIPO.md`](docs/GUIA-EQUIPO.md); rationale in [`docs/ARQUITECTURA.md`](docs/ARQUITECTURA.md).

## Instructions

### Prerequisites

- **Node 24** and, for the Docker path, **Docker** (Docker Desktop, Colima or equivalent with the compose plugin)

### Option A — Everything with Docker (recommended to try the whole set)

```bash
git submodule update --init --recursive   # right after cloning
cp .env.example .env                      # fill in SUPABASE_* and SESSION_SECRET
make                                      # build + up of the 3 services
```

| Service | URL |
|---|---|
| Web (HTTPS, single entry) | <https://localhost:8443> — self-signed cert: the browser warns the first time; "Advanced → Continue" |
| Redirect | <http://localhost:8080> → https |
| Local Postgres | `127.0.0.1:5432` (this machine only) |

Frontend (5500) and backend (3000) are no longer published: only the proxy sees them, on Docker's internal network.

```bash
make logs          # startup and migrations ("X migration(s) applied")
make down          # stop, keeping the database
make clean         # stop and remove containers/network (keeps the database)
make fclean        # TOTAL wipe with confirmation (volumes included: local DB is lost)
make re            # clean + all
make demo          # create/reset the demo user (already run automatically by `make`)
make help          # all targets
```

**Hybrid model** (see root `.env.example`): data goes to the local Postgres in Docker (Drizzle migrations applied at startup via `DB_SYNC=true`), but **Auth stays on Supabase Cloud** (real login/JWT/emails) — the project keys in `.env` are required. Without `SESSION_SECRET` or keys, `make check-env` fails before starting anything with a clear message. The local-dev `SUPABASE_DB_URL` is ignored inside Docker: compose always pins the container Postgres.

> The Docker Postgres is a *vanilla* Postgres and the migrations assume Supabase's `auth` schema. That is why the service mounts `database/init.sql` in the entrypoint: it creates roles, `auth.users`, `auth.uid()` and default privileges **only the first time** the volume is created. Coming from a volume predating that stub, recreate with `make fclean`.

**Demo account:** `make` automatically creates (or resets) a demo user in the Supabase project pointed by your `.env`, so you can log in and try everything without registering:

| Field | Value |
|---|---|
| Email | `demo@transcendence.dev` |
| Password | `Demo42!2026` |
| Display name | `Demo Pilot` |

Sign in at http://localhost:5500/signin with those credentials. Re-running `make` (or `make demo`) is idempotent: an existing demo user just gets its password reset to the same value. Override the credentials with `DEMO_USER_EMAIL` / `DEMO_USER_PASSWORD` / `DEMO_USER_NAME` in the root `.env` (see [`.env.example`](.env.example)). With `SUPABASE_SERVICE_ROLE_KEY` set, the user is created already confirmed via the Admin API; without it, creation depends on the project's email-confirmation settings.

### Option B — Without Docker (day-to-day development)

Two processes, each with its own `.env` (see each repo's `.env.example`):

```bash
# terminal 1 — backend (port 3000)
cd backend && npm install && npm run start:dev

# terminal 2 — frontend (port 5500, http://localhost:5500)
cd frontend && npm install && npm run dev
```

The frontend needs its own `SESSION_SECRET` (`openssl rand -base64 32`) and `NEXT_PUBLIC_API_URL=http://localhost:3000`. Without an account you can still play (ENDLESS and race as guest), but login and achievements require an account.

Backend `.env` essentials: `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_DB_URL` (see `backend/.env.example`). Frontend `.env.local` essentials: `SESSION_SECRET`, `NEXT_PUBLIC_API_URL`, `NEXT_PUBLIC_GOOGLE_CLIENT_ID` (for Google sign-in), `NEXT_PUBLIC_SITE_URL`.

### Environment variables (root, for Docker)

See [`.env.example`](.env.example) (copy to `.env`, never commit):

| Variable | Purpose |
|---|---|
| `POSTGRES_USER/PASSWORD/DB` | Local Docker Postgres credentials |
| `SUPABASE_URL` · `SUPABASE_ANON_KEY` | Cloud auth (real login even locally) |
| `SUPABASE_SERVICE_ROLE_KEY` | Optional but recommended: without it account deletion, user search and enrichment respond 500; with it, `make` creates the demo user already confirmed |
| `DEMO_USER_EMAIL/PASSWORD/NAME` | Optional overrides for the demo account that `make` creates (defaults in `.env.example`) |
| `SESSION_SECRET` | Encrypts the frontend session cookie (**required**) |
| `NEXT_PUBLIC_API_URL` · `NEXT_PUBLIC_SITE_URL` · `CORS_ORIGIN` · `FRONTEND_URL` | In Docker the compose file pins them to `https://localhost:8443`; they are not read from `.env` |

### Playing a race

Open `/game` in two browsers (accounts or guests), choose **RACE**, create a room and share its 6-character code (or use the random queue). A third browser can spectate with that code. Guests play fully but nothing is saved for them.

### Production

| Piece | Where | How |
|---|---|---|
| Frontend | **Vercel** | Automatic deployment from `main` of `Transcendence-frontend` |
| Backend | **Render** | From `main` of `Transcendence-backend` (`https://transcendence-backend-6pzf.onrender.com`, HTTPS/WSS) |
| Production Auth + DB | **Supabase Cloud** (project `trascendence`, Postgres 17) | Managed auth; the achievements catalog is seeded in its `achievements` table |

Notes worth remembering:

- The WebGL build is **precompiled and versioned** in `frontend/public/unity/moonlander/Build/`; after recompiling Unity, copy the artifacts there and bump `GAME_BUILD_VERSION` in `unity-game.tsx` (otherwise the cache serves the old build). Full recipe in [`frontend/docs/UNITY.md`](frontend/docs/UNITY.md) §9–10.
- Production Drizzle migrations are applied separately (`DB_SYNC=false` on Render is informative only): before deploying code that needs them, run them against the Supabase DB.
- The session cookie is `httpOnly` on the Vercel domain; that is why the browser **never** calls the backend directly: it goes through the Next routes (`/api/*`), which carry the token.

## Technical Stack

- **Frontend**: Next.js 16 (App Router, SSR, Server Actions, server-side API bridge), React 19, TypeScript, Tailwind CSS 4, custom pixel fonts and icon set.
- **Backend**: Express 5 + TypeScript, Zod validation on every form/route, Helmet + CORS, `ws` for WebSockets.
- **Database**: Supabase Postgres managed with **Drizzle ORM** — chosen for a typed schema/migrations while keeping Supabase Auth and Row Level Security. Locally (Docker) data lives in a vanilla Postgres 17 with an `auth` stub (`database/init.sql`) while Auth stays on Supabase Cloud; in production both data and auth live on Supabase Cloud (Postgres 17).
- **Game**: Unity 6000 WebGL build embedded in Next; the web and Unity talk through an events/`SendMessage` bridge, and the server arbitrates races (shared terrain seed, authoritative landings, ready/GO handshake).
- **Justification**: the browser never calls the backend directly (except the WebSocket) — Next server routes hold the httpOnly session cookie and attach the Bearer token, so credentials never reach client JS.

## Database Schema

| Table | Key fields | Relations |
|---|---|---|
| [`profiles`](database/tablas/profiles.md) | user id, display name, avatar (generated or photo URL), theme, level | 1–1 with Supabase `auth.users` |
| [`friendships`](database/tablas/friendships.md) | requester, addressee, status (`pending`/`accepted`) | user ↔ user |
| [`groups`](database/tablas/groups.md) | name, creator | has many members/messages |
| [`group_members`](database/tablas/group-members.md) | group, user | group ↔ user (M:N) |
| [`messages`](database/tablas/messages.md) | sender, group (nullable for DMs), body, sent-at | belongs to group/user |
| [`achievements`](database/tablas/achievements.md) | code (PK), title, description, tiers, unit, scope, mode, metric | catalog (seeded) |
| [`achievement_progress`](database/tablas/achievement-progress.md) | user + code (PK), value | user ↔ achievement |
| [`matches`](database/tablas/matches.md) | user, mode (`landing`/`race`), score, speeds, distance, fuel, outcome, time | belongs to user |

Full database documentation lives in [`database/`](database/README.md) (index with the table map, the 0000–0006 migration table and the database rules): one ficha per table — [profiles](database/tablas/profiles.md), [friendships](database/tablas/friendships.md), [groups](database/tablas/groups.md), [group_members](database/tablas/group-members.md), [messages](database/tablas/messages.md), [achievements](database/tablas/achievements.md), [achievement_progress](database/tablas/achievement-progress.md), [matches](database/tablas/matches.md) — with columns, keys, RLS, who reads/writes and gotchas; plus the flows between tables: [auth & profile](database/flujos/auth-y-perfil.md), [matches → achievements → leaderboard](database/flujos/partidas-logros-ranking.md), [race](database/flujos/carrera.md) and [chat & friendships](database/flujos/chat-y-amistades.md).

## Features List

- Landing page and boot sequence; sign-in/register (email+password, Google, guest), password recovery (web) — *agarcia, idiaz-ca*
- ENDLESS solo game (Unity), in-game key rebinding and touch controls — *simgarci*
- RACE multiplayer: game in Unity (`simgarci`), race referee/rooms/queue/rematch server (`adiescr`), race menu in the web (`agarcia, idiaz-ca`), race achievements (backend, `adiescr`)
- Profile editing, avatar upload/generated avatar, friends with presence, chat DMs and groups with persistence (frontend) — *agarcia, idiaz-ca*; chat server and persistence (backend) — *adiescr*
- Achievements page, leaderboard with filters/pagination, match history (frontend) — *agarcia, idiaz-ca*; achievement/match services (backend) — *adiescr*
- Settings: 8 neon themes, reduced motion, language ES/EN/FR, account deletion (web) — *agarcia, idiaz-ca*
- Privacy Policy and Terms of Service pages (EN/ES/FR) — *agarcia, idiaz-ca*

## Modules

Claimed total: **21 points** (14 required; the rest may count as bonus).

| Module | Pts | Owner | How it is implemented / how to demo |
|---|---|---|---|
| Frameworks front + back (Major) | 2 | `agarcia, idiaz-ca` (front) + `adiescr` (back) | Next.js 16/React 19 + Express 5 |
| WebSockets real-time (Major) | 2 | `adiescr` (servers) + `agarcia, idiaz-ca` (clients) | Chat gateway `/api/chat` and race gateway `/api/race` (`ws`), presence, relay at 4 Hz, reconnection backoff in the client |
| User interaction (Major) | 2 | `adiescr` (backend) + `agarcia, idiaz-ca` (frontend) | Persistent DM/group chat, public profiles (`/api/users`), friends add/accept/remove + presence |
| Standard user management (Major) | 2 | `adiescr` (backend) + `agarcia, idiaz-ca` (frontend) | `PATCH /api/auth/profile`, avatar upload (JPEG/PNG/WebP ≤ 2 MB) or generated default avatar, profile page, online status |
| Web-based game (Major) | 2 | `simgarci` | Unity WebGL Lunar Lander: ENDLESS + RACE with clear win/lose rules |
| Remote players (Major) | 2 | `simgarci` (game) + `adiescr` (server) | Two browsers/devices race in real time on a shared seed; server arbitrates landed/crash/disconnect/timeout; ready/GO handshake |
| ORM (Minor) | 1 | `adiescr` | Drizzle ORM over Supabase Postgres |
| Gamification (Minor) | 1 | `adiescr` (backend) + `agarcia, idiaz-ca` (frontend) | Achievements with tiers in DB + leaderboard + level from total score, all persistent with visual feedback |
| Game statistics & match history (Minor) | 1 | `adiescr` (backend) + `agarcia, idiaz-ca` (frontend) | `/matches` and profile summary: played/landed counters, dated results paginated, level, leaderboard |
| Spectator mode (Minor) | 1 | `agarcia, idiaz-ca` (web) + `simgarci` (in-game view) | Join a live race by code without a seat (`spectate`); receives start/rival/ended in real time |
| Multiple languages (Minor) | 1 | `agarcia, idiaz-ca` | i18n system: 382 keys × ES/EN/FR (parity enforced by TypeScript), switcher in footer and Settings, cookie + localStorage persistence, legal pages and achievement texts translated. Demo: footer ES/EN/FR |
| OAuth 2.0 Google (Minor) | 1 | `adiescr` (backend) + `agarcia, idiaz-ca` (button/UI) | Google Identity Services → `POST /api/auth/google` → Supabase `signInWithIdToken`. Requires `NEXT_PUBLIC_GOOGLE_CLIENT_ID` + Google provider enabled in Supabase |
| Custom design system (Minor) | 1 | `agarcia, idiaz-ca` | 8 neon accent palettes, custom pixel typography and hand-made pixel icons, 40+ reusable components. Demo: change theme in Settings |
| Advanced search (Minor) | 1 | `agarcia, idiaz-ca` | Achievements: text search + status filters + sorting. Leaderboard: mode/metric/period/scope filters + pagination |
| Game customization (Minor) | 1 | `simgarci` (in-game) + `agarcia, idiaz-ca` (controls/themes in web) | Persistent key rebinding, touch-control modes, neon themes applied to the game HUD/result modal, procedural terrain; defaults always available |

## Individual Contributions

- **adiescr** (Technical Lead): backend and database — architecture and technical decisions, Express API and auth (Supabase), Drizzle schema/migrations and repositories, chat and race WebSocket servers (rooms, queue, referee, rematch), achievements/matches/leaderboard services, tests and Docker/deployment. Main challenge: a race referee that stays fair under latency, disconnects and cheating.
- **agarcia** (Product Owner): product vision and prioritization, and — together with `idiaz-ca` — the entire web frontend: app screens and components (landing, sign-in, profile, social/chat, game menus, settings, legal pages), styles and design system.
- **idiaz-ca** (Project Manager): team coordination and task tracking, and — together with `agarcia` — the entire web frontend: app screens and components (including achievements, leaderboard, match history and the ES/EN/FR language system in the web UI).
- **simgarci** (Developer): the whole game in Unity WebGL — procedural terrain with shared-seed generation for races, lander physics and flight model, ENDLESS mode, asteroids/craters, the rival ship with layered turbine flame and pilot inclination, in-game controls (rebinding, touch) and the race client inside Unity (telemetry with thrust/angle, ready/GO handshake), plus the WebGL builds served by the web. Main challenge: rendering a remote rival faithfully from relayed telemetry while guaranteeing both clients generate the exact same terrain from the shared seed.

## Resources

**This repo (parent):**

- [`docs/GUIA-EQUIPO.md`](docs/GUIA-EQUIPO.md) — daily submodule workflow.
- [`docs/ARQUITECTURA.md`](docs/ARQUITECTURA.md) — why several repos, planned evolution.
- [`docs/specs/`](docs/specs/) — race multiplayer design spec ([`2026-12-17-race-multiplayer-design.md`](docs/specs/2026-12-17-race-multiplayer-design.md)).

**Database** (parent repo):

- [`database/README.md`](database/README.md) — index of the database documentation: table map, migration table (0000–0006) and database rules. Per-table fichas and cross-table flows are linked from [Database Schema](#database-schema) above ([`database/tablas/`](database/tablas/) and [`database/flujos/`](database/flujos/)).

**Frontend** (general guide in [`frontend/README.md`](frontend/README.md), with visual map and screenshots):

- [`frontend/docs/MULTIPLAYER.md`](frontend/docs/MULTIPLAYER.md) — online race: rules, guests, WebSocket protocol, achievements.
- [`frontend/docs/UNITY.md`](frontend/docs/UNITY.md) — the game module: scripts, builds, match flow.
- [`frontend/docs/LOGROS.md`](frontend/docs/LOGROS.md) — achievements catalog in DB, thresholds and seeding.
- [`frontend/docs/USO.md`](frontend/docs/USO.md) — local startup, login failures, branches and commits.
- [`frontend/docs/I18N.md`](frontend/docs/I18N.md) — ES/EN/FR translations: how it works, how to add keys, files involved.
- Historical backend-request plans (already implemented): [`frontend/docs/BACKEND-PEDIDO.md`](frontend/docs/BACKEND-PEDIDO.md), [`frontend/docs/BACKEND-PROFILE-PLAN.md`](frontend/docs/BACKEND-PROFILE-PLAN.md), [`frontend/docs/BACKEND-AVATAR-PHOTO-PLAN.md`](frontend/docs/BACKEND-AVATAR-PHOTO-PLAN.md), [`frontend/docs/BACKEND-LEVEL-PLAN.md`](frontend/docs/BACKEND-LEVEL-PLAN.md).
- Tooling/agent notes: [`frontend/AGENTS.md`](frontend/AGENTS.md), [`frontend/CLAUDE.md`](frontend/CLAUDE.md).

**Backend** (general guide in [`backend/README.md`](backend/README.md); full reference in [`backend/docs/API.md`](backend/docs/API.md); [`backend/docs/Routes-API.md`](backend/docs/Routes-API.md) — routes at a glance):

- Race & chat: [`backend/docs/RACE.md`](backend/docs/RACE.md) — race system (referee, guests, protocol, achievements); [`backend/docs/CHAT.md`](backend/docs/CHAT.md) — chat protocol, persistence and reconnection.
- Auth & users: [`backend/docs/AUTH.md`](backend/docs/AUTH.md) — authentication flows; [`backend/docs/GOOGLE_AUTH.md`](backend/docs/GOOGLE_AUTH.md) — Google OAuth setup and flow; [`backend/docs/PASSWORD_RECOVERY.md`](backend/docs/PASSWORD_RECOVERY.md) — password recovery; [`backend/docs/PERFIL.md`](backend/docs/PERFIL.md) — profile configuration (name, email, theme, avatar, level).
- Data: [`backend/docs/ORM.md`](backend/docs/ORM.md) — Drizzle layer, schema and migrations; [`backend/docs/SUPABASE.md`](backend/docs/SUPABASE.md) — Supabase connection and key policy; [`backend/docs/LEADERBOARD.md`](backend/docs/LEADERBOARD.md) — recording matches and reading the ranking with filters; [`backend/docs/ENV.md`](backend/docs/ENV.md) — environment variables; [`backend/docs/TECNOLOGIAS.md`](backend/docs/TECNOLOGIAS.md) — what each piece of the stack is and how it is used here.
- Development & deployment: [`backend/docs/TESTS.md`](backend/docs/TESTS.md) — writing tests and pre-merge checklist; [`backend/docs/USO.md`](backend/docs/USO.md) — repo scope, branch map, PR flow and commit convention; [`backend/docs/DEPLOY.md`](backend/docs/DEPLOY.md) — deployment.

Classic references: Next.js and React documentation, Express, Drizzle ORM, Supabase (Auth/Postgres/RLS), MDN WebSockets and WebGL guides, Unity WebGL build documentation.

**Use of AI**: OpenCode (Muse) and Muse were used as coding assistants for repetitive implementation, refactoring ideas, test scaffolding and documentation drafts (a small number of Git commits carry those identities). Every AI-assisted change was reviewed, understood, tested and is explainable by the team members who merged it; no module depends on code the team cannot explain.

## Licenses

Team-authored code in **all three repositories** (parent,
`frontend/`, `backend/`) is released under the **MIT License**
since 23/12/2026 — see the `LICENSE` file at each repo root
(© 2026 idiaz-ca, adiescr, agarcia, simgarci). MIT was chosen
because it is short, compatible with the MIT/ISC pieces already
inside the codebase, and carries no copyleft that would
complicate distributing the Unity WebGL build.

That only covers the team's own code. Third-party pieces keep
their own terms: npm dependencies (MIT/ISC/Apache-2.0 — see
each `package.json`), the Google Fonts families (SIL OFL 1.1),
the MIT-adapted Bencho components and pixelarticons set, and
the Unity engine/build (Unity Personal terms). The full map
for the frontend is in
[`frontend/docs/LICENCIAS.md`](frontend/docs/LICENCIAS.md);
the same principles apply in the backend.

## Known Limitations

- Race rooms and chat presence are in-memory on a single instance; restarting the backend ends live races (the server applies the disconnect rules).
- If a socket drops mid-race the race ends with the referee's rules instead of resuming the same race; the client reconnects automatically after it.
- Guests play races/chat-adjacent flows but save no stats or achievements.
- The free Render tier sleeps after ~15 minutes without traffic, so the first request can take up to a minute to wake the backend.
- Texts inside the Unity canvas are not translated; the whole web UI is.
