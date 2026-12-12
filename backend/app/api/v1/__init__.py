from fastapi import APIRouter

from app.api.v1.health import router as health_router
from app.api.v1.catalogue import router as catalogue_router
from app.api.v1.auth import router as auth_router
from app.api.v1.reading import router as reading_router
from app.api.v1.library import router as library_router
from app.api.v1.admin import router as admin_router

router = APIRouter()

router.include_router(health_router)
router.include_router(catalogue_router)
router.include_router(auth_router)
router.include_router(reading_router)
router.include_router(library_router)
router.include_router(admin_router)

from app.api.v1.orders import router as orders_router

router.include_router(orders_router)
