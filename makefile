GITHUB_SA=
PYTHONPATH=.
DOCUMENT_DOCKER_PATH=Documentation/docker-compose.yml
LOCAL_INFRA_ENV_FILE=docker/envs.local
LOCAL_INFRA_ENV_EXAMPLE=docker/envs.example
LOCAL_INFRA_REDIS_ACL=docker/secrets/redis-users.acl
LOCAL_INFRA_OPENBAO_UNSEAL_KEY=docker/secrets/unseal-key.txt
LOCAL_INFRA_COMPOSE_FILES=-f docker/network.yaml -f docker/volume.yaml -f docker/postgres.yaml -f docker/redis.yaml -f docker/kafka.yaml -f docker/arcade-db.yaml -f docker/rustfs.yaml -f docker/openbao.yaml
LOCAL_INFRA_COMPOSE=docker compose $(LOCAL_INFRA_COMPOSE_FILES) --env-file $(LOCAL_INFRA_ENV_FILE)
LOCAL_INFRA_VOLUME_DATA_DIRS=volumes/postgres volumes/redis/data/redis volumes/redis/backups volumes/kafka/data volumes/arcade-db/databases volumes/arcade-db/config volumes/arcade-db/backups volumes/rustfs/data volumes/openbao/data

DOCKER_TAG=xxxxxxxxx # https://generate-random.org/hashes md5 128 -> lower

.PHONY: help docs-up docs-down infra-check infra-config infra-up infra-down infra-ps infra-logs

define find.functions
	@fgrep -h "##" $(MAKEFILE_LIST) | fgrep -v fgrep | sed -e 's/\\$$//' | sed -e 's/##//'
endef

help:
	@echo 'The following commands can be used.'
	$(call find.functions)

docs-up: ## Execute docker compose up for docs
	docker compose -f $(DOCUMENT_DOCKER_PATH) up -d 
	docker ps -a

docs-down: ## Drop the container
	docker compose -f $(DOCUMENT_DOCKER_PATH) down 

infra-check: ## Verify local env, secrets (Redis ACL / OpenBao seal key), and 0700 non-root volume prerequisites
	@missing=0; \
	if [ ! -f "$(LOCAL_INFRA_ENV_FILE)" ]; then \
		echo "[MISSING] $(LOCAL_INFRA_ENV_FILE) — create it from template:"; \
		echo "  cp $(LOCAL_INFRA_ENV_EXAMPLE) $(LOCAL_INFRA_ENV_FILE) && chmod 600 $(LOCAL_INFRA_ENV_FILE)"; \
		echo "  Then replace every [[REPLACE_WITH_...]] placeholder before startup."; \
		missing=1; \
	elif ! python3 -c 'import base64, pathlib, re, sys; lines = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8").splitlines(); matches = [l.split("=", 1)[1].strip().strip("\"").strip("\x27") for l in lines if l.strip().startswith("KAFKA_CLUSTER_ID=")]; cid = matches[-1] if matches else ""; ok = bool(cid) and "REPLACE_WITH" not in cid and bool(re.fullmatch(r"[A-Za-z0-9_][A-Za-z0-9_-]{21}(?:==)?", cid)); raw = base64.urlsafe_b64decode(cid if cid.endswith("==") else cid + "==") if ok else b""; sys.exit(0 if (len(raw) == 16 and raw not in (b"\x00" * 16, b"\x00" * 15 + b"\x01")) else 1)' "$(LOCAL_INFRA_ENV_FILE)"; then \
		echo "[INVALID] KAFKA_CLUSTER_ID in $(LOCAL_INFRA_ENV_FILE) — KRaft requires a 22-char URL-safe base64 16-byte UUID (plain-text strings fail storage format):"; \
		echo "  python3 -c 'import uuid, base64; print(next(s for _ in iter(int, 1) if not (s := base64.urlsafe_b64encode(uuid.uuid4().bytes).decode().rstrip(\"=\")).startswith(\"-\")))'"; \
		missing=1; \
	fi; \
	if [ ! -f "$(LOCAL_INFRA_REDIS_ACL)" ]; then \
		echo "[MISSING] $(LOCAL_INFRA_REDIS_ACL) — create it with restricted non-root ownership (999:1000):"; \
		echo "  mkdir -p docker/secrets && chmod 700 docker/secrets"; \
		echo "  cp docker/redis/users.acl.example $(LOCAL_INFRA_REDIS_ACL)"; \
		echo "  chmod 400 $(LOCAL_INFRA_REDIS_ACL) && sudo chown 999:1000 $(LOCAL_INFRA_REDIS_ACL)"; \
		missing=1; \
	fi; \
	if [ ! -f "$(LOCAL_INFRA_OPENBAO_UNSEAL_KEY)" ]; then \
		echo "[MISSING] $(LOCAL_INFRA_OPENBAO_UNSEAL_KEY) — generate a 32-byte static seal key with restricted non-root ownership (100:1000):"; \
		echo "  mkdir -p docker/secrets && chmod 700 docker/secrets"; \
		echo "  openssl rand -out $(LOCAL_INFRA_OPENBAO_UNSEAL_KEY) 32"; \
		echo "  chmod 400 $(LOCAL_INFRA_OPENBAO_UNSEAL_KEY) && sudo chown 100:1000 $(LOCAL_INFRA_OPENBAO_UNSEAL_KEY)"; \
		missing=1; \
	fi; \
	if [ ! -d "volumes/postgres" ]; then \
		echo "[MISSING] volumes/postgres — pre-create with chmod 700 and non-root UID:GID 70:70 (postgres:17.4-alpine):"; \
		echo "  mkdir -p volumes/postgres"; \
		echo "  chmod 700 volumes/postgres"; \
		echo "  sudo chown -R 70:70 volumes/postgres"; \
		missing=1; \
	fi; \
	for dir in volumes/redis/data/redis volumes/redis/backups; do \
		if [ ! -d "$$dir" ]; then \
			echo "[MISSING] $$dir — pre-create with chmod 700 and non-root UID:GID 999:1000 (redis:7.4.2-alpine):"; \
			echo "  mkdir -p volumes/redis/data/redis volumes/redis/backups"; \
			echo "  chmod 700 volumes/redis volumes/redis/data volumes/redis/data/redis volumes/redis/backups"; \
			echo "  sudo chown -R 999:1000 volumes/redis"; \
			missing=1; \
			break; \
		fi; \
	done; \
	if [ ! -d "volumes/kafka/data" ]; then \
		echo "[MISSING] volumes/kafka/data — pre-create with chmod 700 and non-root UID:GID 1000:1000 (apache/kafka:3.9.0):"; \
		echo "  mkdir -p volumes/kafka/data"; \
		echo "  chmod 700 volumes/kafka volumes/kafka/data"; \
		echo "  sudo chown -R 1000:1000 volumes/kafka"; \
		missing=1; \
	fi; \
	for dir in volumes/arcade-db/databases volumes/arcade-db/config volumes/arcade-db/backups; do \
		if [ ! -d "$$dir" ]; then \
			echo "[MISSING] $$dir — pre-create with chmod 700 and non-root UID:GID 1000:1000 (arcadedata/arcadedb:25.3.1):"; \
			echo "  mkdir -p volumes/arcade-db/databases volumes/arcade-db/config volumes/arcade-db/backups"; \
			echo "  chmod 700 volumes/arcade-db volumes/arcade-db/databases volumes/arcade-db/config volumes/arcade-db/backups"; \
			echo "  sudo chown -R 1000:1000 volumes/arcade-db"; \
			missing=1; \
			break; \
		fi; \
	done; \
	if [ ! -d "volumes/rustfs/data" ]; then \
		echo "[MISSING] volumes/rustfs/data — pre-create with chmod 700 and non-root UID:GID 10001:10001 (rustfs/rustfs:1.0.7):"; \
		echo "  mkdir -p volumes/rustfs/data"; \
		echo "  chmod 700 volumes/rustfs volumes/rustfs/data"; \
		echo "  sudo chown -R 10001:10001 volumes/rustfs"; \
		missing=1; \
	fi; \
	if [ ! -d "volumes/openbao/data" ]; then \
		echo "[MISSING] volumes/openbao/data — pre-create with chmod 700 and non-root UID:GID 100:1000 (quay.io/openbao/openbao:2.5.1):"; \
		echo "  mkdir -p volumes/openbao/data"; \
		echo "  chmod 700 volumes/openbao volumes/openbao/data"; \
		echo "  sudo chown -R 100:1000 volumes/openbao"; \
		missing=1; \
	fi; \
	if [ "$$missing" -ne 0 ]; then \
		echo ""; \
		echo "Aborted to prevent Docker from auto-creating 0755 root:root host directories or starting with missing secrets."; \
		exit 1; \
	fi; \
	echo "All local infra prerequisites are present."

infra-config: ## Validate local PostgreSQL, Redis, Kafka, ArcadeDB, RustFS, and OpenBao Docker Compose configuration
	@env_file="$(LOCAL_INFRA_ENV_FILE)"; \
	if [ ! -f "$$env_file" ]; then \
		env_file="$(LOCAL_INFRA_ENV_EXAMPLE)"; \
		echo "Notice: $(LOCAL_INFRA_ENV_FILE) not found; validating against $$env_file."; \
	fi; \
	docker compose $(LOCAL_INFRA_COMPOSE_FILES) --env-file "$$env_file" config >/dev/null && \
	echo "Docker Compose configuration is valid ($$env_file)."

infra-up: infra-check ## Start local PostgreSQL, Redis, Kafka, ArcadeDB, RustFS, and OpenBao services
	$(LOCAL_INFRA_COMPOSE) up -d
	$(LOCAL_INFRA_COMPOSE) ps

infra-down: ## Stop local PostgreSQL, Redis, Kafka, ArcadeDB, RustFS, and OpenBao services and clean volume data (preserving folder structure)
	@env_file="$(LOCAL_INFRA_ENV_FILE)"; \
	if [ ! -f "$$env_file" ]; then env_file="$(LOCAL_INFRA_ENV_EXAMPLE)"; fi; \
	docker compose $(LOCAL_INFRA_COMPOSE_FILES) --env-file "$$env_file" down
	@if [ -d "volumes" ]; then \
		clean_script='set -e; \
			for dir in $(LOCAL_INFRA_VOLUME_DATA_DIRS); do \
				if [ -d "$$dir" ]; then find "$$dir" -mindepth 1 -delete; fi; \
			done; \
			find volumes ! -type d -delete'; \
		if [ "$$(id -u)" -eq 0 ]; then \
			sh -c "$$clean_script"; \
		else \
			need_sudo=0; \
			for top in volumes/*; do \
				if [ -e "$$top" ] && { [ ! -r "$$top" ] || [ ! -w "$$top" ] || [ ! -x "$$top" ]; }; then \
					need_sudo=1; \
					break; \
				fi; \
			done; \
			if [ "$$need_sudo" -eq 0 ] && sh -c "$$clean_script" 2>/dev/null; then \
				:; \
			else \
				sudo sh -c "$$clean_script"; \
			fi; \
		fi; \
		echo "Cleaned persistent volume data under volumes/ (directory structure preserved)."; \
	fi

infra-ps: ## Show status of local PostgreSQL, Redis, Kafka, ArcadeDB, RustFS, and OpenBao services
	@env_file="$(LOCAL_INFRA_ENV_FILE)"; \
	if [ ! -f "$$env_file" ]; then env_file="$(LOCAL_INFRA_ENV_EXAMPLE)"; fi; \
	docker compose $(LOCAL_INFRA_COMPOSE_FILES) --env-file "$$env_file" ps

infra-logs: ## Follow logs of local PostgreSQL, Redis, Kafka, ArcadeDB, RustFS, and OpenBao services
	@env_file="$(LOCAL_INFRA_ENV_FILE)"; \
	if [ ! -f "$$env_file" ]; then env_file="$(LOCAL_INFRA_ENV_EXAMPLE)"; fi; \
	docker compose $(LOCAL_INFRA_COMPOSE_FILES) --env-file "$$env_file" logs -f --tail=100


