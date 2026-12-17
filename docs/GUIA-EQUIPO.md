# Guía de equipo — uso de los submódulos

El **porqué** de esta organización está en [ARQUITECTURA.md](ARQUITECTURA.md).
Aquí solo el **cómo**: comandos para clonar, trabajar y no romper nada.

Repo padre: `git@github.com:adrian-9559/Transcendence.git`

## 0. Chuleta rápida (el 95 % de los días)

```bash
git pull && git submodule update --remote --merge   # actualizar todo
cd backend   # o cd frontend  →  todo el trabajo se hace AQUÍ dentro
git checkout develop && git pull
git checkout <apartado>   # p. ej. test, autenticacion (ver docs/USO.md del hijo)
# ... editar, commit, push, PR del apartado → develop → main en el repo hijo ...
cd .. && git add backend && git commit -m "chore: update backend pointer" && git push
```

> Regla de oro: **1º commit + push en el HIJO, 2º commit del puntero en el PADRE.**

## 1. Requisitos y acceso

- `git >= 2.30`, `docker`.
- Clave SSH en GitHub (Settings > SSH and GPG keys) — las URLs son SSH.
  Compruébalo con `ssh -T git@github.com` (debe saludarte por tu usuario).
- Ser colaborador en los 3 repos privados (`Transcendence`,
  `Transcendence-backend`, `Transcendence-frontend`).

## 2. Clonar y verificar

```bash
git clone --recurse-submodules git@github.com:adrian-9559/Transcendence.git
cd Transcendence
git submodule status
```

`git submodule status` debe mostrar los dos hijos **sin guion inicial** y con
su SHA, p. ej. ` 82b01a4... backend (heads/main)`. Si ves un `-` delante o las
carpetas están vacías, ejecuta:

```bash
git submodule update --init --recursive
```

## 3. Actualizar cada día (antes de empezar)

```bash
git pull                              # trae el padre (punteros + database/ + docs)
git submodule update --remote --merge # trae lo último de main en cada hijo
```

Qué hace cada línea: la primera actualiza el "manifiesto" (a qué commits
apuntan backend/frontend); la segunda mueve cada hijo a su último `main`
remoto fusionándolo con tu copia local.

Para ver **qué cambió** en los hijos sin entrar en ellos:

```bash
git submodule summary   # commits nuevos por hijo desde tu último pull
git diff                # muestra los punteros (SHA antiguo -> nuevo)
```

## 4. Crear una feature (flujo completo)

Todo el código se escribe **dentro** del hijo. El padre nunca contiene código.
Cada hijo usa su propio mapa de ramas (`main` ← `develop` ← apartados);
el detalle del backend está en su
[docs/USO.md](https://github.com/adrian-9559/Transcendence-backend/blob/main/docs/USO.md).

```bash
cd backend                      # o cd frontend
git checkout develop && git pull
git checkout <apartado>         # p. ej. autenticacion; o crea el tuyo desde develop
# ... editar ...
git add -A
git commit -m "feat: mensajes privados entre usuarios"
git push
```

Luego en GitHub: PR del apartado → `develop` **del repo hijo**, y cuando
`develop` integra lo previsto, PR de `develop` → `main` del hijo
(`Transcendence-backend`, no el padre). Tras el merge a `main`:

```bash
cd backend && git checkout main && git pull && cd ..  # tu hijo ya tiene el merge
git add backend                                        # registra el nuevo puntero
git commit -m "chore: update backend pointer"
git push                                               # publica el puntero
```

### Checklist de release (develop → main del hijo)

1. En el hijo, `develop` al día y suite verde (`npm run test:cov`, e2e).
2. Merge a `main` (con `--no-ff` para dejar marca de release) y push.
3. En el padre: `git add <hijo>`, commit `chore: update <hijo> pointer`, push.
4. Avisar al equipo: `git pull && git submodule update --remote --merge`.

## 5. Mi compañero mergeó algo, ¿qué hago?

Nada en tu rama. Solo actualiza (§3) y sigue:

```bash
git pull && git submodule update --remote --merge
```

Si tu rama de apartado es anterior al merge, rehazla sobre el nuevo `develop`
del hijo (`cd backend && git checkout autenticacion && git merge develop` o `rebase`).

## 6. Dónde va cada cosa

- `backend/` → solo backend. Nada de frontend ni SQL suelto.
- `frontend/` → solo frontend.
- `database/` → `init.sql` (stub local de auth para el Postgres de
  Docker; las migraciones viven en `backend/drizzle/`). Sin
  credenciales; usa `.env` (ignorado) y documenta variables en
  `.env.example`.
- Raíz → `docker-compose.yml`, `.gitignore`, `docs/`. **No se crean ramas de
  feature en el padre**: solo punteros, infra y documentación.

## 7. Convención de commits

- Hijos: `feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:` en minúsculas
  e imperativo ("add", no "added").
- Padre: `chore: update <backend|frontend> pointer` para punteros;
  `docs:`, `chore:` para infra/documentación.

## 8. Comandos útiles

```bash
git submodule status                  # estado de los punteros
git submodule summary                 # qué hay de nuevo en cada hijo
git submodule foreach 'git log --oneline -3'
git submodule foreach 'git status --short'
git -C backend log --oneline -5       # historial de un hijo sin entrar
```

## 9. Errores comunes

| Síntoma | Causa | Solución |
|---|---|---|
| `backend/` vacío tras clonar | faltó `--recurse-submodules` | `git submodule update --init --recursive` |
| `no such commit <sha> in submodule` | se publicó el padre sin pushear el hijo | entrar al hijo, `git push`, reintentar |
| Cambios "desaparecen" en `git status` del padre | se editó dentro del hijo sin commitear allí | commitear + pushear en el hijo primero (§4) |
| `HEAD detached` dentro de `backend/` | `submodule update` deja detached | `cd backend && git checkout main && git pull` antes de ramificar |
| `remote origin already exists` | el `remote add` ya se hizo | saltarlo, ir directo al `push` |
| Quiero deshacer el puntero publicado | commit de puntero erróneo en el padre | `git revert HEAD && git push` (nunca reescribas `main` publicado) |
| Cloné el repo dentro de sí mismo | `git clone` ejecutado en la carpeta equivocada | borrar la carpeta anidada; debe quedar fuera de `Transcendence/` |

## Anexo: setup inicial (ya realizado, solo referencia)

```bash
cd backend && git remote add origin git@github.com:adrian-9559/Transcendence-backend.git && git push -u origin main && cd ..
cd frontend && git remote add origin git@github.com:adrian-9559/Transcendence-frontend.git && git push -u origin main && cd ..
git remote add origin git@github.com:adrian-9559/Transcendence.git && git push -u origin main
```
