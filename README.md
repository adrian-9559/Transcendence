# Transcendence

Repo padre que orquesta el proyecto en equipo. El código vive en los submódulos;
aquí solo hay orquestación (`docker-compose.yml`), BD (`database/`) y punteros Git.

**Repos:**

| Carpeta     | Repo GitHub (privado)                              | Contenido              |
|-------------|-----------------------------------------------------|------------------------|
| `backend/`  | `git@github.com:adrian-9559/Transcendence-backend.git`  | API, juego, chat, auth, carrera WS |
| `frontend/` | `git@github.com:adrian-9559/Transcendence-frontend.git` | SPA, vistas, estilos, juego Unity  |
| `database/` | *(carpeta simple, no es repo)*                      | `init.sql`, migraciones|

## Despliegue local con Docker

Modelo híbrido: Postgres local en Docker para los datos (migraciones
Drizzle) + Supabase Cloud solo para Auth. Requiere Docker y un `.env`.

```bash
cp .env.example .env   # rellenar SUPABASE_* y SESSION_SECRET (openssl rand -base64 32)
make                   # build + up: frontend :5500, backend :3000, postgres :5432
make logs              # ver arranques (migraciones: "X migration(s) applied")
make down              # parar sin borrar datos
make fclean            # borrado total (incluye BD local, pide SI)
make re                # clean + all
```

Sin `SESSION_SECRET` o keys de Supabase, `make` falla con mensaje claro
(`make check-env`). El `SUPABASE_DB_URL` del `.env` de desarrollo se ignora
en Docker: el compose apunta siempre al postgres local.

## Documentación

- **[frontend/docs/MULTIPLAYER.md](frontend/docs/MULTIPLAYER.md)** — la
  carrera online (RACE): dos pilotos sin registrarse o con cuenta,
  aleatorio con sesión creada por el servidor, protocolo WebSocket,
  árbitro, logros ACH-010…013 y solución de problemas.
- **[docs/GUIA-EQUIPO.md](docs/GUIA-EQUIPO.md)** — operativa diaria: clonar,
  actualizar, crear features, errores comunes. Léela antes de tu primer `commit`.
- **[docs/ARQUITECTURA.md](docs/ARQUITECTURA.md)** — por qué varios repositorios,
  alternativas descartadas, modelo de ramas y evolución prevista.
