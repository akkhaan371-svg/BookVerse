from fastapi import APIRouter

from app.schemas.health import HealthResponse
from app.services.health import check_database

router = APIRouter(prefix="/health", tags=["health"])


@router.get("", response_model=HealthResponse, summary="Check API health")
def health() -> HealthResponse:
    return HealthResponse(status="ok")


@router.get(
    "/ready",
    response_model=HealthResponse,
    summary="Check API and database readiness",
)
def readiness() -> HealthResponse:
    check_database()
    return HealthResponse(status="ok", database="ok")
