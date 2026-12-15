"""Unit tests for the health check controller."""
from http import HTTPStatus
import json

from fastapi.responses import JSONResponse
from fastapi.routing import APIRoute
import pytest

from core.enum.Estatus_base_api import EStatusBaseApi
from schema.default.base_api_response import BaseApiResponse
from schema.default.base_api_sucess import BaseApiSuccess
from service.health.controller import Health, router


@pytest.mark.anyio
async def test_health_returns_json_response_with_ok_status():
    """Verify Health controller returns a JSONResponse with HTTP 200 OK status."""
    response = await Health()

    assert isinstance(response, JSONResponse)
    assert response.status_code == HTTPStatus.OK
    assert response.media_type == "application/json"


@pytest.mark.anyio
async def test_health_returns_expected_base_api_success_payload():
    """Verify Health controller serializes the exact BaseApiSuccess(message='ok') payload."""
    expected_payload = BaseApiSuccess(message="ok").model_dump(mode="json")

    response = await Health()
    payload = json.loads(response.body.decode("utf-8"))

    assert payload == expected_payload
    assert payload == {
        "message": "ok",
        "data": None,
        "status": EStatusBaseApi.SUCESS.name,
    }
    assert set(payload.keys()) == {"message", "data", "status"}
    assert payload["message"] == "ok"
    assert payload["data"] is None
    assert payload["status"] == "SUCESS"


def test_health_router_registers_get_health_route():
    """Verify the health APIRouter exposes GET /health bound to Health with BaseApiResponse model."""
    health_routes = [
        route for route in router.routes
        if isinstance(route, APIRoute) and route.path == "/health"
    ]

    assert len(health_routes) == 1
    route = health_routes[0]
    assert route.endpoint is Health
    assert route.methods == {"GET"}
    assert route.response_model is BaseApiResponse
