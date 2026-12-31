
# Template

YYYY-MM-DD - [TYPE] - [GENERAL-DESCRIPTION]

## Details

- [DETAILS] - [IMPACT] - [AUTHOR] - [DATE (YYYY-MM-DD)] - [BOARD-CARD] - [COMMIT-HASH]

## Types

- [NEW] - New feature
- [FIX] - Bug fix
- [CHG] - Change
- [DOC] - Documentation
- [TEST] - Test
- [REFACTOR] - Refactor
- [PERF] - Performance
- [SEC] - Security
- [BREAK] - Breaking change
- [ROLL] - Rollback
- [BUILD] - Build/CI/CD
- [OTHER] - Other

### Changelog

2026-12-31 - [FIX] - Definição explícita de user "1001:1001" e tmpfs restrito no ArcadeDB para conformidade de hardening no CI

Detalhes:

- Adição explícita de user: "1001:1001" no serviço sofia-arcade-db em docker/arcade-db.yaml (alinhado ao usuário não-root nativo arcadedb UID:GID 1001:1001, atendendo à auditoria de hardening do workflow .github/workflows/test-docker-infra.yml sem enfraquecer o CI), restrição das montagens tmpfs /tmp e /home/arcadedb/log de mode=1777 para uid=1001,gid=1001,mode=0750 e atualização do comentário Runtime user - Pedro Victor - 2026-12-31 - #21 - PENDING
- Sincronização da documentação em Documentation/config/docs/infrastructure/local-infrastructure.md e README.md refletindo user: "1001:1001" explícito e tmpfs uid=1001,gid=1001,mode=0750 no ArcadeDB - Pedro Victor - 2026-12-31 - #21 - PENDING

---

2026-12-31 - [CHG] - Remoção de arquivos legados de infraestrutura/Auth e separação dos marcadores de Front-end (mobile e web)

Detalhes:

- Remoção dos arquivos legados Code/Back-end/Auth/env-example.md, Code/Infra/index.md e Code/Front-end/index.md e criação dos marcadores de diretório Code/Front-end/mobile/index.md e Code/Front-end/web/index.md - Pedro Victor - 2026-12-31 - #21 - PENDING

---

2026-12-31 - [FIX] - Correção de Permission denied na inicialização do ArcadeDB (server.sh e /home/arcadedb/config)

Detalhes:

- Remoção do override user: "1000:1000" em docker/arcade-db.yaml para usar o usuário não-root arcadedb nativo da imagem (UID:GID 1001:1001, e cujo /home/arcadedb não é acessível por outros usuários), ajuste dos tmpfs /tmp e /home/arcadedb/log para mode=1777 e atualização dos alertas de chown para 1001:1001 em docker/arcade-db.yaml, docker/volume.yaml, docker/envs.example, makefile, README.md e Documentation/config/docs/infrastructure/local-infrastructure.md - Pedro Victor - 2026-12-31 - #21 - PENDING

---

2026-12-31 - [FIX] - Correção do bind do listener KRaft CONTROLLER do Apache Kafka 3.9.0 (KAFKA-18281) para hostname roteável sofia-kafka

Detalhes:

- Atualização de docker/kafka.yaml (adição de hostname: sofia-kafka) e docker/kafka/server.properties (CONTROLLER://sofia-kafka:9093 em vez de 0.0.0.0:9093) para atender à validação de endereço roteável de effectiveAdvertisedControllerListeners no Apache Kafka 3.9.0 (KAFKA-18281) mantendo o listener estritamente interno na rede sofia-network - Pedro Victor - 2026-12-31 - #21 - PENDING
- Sincronização da documentação em Documentation/config/docs/infrastructure/local-infrastructure.md e do README.md com o listener CONTROLLER://sofia-kafka:9093 - Pedro Victor - 2026-12-31 - #21 - PENDING

---

2026-12-31 - [FIX] - Correção do bootstrap de logging CLI (tools-log4j.properties) do Apache Kafka e validação prévia do KAFKA_CLUSTER_ID KRaft

Detalhes:

- Criação de docker/kafka/tools-log4j.properties e atualização de docker/kafka.yaml para copiar o arquivo montado :ro para /opt/kafka/config/tools-log4j.properties (em tmpfs sob read_only: true) antes de executar /etc/kafka/docker/run, corrigindo FileNotFoundException em kafka-storage.sh e kafka-broker-api-versions.sh - Pedro Victor - 2026-12-31 - #21 - PENDING
- Atualização de docker/envs.example e do target infra-check no makefile para validar KAFKA_CLUSTER_ID como UUID Base64 URL-safe de 22 caracteres (16 bytes) exigido pelo modo KRaft, além de sincronização de Documentation/config/docs/infrastructure/local-infrastructure.md e README.md - Pedro Victor - 2026-12-31 - #21 - PENDING

---

2026-12-31 - [CHG] - Limpeza automática dos dados de volumes locais no target make infra-down preservando a estrutura de pastas

Detalhes:

- Atualização do target infra-down no makefile (com LOCAL_INFRA_VOLUME_DATA_DIRS e fallback sudo para diretórios 0700 de UIDs não-root) para remover os dados e artefatos de runtime antigos em volumes/ mantendo intacta toda a estrutura de diretórios pré-criada e suas permissões - Pedro Victor - 2026-12-31 - #21 - PENDING
- Sincronização da documentação em Documentation/config/docs/infrastructure/local-infrastructure.md e do README.md com o novo comportamento do make infra-down - Pedro Victor - 2026-12-31 - #21 - PENDING

---

2026-12-31 - [BUILD] - Adição de pipelines CI/CD no GitHub Actions para infraestrutura Docker e testes Python Auth

Detalhes:

- Criação do workflow .github/workflows/test-docker-infra.yml (Test Docker Infrastructure com gatilhos pull_request/push em develop/staging/main e workflow_dispatch, contents: read, concurrency cancel-in-progress, timeout-minutes: 10, zero secrets) validando YAML/JSON, docker compose --env-file docker/envs.example config completo/isolado e Documentation/docker-compose.yml, auditoria de hardening Docker/PostgreSQL/Redis/OpenBao/envs.example, guarda git ls-files contra arquivos sensíveis e validação de TABs no makefile - Pedro Victor - 2026-12-31 - #21 - PENDING
- Criação do workflow .github/workflows/test-python-auth.yml (Test Python Auth com gatilhos pull_request/push em develop/staging/main e workflow_dispatch, contents: read, concurrency cancel-in-progress, timeout-minutes: 10, zero secrets) executando Python 3.14 com actions/setup-python@v6 e cache pip, checagem estática py_compile em src/**/*.py e locust/v1/signup/locustfile.py e execução isolada de pytest -v com mocks e unset PGSQL_DATABASE_PLATFORM_AUTH_ACCOUNTS_CONNECTION_STRING - Pedro Victor - 2026-12-31 - #21 - PENDING
- Criação da documentação técnica em Documentation/config/docs/infrastructure/ci-cd.md e sincronização de Documentation/config/mkdocs.yml, Documentation/config/docs/infrastructure/local-infrastructure.md, README.md e Code/Back-end/Auth/README.md - Pedro Victor - 2026-12-31 - #21 - PENDING

---

2026-12-31 - [REFACTOR] - Migração e padronização do PostgreSQL local (sofia-postgres) para a stack modular Docker Compose v2

Detalhes:

- Criação dos manifestos declarativos de PostgreSQL em docker/postgres.yaml (serviço sofia-postgres em postgres:17.4-alpine não-root 70:70, read_only, cap_drop ALL, PGDATA=/var/lib/postgresql/data/pgdata, --data-checksums, healthcheck pg_isready e exposição loopback 127.0.0.1:5434:5432), docker/postgres/postgresql.conf e docker/postgres/pg_hba.conf (autenticação scram-sha-256) e remoção dos arquivos legados em Code/Infra/auth/ (docker-compose.yml, env-example.md, postgres/postgresql.conf e postgres/pg_hba.conf) - Pedro Victor - 2026-12-31 - #21 - PENDING
- Atualização de docker/volume.yaml (volume sofia-postgres-data em volumes/postgres), docker/network.yaml, docker/envs.example (variáveis POSTGRES_* com placeholders e PROJECT_ROOT=..), Code/Back-end/Auth/env-example.txt (connection strings placeholder apontando para 127.0.0.1:5434/accounts), makefile (inclusão de docker/postgres.yaml nos targets infra-*, guarda volumes/postgres 70:70 no infra-check e remoção dos targets legados auth-infra-*) e .gitignore (exclusões *.sql.gz e *.dump) - Pedro Victor - 2026-12-31 - #21 - PENDING
- Sincronização da documentação técnica e READMEs em Documentation/config/docs/infrastructure/local-infrastructure.md, Documentation/config/docs/database/tables.md, README.md e Code/Back-end/Auth/README.md refletindo sofia-postgres e o fluxo make infra-up - Pedro Victor - 2026-12-31 - #21 - PENDING

---

2026-12-31 - [NEW] - Adição dos serviços RustFS e OpenBao à stack Docker local e sincronização da documentação de infraestrutura

Detalhes:

- Criação dos manifestos Docker declarativos para RustFS (docker/rustfs.yaml em rustfs/rustfs:1.0.7 SNSD não-root 10001:10001 com API S3 em 127.0.0.1:9000 e Console em 127.0.0.1:9001, read_only e healthcheck /health) e OpenBao (docker/openbao.yaml em quay.io/openbao/openbao:2.5.1 Integrated Raft não-root 100:1000 em 127.0.0.1:8200, docker/openbao/config.hcl com seal static, auditoria stdout HMAC e bootstrap declarativo initialize de KV-v2, policies app-read.hcl/local-admin.hcl e auth userpass) - Pedro Victor - 2026-12-31 - #21 - PENDING
- Atualização de docker/volume.yaml, docker/network.yaml, docker/envs.example, makefile (guarda infra-check para unseal-key.txt e volumes 0700 não-root de RustFS/OpenBao e targets infra-*) e .gitignore (exclusões de credenciais RustFS e chaves/tokens OpenBao) - Pedro Victor - 2026-12-31 - #21 - PENDING
- Sincronização da documentação técnica em Documentation/config/docs/infrastructure/local-infrastructure.md (arquitetura Mermaid, decision flow do OpenBao, matriz de portas e pré-requisitos) e atualização do README.md - Pedro Victor - 2026-12-31 - #21 - PENDING

---

2026-12-30 - [CHG] - Adição de regras de segurança no .gitignore e targets make infra-* no makefile para a stack Docker local

Detalhes:

- Adição de 14 exclusões de segurança no .gitignore cobrindo volumes/, docker/envs.local, docker/secrets/, appendonlydir/, keystores/credenciais Kafka e arquivos de state/cache/vars do Terraform/Terragrunt - Pedro Victor - 2026-12-30 - #21 - PENDING
- Adição dos 6 targets make infra-check, infra-config, infra-up, infra-down, infra-ps e infra-logs no makefile com guarda pré-execução de permissões (chmod 700 e chown não-root) para subir e gerenciar o Docker Compose local - Pedro Victor - 2026-12-30 - #21 - PENDING
- Sincronização da documentação em Documentation/config/docs/infrastructure/local-infrastructure.md e do README.md com os novos targets make infra-* e o status atualizado das regras do .gitignore - Pedro Victor - 2026-12-30 - #21 - PENDING

---

2026-12-30 - [NEW] - Estruturação da infraestrutura local com Docker (Redis, Kafka, ArcadeDB), Kubernetes e Terraform

Detalhes:

- Criação dos manifestos Docker modulares em docker/ (network.yaml com sofia-network, volume.yaml com volumes persistentes sob volumes/, envs.example, redis.yaml + redis.conf e users.acl.example em redis:7.4.2-alpine, kafka.yaml + server.properties em apache/kafka:3.9.0 KRaft single-node e arcade-db.yaml + server-groups.json em arcadedata/arcadedb:25.3.1) - Pedro Victor - 2026-12-30 - #21 - PENDING
- Criação da base mínima Kustomize em kubernetes/ (namespace, serviceaccount, configmap, secret, deployment, service, networkpolicy e kustomization) e da base Terragrunt/Terraform local-only em terraform/ (terragrunt.hcl, environment/dev e módulo kubernetes sem recursos cloud) - Pedro Victor - 2026-12-30 - #21 - PENDING
- Criação da documentação técnica em Documentation/config/docs/infrastructure/local-infrastructure.md com registro na navegação do Documentation/config/mkdocs.yml e atualização do README.md - Pedro Victor - 2026-12-30 - #21 - PENDING

---

2026-12-30 - [BUILD] - Atualização do submódulo Nievo-AI, diretrizes multi-IA e novas skills e agents

Detalhes:

- Atualização do submódulo Nievo-AI na branch develop de 880c5c6 para 192e77b - Pedro Victor - 2026-12-30 - #19 - PENDING
- Criação de links simbólicos relativos em .agents/agents/ para devops-admin e em .agents/skills/ para 28 novas skills (locust, dotnet-gen-context, dotnet-gen-startup e 25 skills de DevOps) - Pedro Victor - 2026-12-30 - #19 - PENDING
- Sincronização dos 8 arquivos de diretrizes multi-IA via generate_directives.py e alinhamento do workflow gemini-pr-review.yml - Pedro Victor - 2026-12-30 - #19 - PENDING

---

2026-12-20 - [BUILD] - Atualização do submódulo Nievo-AI e configuração multi-AI e MCP

Detalhes:

- Atualização do submódulo Nievo-AI na branch develop de fea5de1 para 880c5c6 - Pedro Victor - 2026-12-20 - #17 - PENDING
- Adição/atualização dos 8 arquivos de diretrizes multi-AI (GEMINI.md, CLAUDE.md, AGENTS.md, DEEPSEEK.md, .github/copilot-instructions.md, .cursor/rules/nievo-rules.mdc, .windsurf/rules/nievo-rules.md e .clinerules/nievo-rules.md) e dos 15 symlinks virtuais hub-and-spoke apontando para .agents/ - Pedro Victor - 2026-12-20 - #17 - PENDING
- Atualização de .gitignore (.mcp.json e .cursor/mcp.json), mcp_secrets_example.txt e .agents/plugins/nievo/mcp_config.example.json - Pedro Victor - 2026-12-20 - #17 - PENDING

---

2026-12-15 - [TEST] - Adição de testes unitários e de integração pytest para o endpoint GET /api/v1/health

Detalhes:

- Criação de testes unitários em test_health_controller.py validando HTTP 200, payload BaseApiSuccess (EStatusBaseApi.SUCESS) e registro da rota GET /health com response_model BaseApiResponse - Pedro Victor - 2026-12-15 - #11 - PENDING
- Criação de testes de integração em test_health_endpoint.py cobrindo GET /api/v1/health (200), POST /api/v1/health (405), GET /health (404) e execução isolada sem dependência de PostgreSQL externo (suíte completa: 25 passed) - Pedro Victor - 2026-12-15 - #11 - PENDING

---

2026-12-15 - [DOC] - Sincronização da documentação MkDocs, diagramas Mermaid e README do Auth

Detalhes:

- Atualização de health.md e auth-use-cases.md para GET /api/v1/health com diagramas de sequência atualizados - Pedro Victor - 2026-12-15 - #11 - PENDING
- Adição de diagrama de classes da camada de API/health/Locust em auth.md, seção Load Testing em signup.md e documentação da porta 5434 em tables.md - Pedro Victor - 2026-12-15 - #11 - PENDING
- Atualização de Code/Back-end/Auth/README.md com nova estrutura, porta 5434, requirements-dev.txt, Locust e endpoint GET /api/v1/health - Pedro Victor - 2026-12-15 - #11 - PENDING

---

2026-12-15 - [BUILD] - Atualização do ponteiro do submódulo Nievo-AI para fea5de1

Detalhes:

- Atualização do submódulo Nievo-AI de 8883d83 para fea5de1 na branch develop - Pedro Victor - 2026-12-15 - #11 - PENDING

---

2026-12-15 - [CHG] - Alteração da porta host do PostgreSQL local do serviço Auth para 5434

Detalhes:

- Atualização do mapeamento de porta host do serviço postgres_auth_a em Code/Infra/auth/docker-compose.yml de 5432 para 5434 - Pedro Victor - 2026-12-15 - #11 - PENDING

---

2026-12-15 - [TEST] - Adição de teste de carga Locust para signup e dependências de desenvolvimento

Detalhes:

- Criação do script Locust SingupUser para testes de carga em POST /api/v1/signup/user - Pedro Victor - 2026-12-15 - #11 - PENDING
- Adição do arquivo Code/Back-end/Auth/requirements-dev.txt com dependências de desenvolvimento e testes (locust==2.48.0, pytest==9.2.0) - Pedro Victor - 2026-12-15 - #11 - PENDING

---

2026-12-15 - [NEW] - Adição do endpoint de health check v1 e modularização do roteador de autenticação

Detalhes:

- Criação do controller GET /api/v1/health retornando resposta padronizada BaseApiSuccess (HTTP 200) - Pedro Victor - 2026-12-15 - #11 - PENDING
- Renomeação do alias v1_auth_controller para v1_signup_controller e registro da rota de health em api/router.py - Pedro Victor - 2026-12-15 - #11 - PENDING

---

2026-10-30 - [TEST] - Cobertura unitária de todos os fluxos de retorno do serviço de cadastro

Detalhes:

- Implementação de testes unitários para cada uma das 9 opções de retorno em SignupService.signup_user (validador, duplicidade, termo inválido, política de senha, falhas de persistência com rollback e sucesso 201) - Pedro Victor - 2026-10-30 - #9 - pendente

---

2026-10-30 - [REFACTOR] - Extração da validação de requisição de cadastro para SignupUserValidator e criação de testes

Detalhes:

- Criação da classe SignupUserValidator desacoplando validações de IP, User-Agent, Device ID, aceite de termos e idade de SignupService - Pedro Victor - 2026-10-30 - #9 - 639cab2
- Adição de testes unitários para SignupUserValidator e SignupService, e testes de integração para o endpoint de cadastro - Pedro Victor - 2026-10-30 - #9 - 639cab2
- Atualização dos diagramas de classe, sequência e fluxo de decisão no MkDocs e README do microserviço de autenticação - Pedro Victor - 2026-10-30 - #9 - 639cab2

---

2026-10-30 - [FIX] - Correção do tipo de identificador de acordo de usuário para UUID no repositório

Detalhes:

- Ajuste da assinatura do método get_by_id em UserAgreementsRepository para aceitar uuid.UUID - Pedro Victor - 2026-10-30 - #9 - 8218fd4

---

2026-10-30 - [NEW] - Adição de persistência de detalhes do usuário, validação de faixa etária e transação atômica no cadastro

Detalhes:

- Criação da entidade UserDetails e repositório UserDetailsRepository para persistência em member.user_details - Pedro Victor - 2026-10-30 - #9 - 719b9f2
- Implementação de validação de data de nascimento e faixa etária mínima/máxima configurável no fluxo de cadastro - Pedro Victor - 2026-10-30 - #9 - 719b9f2
- Adoção de transação atômica com rollback explícito e método create_without_commit nos repositórios durante o signup - Pedro Victor - 2026-10-30 - #9 - 719b9f2
- Atualização das migrações Alembic para chave primária UUID em user_agreements e ajustes de tamanho de colunas em user_details - Pedro Victor - 2026-10-30 - #9 - 719b9f2
- Atualização completa dos diagramas Mermaid e DBML e portabilidade de links relativos na documentação MkDocs e READMEs - Pedro Victor - 2026-10-30 - #9 - 719b9f2

---

2026-10-29 - [NEW] - Implementação completa do registro de usuário com criptografia bcrypt, aceite de termos e cadastro de dispositivo

Detalhes:

- Implementação do serviço Encryption com validação regex de senha e hash bcrypt, além dos enums EStatusBaseApi e EResponseAuth - Pedro Victor - 2026-10-29 - #9 - a0325fc
- Criação da interface IRepositories, entidades ORM (Device, Terms, UserAgreements), campo password em User e respectivos repositórios - Pedro Victor - 2026-10-29 - #9 - a0325fc
- Implementação das validações de headers, termos ativos, unicidade de e-mail e persistência completa em POST /api/v1/signup/user (HTTP 201) - Pedro Victor - 2026-10-29 - #9 - a0325fc
- Ajustes nas migrações Alembic (member.user, member.device e grants de sequences), README do Auth e sincronização dos diagramas DBML e Mermaid - Pedro Victor - 2026-10-29 - #9 - a0325fc

---

2026-10-28 - [FIX] - Ajustes na entidade User, indentação do repositório e sincronização de diagramas

Detalhes:

- Ajuste do tamanho da coluna email para String(150) na entidade ORM User - Pedro Victor - 2026-10-28 - #9 - 01afc6c
- Correção de indentação no método get_by_mail do UserRepository - Pedro Victor - 2026-10-28 - #9 - 83f497e
- Remoção de variável temporária de teste em SignupService.signup_user e sincronização da documentação - Pedro Victor - 2026-10-28 - #9 - c4576be

---

2026-10-28 - [NEW] - Implementação do SessionManager SQLAlchemy, entidade User, repositório e ajustes de migração

Detalhes:

- Implementação do SessionManager com gerenciamento de ciclo de vida lifespan no FastAPI e pool de conexões - Pedro Victor - 2026-10-28 - #9 - fef7a7e
- Criação da base declarativa ORM, entidade User (member.user) e UserRepository com injeção de dependência - Pedro Victor - 2026-10-28 - #9 - fef7a7e
- Atualização do endpoint de registro para POST /api/v1/signup/user com SignupUserRequest e integração ao UserRepository - Pedro Victor - 2026-10-28 - #9 - fef7a7e
- Correção da tabela signup.country, ampliação de member.user.email nas migrações Alembic e sincronização da documentação e diagramas - Pedro Victor - 2026-10-28 - #9 - fef7a7e

---

2026-10-27 - [NEW] - Estruturação do banco Postgres, migrações de contas e documentação DBML

Detalhes:

- Configuração de infraestrutura PostgreSQL em docker-compose, scripts de inicialização e alvos makefile - Pedro Victor - 2026-10-27 - #9 - fccdfdb
- Implementação das migrações Alembic para schemas signup e member com tabelas, índices e concessão de privilégios para platform_auth - Pedro Victor - 2026-10-27 - #9 - fccdfdb
- Refinamento de schemas de resposta com status booleano, injeção de dependência no controller e tratamento de debug no middleware - Pedro Victor - 2026-10-27 - #9 - fccdfdb
- Elaboração do diagrama de banco relacional em DBML e documentação detalhada de tabelas no MkDocs - Pedro Victor - 2026-10-27 - #9 - fccdfdb

---

2026-10-22 - [REFACTOR] - Migração de contratos de resposta para schemas Pydantic e modularização do serviço de signup

Detalhes:

- Substituição dos contratos genéricos em contracts/ por modelos Pydantic centralizados em schema/default/ - Pedro Victor - 2026-10-22 - #9 - 39344cc
- Reorganização do fluxo de registro para pacote modular sob service/signup/ com controller e service dedicados - Pedro Victor - 2026-10-22 - #9 - 39344cc
- Atualização de diagramas Mermaid (classes e sequência de signup) e documentação de endpoints no MkDocs - Pedro Victor - 2026-10-22 - #9 - 39344cc

---

2026-10-15 - [NEW] - Estruturação do roteador de autenticação e endpoint inicial de signup

Detalhes:

- Criação do APIRouter modular com controller v1 e endpoint de signup - Pedro Victor - 2026-10-15 - #9 - 1c955b7
- Implementação do AuthService e modelo de validação SignupRequest - Pedro Victor - 2026-10-15 - #9 - 1c955b7
- Ajuste dos contratos de resposta para retorno assíncrono em JSONResponse e documentação de arquitetura - Pedro Victor - 2026-10-15 - #9 - 1c955b7

---

2026-10-15 - [NEW] - Padronização de respostas da API, logger customizado e handler de exceções

Detalhes:

- Implementação dos contratos de resposta padrão (BaseApiResponse, BaseApiError, BaseApiSuccess) - Pedro Victor - 2026-10-15 - #9 - c36d519
- Implementação do CustomLogger e do ServerExceptionHandler para captura global de exceções HTTP 500 - Pedro Victor - 2026-10-15 - #9 - c36d519
- Atualização do gatilho do workflow do Gemini para pull_request - Pedro Victor - 2026-10-15 - #9 - c36d519

---

2026-10-15 - [NEW] - Estrutura inicial do microserviço de autenticação e configurações de desenvolvimento

Detalhes:

- Criação do esqueleto da aplicação FastAPI com endpoint de health check, configuração do Alembic e template de ambiente - Pedro Victor - 2026-10-15 - #9 - 565782a
- Inclusão das configurações de debug do VS Code e ajuste no .gitignore - Pedro Victor - 2026-10-15 - #9 - 565782a

---
2026-12-01 - [BUILD] - Atualização do submódulo Nievo-AI e sincronização de skills, agentes customizados e configuração MCP

Detalhes:

- Atualização do submódulo Nievo-AI (branch develop) para o commit 8883d83 - Pedro Victor - 2026-12-01 - Card #14 - PENDING
- Criação de links simbólicos relativos em .agents/skills/ para as 13 novas skills (github-card, postman, setup, python-alembic-gen-index, python-alembic-gen-insert, python-alembic-gen-keys e 7 skills javascript-gen-next-mui-material-*) - Pedro Victor - 2026-12-01 - Card #14 - PENDING
- Criação do diretório .agents/agents/ e links simbólicos relativos para os 5 agentes customizados (documentation-admin, dotnet-admin, git-admin, javascript-front-admin e nievo-orchestrator) - Pedro Victor - 2026-12-01 - Card #14 - PENDING
- Configuração do plugin MCP em escopo de projeto (.agents/plugins/nievo/plugin.json, mcp_config.example.json, mcp_config.json local, mcp_secrets_example.txt e mcp_secrets.env local) com proteção no .gitignore - Pedro Victor - 2026-12-01 - Card #14 - PENDING

---

2026-10-31 - [BUILD] - Migração das regras de IA e skills para o submódulo Nievo-AI

Detalhes:

- Adição do submódulo Nievo-AI (Nievo-Skills) e criação de links simbólicos para AI e .agents/skills - Pedro Victor - 2026-10-31 - Card #11 - pendente
- Atualização do GEMINI.md para apontar para as diretrizes no submódulo Nievo-AI - Pedro Victor - 2026-10-31 - Card #11 - pendente

---


2026-10-14 - [BUILD] - Alteração do gatilho do workflow do Gemini para execução manual

Detalhes:

- Mudança do evento de disparo de pull_request para workflow_dispatch no workflow gemini-pr-review.yml para execução manual sob demanda - Pedro Victor - 2026-10-14 - Sem card - pendente

---

2026-10-14 - [CHG] - Atualização do design system e paleta de cores para o estilo Cyber-Glassmorphic

Detalhes:

- Definição da estética Cyber-Glassmorphic, paleta de cores cósmica/neon e tokens visuais em DESIGN.md - Pedro Victor - 2026-10-14 - Sem card - f0ab69e
- Inclusão dos protótipos de tela mobile (login) e novos assets de logotipo - Pedro Victor - 2026-10-14 - Sem card - f0ab69e
- Remoção de protótipos legados e brief desatualizado em AI/Desing - Pedro Victor - 2026-10-14 - Sem card - f0ab69e

---

2026-10-14 - [DOC] - Proibição explícita de git pull e git push no fluxo da skill git-commit

Detalhes:

- Adição de diretrizes e checklist proibindo explicitamente operações remotas (git pull e git push) durante o ciclo de commit na skill git-commit - Pedro Victor - 2026-10-14 - Sem card - 862e310

---

2026-10-14 - [BUILD] - Ajuste nas instruções do workflow de code review do Gemini

Detalhes:

- Inclusão de diretriz de concisão e objetividade nas revisões automáticas de PR - Pedro Victor - 2026-10-14 - Sem card - a4af0e9

---

2026-10-14 - [BUILD] - Configuração de normalização de quebras de linha e espaços em branco (.gitattributes e .editorconfig)

Detalhes:

- Criação do .gitattributes para normalização automática de LF e prevenção de conflitos de CRLF entre Windows, Mac e Linux - Pedro Victor - 2026-10-14 - Sem card - 52dd97f
- Criação do .editorconfig para padronização de quebra de linha (LF), encoding (UTF-8) e remoção de espaços em branco nos editores - Pedro Victor - 2026-10-14 - Sem card - 52dd97f
- Atualização do README.md com referências às boas práticas de normalização e editorconfig - Pedro Victor - 2026-10-14 - Sem card - 52dd97f

---

2026-10-14 - [DOC] - Resolução de sugestões do code review (SOLID, DI, logging, performance e formato de data ISO 8601)

Detalhes:

- Inclusão de diretrizes de SOLID (SRP/DIP) nos diagramas de classe - Pedro Victor - 2026-10-14 - Sem card - 6142b48
- Inclusão de diretrizes de DI, logging e monitoramento nos diagramas de sequência - Pedro Victor - 2026-10-14 - Sem card - 6142b48
- Inclusão de diretrizes de performance de queries no DBML - Pedro Victor - 2026-10-14 - Sem card - 6142b48
- Padronização do formato de data para YYYY-MM-DD (ISO 8601) no changelog e skill de commit - Pedro Victor - 2026-10-14 - Sem card - 6142b48

---

2026-10-14 - [DOC] - Atualização de links absolutos para caminhos relativos nas skills de documentação e git

Detalhes:

- Substituição de referências file:// por caminhos relativos nos arquivos de skills para portabilidade do repositório - Pedro Victor - 2026-10-14 - Sem card - ef0247c

---

2026-10-14 - [BUILD] - Configuração de diretrizes de IA, skills de agentes e padronização de documentação

Detalhes:

- Criação e padronização das skills de git, mermaid, dbdiagram e orquestrador de documentação - Pedro Victor - 2026-10-14 - Sem card - 8f12ea7
- Configuração de regras globais em GEMINI.md, AI/Rules.md e AI/Default.md - Pedro Victor - 2026-10-14 - Sem card - 8f12ea7
- Atualização do mkdocs.yml e inclusão da seção de regras de negócio - Pedro Victor - 2026-10-14 - Sem card - 8f12ea7
- Adição do arquivo .gitignore para o repositório - Pedro Victor - 2026-10-14 - Sem card - 8f12ea7

---

2026-07-10 - [BUILD] - Criação dos arquivos base de AI e makefile

Detalhes: 

---

2026-03-22 - [DOC] - Criação do arquivos principais de logs

Detalhes:

- Criação do arquivo de changelog - Pedro Victor - 2026-03-22 - Sem carde - [N/A]
- Criação do serviço de documentação - Pedro Victor - 2026-03-22 - Sem carde - [N/A]
- Atualização do arquivo de readme - Pedro Victor - 2026-03-22 - Sem carde - [N/A]
