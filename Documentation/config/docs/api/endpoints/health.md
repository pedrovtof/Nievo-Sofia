# Auth Service Diagnostics & Endpoints

## 1. Overview
This specification documents the versioned health verification endpoint (`GET /api/v1/health`), interactive OpenAPI routes (`/docs`, `/redoc`), and global unhandled server exception interception (`ServerExceptionHandler`) exposed by the Auth microservice.

> **Routing Note**: The FastAPI application in `main.py` mounts `api_router` under the `/api` prefix, and `api_router` registers `v1_health_controller.router` under `/v1` (`tags=["auth"]`). No root `GET /health` or `GET /exception` routes are registered in `main.py`; health checks are served strictly at `GET /api/v1/health`.

---

## 2. Architecture & Sequence Diagrams

### 2.1 Health Check Lifecycle (`GET /api/v1/health`)

The versioned health check endpoint (`service.health.controller.Health`) provides liveness verification for container orchestrators (e.g., Kubernetes, Docker healthchecks) and monitoring probes, returning the standardized `BaseApiSuccess` envelope (`HTTP 200 OK`) alongside explicit error handling paths:

```mermaid
sequenceDiagram
    autonumber
    actor Client
    box Application Layer
        participant App as FastAPI App
        participant Router as api_router
        participant Controller as HealthController
        participant Handler as ServerExceptionHandler
    end
    box Logging Subsystem
        participant Logger as CustomLogger
    end

    Client ->> App: HTTP Request (/api/v1/health)
    activate App
    alt Route Not Found (e.g. legacy GET /health)
        App -->> Client: 404 Not Found
    else Unsupported HTTP Method (e.g. POST /api/v1/health)
        App -->> Client: 405 Method Not Allowed
    else Matched Route (GET /api/v1/health)
        App ->> Router: Dispatch /v1/health
        activate Router
        Router ->> Controller: Health()
        activate Controller
        alt Unhandled Runtime Exception
            Controller -->> Router: Raises Exception
            Router -->> App: Propagates Exception
            App ->>+ Handler: global_exception_handler(request, exc)
            Handler ->>+ Logger: error("Unhandled exception occurred")
            Logger -->>- Handler: Log recorded
            Handler -->>- App: JSONResponse (500, BaseApiError)
            App -->> Client: 500 Internal Server Error
        else Service Healthy
            Note over Controller: Instantiates BaseApiSuccess(message="ok")
            Controller -->> Router: JSONResponse (200, BaseApiSuccess)
            Router -->> App: 200 OK
            App -->> Client: 200 OK {"message": "ok", "data": null, "status": "SUCESS"}
        end
        deactivate Controller
        deactivate Router
    end
    deactivate App
```

---

### 2.2 Global Unhandled Server Exception Flow (`ServerExceptionHandler`)

The following diagram illustrates how unexpected internal errors raised in any mounted Auth route are intercepted by `@app.exception_handler(HTTPStatus.INTERNAL_SERVER_ERROR)` (`global_exception_handler`) and transformed into a standardized `BaseApiError` JSON response:

```mermaid
sequenceDiagram
    autonumber
    actor Client
    box Application Layer
        participant App as FastAPI App
        participant Route as Endpoint Controller
        participant Handler as ServerExceptionHandler
    end
    box Logging Subsystem
        participant Logger as CustomLogger
    end

    Client ->> App: HTTP Request (/api/v1/*)
    activate App
    App ->> Route: Execute matched route handler
    activate Route
    alt Expected Response or Client Error
        Route -->> App: 2xx or 4xx Response
        App -->> Client: HTTP Response
    else Unhandled Exception Raised
        Route -->> App: Raises Exception
        App ->>+ Handler: global_exception_handler(request, exc)
        Handler ->>+ Logger: error("Unhandled exception occurred")
        Logger -->>- Handler: Log recorded
        Note over Handler: Exposes exception details only when DEBUG is true
        Handler -->>- App: JSONResponse (500, BaseApiError)
        App -->> Client: 500 Internal Server Error (BaseApiError Envelope)
    end
    deactivate Route
    deactivate App
```

---

## 3. Specifications & Contracts

### 3.1 Endpoint Table

| Endpoint | Method | OpenAPI Tag | Purpose | Auth Required | Expected Status |
| :--- | :---: | :---: | :--- | :---: | :---: |
| `/api/v1/health` | `GET` | `auth` | Versioned health check & liveness probe (`service.health.controller.Health`) | No | `200 OK` |
| `/docs` | `GET` | — | Swagger / OpenAPI interactive documentation | No | `200 OK` |
| `/redoc` | `GET` | — | ReDoc alternative documentation | No | `200 OK` |

### 3.2 Request & cURL Example (`GET /api/v1/health`)
- **Method**: `GET`
- **Path**: `/api/v1/health`
- **Headers**: `Accept: application/json` (optional)
- **Authentication**: None (public liveness endpoint)
- **Response Model**: `BaseApiResponse` (serialized from `BaseApiSuccess(message="ok")`)

```bash
curl --location --request GET 'http://localhost:8000/api/v1/health' \
  --header 'Accept: application/json'
```

### 3.3 Response Payloads

#### Success Response (`200 OK` — `GET /api/v1/health`):
```json
{
  "message": "ok",
  "data": null,
  "status": "SUCESS"
}
```

#### Method Not Allowed (`405 Method Not Allowed`):
Returned by FastAPI when calling `/api/v1/health` with an unsupported HTTP verb (such as `POST`, `PUT`, or `DELETE`):
```json
{
  "detail": "Method Not Allowed"
}
```

#### Not Found (`404 Not Found`):
Returned by FastAPI when calling unmounted paths (including legacy root `GET /health`):
```json
{
  "detail": "Not Found"
}
```

#### Error Response (`500 Internal Server Error` — Unhandled Exceptions):
```json
{
  "message": "Ops! Something went wrong. Try again later.",
  "data": {
    "details": {},
    "method": "GET",
    "url": "http://localhost:8000/api/v1/health"
  },
  "status": "ERROR",
  "errors": [
    "Internal Server Error"
  ]
}
```
*(When `DEBUG="True"`, `data.details` includes `{"details": "<exception string>"}`.)*

---

## 4. Related Implementation Files
- [`main.py`](../../../../../Code/Back-end/Auth/src/main.py)
- [`router.py`](../../../../../Code/Back-end/Auth/src/api/router.py)
- [`controller.py` (Health)](../../../../../Code/Back-end/Auth/src/service/health/controller.py)
- [`base_api_response.py`](../../../../../Code/Back-end/Auth/src/schema/default/base_api_response.py)
- [`base_api_sucess.py`](../../../../../Code/Back-end/Auth/src/schema/default/base_api_sucess.py)
- [`base_api_error.py`](../../../../../Code/Back-end/Auth/src/schema/default/base_api_error.py)
- [`server_exception_handler.py`](../../../../../Code/Back-end/Auth/src/core/middleware/server_exception_handler.py)
- [`logging.py`](../../../../../Code/Back-end/Auth/src/core/logging.py)
