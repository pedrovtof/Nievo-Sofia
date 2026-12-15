"""
    Health check api
"""
from email import message
from http import HTTPStatus
import http
from urllib import response

from fastapi import APIRouter, Depends, Header, Request
from fastapi.responses import JSONResponse
from schema.default.base_api_response import BaseApiResponse
from schema.default.base_api_sucess import BaseApiSuccess
from core.logging import CustomLogger
from typing import Optional

custom_logger= CustomLogger(__name__)

router = APIRouter()

@router.get(
    path="/health",
    summary="Validar saude do serviço",
    description="Endpoint para validação.",
    response_description="Retorna uma mensagem de sucesso mock.",
    response_model=BaseApiResponse,
)
async def Health():
    """
        Main method to health check
    """
    response = BaseApiSuccess(
        message="ok"
    )

    return JSONResponse(
        status_code=HTTPStatus.OK,
        content=response.model_dump(mode="json"),
    )
