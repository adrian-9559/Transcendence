# Transcendence — orquestación Docker estilo Inception.
#   make        -> levanta todo (build + migraciones vía DB_SYNC=true)
#   make down   -> para sin borrar datos
#   make clean  -> para + borra contenedores/red (conserva la BD)
#   make fclean -> borra TODO incluidos volúmenes (la BD se pierde)
#   make re     -> fclean + all
#
# Requiere: Docker + plugin compose, y un `.env` (ver .env.example).

# Detecta `docker compose` (plugin v2) o `docker-compose` (v1).
DOCKER_COMPOSE := $(shell \
	if docker compose version >/dev/null 2>&1; then echo "docker compose"; \
	elif command -v docker-compose >/dev/null 2>&1; then echo "docker-compose"; \
	else echo "MISSING"; fi)

COMPOSE_FILE := docker-compose.yml
DATA_DIR := data

.PHONY: all build up down start stop restart ps logs logs-backend logs-frontend logs-db \
	check-env check-docker update clean fclean re help demo

all: check-docker check-env
	@mkdir -p $(DATA_DIR)
	$(DOCKER_COMPOSE) -f $(COMPOSE_FILE) up --build -d
	@echo ""
	@echo "Esperando a que el backend responda..."
	@for i in $$(seq 1 30); do \
		if $(DOCKER_COMPOSE) -f $(COMPOSE_FILE) exec -T backend wget -q --spider http://localhost:3000/health >/dev/null 2>&1; then break; fi; \
		sleep 2; \
	done
	@$(MAKE) --no-print-directory demo || echo "AVISO: no se pudo crear el usuario demo (revisa SUPABASE_SERVICE_ROLE_KEY en .env). El stack sigue arriba; puedes reintentarlo con: make demo"
	@echo ""
	@echo "Transcendence arriba:"
	@echo "  web (HTTPS) -> https://localhost:8443"
	@echo "                 (certificado autofirmado: acéptalo una vez en el navegador)"
	@echo "  http://localhost:8080 redirige a https"
	@echo "  postgres    -> 127.0.0.1:5432"
	@echo "  carrera multijugador -> https://localhost:8443/game (RACE, con o sin cuenta)"
	@echo ""
	@echo "Sigue los arranques con: make logs"

# Alias explícito de `all` para quien venga de Inception.
up: all

# Crea (o restablece) el usuario demo en el proyecto de Supabase del .env.
demo:
	$(DOCKER_COMPOSE) -f $(COMPOSE_FILE) exec -T backend node scripts/create-demo-user.mjs

build: check-docker
	$(DOCKER_COMPOSE) -f $(COMPOSE_FILE) build

down:
	$(DOCKER_COMPOSE) -f $(COMPOSE_FILE) down --remove-orphans

start: check-docker
	$(DOCKER_COMPOSE) -f $(COMPOSE_FILE) start

stop:
	$(DOCKER_COMPOSE) -f $(COMPOSE_FILE) stop

restart: stop start

ps:
	$(DOCKER_COMPOSE) -f $(COMPOSE_FILE) ps

logs:
	$(DOCKER_COMPOSE) -f $(COMPOSE_FILE) logs -f

logs-backend:
	$(DOCKER_COMPOSE) -f $(COMPOSE_FILE) logs -f backend

logs-frontend:
	$(DOCKER_COMPOSE) -f $(COMPOSE_FILE) logs -f frontend

logs-db:
	$(DOCKER_COMPOSE) -f $(COMPOSE_FILE) logs -f postgres

# Trae los submódulos a su rama remota (backend/frontend).
update:
	git submodule update --init --recursive
	git submodule update --remote --merge

# Para contenedores/red pero CONSERVA el volumen pgdata (la BD sobrevive).
clean:
	$(DOCKER_COMPOSE) -f $(COMPOSE_FILE) down --remove-orphans

# BORRA TODO: contenedores, red, volúmenes e imágenes del proyecto.
# La base de datos local se pierde. Pide confirmación.
fclean:
	@echo "Esto borra contenedores, volúmenes (BD local) e imágenes de Transcendence."
	@printf "Escribe SI para continuar: "; read ans; \
	if [ "$$ans" = "SI" ]; then \
		$(DOCKER_COMPOSE) -f $(COMPOSE_FILE) down -v --rmi all --remove-orphans; \
		rm -rf $(DATA_DIR); \
		echo "Limpieza total hecha."; \
	else \
		echo "Cancelado."; \
	fi

re: clean
	$(MAKE) all

check-docker:
	@if [ "$(DOCKER_COMPOSE)" = "MISSING" ]; then \
		echo "ERROR: no se encontró 'docker compose' ni 'docker-compose'."; \
		echo "Instala Docker Desktop (Mac) o docker-ce + compose plugin (Linux)."; \
		exit 1; \
	fi
	@docker info >/dev/null 2>&1 || { \
		echo "ERROR: el daemon de Docker no responde. Ábrelo e inténtalo de nuevo."; \
		exit 1; }

# Falla pronto con mensaje claro si falta el .env o un secreto obligatorio.
check-env:
	@if [ ! -f .env ]; then \
		echo "ERROR: falta .env. Copia la plantilla y rellénala:"; \
		echo "  cp .env.example .env"; \
		echo "  (SESSION_SECRET con: openssl rand -base64 32)"; \
		exit 1; \
	fi
	@for v in SUPABASE_URL SUPABASE_ANON_KEY SESSION_SECRET; do \
		val=$$(grep -E "^$$v=" .env | cut -d= -f2- | tr -d '\r' | sed 's/^[[:space:]]*//;s/[[:space:]]*$$//'); \
		case "$$val" in \
			""|tu-*|*tu-proyecto*|xxxx*|changeme*) \
				echo "ERROR: .env sin valor real para $$v (ver .env.example)."; \
				exit 1;; \
		esac; \
	done

help:
	@echo "Uso: make [objetivo]"
	@echo ""
	@echo "  all / up       levanta todo con build (por defecto)"
	@echo "  build          solo construye imágenes"
	@echo "  down           para sin borrar datos"
	@echo "  start/stop     arranca/para sin recrear"
	@echo "  restart        stop + start"
	@echo "  ps             estado de los servicios"
	@echo "  logs           logs de todo (backend/frontend/db)"
	@echo "  clean          down (conserva la BD)"
	@echo "  fclean         borra TODO incluida la BD (pide SI)"
	@echo "  re             clean + all"
	@echo "  demo           crea/restablece el usuario demo de prueba"
	@echo "  update         actualiza submódulos backend/frontend"
