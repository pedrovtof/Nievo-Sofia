from fastapi import APIRouter
from service.signup import controller as v1_signup_controller
from service.health import controller as v1_health_controller

api_router = APIRouter()

api_router.include_router(v1_signup_controller.router, prefix="/v1/signup", tags=["auth"])

api_router.include_router(v1_health_controller.router, prefix="/v1", tags=["auth"])
