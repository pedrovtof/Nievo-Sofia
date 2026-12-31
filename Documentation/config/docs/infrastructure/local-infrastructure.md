# Local Infrastructure Stack (Docker, Kubernetes & Terraform)

## 1. Overview

This document describes the declarative local infrastructure baseline for the **Sofia** platform across three modular layers:

1. **Docker Local Data Stack ([`docker/`](../../../../docker/))**: Modular, one-concern-per-file Compose v2 stack providing persistent local **PostgreSQL**, **Redis**, **Apache Kafka (KRaft)**, **ArcadeDB**, **RustFS (S3)**, and **OpenBao (Secrets)** services on a shared bridge network (`sofia-network`), bound strictly to host loopback (`127.0.0.1`) with hardened non-root containers and host-backed persistent volumes.
2. **Kubernetes Minimal Baseline ([`kubernetes/`](../../../../kubernetes/))**: Declarative, one-resource-per-file Kustomize baseline for the stateless `sofia` API workload with non-root security context, read-only root filesystem, `/api/v1/health` probes, and default-deny least-privilege `NetworkPolicy` (intentionally excluding PostgreSQL, Redis, Kafka, ArcadeDB, RustFS, and OpenBao workloads for now).
3. **Terraform & Terragrunt Local-Only Baseline ([`terraform/`](../../../../terraform/))**: Strictly local Infrastructure as Code using only the `hashicorp/kubernetes` provider (`~> 2.30`) and a local Terraform state backend targeting local Kubernetes clusters (`kind`, `minikube`, `k3d`, `docker-desktop`, `rancher-desktop`, or `microk8s`) with zero cloud dependencies.

> **Security Principle**: All version-controlled environment templates, ACL templates, Kubernetes Secrets, and Terraform secret variables contain **placeholders only** (`[[REPLACE_WITH_...]]`). Never commit local secret files, `.env*` files, `volumes/` data directories, or Terraform state files to Git.

---

## 2. Architecture Overview

The following Mermaid diagram illustrates the local Docker data services, host-backed persistent volumes, loopback port bindings, and the minimal local Kubernetes workload topology:

```mermaid
flowchart LR
    dev["Local Host Clients (127.0.0.1)"]

    subgraph DockerStack ["Docker Local Data Stack (sofia-network)"]
        postgres[("sofia-postgres (postgres:17.4-alpine)")]
        redis[("sofia-redis (redis:7.4.2-alpine)")]
        kafka[["sofia-kafka (apache/kafka:3.9.0 KRaft)"]]
        arcade[("sofia-arcade-db (arcadedb:25.3.1)")]
        rustfs[("sofia-rustfs (rustfs:1.0.7 SNSD)")]
        openbao[["sofia-openbao (openbao:2.5.1 Raft)"]]
        kafka_ctrl["KRaft Controller Quorum (9093 Internal Only)"]
        openbao_raft["OpenBao Raft Cluster (8201 Internal Only)"]

        kafka --- kafka_ctrl
        openbao --- openbao_raft
    end

    subgraph HostVolumes ["Host Persistent Volumes (chmod 700, Non-Root)"]
        vol_postgres[("volumes/postgres (70:70)")]
        vol_redis[("volumes/redis (999:1000)")]
        vol_kafka[("volumes/kafka (1000:1000)")]
        vol_arcade[("volumes/arcade-db (1001:1001)")]
        vol_rustfs[("volumes/rustfs (10001:10001)")]
        vol_openbao[("volumes/openbao (100:1000)")]
    end

    subgraph HostSecrets ["Host Runtime Secrets (docker/secrets, chmod 700)"]
        sec_redis["redis-users.acl (400, 999:1000, :ro)"]
        sec_unseal["unseal-key.txt (400, 100:1000, :ro)"]
    end

    subgraph K8sStack ["Local Kubernetes Baseline (Kustomize / Terragrunt)"]
        ingress_ns["ingress-nginx Namespace"]
        netpol["NetworkPolicy: sofia-netpol"]
        svc["Service: sofia-svc (ClusterIP 80 to 8000)"]
        deploy["Deployment: sofia (Non-Root 1000:1000)"]
        dns["kube-system: kube-dns (53/UDP and 53/TCP)"]

        ingress_ns -->|"TCP 8000"| netpol
        netpol --> svc
        svc --> deploy
        deploy -->|"DNS Egress Only"| dns
    end

    dev -->|"127.0.0.1:5434 (PostgreSQL scram-sha-256)"| postgres
    dev -->|"127.0.0.1:6379 (ACL)"| redis
    dev -->|"127.0.0.1:9094 (EXTERNAL)"| kafka
    dev -->|"127.0.0.1:2480 (HTTP) / 2424 (Binary)"| arcade
    dev -->|"127.0.0.1:9000 (S3 API) / 9001 (Console)"| rustfs
    dev -->|"127.0.0.1:8200 (HTTP API / UI)"| openbao

    postgres --> vol_postgres
    redis --> vol_redis
    kafka --> vol_kafka
    arcade --> vol_arcade
    rustfs --> vol_rustfs
    openbao --> vol_openbao

    sec_redis -.->|"ACL (:ro)"| redis
    sec_unseal -.->|"Static Seal Key (:ro)"| openbao
```

---

## 3. Docker Local Data Stack (`docker/`)

The local Docker layer follows a strict **one concern per file** structure (19 version-controlled files total across 6 services) under [`docker/`](../../../../docker/) using Compose project name `sofia`:

- **Shared Network ([`docker/network.yaml`](../../../../docker/network.yaml))**: Declares the `sofia-network` bridge network shared by all local data services.
- **Host-Backed Persistent Volumes ([`docker/volume.yaml`](../../../../docker/volume.yaml))**: Declares nine bind-mounted named volumes rooted under `${PROJECT_ROOT}/volumes/{postgres,redis,kafka,arcade-db,rustfs,openbao}`.
- **Environment Template ([`docker/envs.example`](../../../../docker/envs.example))**: Placeholder-only variable template copied locally to `docker/envs.local` (uses `PROJECT_ROOT=..` because Docker Compose v2 resolves relative `driver_opts.device` paths from `docker/`).

### 3.1 Mandatory Host Pre-Creation & Security Prerequisites

Before starting Docker Compose for the first time, you **must** pre-create all persistent volume directories with `chmod 700` permissions and matching non-root `chown` ownership, and prepare the local environment file, Redis ACL file, and OpenBao 32-byte static seal key. This prevents Docker from auto-creating world-traversable `0755 root:root` directories that break non-root containers.

Run the following commands from the repository root:

```bash
# 1. Persistent volumes — PostgreSQL (postgres:17.4-alpine -> UID:GID 70:70)
mkdir -p volumes/postgres
chmod 700 volumes/postgres
sudo chown -R 70:70 volumes/postgres

# 2. Persistent volumes — Redis (redis:7.4.2-alpine -> UID:GID 999:1000)
mkdir -p volumes/redis/data/redis volumes/redis/backups
chmod 700 volumes/redis volumes/redis/data volumes/redis/data/redis volumes/redis/backups
chown -R 999:1000 volumes/redis

# 3. Persistent volumes — Apache Kafka (apache/kafka:3.9.0 -> UID:GID 1000:1000)
mkdir -p volumes/kafka/data
chmod 700 volumes/kafka volumes/kafka/data
chown -R 1000:1000 volumes/kafka

# 4. Persistent volumes — ArcadeDB (arcadedata/arcadedb:25.3.1 -> UID:GID 1001:1001)
mkdir -p volumes/arcade-db/databases volumes/arcade-db/config volumes/arcade-db/backups
chmod 700 volumes/arcade-db volumes/arcade-db/databases volumes/arcade-db/config volumes/arcade-db/backups
sudo chown -R 1001:1001 volumes/arcade-db

# 5. Persistent volumes — RustFS (rustfs/rustfs:1.0.7 -> UID:GID 10001:10001)
mkdir -p volumes/rustfs/data
chmod 700 volumes/rustfs volumes/rustfs/data
sudo chown -R 10001:10001 volumes/rustfs

# 6. Persistent volumes — OpenBao (quay.io/openbao/openbao:2.5.1 -> UID:GID 100:1000)
mkdir -p volumes/openbao/data
chmod 700 volumes/openbao volumes/openbao/data
sudo chown -R 100:1000 volumes/openbao

# 7. Local environment file (replace every [[REPLACE_WITH_...]] placeholder)
cp docker/envs.example docker/envs.local
chmod 600 docker/envs.local

# 8. Local Redis ACL file (replace every [[REPLACE_WITH_...]] placeholder to match docker/envs.local)
mkdir -p docker/secrets && chmod 700 docker/secrets
cp docker/redis/users.acl.example docker/secrets/redis-users.acl
chmod 400 docker/secrets/redis-users.acl
chown 999:1000 docker/secrets/redis-users.acl

# 9. Local OpenBao 32-byte static seal key (UID:GID 100:1000)
mkdir -p docker/secrets && chmod 700 docker/secrets
openssl rand -out docker/secrets/unseal-key.txt 32
chmod 400 docker/secrets/unseal-key.txt
sudo chown 100:1000 docker/secrets/unseal-key.txt
```

To generate a valid 22-character URL-safe base64 16-byte UUID for `KAFKA_CLUSTER_ID` in `docker/envs.local` (plain-text strings are rejected by KRaft `Uuid.fromString` during `kafka-storage.sh format`):

```bash
python3 -c 'import uuid, base64; print(next(s for _ in iter(int, 1) if not (s := base64.urlsafe_b64encode(uuid.uuid4().bytes).decode().rstrip("=")).startswith("-")))'
```

### 3.2 Service Specifications

#### PostgreSQL (`sofia-postgres`)
- **Files**: [`docker/postgres.yaml`](../../../../docker/postgres.yaml), [`docker/postgres/postgresql.conf`](../../../../docker/postgres/postgresql.conf), [`docker/postgres/pg_hba.conf`](../../../../docker/postgres/pg_hba.conf)
- **Image & Topology**: `postgres:17.4-alpine` (`POSTGRES_TAG`) in declarative Single-Instance Persistent mode for the default `accounts` database (`POSTGRES_DB=accounts`), isolating `PGDATA=/var/lib/postgresql/data/pgdata` inside named volume `sofia-postgres-data` (`volumes/postgres:/var/lib/postgresql/data`) and initializing clusters with `POSTGRES_INITDB_ARGS="--auth-host=scram-sha-256 --auth-local=scram-sha-256 --data-checksums"`.
- **Ports, Authentication & Configuration**: Exposed internally on `sofia-network` (`5432/tcp`) and bound strictly to host loopback (`127.0.0.1:${POSTGRES_HOST_PORT:-5434}:5432`). Read-only [`postgresql.conf`](../../../../docker/postgres/postgresql.conf) enforces `password_encryption = scram-sha-256`, `hba_file = '/etc/postgresql/pg_hba.conf'`, `unix_socket_directories = '/var/run/postgresql'`, `log_statement = 'ddl'` (`stderr` only, avoiding credential leaks in query logs), `ssl = off` exclusively for local `127.0.0.1` loopback development, and memory/WAL baselines (`shared_buffers = 128MB`, `effective_cache_size = 384MB`, `work_mem = 4MB`, `maintenance_work_mem = 64MB`, `wal_level = replica`). Read-only [`pg_hba.conf`](../../../../docker/postgres/pg_hba.conf) enforces 100% `scram-sha-256` across `local`, host loopback (`127.0.0.1/32`, `::1/128`), and private RFC1918 Docker bridge ranges (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`) — zero `trust`, zero `md5`, and zero `0.0.0.0/0`. Never publish PostgreSQL on `0.0.0.0` without enabling `ssl = on` and switching `host` entries to `hostssl`.
- **Hardening**: Non-root `user: "70:70"`, `read_only: true`, `no-new-privileges:true`, `cap_drop: [ALL]`, `tmpfs` mounts for `/tmp` (`uid=70,gid=70,mode=0750`) and `/var/run/postgresql` (`uid=70,gid=70,mode=2775`), `shm_size: "${POSTGRES_SHM_SIZE:-256mb}"`, read-only config mounts (`:ro`), and placeholder-only credentials supplied via gitignored `docker/envs.local` (`POSTGRES_USER`, `POSTGRES_PASSWORD`, plus role placeholders `POSTGRES_MIGRATION_USER=app_migration_accounts`, `POSTGRES_MIGRATION_PASSWORD`, `POSTGRES_APP_USER=platform_auth`, `POSTGRES_APP_PASSWORD`).
- **Healthcheck & Resources**: `pg_isready -h 127.0.0.1 -p 5432 -U ${POSTGRES_USER} -d ${POSTGRES_DB:-accounts}`; container limits `1.00 CPU / 1G RAM`, reservations `0.25 CPU / 256M RAM`, `stop_grace_period: 60s`.

#### Redis (`sofia-redis`)
- **Files**: [`docker/redis.yaml`](../../../../docker/redis.yaml), [`docker/redis/redis.conf`](../../../../docker/redis/redis.conf), [`docker/redis/users.acl.example`](../../../../docker/redis/users.acl.example)
- **Image & Topology**: `redis:7.4.2-alpine` (`REDIS_TAG`) in declarative Single-Instance Persistent mode.
- **Durability & Memory**: Hybrid AOF + RDB persistence isolated under `dir /data/redis` (`appendonly yes`, `appendfsync everysec`, `aof-use-rdb-preamble yes`, RDB snapshots `900 1`, `300 10`, `60 10000`, `stop-writes-on-bgsave-error yes`), `maxmemory 256mb`, `maxmemory-policy allkeys-lru`.
- **Hardening**: Non-root `user: "999:1000"`, `read_only: true`, `no-new-privileges:true`, `cap_drop: [ALL]`, `tmpfs` for `/tmp` and `/run` (`mode=0750`), `protected-mode yes`, read-only config/ACL mounts, and explicit ACL rules disabling `user default off` while restricting the application user (`-@dangerous -@admin -flushall -flushdb -debug -config -shutdown -module -keys`).
- **Healthcheck & Resources**: Authenticated `redis-cli ping` (`PONG`) via `REDISCLI_AUTH` / `REDIS_HEALTHCHECK_USER`; limits `0.50 CPU / 512M RAM`, reservations `0.10 CPU / 128M RAM`, `stop_grace_period: 60s`.

#### Apache Kafka (`sofia-kafka`)
- **Files**: [`docker/kafka.yaml`](../../../../docker/kafka.yaml), [`docker/kafka/server.properties`](../../../../docker/kafka/server.properties), [`docker/kafka/tools-log4j.properties`](../../../../docker/kafka/tools-log4j.properties)
- **Image & Topology**: `apache/kafka:3.9.0` (`KAFKA_TAG`) in declarative KRaft Single-Node Combined mode (`process.roles=broker,controller`, `node.id=1`, `controller.quorum.voters=1@sofia-kafka:9093`, zero ZooKeeper).
- **Listeners & Governance**: Separated listeners (`INTERNAL://sofia-kafka:9092` on `sofia-network`, `CONTROLLER://sofia-kafka:9093` strictly internal on `sofia-network` paired with `hostname: sofia-kafka` for Apache Kafka 3.9.0 `KAFKA-18281` KRaft controller validation, `EXTERNAL://127.0.0.1:9094` loopback-only), `auto.create.topics.enable=false`, `controlled.shutdown.enable=true`, single-node replication factor `1`, and bounded retention (`168h` / `1 GiB` per partition, `256 MiB` segments, `1 MiB` max message size).
- **Hardening**: Non-root `user: "1000:1000"`, `read_only: true`, `no-new-privileges:true`, `cap_drop: [ALL]`, `tmpfs` for `/tmp`, `/opt/kafka/config`, and `/opt/kafka/logs`, read-only mount at `/mnt/shared/config/server.properties` (merged cleanly at startup by the Kafka wrapper), and read-only mount at `/mnt/shared/config/tools-log4j.properties` seeded at startup into the `tmpfs`-backed `/opt/kafka/config/tools-log4j.properties` before `/etc/kafka/docker/run` so CLI utilities (`kafka-storage.sh`, `kafka-broker-api-versions.sh`) resolve Log4j cleanly under `read_only: true`.
- **Healthcheck & Resources**: `kafka-broker-api-versions.sh --bootstrap-server 127.0.0.1:9092`; JVM heap `KAFKA_HEAP_SIZE=512m` (`-Xms512m -Xmx512m`), container limits `1.00 CPU / 1536M RAM`, reservations `0.25 CPU / 512M RAM`, `stop_grace_period: 60s`.

#### ArcadeDB (`sofia-arcade-db`)
- **Files**: [`docker/arcade-db.yaml`](../../../../docker/arcade-db.yaml), [`docker/arcade-db/server-groups.json`](../../../../docker/arcade-db/server-groups.json)
- **Image & Topology**: `arcadedata/arcadedb:25.3.1` (`ARCADEDB_TAG`) in declarative Single-Instance Persistent Multi-Model mode (`-Darcadedb.ha.enabled=false`). On first startup, the entrypoint copies the read-only seed `/etc/arcadedb-seed/server-groups.json` into `/home/arcadedb/config/server-groups.json` if not yet present (defining `admin` and bounded `reader` groups).
- **Protocol Collision Avoidance**: Optional multi-protocol compatibility plugins (Bolt `:7687`, Postgres wire `:5432`, Gremlin `:8182`, Redis `:6379`, MongoDB `:27017`, gRPC `:50051`) remain disabled so ArcadeDB never conflicts with `sofia-redis` (`:6379`) or `sofia-postgres` (`:5432` / `:5434`).
- **Hardening**: Explicit non-root `user: "1001:1001"` (matching the image's native `arcadedb` UID:GID `1001:1001` — not `1000:1000`, since `/home/arcadedb` is private to `1001:1001` — and satisfying CI hardening checks), `read_only: true`, `no-new-privileges:true`, `cap_drop: [ALL]`, `tmpfs` mounts for `/tmp` and `/home/arcadedb/log` (`uid=1001,gid=1001,mode=0750`), root password supplied via `ARCADEDB_ROOT_PASSWORD`, and loopback-only bindings for HTTP/Web Studio (`2480`) and Binary (`2424`).
- **Healthcheck & Resources**: `curl -fsS http://127.0.0.1:2480/api/v1/ready`; JVM memory `-Xms512m -Xmx1g` (`ARCADEDB_JVM_MEMORY`), container limits `1.00 CPU / 2G RAM`, reservations `0.25 CPU / 512M RAM`, `stop_grace_period: 60s`.

#### RustFS (`sofia-rustfs`)
- **Files**: [`docker/rustfs.yaml`](../../../../docker/rustfs.yaml)
- **Image & Topology**: `rustfs/rustfs:1.0.7` (`RUSTFS_TAG`) in declarative Single-Node / Single-Pool (SNSD) S3-compatible object storage mode (`RUSTFS_VOLUMES=/data`, `RUSTFS_REGION=us-east-1`, path-style addressing, volume `sofia-rustfs-data` bound to `volumes/rustfs/data:/data`).
- **Ports & Access Policy**: S3 API on `127.0.0.1:9000` (`RUSTFS_API_HOST_PORT`) and Web Console on `127.0.0.1:9001` (`RUSTFS_CONSOLE_HOST_PORT`, `RUSTFS_CONSOLE_ENABLE=true`). Never expose the Web Console (`:9001`) at the network edge or on public reverse proxies.
- **Credentials & Hardening**: Buckets remain private and authenticated by default; `RUSTFS_ACCESS_KEY` and `RUSTFS_SECRET_KEY` must be supplied strictly via gitignored `docker/envs.local` with **no default fallback** (never use `rustfsadmin`/`minioadmin` and avoid `/` in `RUSTFS_ACCESS_KEY` to keep AWS Signature v4 signing valid). Container runs non-root `user: "10001:10001"`, `read_only: true`, `no-new-privileges:true`, `cap_drop: [ALL]`, `tmpfs` for `/tmp` and `/logs` (`mode=0750`), and zero `docker.sock` mount.
- **Healthcheck & Resources**: `curl -fsS http://127.0.0.1:9000/health` (`RUSTFS_HEALTH_ENDPOINT_ENABLE=true`); container limits `1.00 CPU / 1G RAM`, reservations `0.25 CPU / 256M RAM`, `stop_grace_period: 60s`.

#### OpenBao (`sofia-openbao`)
- **Files**: [`docker/openbao.yaml`](../../../../docker/openbao.yaml), [`docker/openbao/config.hcl`](../../../../docker/openbao/config.hcl), [`docker/openbao/policies/app-read.hcl`](../../../../docker/openbao/policies/app-read.hcl), [`docker/openbao/policies/local-admin.hcl`](../../../../docker/openbao/policies/local-admin.hcl)
- **Image & Topology**: `quay.io/openbao/openbao:2.5.1` (`OPENBAO_TAG`, supporting declarative `audit`, `seal "static"`, `initialize` self-bootstrapping, and the v2.5.1 auto-unseal fix) in declarative Single-Node Integrated Raft mode (`storage "raft"` at `/openbao/data`, `node_id = "sofia-openbao-1"`, volume `sofia-openbao-data` bound to `volumes/openbao/data:/openbao/data`) with static auto-unseal (`seal "static"` reading the 32-byte key from read-only `/openbao/secrets/unseal-key` mapped from `docker/secrets/unseal-key.txt`; `BAO_STATIC_SEAL_KEY` is reserved in `docker/envs.example` for optional `env://` migration).
- **Ports & Endpoint Protection**: HTTP API and Web UI (`ui = true`, `unauthenticated_metrics_access = false`) bound strictly to `127.0.0.1:8200` (`OPENBAO_HOST_PORT`) with `tls_disable = true` exclusively for local loopback development. Raft cluster port `8201/tcp` (`cluster_addr = "http://sofia-openbao:8201"`) remains strictly internal and is never published to the host. When fronted by a reverse proxy outside local loopback, enable TLS (`tls_disable = false`) and block `/v1/sys/init*`, `/v1/sys/unseal*`, `/v1/sys/seal*`, `/v1/sys/step-down*`, `/v1/sys/raw*`, `/v1/sys/pprof*`, `/v1/sys/monitor*`, `/v1/sys/host-info*`, `/v1/sys/config/state*`, and `/v1/sys/metrics*` at the edge.
- **Declarative Audit & Self-Initialization**:
  - Top-level `audit "file" "stdout"` remains active on every startup and SIGHUP reload with `hmac_accessor = "true"` and `log_raw = "false"`, preventing plaintext secret exposure in logs; `raw_storage_endpoint = false`.
  - First-boot `initialize` blocks execute deterministically in alphabetical order (`step_01_secrets` -> `step_02_policies` -> `step_03_auth`): mounts `kv` v2 at `secret/`, registers ACL policies `app-read` (read-only access under `secret/data/sofia/*` and metadata read/list under `secret/metadata/sofia/*`) and `local-admin` (least-privilege local administration with explicit `deny` on `sys/raw/*`), enables `userpass`, and creates the initial `sofia-admin` user (policies `default`, `local-admin`) using `OPENBAO_INITIAL_ADMIN_PASSWORD` (`eval_source = "env"`, `require_present = true`) so operators are never locked out after OpenBao revokes the transient bootstrap root token.
- **Hardening**: Non-root `user: "100:1000"`, `read_only: true`, `no-new-privileges:true`, `cap_drop: [ALL]`, `tmpfs` for `/tmp` (`mode=0750`), read-only mounts for `config.hcl`, `policies/`, and `unseal-key.txt`, zero `IPC_LOCK`, zero `disable_mlock` (removed in OpenBao v2.0.0+), and zero `docker.sock` mount.
- **Healthcheck & Resources**: Sealed-safe native `bao status` healthcheck accepting exit codes `0` (initialized and unsealed) and `2` (sealed); container limits `0.50 CPU / 512M RAM`, reservations `0.10 CPU / 128M RAM`, `stop_grace_period: 60s`.

The decision flow below summarizes OpenBao's declarative startup, self-initialization, and sealed-safe healthcheck gates:

```mermaid
flowchart TD
    start_bao(["Start: sofia-openbao Startup"]) --> load_cfg["Load /openbao/config/config.hcl (:ro) and Audit stdout (HMAC)"]
    load_cfg --> check_key{"Static Seal Key Present (/openbao/secrets/unseal-key)?"}
    check_key -->|"No"| fail_key(["End: Startup Failed (Missing Seal Key)"])
    check_key -->|"Yes (32-byte key)"| check_raft{"Raft Storage /openbao/data Empty?"}
    check_raft -->|"No (Existing Data)"| auto_unseal["Run seal static Auto-Unseal"]
    check_raft -->|"Yes (First Boot)"| check_pwd{"OPENBAO_INITIAL_ADMIN_PASSWORD Set?"}
    check_pwd -->|"No (require_present = true)"| fail_init(["End: Self-Init Failed (Fail-Closed)"])
    check_pwd -->|"Yes"| step1["step_01_secrets: Mount kv v2 at secret/"]
    step1 --> step2["step_02_policies: Create ACLs app-read and local-admin (deny sys/raw/*)"]
    step2 --> step3["step_03_auth: Enable userpass and Create sofia-admin"]
    step3 --> revoke_root["Revoke Transient Bootstrap Root Token"]
    revoke_root --> health_check{"bao status Exit Code"}
    auto_unseal --> health_check
    health_check -->|"Exit Code == 0 (Initialized and Unsealed)"| ready(["End: Healthy and Active (127.0.0.1:8200)"])
    health_check -->|"Exit Code == 2 (Sealed)"| sealed(["End: Healthy Container (Sealed State Accepted)"])
    health_check -->|"Other Exit Code"| unhealthy(["End: Unhealthy Container"])
```

### 3.3 Multi-File Docker Compose v2 Commands

Run all commands from the repository root using Docker Compose v2:

```bash
# Validate merged Compose configuration (read-only)
docker compose \
  -f docker/network.yaml \
  -f docker/volume.yaml \
  -f docker/postgres.yaml \
  -f docker/redis.yaml \
  -f docker/kafka.yaml \
  -f docker/arcade-db.yaml \
  -f docker/rustfs.yaml \
  -f docker/openbao.yaml \
  --env-file docker/envs.local config

# Start the full local data stack (PostgreSQL + Redis + Kafka + ArcadeDB + RustFS + OpenBao)
docker compose \
  -f docker/network.yaml \
  -f docker/volume.yaml \
  -f docker/postgres.yaml \
  -f docker/redis.yaml \
  -f docker/kafka.yaml \
  -f docker/arcade-db.yaml \
  -f docker/rustfs.yaml \
  -f docker/openbao.yaml \
  --env-file docker/envs.local up -d

# Stop containers (preserves host-backed persistent volumes under volumes/)
docker compose \
  -f docker/network.yaml \
  -f docker/volume.yaml \
  -f docker/postgres.yaml \
  -f docker/redis.yaml \
  -f docker/kafka.yaml \
  -f docker/arcade-db.yaml \
  -f docker/rustfs.yaml \
  -f docker/openbao.yaml \
  --env-file docker/envs.local down
```

> **Selective Startup**: Because each service is isolated in its own file, you can start a single service by combining `docker/network.yaml` and `docker/volume.yaml` with only the desired service file (for example, `-f docker/postgres.yaml`, `-f docker/rustfs.yaml`, or `-f docker/openbao.yaml`).

### 3.4 Makefile Shortcuts ([`makefile`](../../../../makefile))

For day-to-day workflows from the repository root, the root [`makefile`](../../../../makefile) wraps the multi-file Compose v2 stack with six dedicated targets (legacy standalone PostgreSQL targets were retired after consolidating PostgreSQL into `docker/`):

| Target | Behavior |
| :--- | :--- |
| `make infra-check` | Verifies that `docker/envs.local`, `docker/secrets/redis-users.acl`, `docker/secrets/unseal-key.txt`, and every persistent volume directory under `volumes/{postgres,redis/data/redis,redis/backups,kafka/data,arcade-db/{databases,config,backups},rustfs/data,openbao/data}` exist, and validates `KAFKA_CLUSTER_ID` as a 22-character URL-safe Base64 16-byte KRaft UUID; aborts with exact `chmod 700`/`400` and non-root `chown` (`70:70` PostgreSQL, `999:1000` Redis, `1000:1000` Kafka, `1001:1001` ArcadeDB, `10001:10001` RustFS, `100:1000` OpenBao) or UUID generation commands if anything is missing or invalid. |
| `make infra-config` | Runs read-only Compose v2 validation (`docker compose ... config >/dev/null`) across all six services, falling back to `docker/envs.example` when `docker/envs.local` is not yet present. |
| `make infra-up` | Executes `infra-check`, starts PostgreSQL, Redis, Kafka, ArcadeDB, RustFS, and OpenBao (`up -d`), and prints container status (`ps`). |
| `make infra-down` | Stops and removes the stack containers (`down`) and removes persisted runtime data under `volumes/` (using `sudo` fallback when required by `0700` non-root container UIDs) while preserving the pre-created directory structure and permissions. |
| `make infra-ps` | Displays the current status of the local PostgreSQL, Redis, Kafka, ArcadeDB, RustFS, and OpenBao containers (`ps`). |
| `make infra-logs` | Streams live container logs (`logs -f --tail=100`). |

---

## 4. Local Port Matrix

All local services are mapped to avoid host port collisions across the modular `docker/` data stack and companion Sofia local services:

| Service | Source File | Host Bind | Host Port | Container Port | Scope / Protocol | Notes |
| :--- | :--- | :---: | :---: | :---: | :--- | :--- |
| `sofia-postgres` | [`docker/postgres.yaml`](../../../../docker/postgres.yaml) | `127.0.0.1` | `5434` | `5432` | Loopback / PostgreSQL (`scram-sha-256`) | Overridable via `POSTGRES_HOST_PORT`; default database `accounts`; `pg_isready` |
| `sofia-redis` | [`docker/redis.yaml`](../../../../docker/redis.yaml) | `127.0.0.1` | `6379` | `6379` | Loopback / RESP | Overridable via `REDIS_HOST_PORT`; ACL required |
| `sofia-kafka` | [`docker/kafka.yaml`](../../../../docker/kafka.yaml) | Internal | — | `9092` | `sofia-network` / Kafka `INTERNAL` | Container-to-container broker (`sofia-kafka:9092`) |
| `sofia-kafka` | [`docker/kafka.yaml`](../../../../docker/kafka.yaml) | Internal | — | `9093` | Internal / KRaft `CONTROLLER` | Quorum port strictly internal (never published) |
| `sofia-kafka` | [`docker/kafka.yaml`](../../../../docker/kafka.yaml) | `127.0.0.1` | `9094` | `9094` | Loopback / Kafka `EXTERNAL` | Overridable via `KAFKA_EXTERNAL_HOST_PORT` |
| `sofia-arcade-db` | [`docker/arcade-db.yaml`](../../../../docker/arcade-db.yaml) | `127.0.0.1` | `2480` | `2480` | Loopback / HTTP & Web Studio | Overridable via `ARCADEDB_HTTP_PORT`; `/api/v1/ready` |
| `sofia-arcade-db` | [`docker/arcade-db.yaml`](../../../../docker/arcade-db.yaml) | `127.0.0.1` | `2424` | `2424` | Loopback / Binary | Overridable via `ARCADEDB_BINARY_PORT` |
| `sofia-rustfs` | [`docker/rustfs.yaml`](../../../../docker/rustfs.yaml) | `127.0.0.1` | `9000` | `9000` | Loopback / S3 API | Overridable via `RUSTFS_API_HOST_PORT`; `/health` |
| `sofia-rustfs` | [`docker/rustfs.yaml`](../../../../docker/rustfs.yaml) | `127.0.0.1` | `9001` | `9001` | Loopback / Web Console | Overridable via `RUSTFS_CONSOLE_HOST_PORT`; never expose at edge |
| `sofia-openbao` | [`docker/openbao.yaml`](../../../../docker/openbao.yaml) | `127.0.0.1` | `8200` | `8200` | Loopback / HTTP API & UI | Overridable via `OPENBAO_HOST_PORT`; dev loopback only (`tls_disable = true`) |
| `sofia-openbao` | [`docker/openbao.yaml`](../../../../docker/openbao.yaml) | Internal | — | `8201` | Internal / Raft Cluster | Strictly internal (never published to host) |
| `sofia` (API / K8s) | [`kubernetes/service.yaml`](../../../../kubernetes/service.yaml) | Cluster | `80` (Service) | `8000` | `ClusterIP` / HTTP | Health & readiness probes at `/api/v1/health` |
| `sofia-app-docs` | [`Documentation/docker-compose.yml`](../../../../Documentation/docker-compose.yml) | Host | `8030` | `8000` | Local / MkDocs Material | Local documentation server |

---

## 5. Kubernetes Minimal Baseline (`kubernetes/`)

The [`kubernetes/`](../../../../kubernetes/) directory provides a hardened, **one-resource-per-file** Kustomize baseline (8 files) for the stateless `sofia` application workload. Stateful data and secrets services (PostgreSQL, Redis, Kafka, ArcadeDB, RustFS, OpenBao) are intentionally omitted from Kubernetes at this stage and remain in the local Docker stack.

### 5.1 Manifest Inventory

| File | Kind | Resource Name | Key Configuration |
| :--- | :--- | :--- | :--- |
| [`namespace.yaml`](../../../../kubernetes/namespace.yaml) | `Namespace` | `sofia` | Dedicated application namespace (`managed-by: kustomize`) |
| [`serviceaccount.yaml`](../../../../kubernetes/serviceaccount.yaml) | `ServiceAccount` | `sofia-sa` | `automountServiceAccountToken: false` |
| [`configmap.yaml`](../../../../kubernetes/configmap.yaml) | `ConfigMap` | `sofia-config` | `APP_ENV: "development"`, `LOG_LEVEL: "info"` |
| [`secret.yaml`](../../../../kubernetes/secret.yaml) | `Secret` | `sofia-secret` | `Opaque`; placeholder-only `APP_SECRET_KEY` (inject real secrets at deploy time) |
| [`deployment.yaml`](../../../../kubernetes/deployment.yaml) | `Deployment` | `sofia` | `sofia-api:[[IMAGE_TAG]]`, `replicas: 2`, port `8000`, non-root `1000:1000`, `RuntimeDefault` seccomp, `readOnlyRootFilesystem: true`, `drop: [ALL]`, probes `/api/v1/health`, `100m/128Mi` req – `500m/512Mi` limit |
| [`service.yaml`](../../../../kubernetes/service.yaml) | `Service` | `sofia-svc` | `ClusterIP` mapping `80/TCP` to target port `http` (`8000/TCP`) |
| [`networkpolicy.yaml`](../../../../kubernetes/networkpolicy.yaml) | `NetworkPolicy` | `sofia-netpol` | Default-deny `Ingress` + `Egress`: ingress only from namespace `ingress-nginx` on `8000/TCP`; egress only to `kube-dns` in `kube-system` on `53/UDP` and `53/TCP` |
| [`kustomization.yaml`](../../../../kubernetes/kustomization.yaml) | `Kustomization` | — | Entrypoint assembling all 7 resources into namespace `sofia` |

### 5.2 Render & Validation Commands

```bash
# Render all manifests locally without contacting a cluster
kubectl kustomize kubernetes/

# Client-side dry-run against a configured local cluster
kubectl apply -k kubernetes/ --dry-run=client
```

> **Before Deployment**: Replace `[[IMAGE_TAG]]` in `deployment.yaml` (or via a Kustomize image override) and supply `APP_SECRET_KEY` through External Secrets Operator, Sealed Secrets, or secure CI/CD injection rather than committing credentials to `secret.yaml`. When adding in-cluster databases, brokers, or external APIs, declare explicit egress rules in `networkpolicy.yaml`.

---

## 6. Terraform & Terragrunt Minimal Local-Only Baseline (`terraform/`)

The [`terraform/`](../../../../terraform/) directory provides a strictly **local-only** IaC layout (19 files, zero cloud providers) that provisions the minimal `sofia` workload onto a local Kubernetes cluster (`kind`, `minikube`, `k3d`, `docker-desktop`, `rancher-desktop`, or `microk8s`) using Terraform `>= 1.6.0` and `hashicorp/kubernetes` (`~> 2.30`).

### 6.1 Directory & Module Structure

- **Root Terragrunt ([`terraform/terragrunt.hcl`](../../../../terraform/terragrunt.hcl))**:
  - Generates `backend.tf` configured with `backend = "local"` storing state under gitignored `terraform/.state/<relative_path>/terraform.tfstate`.
  - Supplies global inputs: `app_name = "sofia"`, `kubeconfig_path = "~/.kube/config"`, and `kubeconfig_context = "[[KUBECONFIG_CONTEXT]]"`.
- **Local `dev` Environment ([`terraform/environment/dev/terragrunt.hcl`](../../../../terraform/environment/dev/terragrunt.hcl))**:
  - Targets namespace `sofia-dev`, `replicas = 1`, `image = "sofia-api:[[IMAGE_TAG]]"`, `image_pull_policy = "IfNotPresent"`, `container_port = 8000`, `service_port = 80`, `service_type = "ClusterIP"`, probes `/api/v1/health`, `config_data = { LOG_LEVEL = "debug" }`, and reads `app_secret_placeholder` from `TF_VAR_app_secret_placeholder` (defaulting to `[[REPLACE_WITH_LOCAL_SECRET]]`).
- **Root Module ([`terraform/modules/`](../../../../terraform/modules/) — 8 concern-separated files)**:
  - `versions.tf`, `providers.tf`, `variables.tf` (with validations restricting `image_pull_policy` to `IfNotPresent`/`Never` and `service_type` to `ClusterIP`/`NodePort`), `locals.tf`, `data_sources.tf` (read-only reference examples), `secrets.tf` (`sensitive = true` placeholder variables), `main.tf`, and `outputs.tf` (including a `kubectl port-forward` `local_access_hint`).
- **Kubernetes Sub-Module ([`terraform/modules/kubernetes/`](../../../../terraform/modules/kubernetes/) — 9 resource-separated files)**:
  - `versions.tf`, `variables.tf`, `namespace.tf`, `service_account.tf` (`automount_service_account_token = false`), `configmap.tf`, `secret.tf` (`Opaque`), `deployment.tf` (non-root `1000:1000`, `RuntimeDefault` seccomp, `read_only_root_filesystem = true`, `drop = ["ALL"]`, `/api/v1/health` probes), `service.tf`, and `outputs.tf`.

### 6.2 Local Usage Notes

```bash
# 1. Point kubeconfig_context to your local cluster context (e.g., kind-sofia, minikube, docker-desktop)
# 2. Export a local development secret in your shell (never commit real secrets or *.tfvars)
export TF_VAR_app_secret_placeholder="your-local-dev-secret"

# 3. Inspect execution plan from the dev environment directory
cd terraform/environment/dev
terragrunt plan
```

---

## 7. Configured `.gitignore` Security Exclusions

All 20 local infrastructure security exclusions are **configured and active** in the root [`.gitignore`](../../../../.gitignore) so persistent data, runtime credentials, PostgreSQL dumps/backups, Kafka keystores, RustFS credentials, OpenBao seal keys/tokens, and Terraform/Terragrunt state are never tracked by Git:

```gitignore
# Local persistent volumes and Docker runtime secrets
volumes/
docker/envs.local
docker/secrets/
appendonlydir/

# PostgreSQL local dumps and backups
*.sql.gz
*.dump

# Kafka local credentials and keystores
*.jks
*.p12
*kafka-jaas*
*kafka-credentials*

# RustFS and OpenBao local credentials, seal keys, and tokens
*rustfs-credentials*
*unseal*
*root-token*
.bao-token

# Terraform and Terragrunt local state, caches, and variable overrides
*.tfstate
*.tfstate.*
.terraform/
.terragrunt-cache/
terraform/.state/
*.tfvars
```

---

## 8. Related Infrastructure Files

### Root Automation & Security Guards
- [`makefile`](../../../../makefile)
- [`.gitignore`](../../../../.gitignore)

### CI/CD Validation & Documentation
- [CI/CD Pipelines (GitHub Actions)](ci-cd.md)
- [`.github/workflows/test-docker-infra.yml`](../../../../.github/workflows/test-docker-infra.yml)

### Docker (`docker/` — 19 files)
- [`docker/network.yaml`](../../../../docker/network.yaml)
- [`docker/volume.yaml`](../../../../docker/volume.yaml)
- [`docker/envs.example`](../../../../docker/envs.example)
- [`docker/postgres.yaml`](../../../../docker/postgres.yaml)
- [`docker/postgres/postgresql.conf`](../../../../docker/postgres/postgresql.conf)
- [`docker/postgres/pg_hba.conf`](../../../../docker/postgres/pg_hba.conf)
- [`docker/redis.yaml`](../../../../docker/redis.yaml)
- [`docker/redis/redis.conf`](../../../../docker/redis/redis.conf)
- [`docker/redis/users.acl.example`](../../../../docker/redis/users.acl.example)
- [`docker/kafka.yaml`](../../../../docker/kafka.yaml)
- [`docker/kafka/server.properties`](../../../../docker/kafka/server.properties)
- [`docker/kafka/tools-log4j.properties`](../../../../docker/kafka/tools-log4j.properties)
- [`docker/arcade-db.yaml`](../../../../docker/arcade-db.yaml)
- [`docker/arcade-db/server-groups.json`](../../../../docker/arcade-db/server-groups.json)
- [`docker/rustfs.yaml`](../../../../docker/rustfs.yaml)
- [`docker/openbao.yaml`](../../../../docker/openbao.yaml)
- [`docker/openbao/config.hcl`](../../../../docker/openbao/config.hcl)
- [`docker/openbao/policies/app-read.hcl`](../../../../docker/openbao/policies/app-read.hcl)
- [`docker/openbao/policies/local-admin.hcl`](../../../../docker/openbao/policies/local-admin.hcl)

### Kubernetes (`kubernetes/` — 8 files)
- [`kubernetes/namespace.yaml`](../../../../kubernetes/namespace.yaml)
- [`kubernetes/serviceaccount.yaml`](../../../../kubernetes/serviceaccount.yaml)
- [`kubernetes/configmap.yaml`](../../../../kubernetes/configmap.yaml)
- [`kubernetes/secret.yaml`](../../../../kubernetes/secret.yaml)
- [`kubernetes/deployment.yaml`](../../../../kubernetes/deployment.yaml)
- [`kubernetes/service.yaml`](../../../../kubernetes/service.yaml)
- [`kubernetes/networkpolicy.yaml`](../../../../kubernetes/networkpolicy.yaml)
- [`kubernetes/kustomization.yaml`](../../../../kubernetes/kustomization.yaml)

### Terraform & Terragrunt (`terraform/` — 19 files)
- [`terraform/terragrunt.hcl`](../../../../terraform/terragrunt.hcl)
- [`terraform/environment/dev/terragrunt.hcl`](../../../../terraform/environment/dev/terragrunt.hcl)
- [`terraform/modules/versions.tf`](../../../../terraform/modules/versions.tf)
- [`terraform/modules/providers.tf`](../../../../terraform/modules/providers.tf)
- [`terraform/modules/variables.tf`](../../../../terraform/modules/variables.tf)
- [`terraform/modules/locals.tf`](../../../../terraform/modules/locals.tf)
- [`terraform/modules/data_sources.tf`](../../../../terraform/modules/data_sources.tf)
- [`terraform/modules/secrets.tf`](../../../../terraform/modules/secrets.tf)
- [`terraform/modules/main.tf`](../../../../terraform/modules/main.tf)
- [`terraform/modules/outputs.tf`](../../../../terraform/modules/outputs.tf)
- [`terraform/modules/kubernetes/versions.tf`](../../../../terraform/modules/kubernetes/versions.tf)
- [`terraform/modules/kubernetes/variables.tf`](../../../../terraform/modules/kubernetes/variables.tf)
- [`terraform/modules/kubernetes/namespace.tf`](../../../../terraform/modules/kubernetes/namespace.tf)
- [`terraform/modules/kubernetes/service_account.tf`](../../../../terraform/modules/kubernetes/service_account.tf)
- [`terraform/modules/kubernetes/configmap.tf`](../../../../terraform/modules/kubernetes/configmap.tf)
- [`terraform/modules/kubernetes/secret.tf`](../../../../terraform/modules/kubernetes/secret.tf)
- [`terraform/modules/kubernetes/deployment.tf`](../../../../terraform/modules/kubernetes/deployment.tf)
- [`terraform/modules/kubernetes/service.tf`](../../../../terraform/modules/kubernetes/service.tf)
- [`terraform/modules/kubernetes/outputs.tf`](../../../../terraform/modules/kubernetes/outputs.tf)
