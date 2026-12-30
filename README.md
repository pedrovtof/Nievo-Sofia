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

* **Docker — Stack Local de Dados (`docker/` — 10 arquivos, uma preocupação por arquivo)**:
  * **Rede e Volumes**: rede compartilhada `sofia-network` (`docker/network.yaml`), volumes persistentes no host sob `volumes/{redis,kafka,arcade-db}` (`docker/volume.yaml`) e template de variáveis `docker/envs.example`.
  * **Redis (`sofia-redis`)**: `redis:7.4.2-alpine` em modo Single-Instance persistente (AOF+RDB em `/data/redis`, `maxmemory 256mb` / `allkeys-lru`, `protected-mode yes`, ACL com `user default off` e usuário de aplicação restrito, `read_only: true`, UID:GID `999:1000`).
  * **Apache Kafka (`sofia-kafka`)**: `apache/kafka:3.9.0` em modo KRaft Single-Node Combined sem ZooKeeper (`INTERNAL :9092`, `CONTROLLER :9093` estritamente interno, `EXTERNAL 127.0.0.1:9094`, `auto.create.topics.enable=false`, `KAFKA_HEAP_SIZE=512m`, `read_only: true`, UID:GID `1000:1000`).
  * **ArcadeDB (`sofia-arcade-db`)**: `arcadedata/arcadedb:25.3.1` em modo Single-Instance Multi-Model (`127.0.0.1:2480` HTTP/Studio, `127.0.0.1:2424` Binary, `-Xms512m -Xmx1g`, plugins extras desabilitados para evitar colisão com Redis `:6379` e PostgreSQL `:5432`/`5434`, `read_only: true`, UID:GID `1000:1000`).
* **Kubernetes — Base Mínima (`kubernetes/` — 8 arquivos)**: manifests Kustomize com um recurso por arquivo (`Namespace` `sofia`, `ServiceAccount` `sofia-sa` com `automountServiceAccountToken: false`, `ConfigMap`, `Secret` placeholder, `Deployment` `sofia-api:[[IMAGE_TAG]]` não-root `1000:1000` com `readOnlyRootFilesystem: true` e probes em `/api/v1/health`, `Service` `ClusterIP 80 -> 8000`, `NetworkPolicy` restritiva para `ingress-nginx` na porta `8000/tcp` e egresso apenas para `kube-dns` na porta `53`, e `kustomization.yaml`). Sem workloads de Redis/Kafka/ArcadeDB nesta etapa.
* **Terraform & Terragrunt — Base Mínima Local-Only (`terraform/` — 19 arquivos)**: configuração estritamente local sem provedores de nuvem (`hashicorp/kubernetes ~> 2.30`), backend de estado local em `terraform/.state/`, ambiente `dev` (`terraform/environment/dev/terragrunt.hcl` apontando para o namespace `sofia-dev` via `~/.kube/config`) e submódulo `terraform/modules/kubernetes/`.

### Pré-requisitos Obrigatórios de Segurança (Docker)

Antes da primeira execução do Docker Compose, pré-crie os diretórios de volumes com `chmod 700` e `chown` não-root (evitando criação automática `0755 root:root`), além dos arquivos locais de ambiente e ACL:

```bash
# Volumes persistentes (Redis 999:1000; Kafka e ArcadeDB 1000:1000)
mkdir -p volumes/redis/data/redis volumes/redis/backups
chmod 700 volumes/redis volumes/redis/data volumes/redis/data/redis volumes/redis/backups
chown -R 999:1000 volumes/redis

mkdir -p volumes/kafka/data
chmod 700 volumes/kafka volumes/kafka/data
chown -R 1000:1000 volumes/kafka

mkdir -p volumes/arcade-db/databases volumes/arcade-db/config volumes/arcade-db/backups
chmod 700 volumes/arcade-db volumes/arcade-db/databases volumes/arcade-db/config volumes/arcade-db/backups
chown -R 1000:1000 volumes/arcade-db

# Variáveis locais e ACL do Redis (substitua todos os [[REPLACE_WITH_...]])
cp docker/envs.example docker/envs.local && chmod 600 docker/envs.local
mkdir -p docker/secrets && chmod 700 docker/secrets
cp docker/redis/users.acl.example docker/secrets/redis-users.acl
chmod 400 docker/secrets/redis-users.acl && chown 999:1000 docker/secrets/redis-users.acl
```

### Comandos Makefile e Docker Compose v2 (Raiz do Repositório)

O [`makefile`](makefile) na raiz disponibiliza atalhos prontos para operar o stack local de dados com validação prévia dos pré-requisitos:

* `make infra-check` — valida a existência de `docker/envs.local`, `docker/secrets/redis-users.acl` e todos os subdiretórios sob `volumes/{redis,kafka,arcade-db}`, orientando `chmod 700` e `chown` não-root caso falte algum item;
* `make infra-config` — validação estática da configuração mesclada do Docker Compose (`config >/dev/null`);
* `make infra-up` — executa `infra-check`, sobe Redis, Kafka e ArcadeDB (`up -d`) e exibe `ps`;
* `make infra-down` — para e remove os containers do stack (`down`, preservando os volumes);
* `make infra-ps` — exibe o status dos containers do stack (`ps`);
* `make infra-logs` — acompanha os logs em tempo real (`logs -f --tail=100`).

Alternativamente, os comandos diretos do Docker Compose v2 também podem ser executados na raiz do repositório:

```bash
# Validar configuração mesclada (somente leitura)
docker compose \
  -f docker/network.yaml \
  -f docker/volume.yaml \
  -f docker/redis.yaml \
  -f docker/kafka.yaml \
  -f docker/arcade-db.yaml \
  --env-file docker/envs.local config

# Subir a stack local de dados
docker compose \
  -f docker/network.yaml \
  -f docker/volume.yaml \
  -f docker/redis.yaml \
  -f docker/kafka.yaml \
  -f docker/arcade-db.yaml \
  --env-file docker/envs.local up -d
```

### Matriz de Portas Locais

| Serviço | Bind no Host | Porta Host | Porta Container | Escopo / Protocolo |
| :--- | :---: | :---: | :---: | :--- |
| `sofia-redis` | `127.0.0.1` | `6379` | `6379` | Loopback / RESP (ACL) |
| `sofia-kafka` (`INTERNAL`) | Interno | — | `9092` | Rede `sofia-network` |
| `sofia-kafka` (`CONTROLLER`) | Interno | — | `9093` | Quorum KRaft interno |
| `sofia-kafka` (`EXTERNAL`) | `127.0.0.1` | `9094` | `9094` | Loopback / Clientes no host |
| `sofia-arcade-db` (HTTP/Studio) | `127.0.0.1` | `2480` | `2480` | Loopback / HTTP (`/api/v1/ready`) |
| `sofia-arcade-db` (Binary) | `127.0.0.1` | `2424` | `2424` | Loopback / Binary |
| `postgres_node_auth_a` | Host | `5434` | `5432` | PostgreSQL local (`accounts`) |
| `sofia` (API / K8s) | Cluster | `80` (Svc) | `8000` | `ClusterIP` (`/api/v1/health`) |
| `sofia-app-docs` (MkDocs) | Host | `8030` | `8000` | Documentação local |

> **Exclusões configuradas no [`.gitignore`](.gitignore)**: as 14 regras de proteção para infraestrutura local já estão ativas no `.gitignore` (`volumes/`, `docker/envs.local`, `docker/secrets/`, `appendonlydir/`, `*.jks`, `*.p12`, `*kafka-jaas*`, `*kafka-credentials*`, `*.tfstate`, `*.tfstate.*`, `.terraform/`, `.terragrunt-cache/`, `terraform/.state/` e `*.tfvars`), impedindo o versionamento acidental de dados locais, credenciais, keystores e estado Terraform/Terragrunt.

Para detalhes completos de arquitetura, manifests Kubernetes, módulos Terragrunt/Terraform e validação, consulte [Documentação de Infraestrutura Local](Documentation/config/docs/infrastructure/local-infrastructure.md).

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
