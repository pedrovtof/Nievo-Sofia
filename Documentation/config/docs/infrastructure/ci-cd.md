# CI/CD Pipelines (GitHub Actions)

## 1. Overview

This document describes the automated Continuous Integration (CI) and Pull Request review workflows configured under [`.github/workflows/`](../../../../.github/workflows/) for the **Sofia** platform:

1. **Test Docker Infrastructure ([`test-docker-infra.yml`](../../../../.github/workflows/test-docker-infra.yml))**: Static, read-only validation of the modular Docker Compose v2 local data stack (`docker/`), documentation Compose stack (`Documentation/docker-compose.yml`), container/service hardening policies, Git index secret-leakage guards, and root `makefile` TAB indentation.
2. **Test Python Auth ([`test-python-auth.yml`](../../../../.github/workflows/test-python-auth.yml))**: Static Python syntax verification (`py_compile` across `src/` and the Locust script) and isolated `pytest` unit/integration suite execution for the FastAPI **Auth** microservice (`Code/Back-end/Auth/`).
3. **Gemini PR Review ([`gemini-pr-review.yml`](../../../../.github/workflows/gemini-pr-review.yml))**: Automated pull request code review powered by Gemini (`gemini-2.5-flash`), evaluating SOLID principles, dependency injection, security, performance, exception handling, and query optimization in Brazilian Portuguese (`pt-BR`).

> **Security & Least-Privilege Principle**: Both automated test workflows (`test-docker-infra.yml` and `test-python-auth.yml`) run strictly with `permissions: { contents: read }`, enforce `timeout-minutes: 10`, cancel stale runs via `concurrency`, require **zero repository secrets** (`${{ secrets.* }}`), never start containers (`docker compose up` / `docker build` are not executed), never run live Locust load tests, and never access `.env*` or local runtime secret files.

---

## 2. Pipeline Architecture & Execution Flow

The following Mermaid diagram illustrates how GitHub Actions events route changes to each workflow and the ordered validation gates executed in every job:

```mermaid
flowchart LR
    subgraph Triggers ["GitHub Actions Triggers"]
        ev_pr_target(["PR to develop, staging, main"])
        ev_push_target(["Push to develop, staging, main"])
        ev_manual(["Manual workflow_dispatch"])
        ev_pr_any(["Any Pull Request"])
    end

    subgraph DockerCI ["Test Docker Infrastructure (test-docker-infra.yml - contents: read - 10m)"]
        d_setup["1. Checkout and Setup Python 3.14 + PyYAML"]
        d_syntax["2. Validate YAML and JSON Syntax"]
        d_compose["3. Read-Only Compose v2 Config (6 Services + Docs)"]
        d_harden["4. Audit Container and Config Hardening"]
        d_secrets["5. Block Sensitive Files in Git Index"]
        d_make["6. Validate Makefile TAB Indentation"]
        d_done(["End: Docker Infra Checks Passed"])

        d_setup --> d_syntax --> d_compose --> d_harden --> d_secrets --> d_make --> d_done
    end

    subgraph PythonCI ["Test Python Auth (test-python-auth.yml - contents: read - 10m)"]
        p_setup["1. Checkout and Setup Python 3.14 (pip Cache)"]
        p_deps["2. Install requirements.txt"]
        p_compile["3. Static py_compile (src and Locust Script)"]
        p_pytest["4. Run Isolated pytest -v (Mocks Only, Zero DB)"]
        p_done(["End: Auth Python Suite Passed"])

        p_setup --> p_deps --> p_compile --> p_pytest --> p_done
    end

    subgraph ReviewCI ["Gemini PR Review (gemini-pr-review.yml - pull-requests: write)"]
        r_setup["1. Checkout Repository"]
        r_gemini["2. Gemini 2.5 Flash Review (GEMINI_API_KEY)"]
        r_done(["End: PR Review Comment Posted"])

        r_setup --> r_gemini --> r_done
    end

    ev_pr_target -->|"Paths: docker/, makefile, Docs Compose, workflow"| d_setup
    ev_push_target -->|"Paths: docker/, makefile, Docs Compose, workflow"| d_setup
    ev_manual -->|"Manual run"| d_setup

    ev_pr_target -->|"Paths: Code/Back-end/Auth/, workflow"| p_setup
    ev_push_target -->|"Paths: Code/Back-end/Auth/, workflow"| p_setup
    ev_manual -->|"Manual run"| p_setup

    ev_pr_any -->|"All branches"| r_setup
```

---

## 3. Workflow Inventory & Security Policies

### 3.1 Workflow Matrix

| Workflow File | Workflow Name | Job ID | Triggers & Branches | Path Filters | Permissions | Concurrency & Timeout | Secrets Required |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :---: |
| [`test-docker-infra.yml`](../../../../.github/workflows/test-docker-infra.yml) | `Test Docker Infrastructure` | `test-docker` | `pull_request` & `push` on `develop`, `staging`, `main`; `workflow_dispatch` | `docker/**`, `makefile`, `Documentation/docker-compose.yml`, `.github/workflows/test-docker-infra.yml` | `contents: read` | `${{ github.workflow }}-${{ github.ref }}` (`cancel-in-progress: true`); `10 min` | None (`0`) |
| [`test-python-auth.yml`](../../../../.github/workflows/test-python-auth.yml) | `Test Python Auth` | `test-python` | `pull_request` & `push` on `develop`, `staging`, `main`; `workflow_dispatch` | `Code/Back-end/Auth/**`, `.github/workflows/test-python-auth.yml` | `contents: read` | `${{ github.workflow }}-${{ github.ref }}` (`cancel-in-progress: true`); `10 min` | None (`0`) |
| [`gemini-pr-review.yml`](../../../../.github/workflows/gemini-pr-review.yml) | `Gemini PR Review` | `review` | `pull_request` (all branches) | All files | `contents: read`, `pull-requests: write` | Default GitHub Actions policy | `GEMINI_API_KEY` |

### 3.2 Shared Security Guardrails (Test Workflows)

Both `test-docker-infra.yml` and `test-python-auth.yml` enforce the following repository-wide CI standards:

- **Least-Privilege Token Scope**: Explicit top-level `permissions: { contents: read }` with zero write privileges to repository contents, packages, or pull requests.
- **Deterministic Run Cancellation**: Top-level `concurrency` grouped by `${{ github.workflow }}-${{ github.ref }}` with `cancel-in-progress: true` so superseded commits on the same branch or PR immediately free runner capacity.
- **Bounded Execution Time**: Strict `timeout-minutes: 10` on every job running on `ubuntu-latest`.
- **Zero-Secret & Zero-Side-Effect Execution**: No `${{ secrets.* }}` references, no container builds (`docker build`) or daemonized startups (`docker compose up`), no external database containers, and no live Locust HTTP load generation.

---

## 4. Test Docker Infrastructure (`test-docker-infra.yml`)

The [`test-docker-infra.yml`](../../../../.github/workflows/test-docker-infra.yml) workflow validates the local Docker infrastructure stack documented in [Local Infrastructure Stack](local-infrastructure.md) purely through static inspection and read-only Compose v2 rendering.

### 4.1 Pipeline Steps (`job: test-docker`)

| # | Step Name | Action / Runtime | Verification Scope |
| :---: | :--- | :--- | :--- |
| 1 | `Checkout repository` | `actions/checkout@v4` | Checks out the repository revision under test. |
| 2 | `Set up Python 3.14` | `actions/setup-python@v6` | Provisions Python `3.14` for inline static audit scripts. |
| 3 | `Install PyYAML` | `pip install` | Upgrades `pip` and installs `pyyaml` for strict YAML parsing. |
| 4 | `Validate YAML and JSON syntax` | Python (`yaml.safe_load`, `json.loads`) | Parses every `docker/*.yaml` file, `Documentation/docker-compose.yml` (requiring non-empty YAML mappings), and `docker/arcade-db/server-groups.json` (requiring a non-empty JSON object). |
| 5 | `Validate Docker Compose v2 configurations (read-only)` | `docker compose ... config >/dev/null` | Runs read-only Compose v2 resolution using placeholder template `--env-file docker/envs.example` across: (a) the full 6-service stack (`network.yaml`, `volume.yaml`, `postgres.yaml`, `redis.yaml`, `kafka.yaml`, `arcade-db.yaml`, `rustfs.yaml`, `openbao.yaml`), (b) each of the 6 service files isolated with `network.yaml` + `volume.yaml`, and (c) `Documentation/docker-compose.yml`. |
| 6 | `Audit Docker security and hardening policies` | Python security auditor | Verifies container-level and service-config hardening rules detailed in Section 4.2. |
| 7 | `Block versioned sensitive files in Git index` | Python (`git ls-files`) | Scans tracked Git paths and fails if any real `.env*`, local secret, key, token, or Terraform state file is committed (Section 4.3). |
| 8 | `Validate makefile TAB indentation` | Python parser | Parses root `makefile` recipes and `define ... endef` blocks, failing if any recipe line is indented with spaces instead of TAB characters. |

### 4.2 Automated Hardening Audit Rules

Step 6 inspects all six service Compose manifests (`postgres.yaml`, `redis.yaml`, `kafka.yaml`, `arcade-db.yaml`, `rustfs.yaml`, `openbao.yaml`) plus their companion security configuration files:

- **Container Runtime Policies (all 6 services)**:
  - Non-root `user` in `UID:GID` format (rejects empty values, `root`, or `0`).
  - Immutable root filesystem (`read_only: true`).
  - Dropped Linux capabilities (`cap_drop` must contain `ALL`) and prohibited `IPC_LOCK` in `cap_add`.
  - Privilege escalation disabled (`security_opt` must include `no-new-privileges:true`) and `privileged: true` forbidden.
  - Mandatory `healthcheck` and explicit `deploy.resources.limits` (`cpus` and `memory`).
  - Strict host loopback port bindings (`127.0.0.1` for both short and long syntax) and zero exposure of strictly internal cluster ports (`9093` for Kafka KRaft controller; `8201` for OpenBao Raft cluster).
  - Forbidden `docker.sock` bind mounts.
- **PostgreSQL ([`docker/postgres/pg_hba.conf`](../../../../docker/postgres/pg_hba.conf))**: Active rules must exist, 100% must enforce `scram-sha-256`, and `trust`, `md5`, `0.0.0.0/0`, and `::/0` are strictly prohibited.
- **Redis ([`docker/redis/users.acl.example`](../../../../docker/redis/users.acl.example))**: Must explicitly contain the active directive `user default off`.
- **OpenBao ([`docker/openbao/config.hcl`](../../../../docker/openbao/config.hcl))**: Must declare `raw_storage_endpoint = false`, `unauthenticated_metrics_access = false`, `hmac_accessor = "true"`, and `log_raw = "false"`, and must not contain the removed `disable_mlock` directive (deprecated/removed in OpenBao v2.0+).
- **Environment Template ([`docker/envs.example`](../../../../docker/envs.example))**: Blocks known insecure default credentials (`rustfsadmin`, `minioadmin`) in active variable assignments.

### 4.3 Tracked Sensitive-File Blocklist

Step 7 evaluates `git ls-files` and fails the build if any tracked file matches:

- `.env` or `.env.*` (only templates `.env.example`, `.env-example`, and `.env.template` are permitted)
- `docker/envs.local` or any file named `envs.local`
- Any file under `docker/secrets/`
- `mcp_secrets.env`
- `*.tfstate`, `*.tfstate.*`, `.bao-token`, `*unseal*`, or `*root-token*`

### 4.4 Local Read-Only Reproduction

From the repository root, contributors can reproduce the Compose v2 configuration validation without starting containers:

```bash
make infra-config
docker compose -f Documentation/docker-compose.yml config >/dev/null
```

---

## 5. Test Python Auth (`test-python-auth.yml`)

The [`test-python-auth.yml`](../../../../.github/workflows/test-python-auth.yml) workflow validates the FastAPI **Auth** microservice under `Code/Back-end/Auth/` without provisioning external databases or services (all unit and integration tests run with mocks).

### 5.1 Pipeline Steps (`job: test-python`)

All `run` steps execute with `defaults.run.working-directory: "Code/Back-end/Auth"`:

| # | Step Name | Action / Runtime | Verification Scope |
| :---: | :--- | :--- | :--- |
| 1 | `Checkout repository` | `actions/checkout@v4` | Checks out the repository revision under test. |
| 2 | `Set up Python 3.14` | `actions/setup-python@v6` | Provisions Python `3.14` with `pip` caching keyed by `Code/Back-end/Auth/requirements.txt`. |
| 3 | `Install Python dependencies` | `pip install -r requirements.txt` | Upgrades `pip` and installs runtime and `pytest` dependencies declared in `Code/Back-end/Auth/requirements.txt`. |
| 4 | `Static syntax check (src and Locust script)` | Python (`py_compile`) | Compiles every `src/**/*.py` module and `locust/v1/signup/locustfile.py` with `doraise=True` to catch syntax regressions statically without executing Locust. |
| 5 | `Run unit and integration test suite` | `pytest -v` | Explicitly runs `unset PGSQL_DATABASE_PLATFORM_AUTH_ACCOUNTS_CONNECTION_STRING` and executes `pytest -v` with isolated mock-only test settings. |

### 5.2 Public Test Environment Variables

Step 5 supplies exclusively public, non-sensitive configuration variables required by the Auth validators and password policy module (no database URLs or secrets are set):

| Variable | CI Value | Purpose |
| :--- | :--- | :--- |
| `PYTHONPATH` | `src` | Enables module resolution under `Code/Back-end/Auth/src/`. |
| `ENVIRONMENT` | `test` | Marks execution context as automated testing. |
| `ENCODE_ENCRYPT_PASSWORD` | `utf-8` | Character encoding used by bcrypt hashing helpers. |
| `REGEX_FOR_PASSWORD` | `^(?=.*[0-9])(?=.*[a-z])(?=.*[A-Z])(?=.*\W)(?!.* ).{8,16}$` | Password complexity policy enforced by validators. |
| `MIN_AGE_FOR_ACCOUNT` | `8` | Minimum account registration age boundary. |
| `MAX_AGE_FOR_ACCOUNT` | `90` | Maximum account registration age boundary. |

### 5.3 Local Reproduction

From `Code/Back-end/Auth/` (with the virtual environment active and `requirements.txt` installed):

```bash
# Static syntax verification (src + Locust script, zero live load execution)
python3 -m py_compile locust/v1/signup/locustfile.py $(find src -name '*.py')

# Isolated unit and integration test suite (matches CI environment)
(
  unset PGSQL_DATABASE_PLATFORM_AUTH_ACCOUNTS_CONNECTION_STRING
  PYTHONPATH="src" \
  ENVIRONMENT="test" \
  ENCODE_ENCRYPT_PASSWORD="utf-8" \
  REGEX_FOR_PASSWORD='^(?=.*[0-9])(?=.*[a-z])(?=.*[A-Z])(?=.*\W)(?!.* ).{8,16}$' \
  MIN_AGE_FOR_ACCOUNT="8" \
  MAX_AGE_FOR_ACCOUNT="90" \
  pytest -v
)
```

---

## 6. Gemini PR Review (`gemini-pr-review.yml`)

The pre-existing [`gemini-pr-review.yml`](../../../../.github/workflows/gemini-pr-review.yml) workflow provides automated AI-assisted pull request reviews:

- **Trigger**: `pull_request` across all target branches.
- **Job & Permissions**: Job `review` on `ubuntu-latest` with `permissions: { contents: read, pull-requests: write }` to post review feedback on the pull request.
- **Execution**: Checks out the repository (`actions/checkout@v4`) and invokes `sshnaidm/gemini-code-review-action@v2` configured with model `gemini-2.5-flash` and repository secret `${{ secrets.GEMINI_API_KEY }}`.
- **Review Focus**: SOLID principles, dependency injection and lifecycle management, security issues, performance optimizations, best practices, exception handling, and query optimization, returning concise feedback in Brazilian Portuguese (`pt-BR`).

---

## 7. Related Files & Documentation

### GitHub Actions Workflows
- [`.github/workflows/test-docker-infra.yml`](../../../../.github/workflows/test-docker-infra.yml)
- [`.github/workflows/test-python-auth.yml`](../../../../.github/workflows/test-python-auth.yml)
- [`.github/workflows/gemini-pr-review.yml`](../../../../.github/workflows/gemini-pr-review.yml)

### Validated Infrastructure, Service & Documentation Files
- [Local Infrastructure Stack](local-infrastructure.md)
- [`makefile`](../../../../makefile)
- [`docker/`](../../../../docker/)
- [`Documentation/docker-compose.yml`](../../../../Documentation/docker-compose.yml)
- [`Code/Back-end/Auth/README.md`](../../../../Code/Back-end/Auth/README.md)
