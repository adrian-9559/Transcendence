# Transcendence — Monorepo con submódulos (privado)

Repo padre que orquesta el proyecto en equipo. El código vive en los submódulos;
aquí solo hay orquestación (`docker-compose.yml`), BD (`database/`) y punteros Git.

**Repos:**

| Carpeta     | Repo GitHub (privado)                              | Contenido              |
|-------------|-----------------------------------------------------|------------------------|
| `backend/`  | `git@github.com:adrian-9559/Transcendence-backend.git`  | API, juego, chat, auth |
| `frontend/` | `git@github.com:adrian-9559/Transcendence-frontend.git` | SPA, vistas, estilos   |
| `database/` | *(carpeta simple, no es repo)*                      | `init.sql`, migraciones|

## Documentación

- **[docs/GUIA-EQUIPO.md](docs/GUIA-EQUIPO.md)** — operativa diaria: clonar,
  actualizar, crear features, errores comunes. Léela antes de tu primer `commit`.
- **[docs/ARQUITECTURA.md](docs/ARQUITECTURA.md)** — por qué varios repositorios,
  alternativas descartadas, modelo de ramas y evolución prevista.
