# Guía de equipo — submódulos de Transcendence

Cómo clonar, trabajar a diario y no romper los punteros de los submódulos.
Repo padre: `git@github.com:adrian-9559/Transcendence.git`

## 1. Requisitos

- `git >= 2.30`, `docker`, acceso SSH a GitHub (clave en Settings > SSH keys).
- Permiso de colaborador en los 3 repos privados.

## 2. Clonado correcto (obligatorio)

```bash
git clone --recurse-submodules git@github.com:adrian-9559/Transcendence.git
cd Transcendence
```

Si ya clonaste SIN la flag y ves `backend/` o `frontend/` vacíos:

```bash
git submodule update --init --recursive
```

## 3. Ciclo de trabajo diario

```bash
# 1. Actualizar padre + hijos
git pull
git submodule update --remote --merge

# 2. Trabajar DENTRO del hijo, nunca código en la raíz
cd backend   # o cd frontend
git checkout -b feat/mi-cambio
# ... editar ...
git add -A && git commit -m "feat: mi cambio" && git push -u origin feat/mi-cambio
# abrir PR en GitHub del repo hijo, merge a main

# 3. Volver al padre y actualizar el puntero
cd ..
git add backend   # registra el nuevo commit del hijo
git commit -m "chore: update backend pointer"
git push
```

## 4. Regla de oro

> **1º commit + push en el HIJO, 2º commit del puntero en el PADRE.**
> Si publicas el padre sin haber pusheado el hijo, el equipo verá un puntero roto
> (error `error: no such commit` al hacer `submodule update`).

## 5. Dónde va cada cosa

- `backend/` → solo código backend. Nada de frontend ni SQL suelto.
- `frontend/` → solo código frontend.
- `database/` → `init.sql` y migraciones `NNN_descripcion.sql`. No guardar credenciales.
- Raíz → `docker-compose.yml`, `.gitignore`, docs. Sin stack definido aún:
  cuando se elija, el compose levantará `backend + frontend + postgres`.

## 6. Errores comunes

| Síntoma | Causa | Solución |
|---|---|---|
| `backend/` vacío tras clonar | faltó `--recurse-submodules` | `git submodule update --init --recursive` |
| `no such commit <sha> in submodule` | se pusheó el padre sin pushear el hijo | entrar al hijo, `git push`, luego reintentar |
| Cambios "desaparecen" en `git status` del padre | se editó dentro del hijo | commitear dentro del hijo primero (§3) |
| `HEAD detached` dentro de `backend/` | `submodule update` deja detached | `cd backend && git checkout main && git pull` |
| `remote origin already exists` | el `remote add` ya se hizo antes | saltarlo e ir directo al `push` |

## Anexo: setup inicial (ya realizado, solo referencia)

```bash
cd backend && git remote add origin git@github.com:adrian-9559/Transcendence-backend.git && git push -u origin main && cd ..
cd frontend && git remote add origin git@github.com:adrian-9559/Transcendence-frontend.git && git push -u origin main && cd ..
git remote add origin git@github.com:adrian-9559/Transcendence.git && git push -u origin main
```
