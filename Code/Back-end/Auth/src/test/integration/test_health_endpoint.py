"""Integration tests for the health check endpoint."""
from http import HTTPStatus
from unittest.mock import MagicMock

from fastapi.testclient import TestClient
import pytest

from core.database.session_manager import SessionManager
from core.enum.Estatus_base_api import EStatusBaseApi
from main import app


@pytest.fixture
def client(monkeypatch):
    """Create a FastAPI test client isolated from any external PostgreSQL database."""
    monkeypatch.delenv("PGSQL_DATABASE_PLATFORM_AUTH_ACCOUNTS_CONNECTION_STRING", raising=False)
    app.dependency_overrides[SessionManager.get_db] = lambda: MagicMock()
    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()


def test_health_get_returns_ok_and_expected_payload(client):
    """Verify GET /api/v1/health returns HTTP 200 OK with the exact BaseApiSuccess payload."""
    response = client.get("/api/v1/health")

    assert response.status_code == HTTPStatus.OK
    assert response.headers["content-type"].startswith("application/json")
    assert response.json() == {
        "message": "ok",
        "data": None,
        "status": EStatusBaseApi.SUCESS.name,
    }


def test_health_post_returns_method_not_allowed(client):
    """Verify POST /api/v1/health is rejected with HTTP 405 Method Not Allowed."""
    response = client.post("/api/v1/health")

    assert response.status_code == HTTPStatus.METHOD_NOT_ALLOWED
    assert "GET" in response.headers.get("allow", "")


def test_health_unmounted_root_route_returns_not_found(client):
    """Verify the unmounted legacy root GET /health route returns HTTP 404 Not Found."""
    response = client.get("/health")

    assert response.status_code == HTTPStatus.NOT_FOUND


def test_health_succeeds_without_database_engine_initialized(client):
    """Verify GET /api/v1/health succeeds with no PostgreSQL engine initialized during lifespan."""
    assert SessionManager._engine is None

    response = client.get("/api/v1/health")

    assert response.status_code == HTTPStatus.OK
    assert response.json() == {
        "message": "ok",
        "data": None,
        "status": "SUCESS",
    }
