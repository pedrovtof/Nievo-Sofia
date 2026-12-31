# Auth Microservice

## 1. Overview
The **Auth** microservice is built using **FastAPI** and **SQLAlchemy 2.0** to provide authentication, user identity management, credential validation, and security token handling across the Sofia platform.

---

## 2. Project Structure

```text
Code/Back-end/Auth/
├── alembic/                      # Database migration scripts and environment
│   ├── versions/                 # Alembic revision scripts for signup and member schemas
│   ├── env.py
│   └── script.py.mako
├── alembic.ini                   # Alembic migration configuration
├── locust/                       # Locust load-testing scripts
│   └── v1/
│       └── signup/
│           └── locustfile.py     # SingupUser load test for POST /api/v1/signup/user
├── requirements.txt              # Microservice Python runtime dependencies
├── requirements-dev.txt          # Development & load-testing dependencies (pytest, locust)
├── src/
│   ├── api/                      # Modular API routing
│   │   └── router.py
│   ├── contracts/                # Domain contracts, interfaces & SQLAlchemy ORM entities
│   │   ├── entities/
│   │   │   ├── device.py         # Device ORM entity (member.device)
│   │   │   ├── model.py          # DeclarativeBase configuration
│   │   │   ├── terms.py          # Terms ORM entity (signup.terms)
│   │   │   ├── user.py           # User ORM entity (member.user)
│   │   │   └── user_agreements.py # UserAgreements ORM entity (signup.user_agreements)
│   │   └── interface/
│   │       └── Irepositories.py  # Abstract repository contract (IRepositories)
│   ├── core/                     # Cross-cutting concerns, DB, crypto, enums & middleware
│   │   ├── database/
│   │   │   └── session_manager.py # SQLAlchemy Engine & Session lifecycle manager
│   │   ├── encryption.py         # Password policy regex validation & bcrypt hashing
│   │   ├── enum/
│   │   │   ├── Eresponse_auth.py # Domain error codes and messages catalog
│   │   │   └── Estatus_base_api.py # Standardized API response status enum
│   │   ├── logging.py            # CustomLogger wrapper
│   │   └── middleware/
│   │       └── server_exception_handler.py # Global 500 handler
│   ├── repositories/             # Data access repositories
│   │   ├── device.py             # DeviceRepository persistence operations
│   │   ├── terms.py              # TermsRepository persistence operations
│   │   ├── user.py               # UserRepository persistence operations
│   │   └── user_agreements.py    # UserAgreementsRepository persistence operations
│   ├── schema/                   # Standardized Pydantic response schemas
│   │   └── default/
│   │       ├── base_api_response.py
│   │       ├── base_api_sucess.py
│   │       └── base_api_error.py
│   ├── service/                  # Business logic & feature modules
│   │   ├── health/               # Health check feature package
│   │   │   └── controller.py     # GET /api/v1/health liveness endpoint
│   │   └── signup/               # User registration feature package
│   │       ├── controller.py
│   │       ├── request.py
│   │       ├── service.py
│   │       └── validator/        # Request payload & metadata validators
│   │           └── signup_user_validator.py
│   ├── test/                     # Automated unit and integration test suites
│   │   ├── integration/
│   │   └── unit/
│   └── main.py                   # FastAPI initialization, lifespan & route setup
└── env-example.txt               # Environment configuration template
```

---

## 3. Configuration & Environment

Create a `.env` file based on [`env-example.txt`](./env-example.txt):

| Variable | Description | Default |
| :--- | :--- | :--- |
| `APP_NAME` | Name of the service | `Sofia-Auth` |
| `APP_VERSION` | Semantic version string | `0.1.0` |
| `DEBUG` | Enable debug mode | `False` |
| `ENVIRONMENT` | Environment name (development/production) | `development` |
| `PORT` | Local service port | `8000` |
| `TELEMETRY_TRACING` | OpenTelemetry tracing enablement | `True` |
| `PGSQL_DATABASE_AUTH_MIGRATION_CONNECTION_STRING` | PostgreSQL Alembic migration connection string (`app_migration_accounts`) | `postgresql://app_migration_accounts:[[REPLACE_WITH_POSTGRES_MIGRATION_PASSWORD]]@127.0.0.1:5434/accounts` |
| `PGSQL_DATABASE_PLATFORM_AUTH_ACCOUNTS_CONNECTION_STRING` | PostgreSQL application runtime connection string (`platform_auth`) | `postgresql://platform_auth:[[REPLACE_WITH_POSTGRES_APP_PASSWORD]]@127.0.0.1:5434/accounts` |
| `SALT_ENCRYPT_PASSWORD` | Cryptographic salt reference for password encryption configuration | `<generated-salt>` |
| `ENCODE_ENCRYPT_PASSWORD` | Character encoding used for bcrypt password hashing | `utf-8` |
| `REGEX_FOR_PASSWORD` | Password complexity validation regular expression | `^(?=.*[0-9])(?=.*[a-z])(?=.*[A-Z])(?=.*\W)(?!.* ).{8,16}$` |
| `MIN_AGE_FOR_ACCOUNT` | Minimum age required to register an account | `8` |
| `MAX_AGE_FOR_ACCOUNT` | Maximum age allowed to register an account | `90` |

> **Local Docker PostgreSQL (`sofia-postgres`)**: The local database container is managed by the modular Compose v2 stack in [`docker/postgres.yaml`](../../../docker/postgres.yaml) (`postgres:17.4-alpine`, `scram-sha-256`, default database `accounts`) and maps host loopback port **`127.0.0.1:5434`** (`POSTGRES_HOST_PORT:-5434`) to internal container port `5432`. Start the local infrastructure stack from the repository root with `make infra-up` (or selectively with `docker compose -f docker/network.yaml -f docker/volume.yaml -f docker/postgres.yaml --env-file docker/envs.local up -d`) and point your local Auth/Alembic connection strings in `.env` (from [`env-example.txt`](./env-example.txt)) to `127.0.0.1:5434/accounts`. See [Local Infrastructure Stack](../../../Documentation/config/docs/infrastructure/local-infrastructure.md) for host volume (`volumes/postgres`, `70:70`) prerequisites.

---

## 4. Setup & Running Locally

### 4.1 Install Dependencies
```bash
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
```

For local development, automated tests (`pytest==9.2.0`), and load testing (`locust==2.48.0`), install `requirements-dev.txt`:
```bash
pip install -r requirements-dev.txt
```

### 4.2 Run Migrations
```bash
alembic upgrade head
```

### 4.3 Run the Application
```bash
uvicorn src.main:app --reload --port 8000
```

### 4.4 Run Load Tests (Locust)
Ensure the Auth service is running and that an active `signup.terms` record exists for `tag = 'signup-teste'` and `version = 1`, then launch Locust from `Code/Back-end/Auth/`:
```bash
locust -f locust/v1/signup/locustfile.py --host http://localhost:8000 --tags singup
```

### 4.5 Automated Tests & CI (GitHub Actions)
Unit and integration tests under `src/test/` run completely isolated with mocks (no PostgreSQL instance required). Every `pull_request` and `push` to `develop`, `staging`, or `main` affecting `Code/Back-end/Auth/**` triggers the [`.github/workflows/test-python-auth.yml`](../../../.github/workflows/test-python-auth.yml) workflow (Python `3.14`, `permissions: { contents: read }`, zero secrets), which performs static `py_compile` validation on `src/**/*.py` and `locust/v1/signup/locustfile.py` (without live load execution) followed by `pytest -v`.

Run the same isolated suite locally from `Code/Back-end/Auth/`:
```bash
unset PGSQL_DATABASE_PLATFORM_AUTH_ACCOUNTS_CONNECTION_STRING
PYTHONPATH="src" ENVIRONMENT="test" ENCODE_ENCRYPT_PASSWORD="utf-8" \
REGEX_FOR_PASSWORD='^(?=.*[0-9])(?=.*[a-z])(?=.*[A-Z])(?=.*\W)(?!.* ).{8,16}$' \
MIN_AGE_FOR_ACCOUNT="8" MAX_AGE_FOR_ACCOUNT="90" \
pytest -v
```

For full pipeline details, triggers, and security guardrails, see [CI/CD Pipelines](../../../Documentation/config/docs/infrastructure/ci-cd.md).

---

## 5. Endpoints & Documentation

Interactive API documentation is automatically generated by FastAPI:
- **Swagger UI**: `http://localhost:8000/docs`
- **ReDoc UI**: `http://localhost:8000/redoc`
- **Health Check**: `GET http://localhost:8000/api/v1/health` (returns `200 OK` with `BaseApiSuccess(message="ok")`; no root `GET /health` route is mounted)
- **User Registration**: `POST http://localhost:8000/api/v1/signup/user`
- **Global Exception Handling**: Unhandled server exceptions across all endpoints are intercepted by `ServerExceptionHandler` and returned as HTTP `500` `BaseApiError` envelopes.

For architecture and sequence diagrams, refer to the project [Documentation](../../../Documentation/config/docs/).
