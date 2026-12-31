# Sofia

O **Sofia** é uma rede social *open-source* dedicada ao compartilhamento de grupos, avaliações e acompanhamento de comunidade. O projeto nasceu como uma iniciativa colaborativa para conectar leitores e permitir que comunidades acompanhem as atividades uns dos outros em tempo real sobre tema dentro da comunidade.

## Status

Em **Desenvolvimento**

## Objetivo

Desenvolvido por um grupo de amigos e entusiastas de tecnologia, o Sofia tem como propósito principal o **aprimoramento profissional e pessoal** através da programação prática. É um espaço de aprendizado mútuo, diversão e troca de experiências.

## Funcionalidades

* **Acompanhamento de temas:** Registre o progresso atual e o número de páginas lidas.
* **Interação Social:** Publique resenhas, faça comentários e interaja com a comunidade.
* **Avaliações:** Atribua notas e pontuações aos temas.
* **Destaques:** Fixe seus temas favoritos no perfil para exibição personalizada.
* **Versatilidade:** Embora o foco inicial dos desenvolvedores seja literatura técnica (TI), a plataforma é aberta a qualquer gênero e grupo de interesse.

## Futuras Implementações

* Integração de links de recomendações para aquisição de obras.
* Novos sistemas de gamificação para incentivo o tema do grupo.

## Infraestrutura Local

O repositório inclui uma base declarativa de infraestrutura local dividida em três camadas modulares (todas utilizando apenas placeholders para segredos no controle de versão):

* **Docker — Stack Local de Dados (`docker/` — 19 arquivos versionados, 6 serviços, uma preocupação por arquivo)**:
  * **Rede e Volumes**: rede compartilhada `sofia-network` (`docker/network.yaml`), nove volumes persistentes no host sob `volumes/{postgres,redis,kafka,arcade-db,rustfs,openbao}` (`docker/volume.yaml`) e template de variáveis `docker/envs.example` (usando `PROJECT_ROOT=..` devido à resolução relativa do Compose v2 a partir de `docker/`).
  * **PostgreSQL (`sofia-postgres`)**: `postgres:17.4-alpine` em modo Single-Instance persistente (`127.0.0.1:5434` em loopback, banco padrão `accounts`, `PGDATA=/var/lib/postgresql/data/pgdata`, `--data-checksums`, `scram-sha-256` em 100% das regras de `docker/postgres/pg_hba.conf` sem `trust`/`md5`/`0.0.0.0/0`, `log_statement = 'ddl'` em `docker/postgres/postgresql.conf`, `shm_size: 256mb`, `read_only: true`, `cap_drop: [ALL]`, healthcheck `pg_isready`, limites `1.00 CPU / 1G RAM`, UID:GID `70:70`).
  * **Redis (`sofia-redis`)**: `redis:7.4.2-alpine` em modo Single-Instance persistente (AOF+RDB em `/data/redis`, `maxmemory 256mb` / `allkeys-lru`, `protected-mode yes`, ACL com `user default off` e usuário de aplicação restrito, `read_only: true`, UID:GID `999:1000`).
  * **Apache Kafka (`sofia-kafka`)**: `apache/kafka:3.9.0` em modo KRaft Single-Node Combined sem ZooKeeper (`INTERNAL :9092`, `CONTROLLER sofia-kafka:9093` estritamente interno com `hostname: sofia-kafka`, `EXTERNAL 127.0.0.1:9094`, `auto.create.topics.enable=false`, `KAFKA_HEAP_SIZE=512m`, `read_only: true`, seed de `docker/kafka/tools-log4j.properties` em `/opt/kafka/config` via `tmpfs` antes de `/etc/kafka/docker/run`, exigência de `KAFKA_CLUSTER_ID` como UUID Base64 URL-safe de 22 caracteres / 16 bytes, UID:GID `1000:1000`).
  * **ArcadeDB (`sofia-arcade-db`)**: `arcadedata/arcadedb:25.3.1` em modo Single-Instance Multi-Model (`127.0.0.1:2480` HTTP/Studio, `127.0.0.1:2424` Binary, `-Xms512m -Xmx1g`, plugins extras desabilitados para evitar colisão com `sofia-redis` `:6379` e `sofia-postgres` `:5432`/`5434`, `read_only: true`, `cap_drop: [ALL]`, `tmpfs` restrito `uid=1001,gid=1001,mode=0750`, `user: "1001:1001"` explícito alinhado ao usuário não-root `arcadedb` nativo da imagem).
  * **RustFS (`sofia-rustfs`)**: `rustfs/rustfs:1.0.7` em modo Single-Node / Single-Pool (SNSD) compatível com S3 (`127.0.0.1:9000` S3 API `/health`, `127.0.0.1:9001` Web Console — nunca expor na borda, região `us-east-1`, credenciais obrigatórias via `docker/envs.local` sem fallback padrão e sem `/` em `RUSTFS_ACCESS_KEY`, `read_only: true`, `cap_drop: [ALL]`, UID:GID `10001:10001`).
  * **OpenBao (`sofia-openbao`)**: `quay.io/openbao/openbao:2.5.1` em modo Single-Node Integrated Raft + Static Auto-Unseal (`127.0.0.1:8200` HTTP API/UI em loopback local, porta Raft `:8201` estritamente interna, chave estática de 32 bytes em `docker/secrets/unseal-key.txt` montada `:ro`, auditoria declarativa em `stdout` com `hmac_accessor=true` e `log_raw=false`, self-initialization declarativa criando `kv` v2 em `secret/`, políticas ACL `app-read` e `local-admin` com `deny` em `sys/raw/*`, auth `userpass` e usuário inicial `sofia-admin`, healthcheck sealed-safe `bao status` aceitando códigos `0` e `2`, `read_only: true`, `cap_drop: [ALL]`, sem `IPC_LOCK`/`disable_mlock`, UID:GID `100:1000`).
* **Kubernetes — Base Mínima (`kubernetes/` — 8 arquivos)**: manifests Kustomize com um recurso por arquivo (`Namespace` `sofia`, `ServiceAccount` `sofia-sa` com `automountServiceAccountToken: false`, `ConfigMap`, `Secret` placeholder, `Deployment` `sofia-api:[[IMAGE_TAG]]` não-root `1000:1000` com `readOnlyRootFilesystem: true` e probes em `/api/v1/health`, `Service` `ClusterIP 80 -> 8000`, `NetworkPolicy` restritiva para `ingress-nginx` na porta `8000/tcp` e egresso apenas para `kube-dns` na porta `53`, e `kustomization.yaml`). Sem workloads de PostgreSQL/Redis/Kafka/ArcadeDB/RustFS/OpenBao nesta etapa.
* **Terraform & Terragrunt — Base Mínima Local-Only (`terraform/` — 19 arquivos)**: configuração estritamente local sem provedores de nuvem (`hashicorp/kubernetes ~> 2.30`), backend de estado local em `terraform/.state/`, ambiente `dev` (`terraform/environment/dev/terragrunt.hcl` apontando para o namespace `sofia-dev` via `~/.kube/config`) e submódulo `terraform/modules/kubernetes/`.

### Pré-requisitos Obrigatórios de Segurança (Docker)

Antes da primeira execução do Docker Compose, pré-crie os diretórios de volumes com `chmod 700` e `chown` não-root (evitando criação automática `0755 root:root`), além dos arquivos locais de ambiente, ACL do Redis e chave estática do OpenBao:

```bash
# Volumes persistentes (PostgreSQL 70:70; Redis 999:1000; Kafka 1000:1000; ArcadeDB 1001:1001; RustFS 10001:10001; OpenBao 100:1000)
mkdir -p volumes/postgres
chmod 700 volumes/postgres
sudo chown -R 70:70 volumes/postgres

mkdir -p volumes/redis/data/redis volumes/redis/backups
chmod 700 volumes/redis volumes/redis/data volumes/redis/data/redis volumes/redis/backups
chown -R 999:1000 volumes/redis

mkdir -p volumes/kafka/data
chmod 700 volumes/kafka volumes/kafka/data
chown -R 1000:1000 volumes/kafka

mkdir -p volumes/arcade-db/databases volumes/arcade-db/config volumes/arcade-db/backups
chmod 700 volumes/arcade-db volumes/arcade-db/databases volumes/arcade-db/config volumes/arcade-db/backups
sudo chown -R 1001:1001 volumes/arcade-db

mkdir -p volumes/rustfs/data
chmod 700 volumes/rustfs volumes/rustfs/data
sudo chown -R 10001:10001 volumes/rustfs

mkdir -p volumes/openbao/data
chmod 700 volumes/openbao volumes/openbao/data
sudo chown -R 100:1000 volumes/openbao

# Variáveis locais, ACL do Redis e chave estática de 32 bytes do OpenBao (substitua todos os [[REPLACE_WITH_...]])
cp docker/envs.example docker/envs.local && chmod 600 docker/envs.local
mkdir -p docker/secrets && chmod 700 docker/secrets
cp docker/redis/users.acl.example docker/secrets/redis-users.acl
chmod 400 docker/secrets/redis-users.acl && chown 999:1000 docker/secrets/redis-users.acl
openssl rand -out docker/secrets/unseal-key.txt 32
chmod 400 docker/secrets/unseal-key.txt && sudo chown 100:1000 docker/secrets/unseal-key.txt
```

### Comandos Makefile e Docker Compose v2 (Raiz do Repositório)

O [`makefile`](makefile) na raiz disponibiliza atalhos prontos para operar o stack local de dados com validação prévia dos pré-requisitos:

* `make infra-check` — valida a existência de `docker/envs.local`, `docker/secrets/redis-users.acl`, `docker/secrets/unseal-key.txt` e todos os subdiretórios sob `volumes/{postgres,redis,kafka,arcade-db,rustfs,openbao}`, além de validar o formato de `KAFKA_CLUSTER_ID` (UUID Base64 URL-safe de 22 caracteres / 16 bytes para KRaft), orientando `chmod 700`/`400` e `chown` não-root (`70:70` PostgreSQL, `999:1000` Redis, `1000:1000` Kafka, `1001:1001` ArcadeDB, `10001:10001` RustFS, `100:1000` OpenBao) caso falte algum item;
* `make infra-config` — validação estática da configuração mesclada do Docker Compose (`config >/dev/null`) para todos os seis serviços;
* `make infra-up` — executa `infra-check`, sobe PostgreSQL, Redis, Kafka, ArcadeDB, RustFS e OpenBao (`up -d`) e exibe `ps`;
* `make infra-down` — para e remove os containers do stack (`down`) e limpa os dados persistidos em `volumes/` (com fallback `sudo` para diretórios `0700` de UIDs não-root), preservando toda a estrutura de pastas e permissões;
* `make infra-ps` — exibe o status dos containers do stack (`ps`);
* `make infra-logs` — acompanha os logs em tempo real (`logs -f --tail=100`).

Alternativamente, os comandos diretos do Docker Compose v2 também podem ser executados na raiz do repositório:

```bash
# Validar configuração mesclada (somente leitura)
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

# Subir a stack local de dados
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
```

### Matriz de Portas Locais

| Serviço | Bind no Host | Porta Host | Porta Container | Escopo / Protocolo |
| :--- | :---: | :---: | :---: | :--- |
| `sofia-postgres` | `127.0.0.1` | `5434` | `5432` | Loopback / PostgreSQL (`accounts`, `scram-sha-256`) |
| `sofia-redis` | `127.0.0.1` | `6379` | `6379` | Loopback / RESP (ACL) |
| `sofia-kafka` (`INTERNAL`) | Interno | — | `9092` | Rede `sofia-network` |
| `sofia-kafka` (`CONTROLLER`) | Interno | — | `9093` | Quorum KRaft interno |
| `sofia-kafka` (`EXTERNAL`) | `127.0.0.1` | `9094` | `9094` | Loopback / Clientes no host |
| `sofia-arcade-db` (HTTP/Studio) | `127.0.0.1` | `2480` | `2480` | Loopback / HTTP (`/api/v1/ready`) |
| `sofia-arcade-db` (Binary) | `127.0.0.1` | `2424` | `2424` | Loopback / Binary |
| `sofia-rustfs` (S3 API) | `127.0.0.1` | `9000` | `9000` | Loopback / S3 API (`/health`) |
| `sofia-rustfs` (Web Console) | `127.0.0.1` | `9001` | `9001` | Loopback / Web Console (nunca expor na borda) |
| `sofia-openbao` (HTTP API/UI) | `127.0.0.1` | `8200` | `8200` | Loopback / HTTP API & UI (`tls_disable = true` dev local) |
| `sofia-openbao` (Raft Cluster) | Interno | — | `8201` | Cluster Raft interno (jamais publicada) |
| `sofia` (API / K8s) | Cluster | `80` (Svc) | `8000` | `ClusterIP` (`/api/v1/health`) |
| `sofia-app-docs` (MkDocs) | Host | `8030` | `8000` | Documentação local |

> **Exclusões configuradas no [`.gitignore`](.gitignore)**: as 20 regras de proteção para infraestrutura local já estão ativas no `.gitignore` (`volumes/`, `docker/envs.local`, `docker/secrets/`, `appendonlydir/`, `*.sql.gz`, `*.dump`, `*.jks`, `*.p12`, `*kafka-jaas*`, `*kafka-credentials*`, `*rustfs-credentials*`, `*unseal*`, `*root-token*`, `.bao-token`, `*.tfstate`, `*.tfstate.*`, `.terraform/`, `.terragrunt-cache/`, `terraform/.state/` e `*.tfvars`), impedindo o versionamento acidental de dados locais, dumps/backups PostgreSQL, credenciais, keystores, chaves de unseal/tokens e estado Terraform/Terragrunt.

Para detalhes completos de arquitetura, manifests Kubernetes, módulos Terragrunt/Terraform e validação, consulte [Documentação de Infraestrutura Local](Documentation/config/docs/infrastructure/local-infrastructure.md).

## CI/CD (GitHub Actions)

O repositório utiliza workflows automatizados de GitHub Actions sob [`.github/workflows/`](.github/workflows/) para validação contínua de infraestrutura, testes do microsserviço Auth e revisão automatizada de Pull Requests:

| Workflow | Arquivo | Triggers e Branches | Escopo / Paths | Políticas e Segredos |
| :--- | :--- | :--- | :--- | :--- |
| **Test Docker Infrastructure** | [`test-docker-infra.yml`](.github/workflows/test-docker-infra.yml) | `pull_request` e `push` (`develop`, `staging`, `main`) + `workflow_dispatch` | `docker/**`, `makefile`, `Documentation/docker-compose.yml`, próprio workflow | `permissions: contents: read`, `concurrency` com `cancel-in-progress: true`, `timeout-minutes: 10`, **zero secrets**, validação estática/read-only (sintaxe YAML/JSON, `docker compose config`, auditoria de hardening, bloqueio de arquivos sensíveis via `git ls-files` e indentação por TAB no `makefile`, sem `docker compose up`/`docker build`) |
| **Test Python Auth** | [`test-python-auth.yml`](.github/workflows/test-python-auth.yml) | `pull_request` e `push` (`develop`, `staging`, `main`) + `workflow_dispatch` | `Code/Back-end/Auth/**`, próprio workflow | `permissions: contents: read`, `concurrency` com `cancel-in-progress: true`, `timeout-minutes: 10`, **zero secrets**, Python `3.14` com cache `pip`, verificação estática `py_compile` (`src/` e `locust/v1/signup/locustfile.py`, sem execução ao vivo de carga) e `pytest -v` 100% isolado com mocks (sem container PostgreSQL) |
| **Gemini PR Review** | [`gemini-pr-review.yml`](.github/workflows/gemini-pr-review.yml) | `pull_request` (todas as branches) | Todos os arquivos | `permissions: contents: read, pull-requests: write`; requer `${{ secrets.GEMINI_API_KEY }}` (`gemini-2.5-flash`) |

Para o fluxo arquitetural completo em Mermaid, detalhamento dos steps, regras de auditoria de hardening e comandos de reprodução local, consulte a [Documentação de CI/CD](Documentation/config/docs/infrastructure/ci-cd.md).

---
*Este projeto é mantido pela comunidade e focado no crescimento coletivo.*

Board do time:

* [GitHub board](https://github.com/users/pedrovtof/projects/6/views/1)

Boas práticas:

* [Endpoints](https://restfulapi.net/api-pagination-sorting-filtering/)
* [Commits](https://medium.com/linkapi-solutions/conventional-commits-pattern-3778d1a1e657)
* [Karma commit](https://karma-runner.github.io/4.0/dev/git-commit-msg.html)
* [Branch](https://fga-eps-mds.github.io/2018.2-ComexStat/docs/politicaBranches)
* [Versionamento](https://www.alura.com.br/artigos/versionamento-semantico-breve-introducao)
* [Git Attributes & Line Endings](https://git-scm.com/docs/gitattributes)
* [EditorConfig](https://editorconfig.org/)
* [Python](https://peps.python.org/pep-0008/)
* [JavaScript](https://google.github.io/styleguide/jsguide.html)
* [React](https://handsonreact.com/docs/code-organization-conventions)
* [GO](https://go.dev/doc/effective_go)
* [C#](https://learn.microsoft.com/en-us/dotnet/csharp/fundamentals/coding-style/coding-conventions)
