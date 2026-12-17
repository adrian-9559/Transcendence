# Arquitectura de repositorios

## ¿Por qué varios repos?

Documento de decisión para el equipo. Explica por qué Transcendence no es
un único repositorio con tres carpetas, qué alternativas se descartaron
y qué implica la opción elegida en el día a día.

Lectura operativa (el cómo): [GUIA-EQUIPO.md](GUIA-EQUIPO.md).

## 1. El problema

Transcendence es un proyecto web en equipo con tres áreas con ritmos distintos:

- **Backend:** API, lógica del juego Pong en tiempo real, chat, autenticación.
- **Frontend:** SPA, vistas del juego, perfiles, estilos.
- **Base de datos:** schema, migraciones, seeds.

Si todo vive mezclado en un solo historial Git, cada `git log`, cada PR y cada
conflicto mezcla áreas que no se tocan entre sí. Con varias personas tocando
el mismo repo a la vez, el ruido crece y la responsabilidad se diluye
("¿quién rompió `main`? ¿el cambio de la API o el del CSS?").

## 2. Opciones evaluadas

| Opción | Cómo es | A favor | En contra |
|---|---|---|---|
| **A. Monorepo simple** (una carpeta por área) | 1 repo, `backend/`, `frontend/`, `database/` | Cero fricción Git; un solo clone/PR | Un historial mezcla todo; sin permisos por área; un `main` roto bloquea a todos |
| **B. Submódulos (elegida)** | 1 repo padre + `backend` y `frontend` como repos hijos | Historial y PRs por área; permisos por repo; el padre fija combinaciones que funcionan | Curva de aprendizaje Git (doble commit); carpetas vacías si se clona mal |
| **C. Repos totalmente separados** (sin padre) | 3 repos sin vínculo | Máxima independencia | Nada garantiza qué versión de backend funciona con qué frontend; el `docker-compose` huérfano; onboarding confuso |
| **D. Subtree / monorepo con tooling** (Nx, Turborepo) | 1 repo con sincronización avanzada | Potente a gran escala | Sobredimensionado sin stack definido y sin equipo grande; añade tooling antes que código |

## 3. Decisión

**Opción B: repositorio padre `Transcendence` + dos submódulos
(`Transcendence-backend`, `Transcendence-frontend`) + `database/` como
carpeta simple del padre.**

```text
Transcendence/                        <- "manifiesto": qué versiones combinan
├── .gitmodules                       <- mapa backend/frontend -> URL + rama
├── docker-compose.yml                <- levanta el conjunto (cuando haya stack)
├── database/                         <- schema y migraciones (carpeta, no repo)
├── backend/    -> Transcendence-backend   (repo: API, juego, auth)
└── frontend/   -> Transcendence-frontend  (repo: SPA, vistas)
```

El padre **no contiene código**: contiene *punteros*. Cada puntero (gitlink)
dice "el backend que funciona con este estado del proyecto es el commit
`82b01a4`". Así el padre es siempre una **combinación verificada** de piezas.

## 4. Por qué: motivos uno por uno

1. **Responsabilidad clara.** Cada miembro (o pareja) es dueño de su repo:
   sus ramas, sus PRs, sus reviews. En la defensa del proyecto cada uno
   explica su historial, no un log mezclado.
2. **PRs y reviews por área.** Un cambio de CSS no espera ni bloquea la review
   de la API. Los PRs son pequeños y revisables.
3. **Permisos por repo.** GitHub permite colaboradores y reglas de protección
   de `main` distintas por repositorio (p. ej. exigir review en backend y no
   en frontend, o viceversa). En un monorepo simple esto no existe.
4. **Historial limpio y separable.** `git log` del backend cuenta solo la
   historia del backend. Si un área se reescribe, su historial no contamina
   a las demás.
5. **Reproducibilidad.** El padre fija commits exactos de cada hijo: cualquier
   clon del padre en cualquier momento reconstruye el mismo conjunto.
   Con repos sueltos (opción C) nadie sabría qué backend casa con qué frontend.
6. **CI independiente (futuro).** Cada hijo podrá tener su workflow
   (lint/test/build) sin disparar el del resto del proyecto.
7. **Conflictos localizados.** Dos personas en áreas distintas jamás generan
   un conflicto de merge entre sí.

## 5. Por qué `database/` NO es un submódulo

Se valoró y se descartó deliberadamente:

- Su contenido real son 1–3 archivos (`init.sql`, migraciones, seeds): no tiene
  ciclo de vida propio, ni ramas, ni PRs frecuentes que justifiquen un repo.
- Como tercer submódulo obligaría al doble-commit también para cambios de
  schema triviales, multiplicando la fricción justo donde menos valor aporta.
- El schema evoluciona **junto al `docker-compose.yml`** del padre (el compose
  monta `init.sql` en Postgres), así que tiene sentido que vivan en el mismo
  historial: un commit del padre = "infra que levanta junta".

Regla: si algún día la BD crece (migraciones complejas, equipo dedicado),
se puede extraer a submódulo sin reescribir nada. Hoy sería sobreingeniería.

## 6. Costes honestos de los submódulos (y cómo se pagan)

| Coste | Mitigación |
|---|---|
| Doble commit (hijo + puntero en padre) | Regla de oro en la guía: hijo primero, padre después |
| Clon deja carpetas vacías | `git clone --recurse-submodules` (documentado y verificado) |
| Puntero roto si se publica el padre sin pushear el hijo | Orden estricto + tabla de errores en la guía |
| `HEAD detached` tras `submodule update` | Volver a `main` en el hijo antes de ramificar (ver guía §7) |
| Más repos que administrar en GitHub | Son 3 privados con el mismo equipo; coste despreciable |

Si el equipo decide que la fricción supera el beneficio, la salida es simple:
absorber un hijo como carpeta normal (`git rm --cached backend` + copiar
contenido). No hay callejones sin salida.

## 7. Modelo de ramas y versionado

- **Hijos:** `main` (protegida, solo vía PR) + ramas `feat/*`, `fix/*`.
  Convención de commits: `feat:`, `fix:`, `docs:`, `chore:`.
- **Padre:** `main` + commits de dos tipos: `chore: update <hijo> pointer`
  (tras cada merge en un hijo) y cambios de infra/docs (`database/`,
  `docker-compose.yml`, `docs/`). **No se crean ramas de feature en el padre.**
- Versionar = mover punteros. Una "release" del proyecto es un commit del
  padre con los tres punteros fijados y probados juntos.

## 8. Estado y evolución

Hecho:

1. Scaffolding completo en cada hijo (Next 16 + Unity WebGL en el
   frontend; Express 5 + Drizzle/Supabase en el backend).
2. `docker-compose.yml` + `Makefile` en el padre con los tres servicios
   (postgres local híbrido: datos en Docker, Auth en Supabase Cloud).
3. Despliegue continuo: Vercel (frontend) y Render (backend) desde
   `main` de cada hijo; Supabase Cloud como BD/Auth de producción.

Pendiente:

4. Protección de `main` en los 3 repos + `CODEOWNERS` por área.
5. Workflows de CI por hijo; el padre ya valida que el conjunto levanta
   con `make`.
